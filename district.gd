extends "res://district_text.gd"

const THEMES = ["Путешествия","Искусство","Письма","Звёзды","Романы","Театр","Сказки","Сны"]
const BOOKS = ["Голос прибоя","Первый мазок","История марок","Дневник Луны","Сирень для двоих","Дыхание сцены","Робрый рыцарь","Колодец грёз"]
const TREATS = ["Чай с мятой","Тёплый хлеб","Какао"]
const DECO = ["Пионы","Свечи","Котёнок","Огоньки"]
const RELATIONS = ["Спор до закрытия","Начало дружбы","Общее дело"]
const MAPS = [
 ["..*#D",".#.#.","M#...",".##.#","C..*."],
 ["M.*#D","##.#.","...#.","..##.","C...*"],
 ["*...D",".##.#","M.#.*","#.##.","C...."]
]
const RELICS = [
 ["Морской атлас","Край карты сложен вдвое. По сгибу тянется синяя река.","Развернуть карту","Стереть реку","За рекой прячется засушенный сад."],
 ["Гербарий","Между страницами спит василёк. На бумаге бледный отпечаток.","Стряхнуть пыль","Прижать цветок","Синий сок проявил маленькое перо."],
 ["Чистая тетрадь","Перо пахнет лимоном. Чернила невидимы, зато бумага любит тепло.","Согреть страницу","Окунуть в воду","На тёплой странице проступил ключ с луной."],
 ["Запертый том","У ключа два зубца, а на обложке две скважины.","Замок с солнцем","Замок с месяцем","Внутри книга, которую не прочитать днём."],
 ["Ночная книга","Листы сияют в темноте. Во дворе ещё светло.","Зажечь лампу","Дождаться ночи","В лунном свете виден нарисованный олень."],
 ["Бегущий рисунок","На каждой странице олень делает ещё один шаг.","Быстро листать","Закрыть книгу","Олень выскочил из книги! Ведёт к Чернильной башне."]
]
const ANSWERS = [0,1,0,1,1,0]
const SETTINGS = {
 "theme":7,"backdrop":3,"decor":3,"topic":7,"treat":2,"table":3,"invites":255,
 "club":3,"secret":6,"level":3,"pos":24,"found":7,"puzzle":20,"endings":15,
 "finale":4,"fest":3,"author":2,"exhibit":2,"contest":2,"photo":255,
 "photo_style":3,"photo_author":2,"photo_exhibit":2,"photo_contest":2,
 "compact":1,"last":7,"news":255
}
var state := {
 "theme":1,"backdrop":0,"decor":0,"topic":0,"treat":0,"table":0,"invites":0,
 "club":0,"secret":0,"level":0,"pos":20,"found":0,"puzzle":0,"endings":0,
 "finale":0,"fest":3,"author":0,"exhibit":0,"contest":0,"photo":0,
 "photo_style":0,"photo_author":0,"photo_exhibit":0,"photo_contest":0,
 "compact":0,"last":0,"news":0,
 "paths":PackedInt32Array([1,1,1,1,1,1,1,1]),
 "votes":PackedInt32Array([0,0,0,0,0,0,0,0]),
 "bonds":PackedInt32Array(),"pins":PackedInt32Array(),"archive":[]
}

func _init() -> void:
	state.bonds.resize(64)
	state.votes.resize(80)

func snapshot() -> Dictionary:
	return state.duplicate(true)

static func bounded(a, count:int, low:int, high:int) -> bool:
	if not a is PackedInt32Array or a.size()!=count: return false
	for v in a:
		if v<low or v>high: return false
	return true

static func valid(d,week:int) -> bool:
	if not d is Dictionary or d.size()!=SETTINGS.size()+5: return false
	for k in SETTINGS:
		if not d.get(k) is int or d[k]<0 or d[k]>SETTINGS[k]: return false
	if not bounded(d.get("paths"),8,1,63) or not bounded(d.get("votes"),80,0,10000): return false
	if not bounded(d.get("bonds"),64,0,3) or not d.get("pins") is PackedInt32Array: return false
	if d.pins.size()>6 or not bounded(d.pins,d.pins.size(),0,1000): return false
	if d.level<3 and MAPS[d.level][d.pos/5][d.pos%5] in ["#","D"]: return false
	if d.endings&8 and (d.level<3 or d.secret<6): return false
	if members(d.invites).size()>4 or (d.club and members(d.invites).size()<2): return false
	if d.finale and (d.puzzle!=20 or not d.endings & (1<<(d.finale-1))): return false
	if not d.get("archive") is Array or d.archive.size()>52: return false
	var prior:=0
	for paper in d.archive:
		if not bounded(paper,6,0,week+10000) or paper[0]<=prior or paper[0]>=week or paper[1]>80 or paper[2]>255 or paper[3]>3 or paper[4]>255 or paper[5]>7: return false
		prior=paper[0]
	return true

static func members(mask:int) -> Array:
	return range(8).filter(func(i): return mask & (1<<i))

func visits(i:int) -> int:
	# Leading one preserves the length even when every choice was the first book.
	var code:int=state.paths[i]
	var n:=0
	while code>1:
		code >>= 1
		n+=1
	return n

func helped() -> int:
	var mask:=0
	for i in 8:
		if visits(i)>0: mask |= 1<<i
	return mask

func recall(i:int,n:int) -> String:
	return TALES[i][n][3+((state.paths[i]>>(visits(i)-1-n))&1)]

func guest(week:int) -> int:
	var first:int=state.theme
	for offset in 8:
		var i:=(first+offset)%8
		if visits(i)<5 and (week>=2 or i<6): return i
	return -1

func recommend(i:int,choice:int) -> bool:
	if choice not in [0,1] or visits(i)>=5: return false
	state.votes[10*i+2*visits(i)+choice]+=1
	state.paths[i]=state.paths[i]*2+choice
	state.last=i
	state.news|=1
	return true

func invite(i:int) -> void:
	var mask:int=state.invites^(1<<i)
	if not state.club and members(mask).size()<=4: state.invites=mask

func affinity(i:int) -> int:
	return int(state.topic==i)*2+int(state.treat==i%3)+int(state.table==i%4)

func meet() -> void:
	var group:=members(state.invites)
	if state.club or group.size()<2: return
	var best:=0
	for i in group:
		for j in group:
			if j<=i: continue
			var k:int=i*8+j
			var score:int=affinity(i)+affinity(j)+int(state.bonds[k]==2)
			state.bonds[k]=1 if score==0 else (2 if score<3 else 3)
			best=maxi(best,state.bonds[k])
	state.club=best
	state.votes[state.topic*10+int(state.topic==3)]+=group.size()
	state.news|=2

func bestseller(id:int) -> String:
	var i:=id-1
	return TALES[i/10][(i%10)/2][1+i%2]

func issue(week:int) -> PackedInt32Array:
	var book:=0
	for i in state.votes.size():
		if state.votes[i] and (not book or state.votes[i]>state.votes[book-1]): book=i+1
	return PackedInt32Array([week,book,state.news,state.club,state.invites,state.last])

func close_week(week:int) -> void:
	state.archive.append(issue(week))
	if state.archive.size()>52: state.archive.pop_front()
	state.news=0
	state.club=0
	state.invites=0
	state.votes.fill(0)

func cycle(k:String,n:=1) -> void:
	state[k]=posmod(state[k]+n,SETTINGS[k]+1)

func square(p:int) -> String:
	return MAPS[state.level][p/5][p%5]

func near(p:int) -> bool:
	return absi(p%5-state.pos%5)+absi(p/5-state.pos/5)==1

func step(p:int) -> String:
	if state.level>=3 or p<0 or p>=25 or not near(p) or square(p)=="#": return "Шагните на соседнюю светлую клетку."
	var cell:=square(p)
	if cell=="D":
		if state.found!=7: return "Потайная дверь откроется после двух находок и помощи мышке."
		state.level+=1
		state.found=0
		state.pos=20
		state.news|=4
		return "Тайный ход открыт! Новая награда в коллекции Рыжика."
	state.pos=p
	if cell=="M":
		state.found|=4
		return "Вы освободили мышку из клубка ниток!"
	if cell=="*":
		state.found|=1 if p<10 else 2
		return "Под обложкой блестит кусочек ключа."
	return ""

func solve(choice:int) -> bool:
	if state.puzzle>=PUZZLES.size() or choice!=0: return false
	state.puzzle+=1
	state.news|=8
	return true

func finish(i:int) -> void:
	if i==3 and (state.level!=3 or state.secret!=6): return
	if state.puzzle==20 and not state.finale and i in range(4):
		state.finale=i+1
		state.endings|=1<<i
		state.news|=16

func festival() -> void:
	state.photo=helped()
	for k in ["style","author","exhibit","contest"]:
		state["photo_"+k]=state["fest" if k=="style" else k]
	state.news|=32
