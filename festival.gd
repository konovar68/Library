extends RefCounted

const R=preload("res://returns.gd")
const D=preload("res://district.gd")
const BOUNDS={
 "outside":255,"mementos":255,"gift":8,"language":1,"contrast":1,"still":1,"free":1,"room":31,
 "level":20,"cat":24,"marks":7,"collar":5,"toy":5,"house":4,
 "draft":728,"visitor":729,"book":5,"chapter":35,"ending":7,"ends":127,
 "party":1,"legacy":127,"autographs":63,"lost":63,"wall":5,"pose":2,
 "frame":3,"light":3,"model":8,"found":63,"last_page":15
}
const LISTS={
 "animation":[4,0,1],"totals":[4,0,2147483647],"paths":[8,1,2047],"dates":[8,0,2147483647],"worlds":[6,0,3],
 "families":[3,1,127],"reunion":[3,0,2147483647],"orders":[6,0,2147483647],
 "loans":[6,0,3],"due":[6,0,2147483647],"hints":[10,0,2147483647],
 "wallpaper":[5,0,3],"room_events":[5,0,3]
}
var data:Dictionary={}
var f:Dictionary:
	get: return data

func _init() -> void:
	for name in BOUNDS: f[name]=0
	for k in LISTS:
		var list:=PackedInt32Array()
		list.resize(LISTS[k][0])
		list.fill(LISTS[k][1])
		f[k]=list
	f.cat=20
	f.books=PackedInt32Array()
	f.shelf=PackedInt32Array()
	f.album=PackedInt32Array()
	f.titles=PackedStringArray()
	f.old_titles=PackedStringArray()
	f.title=""
	f.model=1

func snapshot() -> Dictionary:
	return f.duplicate(true)

static func valid(p,city,day:int) -> bool:
	if not p is Dictionary or p.size()!=BOUNDS.size()+LISTS.size()+6: return false
	for k in BOUNDS:
		if not p.get(k) is int or p[k]<0 or p[k]>BOUNDS[k]: return false
	for k in LISTS:
		var l:Array=LISTS[k]
		if not D.bounded(p.get(k),l[0],l[1],l[2]): return false
	if not p.get("title") is String or p.title.length()>32: return false
	if not p.get("titles") is PackedStringArray or p.titles.size()>24: return false
	for t in p.titles:
		if t.length()>32: return false
	if not D.bounded(p.get("books"),p.titles.size(),0,728): return false
	if not p.get("shelf") is PackedInt32Array or p.shelf.size()>24 or not D.bounded(p.shelf,p.shelf.size(),0,728): return false
	if not p.get("album") is PackedInt32Array or p.album.size() not in [0,6] or not D.bounded(p.album,p.album.size(),0,2147483647): return false
	if p.album.size() and (p.album[0]>255 or p.album[1]>127 or p.album[2]>80 or p.album[4]>24 or p.album[5]>7): return false
	if not p.get("old_titles") is PackedStringArray or p.old_titles.size()!=p.shelf.size(): return false
	for title in p.old_titles:
		if title.length()>32: return false
	if p.lost & ~p.found: return false
	for i in 6:
		if p.loans[i] and (not p.orders[i] or not p.due[i]): return false
		if bool(p.autographs&(1<<i))!=(p.loans[i]==3): return false
		if p.found&(1<<i) and not p.loans[i]: return false
	if p.gift and not p.mementos&(1<<(p.gift-1)): return false
	for i in 8:
		if (p.paths[i]>1 or p.dates[i]) and city.paths[i]<32: return false
		if p.dates[i]>day+7: return false
	if p.ending and (p.chapter!=35 or not p.ends&(1<<(p.ending-1))): return false
	if p.party and (not p.ends or not p.album.size()): return false
	return true

static func count(code:int) -> int:
	var n:=0
	while code>1:
		code>>=1
		n+=1
	return n

func visits() -> int:
	var n:=0
	for code in f.paths: n+=count(code)
	return n

func awaiting(s,i:int) -> bool:
	return s.district.visits(i)==5 and count(f.paths[i])<10 and f.dates[i]<=s.calendar_day

func next(s) -> int:
	var best:=-1
	for i in 8:
		if awaiting(s,i) and (best<0 or f.dates[i]<f.dates[best]): best=i
	return best

func reply(s,i:int,k:int) -> void:
	if not awaiting(s,i) or k not in [0,1]: return
	var n:=count(f.paths[i])
	f.paths[i]=2*f.paths[i]+k
	f.dates[i]=s.calendar_day+R.DELAYS[n]
	if (n+1) in R.OUTSIDE and randi_range(0,2)!=0: f.outside|=1<<i
	else: f.outside&=~(1<<i)
	s.district.state.news|=128
	f.mementos|=1<<i
	if n==0 and not f.gift: f.gift=i+1

func respond(s,i:int,side:int) -> void:
	if count(f.families[i])>=6 or f.reunion[i]>s.calendar_day: return
	f.families[i]=f.families[i]*2+side
	f.reunion[i]=s.calendar_day+[1,2,2,4,7,7][count(f.families[i])-1]

func open_room(i:int,s) -> void:
	if f.free or s.shifts>=i+1: f.room|=1<<i

func order(i:int,s) -> void:
	if not f.orders[i]: f.orders[i]=s.calendar_day+1

func lend(i:int,s) -> void:
	if not f.orders[i] or f.orders[i]>s.calendar_day or f.due[i]>s.calendar_day or f.loans[i]>=3: return
	f.loans[i]+=1
	f.due[i]=s.calendar_day+1
	if f.loans[i]==3 or randi_range(0,1)==1: f.found|=1<<i
	if f.loans[i]==3: f.autographs|=1<<i

# Each floor has a safe route around the outside. Interior shelves vary.
func board(level:int) -> Array:
	var rim:=[0,1,2,3,4,9,14,19,24,23,22,21,15,10,5]
	var tiles:=[]
	tiles.resize(25)
	tiles.fill(".")
	for i in [6,7,8,11,12,13,16,17,18]:
		if (i*7+level*3)%11<6: tiles[i]="#"
	for j in 4:
		tiles[rim[(level*7+j*4+1)%15]]=["*","M","F","D"][j]
	if level>=4:
		tiles[6]="A"
		tiles[18]="B"
	return tiles

func can_jump(p:int) -> bool:
	if p<0 or p>24 or f.level>=20: return false
	var dx:=absi(p%5-int(f.cat)%5)
	var dy:=absi(p/5-int(f.cat)/5)
	return (dx+dy==1 or (dx==2 and dy==0) or (dy==2 and dx==0)) and board(f.level)[p]!="#"

func jump(p:int) -> String:
	if not can_jump(p): return "Прыгайте на одну или две клетки по прямой."
	var cell:String=board(f.level)[p]
	f.cat=p
	match cell:
		"A","B":
			f.cat=18 if cell=="A" else 6
			return "Тоннель за шкафом!"
		"*","M","F":
			var i:=["*","M","F"].find(cell)
			if not f.marks&(1<<i):
				f.marks|=1<<i
				return ["В тайнике ключ!","Мышонок спасён!","Книжный дух нашёл дорогу домой!"][i]
		"D":
			if f.marks!=7: return "Сначала найдите ключ, мышонка и духа."
			f.level+=1
			f.cat=20
			f.marks=0
			return "Комната пройдена! Загляните в домик."
	return ""

func field(i:int) -> int:
	return int(f.draft)/int(pow(3,i))%3

func change(i:int) -> void:
	f.draft+=(1 if field(i)<2 else -2)*int(pow(3,i))

func publish() -> void:
	if f.books.size()>=24: return
	f.books.append(f.draft)
	f.titles.append(f.title)
	f.visitor=f.draft+1

func code() -> String:
	var raw:=Marshalls.utf8_to_base64(str(f.draft)+"|"+f.title)
	return "T1."+raw+"."+raw.sha256_text().left(8)

func import_book(text:String) -> bool:
	if text.length()>256: return false
	var parts:=text.strip_edges().split(".")
	if parts.size()!=3 or parts[0]!="T1" or parts[2]!=parts[1].sha256_text().left(8): return false
	var pair:=Marshalls.base64_to_utf8(parts[1]).split("|",true,1)
	if pair.size()!=2 or not pair[0].is_valid_int() or pair[0].length()>3 or int(pair[0]) not in range(729) or pair[1].length()>32 or "\n" in pair[1]: return false
	f.draft=int(pair[0])
	f.title=pair[1]
	return true

func secret(s) -> bool:
	return f.worlds.count(3)==6 and f.level==20 and visits()>=8 and past(s)!=0

func past(s) -> int:
	return int(s.mystery.endings>0)+int(s.world.endings>0)+int(s.era.ends>0)+int(s.hearth.ends>0)+int(s.legacy.ends>0)+int(s.district.state.endings>0)

func finish(i:int,s) -> void:
	if f.chapter!=35 or f.ending or i not in range(7) or (i==6 and not secret(s)): return
	f.ending=i+1
	f.ends|=1<<i
	f.legacy|=f.ends

func party(s) -> void:
	if not f.ending: return
	f.party=1
	f.album=PackedInt32Array([s.district.helped(),f.ends,visits(),s.shifts,f.books.size(),f.ending])
	f.shelf=f.books.duplicate()
	f.old_titles=f.titles.duplicate()

func inherit(old) -> void:
	for k in ["language","still","contrast","legacy","shelf","old_titles","album","mementos","animation"]:
		f[k]=old.f[k]
