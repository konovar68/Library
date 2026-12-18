extends RefCounted

const Life = preload("res://life.gd")
const Catalog = preload("res://catalog.gd")
const Readers := [0,1,2,7,18,5,6,19,20]
const NAMES := ["Соня","Лев","Мира","Тимур","Ася","Костя","Вера","Марк","Зоя"]
const PETS := ["Рыжик","Уголёк","Снежок","Архивариус","Искорик"]
const WINGS := ["Детский зал","Музыкальный зал","Архив","Каминный зал","Кабинет","Тайная комната","Башня астронома"]
const SKILLS := ["Шёпот леса","Хроники времени","Книга сновидений","Золотой переплёт","Язык зверей","Атлас забытых мест"]
const SETTINGS := ["Текст","Движение","Переходы","Погода","Живые портреты"]
const FIELDS := ["later","pinned","deck","first","dates","dreams","gave","echo","care","bond","beds","last_care","pairs","wings","visits","guests","spells","fast","replayed","gold","coins","training","upgrades","grant","funded","incidents","today","choice","count","chapter","step","votes","ends","photos","options","rare","displayed","anniversary","award","visions"]
var later:=0
var pinned:=-1
var deck := 0
var first := PackedInt32Array()
var dates := PackedInt32Array()
var dreams := PackedInt32Array()
var gave := -1
var echo := -1
var care := PackedInt32Array()
var bond := PackedInt32Array()
var beds := PackedInt32Array()
var last_care := PackedInt32Array()
var pairs := 0
var wings := 0
var visits := 0
var guests := 0
var spells := 0
var fast := 0
var replayed := -1
var gold := 0
var coins := 12
var training := PackedInt32Array([0,0,0])
var upgrades := 0
var grant := 0
var funded := 0
var incidents := 0
var today := -1
var choice := -1
var count := 0
var chapter := 0
var step := 0
var votes := 0
var ends := 0
var photos := PackedInt32Array()
var options := PackedInt32Array([1,1,1,1,1])
var rare := 0
var displayed := -1
var anniversary := 0
var award := 0
var visions := 0

func _init() -> void:
	for a in [first,dates,dreams]:
		a.resize(9)
		a.fill(-1)
	for a in [bond,beds]:
		a.resize(5)
	care.resize(15)
	care.fill(2)
	last_care.resize(15)
	last_care.fill(-1)
	photos.resize(24)
	photos.fill(-1)

func snapshot() -> Dictionary:
	var result := {}
	for key in FIELDS: result[key]=get(key)
	return result.duplicate(true)

func restore(data:Dictionary) -> void:
	for key in FIELDS: set(key,data[key])

func photo(id:int,s) -> void:
	if id>=0 and id<photos.size() and photos[id]<0:
		photos[id]=Life.day(s)+1

func issue(s) -> void:
	var r:Dictionary=s.reader
	var i:=Readers.find(r.portrait)
	if i>=0 and first[i]<0:
		first[i]=Catalog.BOOKS.keys().find(r.answer)
		dates[i]=Life.day(s)+1
	photo(0,s)
	if s.guest_id>=0: photo(3,s)
	if s.sky==2: photo(2,s)
	if s.visitor==2: coins+=1+Life.bits(upgrades)


func close_day(s) -> void:
	coins+=4 if s.era.graduated>=0 else 2
	if s.staff.last>=0: coins+=training[s.staff.last]
	if spells&8: gold+=1
	for i in 15:
		if last_care[i]<Life.day(s):
			care[i]=maxi(1,care[i]-1)

func recommend(i:int,side:int,s) -> void:
	if i<0 or i>=9 or first[i]<0 or side not in [0,1]: return
	if dreams[i]==-1:
		dreams[i]=2*s.shifts+side

func complete(i:int,s) -> void:
	if i<0 or i>=9 or dreams[i]<0 or s.shifts<=dreams[i]/2: return
	dreams[i]=-2-dreams[i]%2
	coins+=4
	photo(8+i,s)
	if i==3: photo(5,s)

func sonya_text() -> String:
	var story:="Маяк моргнул. На том берегу дедушка зажёг свой фонарик."
	if dreams[0]==-3: story="Я нарисовала маяк. Дедушка добавил лодку и два крошечных огонька."
	if photos[7]>=0: story+=" Мы вышли на крыльцо и увидели, как весь город отвечает нам огнями."
	return story

func pass_story(s) -> void:
	if dreams[0]<=-2 and gave<0 and s.reader.portrait!=0 and s.stage==s.Stage.REQUEST:
		gave=Life.day(s)
		echo=s.reader.portrait
		photo(6,s)

func reply(s) -> void:
	if gave>=0 and Life.day(s)>gave and echo>=0:
		photo(7,s)
		coins+=3
		echo=-1

func tend(i:int,action:int,s) -> void:
	if i not in range(5) or action not in range(3): return
	var j:=i*3+action
	if last_care[j]==Life.day(s): return
	last_care[j]=Life.day(s)
	care[j]=5
	bond[i]+=1+int(beds[i]>0 and action==2)
	photo(1,s)
	if action==1 and last_care[((i+4)%5)*3+1]==Life.day(s):
		pairs|=1<<i
	if action==1 and last_care[((i+1)%5)*3+1]==Life.day(s):
		pairs|=1<<((i+1)%5)

func pay(cost:int) -> bool:
	if cost<0 or coins<cost: return false
	coins-=cost
	return true

func pet_home(i:int) -> void:
	if beds[i]<2 and pay(3): beds[i]+=1

func build(i:int) -> void:
	if i>=0 and i<7 and not wings&(1<<i) and pay(3+i):
		wings|=1<<i

func attend(i:int,s) -> void:
	if wings&(1<<i) and not visits&(1<<i):
		visits|=1<<i
		coins+=2
		s.world.earn()
		if i==1: photo(5,s)

func skill(i:int,s) -> void:
	if i in range(6) and s.shifts+count>=3*(i+1) and not spells&(1<<i):
		spells|=1<<i
		coins+=2

func grow(s) -> void:
	if not spells&1: return
	for i in 6:
		if s.world.watered&(1<<i) and s.world.sown[i]>=0:
			s.world.sown[i]=-1
			s.world.watered&=~(1<<i)
			s.world.basket|=1<<i
			s.world.earn()
			fast+=1

func meet(i:int,s) -> void:
	if i in range(4) and not guests&(1<<i):
		guests|=1<<i
		photo(17+i,s)
		s.world.earn(2)
		coins+=3

func train(i:int,s) -> void:
	if i in range(3) and s.staff.jobs[i]>=0 and training[i]<3 and pay(4):
		training[i]+=1

func upgrade(i:int) -> void:
	if i in range(3) and not upgrades&(1<<i) and pay(6):
		upgrades|=1<<i

func weekly(s) -> void:
	if funded<s.week:
		funded=s.week
		coins+=8

func claim(s) -> void:
	if grant<s.week and s.shifts-(s.week-1)*7>=2+s.week%4:
		grant=s.week
		coins+=10
		photo(4,s)

func seen_event(id:int) -> bool:
	return bool((incidents if id<32 else later)&(1<<(id if id<32 else id-32)))

func event(s) -> int:
	if pinned>=0 and (today==Life.day(s) or replayed==Life.day(s)): return pinned
	return shuffled(s,80)

func shuffled(s,n:int) -> int:
	# За полный цикл каждая карточка появляется ровно один раз.
	var order:=range(n)
	var rng:=RandomNumberGenerator.new()
	rng.seed=(deck if deck else 1+abs(hash(s.order)))+Life.day(s)/n
	for i in range(n-1,0,-1):
		var j:=rng.randi_range(0,i)
		var prev=order[i]
		order[i]=order[j]
		order[j]=prev
	return order[Life.day(s)%n]

func decide(side:int,s) -> void:
	if side not in [0,1] or today==Life.day(s): return
	if not deck: deck=1+abs(hash(s.order))
	pinned=event(s)
	today=Life.day(s)
	choice=side
	if not seen_event(pinned):
		if pinned<32: incidents|=1<<pinned
		else: later|=1<<(pinned-32)
		count+=1
		if side==0: coins+=3
		else: s.world.earn(2)
	photo(21,s)

func rewind(s) -> void:
	if spells&2 and today==Life.day(s) and replayed!=today:
		replayed=today
		today=-1
		choice=-1

func choose(i:int,s) -> void:
	if step!=2 or chapter>=15 or i not in [0,1]: return
	votes|=i<<chapter
	chapter+=1
	step=0
	if chapter==15:
		ends|=1<<ending()
		photo(22,s)

func ending() -> int:
	return mini(4,Life.bits(votes)/3)

func replay() -> void:
	if chapter==15:
		chapter=0
		votes=0
		step=0

func ceremony(s) -> void:
	if s.shifts>=28 and not anniversary:
		anniversary=1
		coins+=15
		photo(23,s)
	elif anniversary and level(s)==50 and not award:
		award=1
		rare|=8
		displayed=3

func finished() -> int:
	var n:=0
	for d in dreams: n+=int(d<=-2)
	return n

const TITLES := ["Чужая мечта","Доверие","Под крышей","Переплёты","День в городе","Следопыт","Семейный альбом","Редкий фонд","Помощники","Добрые дела","Летописец"]
const TARGETS := [[1,2,4,6,9],[1,5,10,20,40],[1,2,3,5,7],[1,2,3,4,6],[1,5,10,20,32],[1,3,6,10,15],[1,4,8,12,20],[10,25,60,120,200],[1,2,4,6,9],[1,2,3,4,5],[1,7,14,28,50]]

func progress(s) -> Array:
	var trust:=0
	var trained:=0
	for n in bond: trust+=n
	for n in training: trained+=n
	return [finished(),trust,Life.bits(wings),Life.bits(spells),count,15 if ends else chapter,photos.size()-photos.count(-1),s.world.volumes,trained,Life.bits(pairs),s.shifts]

func medals(s) -> int:
	var total:int=s.achievements().medals
	var stats:=progress(s)
	for i in TITLES.size():
		for n in TARGETS[i]: total+=int(stats[i]>=n)
	return total

func level(s) -> int:
	return mini(50,s.era.level(s))

func decorate(i:int,s) -> void:
	if i not in range(4): return
	if i<3 and level(s)>=[5,15,30][i]: rare|=1<<i
	if rare&(1<<i): displayed=-1 if displayed==i else i

static func valid(d,shifts:int,week:int) -> bool:
	if not d is Dictionary: return false
	var blank=new()
	for key in FIELDS:
		var sample=blank.get(key)
		if typeof(sample)!=typeof(d.get(key)): return false
		if sample is PackedInt32Array:
			if d[key].size()!=sample.size(): return false
		elif d[key]<sample and key not in ["coins"]: return false
	var maxima:={"pinned":79,"later":281474976710655,"deck":4294967296,"gave":shifts,"echo":20,"pairs":31,"wings":127,"visits":127,"guests":15,"spells":63,"gold":shifts,
	"upgrades":7,"grant":week,"funded":week,"incidents":4294967295,"today":shifts,"choice":1,"count":80,"chapter":15,"step":2,"votes":32767,"ends":31,
	"rare":15,"displayed":3,"anniversary":1,"award":1,"visions":3,"replayed":shifts}
	for key in maxima:
		if d[key]>maxima[key]: return false
	if d.coins<0 or d.coins>1000000000 or d.count!=Life.bits(d.incidents)+Life.bits(d.later) or d.votes>=(1<<d.chapter) or d.visits&~d.wings: return false
	if (d.today==-1)!=(d.choice==-1) or (d.gave<0 and d.echo>=0): return false
	if d.chapter==15 and not d.ends: return false
	for i in 9:
		if (d.photos[8+i]>=0)!=(d.dreams[i]<=-2): return false
		if d.first[i]<-1 or d.first[i]>=Catalog.BOOKS.size() or d.dates[i]<-1 or d.dates[i]>shifts+1: return false
		if d.dreams[i]<-3 or d.dreams[i]>shifts*2+1 or (d.first[i]<0 and d.dreams[i]!=-1): return false
	for i in 5:
		if d.bond[i]<0 or d.bond[i]>4*(shifts+1) or d.beds[i]<0 or d.beds[i]>2 or d.options[i] not in [0,1,2] or (i>0 and d.options[i]>1): return false
	for i in 15:
		if d.care[i]<1 or d.care[i]>5 or d.last_care[i]<-1 or d.last_care[i]>shifts: return false
	for i in d.training:
		if i<0 or i>3: return false
	for i in d.photos:
		if i<-1 or i>shifts+1: return false
	return true
