extends RefCounted

const LIMITS={
 "page":100,"ending":13,"ends":8191,"cat":9999,"finds":63,"dream":3,"pet_day":9999999,
 "event":99,"event_day":9999999,"last":100,"record":19,"side":2,"drawing":12,"story":5,
 "vibration":1,"day":9999999,"comfort":1,"rain":2,"left":1,"slow":1,"wall_art":12}
const LISTS={
 "paths":[20,2],"met":[20,9999999],"opened":[40,1],"read":[40,1],"answers":[100,3],
 "world":[10,3],"incidents":[100,2],"kids":[3,3],"art":[12,12],"lines":[12,6],
 "paint":[12,3],"levels":[6,4],"loans":[35,2],"dates":[35,9999999],"cards":[85,9999999],
 "poses":[85,34],"saved":[85,2],"mixes":[24,20]}
var f:Dictionary={}
func _init() -> void:
	for key in LIMITS: f[key]=0
	for k in LISTS:
		var list:=PackedInt32Array()
		list.resize(LISTS[k][0])
		f[k]=list
	f.plans=[{},{},{},{}]
	f.art[1]=5
	f.art[2]=1
	f.levels=PackedInt32Array([3,1,0,0,0,0])
	f.vibration=1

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
	if not p.get("plans") is Array or p.plans.size()!=4: return false
	for plan in p.plans:
		if not plan is Dictionary: return false
		if plan.is_empty(): continue
		var copy:=preload("res://harbor.gd").new()
		copy.f.merge(plan,true)
		if plan.size()!=5 or not plan.has_all(["objects","scale","looks","paint","day"]): return false
		if not plan.day is int or plan.day<1 or plan.day>9999999: return false
		if not plan.paint is PackedInt32Array or plan.paint.size()!=12: return false
		for n in plan.paint:
			if n<0 or n>3: return false
		copy.f.erase("paint")
		copy.f.erase("day")
		if not copy.valid(copy.f): return false
	if p.ending and (p.page!=100 or not p.ends&(1<<(p.ending-1))): return false
	for i in 100:
		if bool(p.answers[i])!=(i<p.page): return false
	for i in 20:
		if p.page>i*5 and not p.paths[i]: return false
		if p.paths[i] and not p.opened[2*i+p.paths[i]-1]: return false
	for i in 40:
		if p.read[i] and not p.opened[i]: return false
	return true

func snap(i:int,face:int,day:int) -> void:
	if not f.cards[i]:
		f.cards[i]=day
		f.poses[i]=face
		if i<40: f.saved[i]=f.paths[face]

func remember(i:int,choice:int,day:int) -> void:
	if i not in range(35): return
	if not f.dates[i]: f.dates[i]=day
	f.loans[i]=choice+1
	snap(50+i,i,day)

func begin_day(day:int) -> void:
	if f.event_day==day: return
	f.event_day=day
	var possible:=[]
	for i in 100:
		if not f.incidents[i] and i!=f.event: possible.append(i)
	if possible.is_empty():
		for i in 100:
			if i!=f.event: possible.append(i)
	f.event=possible.pick_random()

func pick(i:int,k:int,day:int) -> void:
	if not f.met[i]: f.met[i]=day
	f.paths[i]=k+1
	f.opened[2*i+k]=1
	snap(i,i,day)

func solve(k:int,day:int) -> void:
	if f.page>=100 or not f.paths[f.page/5]: return
	f.answers[f.page]=k+1
	f.page+=1
	if f.page%5==0:
		var i:int=f.page/5-1
		f.opened[2*i]=1
		f.opened[2*i+1]=1
		snap(20+i,i,day)

func end_book(i:int) -> void:
	if f.page!=100 or (i==12 and (not f.comfort or not f.dream)): return
	f.ending=i+1
	f.ends|=1<<i

func save_layout(slot:int,a:Dictionary,day:int) -> void:
	f.plans[slot]={"objects":a.objects.duplicate(true),"looks":a.looks.duplicate(),"scale":a.scale.duplicate(),"paint":f.paint.duplicate(),"day":day}

func restore_layout(slot:int,a:Dictionary) -> void:
	if not f.plans[slot]: return
	var plan:Dictionary=f.plans[slot].duplicate(true)
	for k in ["objects","looks","scale"]: a[k]=plan[k]
	f.paint=plan.paint

func store_mix(i:int,restore:bool) -> void:
	var j:=i*8
	if restore:
		if f.mixes[j]:
			f.record=f.mixes[j]-1
			f.rain=mini(2,f.mixes[j+7])
			for n in 6: f.levels[n]=mini(4,f.mixes[j+n+1])
	else:
		f.mixes[j]=f.record+1
		f.mixes[j+7]=f.rain
		for n in 6: f.mixes[j+n+1]=f.levels[n]
