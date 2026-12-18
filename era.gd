extends RefCounted

const L = preload("res://legacy.gd")
const F = preload("res://folio.gd")
const N = preload("res://night.gd")
const C = preload("res://catalog.gd")
const T = preload("res://last_page.gd")
const SIZE := 350
const FIELDS := ["trail","loans","repairs","visits","houses","gifts","relations","met","feasts","last_party","pets","play","secrets","costume","quests","chapter","step","votes","ends","mentor","graduated","dedication","furniture","style","plans","placed","notes","places","found","written"]
var trail:=PackedInt32Array([0,0,0,0,0])
var loans := {}
var repairs := {}
var visits := 0
var houses := 0
var gifts := 0
var relations := PackedInt32Array([0,0,0,0,0])
var met := PackedInt32Array([-1,-1,-1,-1,-1])
var feasts := 0
var last_party := -1
var pets := PackedInt32Array([0,0,0,0,0])
var play := PackedInt32Array([-1,-1,-1,-1,-1])
var secrets := 0
var costume := 0
var quests := PackedInt32Array([0,0,0,0,0])
var chapter := 0
var step := 0
var votes := 0
var ends := 0
var mentor := 0
var graduated := -1
var dedication := -1
var furniture := PackedInt32Array()
var style := PackedInt32Array([0,0,0,0])
var plans := {}
var placed := 0
var notes := 0
var places := 0
var found := 0
var written := 0

func _init() -> void:
	furniture.resize(24)
	furniture.fill(-1)

func snapshot() -> Dictionary:
	var d:={}
	for key in FIELDS: d[key]=get(key)
	return d.duplicate(true)

func restore(data:Dictionary) -> void:
	for key in FIELDS: set(key,data[key])

static func name_of(id:int) -> String:
	if id>=9 and id<=15: return N.GUESTS[id-9].name
	if id==21: return "Поля"
	if id==22: return "Филипп"
	var k:=L.Readers.find(id)
	return L.NAMES[k] if k>=0 else "Гость"

static func title(id:int) -> String:
	if id<SIZE: return F.SHELF[id][0]
	return C.BOOKS.values()[id-SIZE].title.replace("\n"," ")

# Младшие пять бит — номер портрета. Нулевая дата означает старый формуляр.
func record(id:int,reader:int,date:int) -> void:
	var entries:PackedInt64Array=loans.get(id,PackedInt64Array())
	entries.append((date<<5)+reader)
	loans[id]=entries

func lend(id:int,reader:int,s) -> bool:
	var date:=L.Life.day(s)+1
	var entries:PackedInt64Array=loans.get(id,PackedInt64Array())
	if not entries.is_empty() and entries[-1]>>5==date and (entries[-1]&31)==reader: return false
	if id<SIZE and not entries.is_empty() and entries[-1]>>5==date: return false
	record(id,reader,date)
	notes+=1
	if entries.size() in [1,3,6]: found+=1
	return true

func wear(id:int) -> int:
	return loans.get(id,[]).size()-repairs.get(id,0)

func bind_book(id:int,s) -> void:
	if wear(id)>=3 and s.legacy.pay(2):
		repairs[id]=loans[id].size()

func pass_year(s) -> int:
	return s.shifts/28+1

func visit(i:int,s) -> void:
	if i<5:
		if visits&(1<<i): return
		visits|=1<<i
		places+=1
		s.world.earn(2)
	else:
		if houses&(1<<(i-5)): return
		houses|=1<<(i-5)
		s.legacy.coins+=2

func gift(i:int,s) -> void:
	if not gifts&(1<<i) and s.legacy.pay(1):
		gifts|=1<<i
		s.world.earn(2)

func meet(i:int,choice:int,s) -> bool:
	var n:=relations[i]
	if n>=4 or met[i]==L.Life.day(s) or choice!=T.PAIRS[i][2+n][3]: return false
	met[i]=L.Life.day(s)
	relations[i]+=1
	s.world.earn()
	if n==3: s.legacy.coins+=5
	return true

func celebrate(i:int,s) -> void:
	if last_party==L.Life.day(s) or i!=party(s): return
	feasts|=1<<i
	last_party=L.Life.day(s)
	s.legacy.coins+=3
	s.world.earn(2)

static func party(s) -> int:
	return L.Life.day(s)%28/4

func unlock(i:int,s) -> void:
	if secrets&(1<<i): return
	secrets|=1<<i
	s.legacy.coins+=1
	s.world.earn()

func play_with(i:int,s) -> void:
	if quests[i]<3 or play[i]==L.Life.day(s): return
	play[i]=L.Life.day(s)
	pets[i]+=1
	s.world.earn()

func trace(i:int,part:int,s) -> bool:
	if trail[i]>=3 or quests[i]<3 or T.TRAIL[i][2][trail[i]]!=part: return false
	trail[i]+=1
	if trail[i]==3:
		s.legacy.coins+=3
		s.world.earn(2)
	return true

func explore(i:int,j:int,s) -> bool:
	if quests[i]>=3 or j!=T.WORLDS[i][2+quests[i]][3]: return false
	quests[i]+=1
	if quests[i]==3:
		s.legacy.coins+=4
		s.world.earn(4)
	return true

func prior(s) -> int:
	return int(s.mystery.endings!=0)+int(s.world.endings!=0)+int(s.legacy.ends!=0)

func ending(s) -> int:
	var votes_for_self:=L.Life.bits(votes)
	# Крайние решения всегда доступны, даже если сыграны все три пролога.
	return 0 if votes_for_self==0 else mini(6,(votes_for_self+prior(s))/3)

func decide(i:int,s) -> void:
	if chapter>=20 or step!=1 or i not in [0,1]: return
	votes|=i<<chapter
	step=0
	chapter+=1
	if chapter==20:
		var result:=ending(s)
		if not ends&(1<<result): s.world.earn(5)
		ends|=1<<result
		written=result+1

func replay() -> void:
	if chapter!=20: return
	chapter=0
	step=0
	votes=0
	written=0

func train(s) -> void:
	if s.shifts<28 or mentor>=4 or not s.legacy.pay(2): return
	mentor+=1
	s.world.earn()
	if mentor==4: graduated=s.shifts

func dedicate(s) -> void:
	if dedication<0 and s.shifts>=56 and s.legacy.dreams[0]<=-2:
		dedication=s.shifts
		s.world.earn(5)

func store_plan(i:int) -> void:
	plans[i]=[furniture.duplicate(),style.duplicate()]

func load_plan(i:int) -> void:
	if plans.has(i):
		furniture=plans[i][0].duplicate()
		style=plans[i][1].duplicate()

func put(cell:int,item:int,rotation:int) -> void:
	if item<0: furniture[cell]=-1
	else:
		furniture[cell]=item*4+rotation
		placed=maxi(placed,24-furniture.count(-1))

const BADGES:=["Улицы","В гостях","Подарки","Дружба","Дорога книги","На полях","Тайники","Волшебные миры","Зверинец","Праздники","Интерьер","Страницы","Концовки","Коллекция","Стаж"]
const GOALS:=[[1,2,3,4,5],[1,2,4,6,9],[1,2,4,6,9],[1,4,8,12,20],[1,10,30,70,100],[1,3,6,10,16],[1,3,5,8,12],[1,3,6,10,15],[1,3,5,10,20],[1,2,3,5,7],[1,3,6,12,20],[1,5,10,15,20],[1,2,3,5,7],[210,235,270,300,350],[28,42,56,84,112]]

func stats(s) -> Array:
	var trust:=0
	var steps:=0
	var care:=0
	for v in relations: trust+=v
	for v in quests: steps+=v
	for v in pets: care+=v
	return [places,L.Life.bits(houses),L.Life.bits(gifts),trust,notes,found,L.Life.bits(secrets),steps,care,L.Life.bits(feasts),placed,20 if ends else chapter,L.Life.bits(ends),s.world.volumes,s.shifts]

func medals(s) -> int:
	var total:int=s.legacy.medals(s)
	var scores:=stats(s)
	for i in BADGES.size():
		for n in GOALS[i]: total+=int(scores[i]>=n)
	return total

func level(s) -> int:
	return mini(100,1+(medals(s)+s.shifts/3)/2)

static func array_ok(a,n:int,lo:int,hi:int) -> bool:
	if not a is PackedInt32Array or a.size()!=n: return false
	for i in a:
		if i<lo or i>hi: return false
	return true

static func layout(a,b) -> bool:
	return array_ok(a,24,-1,255) and array_ok(b,4,0,3)

static func valid(d,shifts:int) -> bool:
	if not d is Dictionary: return false
	var blank=new()
	for key in FIELDS:
		if typeof(d.get(key))!=typeof(blank.get(key)): return false
	var bounds:={"visits":31,"houses":511,"gifts":511,"feasts":127,"last_party":shifts,"secrets":4095,"costume":3,"chapter":20,"step":1,"votes":1048575,"ends":127,"mentor":4,"graduated":shifts,"dedication":shifts,"placed":24,"notes":1000000000,"places":5,"found":99999,"written":7}
	for k in bounds:
		if d[k]<blank.get(k) or d[k]>bounds[k]: return false
	if (d.chapter==20)!=(d.written>0) or d.votes>=(1<<d.chapter) or d.places!=L.Life.bits(d.visits): return false
	if not array_ok(d.trail,5,0,3): return false
	if not layout(d.furniture,d.style) or not array_ok(d.relations,5,0,4) or not array_ok(d.quests,5,0,3): return false
	if not array_ok(d.met,5,-1,shifts) or not array_ok(d.play,5,-1,shifts) or not array_ok(d.pets,5,0,shifts+1): return false
	for k in d.plans:
		var a=d.plans[k]
		if k not in [0,1,2] or not a is Array or a.size()!=2 or not layout(a[0],a[1]): return false
	for id in d.loans:
		if not id is int or id<0 or id>=SIZE+C.BOOKS.size() or not d.loans[id] is PackedInt64Array or d.loans[id].is_empty(): return false
		for x in d.loans[id]:
			if x<0 or (x>>5)>shifts+1 or (x&31)>22: return false
	for id in d.repairs:
		if not d.loans.has(id) or not d.repairs[id] is int or d.repairs[id]<0 or d.repairs[id]>d.loans[id].size(): return false
	return true
