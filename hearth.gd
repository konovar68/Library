extends RefCounted

const Life=preload("res://life.gd")
const Catalog=preload("res://catalog.gd")
const Text=preload("res://lantern.gd")
const KEYS:=["name","look","desk","holds","issued","answers","met","talked","trust","stamps","late","routine","rest","draft","settings","editions","beds","water","flowers","bouquets","night","finds","order","last_find","active","clues","chapter","step","votes","ends","received","sent","found_book","weekend","night_choice","arrived"]
var name:="Алекс"
var look:=PackedInt32Array([0,0,0,0])
var desk:=0
var holds:=PackedInt32Array([-1,-1,-1])
var issued:=PackedInt32Array()
var answers:=PackedInt32Array()
var met:=PackedInt32Array()
var talked:=PackedInt32Array()
var trust:=PackedInt32Array()
var stamps:=0
var late:=0
var routine:=0
var rest:=-1
var draft:=""
# Жанр, цвет, иллюстрация, материал, размер тиража, автор.
var settings:=PackedInt32Array([0,0,0,0,0,0])
var editions:=[]
var beds:=PackedInt32Array()
var water:=PackedInt32Array()
var flowers:=PackedInt32Array([0,0,0,0])
var bouquets:=0
var night:=0
var finds:=0
var order:=PackedInt32Array()
var last_find:=-1
var active:=-1
var clues:=0
var chapter:=0
var step:=0
var votes:=0
var ends:=0
var received:={}
var sent:=0
var found_book:=-1
var weekend:=0
var night_choice:=-1
var arrived:=0


func _init() -> void:
	for a in [issued,answers,met,talked,trust]:
		a.resize(21)
	issued.fill(-1)
	answers.fill(-1)
	met.fill(-1)
	talked.fill(-1)
	trust.fill(0)
	beds.resize(24)
	beds.fill(-1)
	beds[3]=11
	beds[19]=10
	water.resize(24)
	water.fill(-1)

func snapshot() -> Dictionary:
	var d:={}
	for k in KEYS: d[k]=get(k)
	return d.duplicate(true)

func restore(d:Dictionary) -> void:
	for k in KEYS: set(k,d[k])

func new_day() -> void:
	weekend=0
	routine=0
	arrived=0
	desk=0
	holds.fill(-1)

func hours(s) -> String:
	if weekend: return "Выходной · %02d:00" % (10+2*Life.bits(routine>>3))
	if s.stage==s.Stage.REQUEST and s.visitor==0 and not arrived:
		return ["07:00","07:30","08:00","08:30"][Life.bits(routine&7)]
	if s.stage==s.Stage.REQUEST: return ["09:00","12:00","15:00"][s.visitor]
	if s.stage==s.Stage.THANKS: return ["11:00","14:00","17:00"][s.visitor]
	return "%02d:00" % (18+Life.bits(routine>>3))

func act(i:int,s) -> void:
	if i not in range(7) or routine&(1<<i): return
	routine|=1<<i
	if i==1: s.legacy.tend(0,0,s)
	if i==2 or i==3: s.legacy.coins+=1
	if i==4: s.world.earn()
	if i==5: s.legacy.coins+=2
	if i==6: flowers[0]+=1

func take_break(s) -> void:
	if rest==s.shifts or s.shifts<7: return
	if rest>=0 and s.shifts-rest<7: return
	weekend=1
	rest=s.shifts
	routine=0

func reserve(s,i:int,key:String) -> bool:
	if i<s.visitor or i>2 or s.stage!=s.Stage.REQUEST or key!=s.visit(i).answer: return false
	holds[i]=Catalog.BOOKS.keys().find(key)
	return true

func scan(s) -> void:
	if s.stage==s.Stage.REQUEST and s.hiding_place<0:
		desk=1
		arrived=1

func answer(s,i:int) -> void:
	var id:int=s.reader.portrait
	if talked[id]==Life.day(s) or s.stage!=s.Stage.REQUEST or i not in [0,1,2]: return
	talked[id]=Life.day(s)
	answers[id]=i
	trust[id]+=1
	if i==1: s.ask()
	if i==2:
		met[id]=s.visit((s.visitor+1)%3).portrait
		s.legacy.coins+=1

func overdue(s,id:int) -> int:
	if s.world.loans[id]<0 or issued[id]<0: return 0
	return maxi(0,Life.day(s)-issued[id]-2)

func return_book(s,id:int) -> void:
	if s.world.loans[id]<0: return
	if overdue(s,id)>0: late+=1
	s.world.take_back(id)
	issued[id]=-1

func issue(s,id:int,key:int) -> void:
	if issued[id]>=0 and Life.day(s)>issued[id]+2: late+=1
	issued[id]=Life.day(s)
	if desk==3:
		stamps+=1
		s.legacy.coins+=1
	if holds[s.visitor]==key: s.legacy.coins+=1
	holds[s.visitor]=-1
	desk=0
	arrived=1
	if order.is_empty():
		var rng:=RandomNumberGenerator.new()
		rng.seed=hash(s.order)
		order=PackedInt32Array(range(7))
		for j in range(6,0,-1):
			var k:=rng.randi_range(0,j)
			var swap:=order[j]
			order[j]=order[k]
			order[k]=swap
	if last_find!=Life.day(s) and Life.bits(finds)<7:
		var pos:=Life.bits(finds)
		if s.visitor==(0 if not pos else (order[pos]+s.day)%3):
			active=order[pos]
			finds|=1<<active
			found_book=key
			last_find=Life.day(s)

func discover(i:int,s) -> void:
	if i<0 or i>=7 or not finds&(1<<i) or clues&(1<<i): return
	clues|=1<<i
	s.world.earn(2)
	if i==5:
		for j in 12:
			if not s.era.secrets&(1<<j):
				s.era.unlock(j,s)
				break
	if i==6: s.legacy.coins+=4

func cost() -> int:
	return [2,4,7][settings[4]]+settings[3]

func publish(s) -> bool:
	if editions.size()>=12 or not draft.strip_edges() or (settings[5] and s.legacy.dreams[0]>-2): return false
	if not s.legacy.pay(cost()): return false
	editions.append([draft.strip_edges(),settings.duplicate(),s.shifts,0,name])
	draft=""
	s.world.earn(1+settings[4])
	return true

func review(i:int,s) -> void:
	var b:Array=editions[i]
	if s.shifts>b[2] and not b[3]:
		b[3]=1
		s.legacy.coins+=[3,6,10][b[1][4]]+b[1][3]

func plant(i:int,kind:int,s) -> bool:
	if i<0 or i>=24 or kind not in [-1,0,1,2,3,4,5,6,7,9,10,11,12]: return false
	if kind==3 and not clues&2: return false
	if kind==7 and not night&8: return false
	if kind==beds[i] or (beds[i]>=0 and kind>=0): return false
	beds[i]=kind
	water[i]=-1
	return true

func mature(i:int,s) -> bool:
	return water[i]>=0 and s.shifts-water[i]>=(2 if beds[i]>=4 else 1)

func tend(i:int,s) -> void:
	if beds[i]<0 or beds[i]>7: return
	if water[i]<0: water[i]=s.shifts
	elif mature(i,s):
		if beds[i]<4: flowers[beds[i]]+=1
		else: s.legacy.coins+=2
		water[i]=-1

func tie(s) -> bool:
	if flowers.count(0)>1: return false
	var left:=3
	for i in 4:
		if flowers[i]>0 and left:
			flowers[i]-=1
			left-=1
	bouquets+=1
	s.legacy.coins+=4
	s.world.earn()
	return true

func after_dark(i:int,side:int,s) -> void:
	if night&(1<<i) or s.shifts<1: return
	night|=1<<i
	night_choice=(0 if night_choice<0 else night_choice)|(side<<i)
	s.legacy.coins+=2
	if i==4: s.world.earn(3)

func restore_word(i:int) -> bool:
	if chapter>=25 or step>=3: return false
	if Text.CHAPTERS[chapter][3+step]!=i: return false
	step+=1
	return true

func choose(i:int,s) -> void:
	if chapter>=25 or step!=3 or i not in [0,1]: return
	votes|=i<<chapter
	step=0
	chapter+=1
	if chapter==25:
		if not ends&(1<<ending()): s.legacy.coins+=12
		ends|=1<<ending()

func ending() -> int:
	# Учитываем выбор во всех 25 главах.
	var k:=Life.bits(votes)
	return mini(7,k*8/26)

func replay() -> void:
	if chapter==25:
		chapter=0
		step=0
		votes=0

static func letter(book:int,a:int,b:int) -> String:
	var data:="L70-%03d-%d%d" % [book,a,b]
	return data+"-"+data.sha256_text().left(6)

func accept(code:String) -> bool:
	var text:=code.strip_edges()
	if text.length()!=17: return false
	var id:=text.substr(4,3).to_int()
	var a:=text[8].to_int()
	var b:=text[9].to_int()
	if id<0 or id>=350 or a>=Text.START.size() or b>=Text.END.size() or text!=letter(id,a,b): return false
	if received.get(id,-1)==10*a+b: return false
	received[id]=10*a+b
	return true

static func ints(a,n:int,lo:int,hi:int) -> bool:
	if not a is PackedInt32Array or a.size()!=n: return false
	for i in a:
		if i<lo or i>hi: return false
	return true

static func clean(t,limit:int) -> bool:
	return t is String and t.length()<=limit and t==t.strip_escapes()

static func design(a) -> bool:
	return ints(a,6,0,3) and a[0]<3 and a[3]<3 and a[4]<3 and a[5]<2

static func valid(d,shifts:int) -> bool:
	if not d is Dictionary: return false
	var blank=new()
	for k in KEYS:
		if typeof(d.get(k))!=typeof(blank.get(k)): return false
	var bounds:={"desk":3,"late":shifts*3+3,"stamps":shifts*3+3,"routine":127,"rest":shifts,"bouquets":100000000,"night":31,"finds":127,"last_find":shifts,"active":6,"clues":127,"chapter":25,"step":3,"votes":33554431,"ends":255,"sent":100000000,"found_book":Catalog.BOOKS.size()-1,"weekend":1,"night_choice":31,"arrived":1}
	for k in bounds:
		if d[k]<blank.get(k) or d[k]>bounds[k]: return false
	if (d.finds!=0 and (d.active<0 or not d.finds&(1<<d.active) or d.order.is_empty())) or d.night_choice&~d.night and d.night_choice!=-1: return false
	if d.clues&~d.finds or d.votes>=(1<<d.chapter) or (d.chapter==25 and (not d.ends or d.step)): return false
	if not clean(d.name,16) or not clean(d.draft,24) or not design(d.settings): return false
	if not ints(d.look,4,0,3) or d.look[2]>1 or d.look[3]>1: return false
	if not ints(d.holds,3,-1,Catalog.BOOKS.size()-1) or not ints(d.met,21,-1,20) or not ints(d.answers,21,-1,2) or not ints(d.trust,21,0,shifts+1): return false
	if not ints(d.issued,21,-1,shifts) or not ints(d.talked,21,-1,shifts): return false
	if not ints(d.beds,24,-1,12) or 8 in d.beds or not ints(d.water,24,-1,shifts) or not ints(d.flowers,4,0,100000000): return false
	if not d.order.is_empty():
		if not ints(d.order,7,0,6): return false
		for i in 7:
			if not i in d.order: return false
	if d.editions.size()>12: return false
	for book in d.editions:
		if not book is Array or book.size()!=5 or not clean(book[0],24) or not design(book[1]) or not book[2] is int or book[2]<0 or book[2]>shifts or book[3] not in [0,1] or not clean(book[4],16): return false
	for k in d.received:
		if not k is int or k<0 or k>=350 or not d.received[k] is int or d.received[k]<0 or d.received[k]/10>=Text.START.size() or d.received[k]%10>=Text.END.size(): return false
	return true
