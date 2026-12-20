extends RefCounted

const LIMITS={
 "dust":999999,"free":1,"chosen":199,
 "chapter":60,"ending":9,"ends":511,"route":65535,"note":9,"letters":1023,"book":49,
 "night":1,"song":11,"dim":3,"effect":4,"group":3,"guest":34,"last":35,
 "day_count":999999,"night_count":999999,"seat":35,"location":9,
 "gentle":1,"dust_spent":1023,"room":2,"together":5
}
const LISTS={
 "visits":[35,99],"choices":[35,3],"moods":[35,3],"pet":[6,20],
 "homes":[6,3],"fed":[6,1],"garden":[6,3],"water":[6,9999999],
 "town":[10,2],"jobs":[10,2],"heirs":[10,3],"read":[50,3],
 "marks":[50,2],"picks":[50,2],"volumes":[9,5],"seen":[200,1],
 "scale":[3,2],"looks":[3,4],"plans":[3,24],"portraits":[10,1],
 "favors":[6,1],"faces":[3,4]
}
var f:Dictionary={}
func _init() -> void:
	for key in LIMITS: f[key]=0
	for k in LISTS:
		var list:=PackedInt32Array()
		list.resize(LISTS[k][0])
		f[k]=list
	f.volumes=PackedInt32Array([3,2,0,0,0,2,1,1,0])
	f.gentle=1
	f.objects=[]
	f.moods=PackedInt32Array([0,2,1,0,2,3,1,2,0,1,3,2,3,2,0,1,0,2,1,3,0,1,3,1,0,2,3,0,1,2,3,2,0,1,0])
	f.guest=0
	f.last=0

func snapshot() -> Dictionary:
	return f.duplicate(true)

static func valid(p) -> bool:
	if not p is Dictionary or p.size()!=LIMITS.size()+LISTS.size()+1: return false
	for k in LIMITS:
		if not p.get(k) is int or p[k]<0 or p[k]>LIMITS[k]: return false
	for k in LISTS:
		if not p.get(k) is PackedInt32Array or p[k].size()!=LISTS[k][0]: return false
		for n in p[k]:
			if n<0 or n>LISTS[k][1]: return false
	if not p.get("objects") is Array or p.objects.size()>72: return false
	var counts:=[0,0,0]
	for o in p.objects:
		if not o is PackedInt32Array or o.size()!=5: return false
		for j in 5:
			if o[j]<0 or o[j]>[2,199,1000,1000,3][j]: return false
		counts[o[0]]+=1
		if counts[o[0]]>24: return false
	if p.ending and (p.chapter!=60 or not p.ends&(1<<(p.ending-1))): return false
	return true

func visit(i:int,choice:int) -> void:
	if choice not in [1,2,3]: return
	f.choices[i]=choice
	f.visits[i]=mini(99,f.visits[i]+1)
	f.seat=i+1
	f.last=i+1
	if i>=15:
		f.dust=mini(999999,f.dust+2+int(choice!=3))
		f.night_count=mini(999999,f.night_count+1)
	else: f.day_count=mini(999999,f.day_count+1)

func next_guest(night:bool) -> void:
	var start:=15 if night else 0
	var count:=20 if night else 15
	var ids:=[]
	for i in range(start,start+count):
		if f.visits[i]==0: ids.append(i)
	f.guest=ids.pick_random() if ids else start+posmod(f.guest-start+randi_range(1,count-1),count)
	f.group=randi_range(0,3)
	f.moods[f.guest]=randi_range(0,3)

func unlocked(i:int) -> bool:
	if i<10: return true
	return f.visits[15+(i-10)/2]>0 or (f.favors[1] and i==10) or (i==49 and f.favors[2])

func put(id:int,rx:int,ry:int) -> int:
	var n:=0
	for o in f.objects:
		if o[0]==f.room: n+=1
	if n>=24 or id not in range(200): return -1
	f.objects.append(PackedInt32Array([f.room,id,clampi(rx,0,1000),clampi(ry,0,1000),0]))
	f.seen[id]=1
	return f.objects.size()-1

func grow(day:int) -> void:
	for j in 6:
		if f.water[j] and day>=f.water[j]:
			f.garden[j]=mini(3,f.garden[j]+day-f.water[j]+1)
			f.water[j]=day+1 if f.garden[j]<3 else 0

func plant(i:int,day:int) -> void:
	if f.garden[i]>=3: return
	f.garden[i]+=1
	f.water[i]=day+1 if f.garden[i]<3 else 0

func help(i:int,s) -> void:
	if f.favors[i] or f.pet[i]<2: return
	f.favors[i]=1
	match i:
		0: f.letters|=512
		1: f.book=10
		2: f.book=49
		3: f.moods.fill(2)
		4: s.world.fire=1
		5:
			for k in 6: plant(k,s.calendar_day)

func solve(correct:bool) -> void:
	if correct and f.chapter<60: f.chapter+=1

func decide(show:bool) -> void:
	f.route=((int(f.route)<<1)+int(show))&65535

func secret() -> bool:
	return f.pet.count(0)==0 and f.town.count(0)==0 and f.jobs.count(0)==0 and f.read.count(0)<=40

func finish(id:int) -> void:
	if f.chapter!=60 or id not in range(9) or (id==8 and not secret()): return
	f.ends|=1<<id
	f.ending=id+1

func decorate(i:int) -> void:
	if f.dust_spent&(1<<i) or (f.dust<4 and not f.free): return
	if not f.free: f.dust-=4
	f.dust_spent|=1<<i

static func bits(n:int) -> int:
	var value:=0
	while n>0:
		value+=n&1
		n>>=1
	return value

func stats() -> Array:
	return [15-f.visits.slice(0,15).count(0),20-f.visits.slice(15).count(0),50-f.read.count(0),
	 10-f.town.count(0),sum_list(f.pet),sum_list(f.garden),10-f.jobs.count(0),f.seen.count(1),f.chapter,bits(f.letters)]
func sum_list(list) -> int:
	var n:=0
	for k in list: n+=k
	return n
const TARGETS=[15,20,50,10,120,18,10,100,60,10]
func medals() -> int:
	var amount:=0
	var values:=stats()
	for i in 10: amount+=int(values[i]*10)/TARGETS[i]
	return amount
