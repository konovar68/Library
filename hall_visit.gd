extends RefCounted

# Все координаты — точки опоры на полу иллюстрации 720 × 1080.
enum Phase { SEARCH, MEET, TALK, AISLE, READ, RETURN }
const Books = preload("res://catalog.gd")
const NAMES := ["Соня", "Дедушка"]
# У каждого своя полка. Вопрос и ответ всегда относятся к выбранной книге.
const LINES := [
	{
		"light": ["Дедушка, а тебе на маяк тоже писали?", "Да. Одно письмо до сих пор лежит в моей фуражке."],
		"fox": ["Как лисёнок угостит луну пирогом?", "Поставит у пруда. Луна каждый вечер туда заглядывает."],
		"paper": ["Сложим целую флотилию?", "Давай! Капитан Рыжик уже на борту."],
		"verse": ["Капли стучат по стеклу. Это тоже стихи?", "Прислушайся. Кажется, дождь повторяет припев."],
	},
	{
		"stars": ["Показать, как найти дорогу домой по звёздам?", "Да! Нарисуем карту прямо на запотевшем окне."],
		"birds": ["Узнаёшь, кто поёт за окном?", "Синица! У неё песенка как у нашего звонка."],
		"ship": ["Построим парусник по этому чертежу?", "А на парус пойдёт мой старый платок!"],
		"garden": ["Что бы ты посадила у нас на крыше?", "Землянику. И немного мяты для чая."],
	},
]

var mail := preload("res://window_mail.gd").new()
var rng := RandomNumberGenerator.new()
var phase := Phase.SEARCH
var time := 0.0
var duration := 0.0
var side := 0
var speaker := -1
var starter := 0
var pos := [Vector2(296,620),Vector2(539,544)]
var origin := []
var destination := []
var delay := [0.0,0.0]
var travel := [0.0,0.0]
var books := ["",""]
var distance := [0.0,0.0]
var cat := Vector2(365,862)
var cat_target := Vector2(583,660)
var cat_left := false
var cat_wait := 0.0
var cat_steps := 0.0
var visit := -1
var called := false

func _init() -> void:
	rng.randomize()
	starter = rng.randi_range(0,1)
	begin(Phase.SEARCH)

func begin(next:int) -> void:
	phase = next
	time = 0
	origin = pos.duplicate()
	speaker = -1
	var wait := 0.0
	match phase:
		Phase.SEARCH:
			destination = [Vector2(rng.randf_range(128,197),540),Vector2(rng.randf_range(524,592),540)]
			wait = rng.randf_range(1.3,2.1)
		Phase.MEET:
			destination = [Vector2(262,641),Vector2(458,641)]
		Phase.TALK:
			starter = 1-starter
			speaker = starter
			wait = 6.8
		Phase.AISLE:
			destination = [Vector2(283,805),Vector2(437,805)]
		Phase.READ:
			destination = [Vector2(130,916),Vector2(590,916)]
			wait = rng.randf_range(7.5,12.0)
		Phase.RETURN:
			destination = [Vector2(277,759),Vector2(443,759)]
	if side == 1 and phase != Phase.TALK:
		destination.reverse()
	if phase == Phase.RETURN:
		# В следующем круге меняемся местами в разных проходах.
		side = 1-side
	duration = 0
	for i in 2:
		delay[i] = rng.randf_range(0.0,0.8) if phase in [Phase.MEET,Phase.AISLE,Phase.RETURN] else 0.0
		travel[i] = origin[i].distance_to(destination[i])/rng.randf_range(120,156)
		duration = maxf(duration,delay[i]+travel[i])
	duration += wait

func walking(i:int) -> bool:
	return time >= delay[i] and time < delay[i]+travel[i]

func seated(i:int) -> bool:
	return phase == Phase.READ and time >= travel[i] or phase == Phase.RETURN and time < delay[i]

func pick(i:int) -> void:
	var choices:Array = LINES[i].keys()
	choices.erase(books[i])
	books[i] = choices[rng.randi_range(0,choices.size()-1)]

func title(i:int) -> String:
	return Books.BOOKS[books[i]].title.replace("\n"," ")

func line() -> String:
	return LINES[starter][books[starter]][int(speaker != starter)]

func step(dt:float, animate:bool) -> void:
	var previous := time
	time += dt
	for i in 2:
		var t := clampf((time-delay[i])/maxf(0.001,travel[i]),0,1)
		if phase == Phase.SEARCH and t == 1 and (previous < travel[i] or not books[i]):
			pick(i)
		if not animate: t = floorf(t+0.5)
		var point:Vector2 = origin[i].lerp(destination[i],t)
		if phase == Phase.SEARCH and i==1 and travel[i]>2:
			point.y -= 130*sin(t*PI)
		distance[i] += pos[i].distance_to(point)
		pos[i] = point
	if phase == Phase.TALK and time >= duration/2: speaker = 1-starter
	if time >= duration: begin((phase+1)%Phase.size())
	move_cat(dt,animate)

func call_cat() -> void:
	visit = -1
	called = true
	cat_wait = 0
	cat_target = Vector2(360,987)

func move_cat(dt:float,animate:bool) -> void:
	if cat_wait > 0:
		cat_wait -= dt
		if cat_wait > 0: return
		called = false
		if visit >= 0:
			visit = -1
			cat_target = Vector2(rng.randf_range(318,402),rng.randf_range(765,965))
		else:
			visit = rng.randi_range(0,1)
	if visit >= 0:
		var p:Vector2 = pos[visit]
		cat_target = Vector2(p.x+signf(360-p.x)*116,p.y+58)
		if cat_target.y>706: cat_target.x = clampf(cat_target.x,286,434)
	var target := cat_target
	# Огибаем кресла по центральной дорожке.
	if (cat.y>710 and target.y<710) or (cat.y<710 and target.y>710):
		target = Vector2(360,710)
	if absf(target.x-cat.x)>1: cat_left = target.x < cat.x
	var next := cat.move_toward(target,215*dt) if animate else cat_target
	cat_steps += cat.distance_to(next)
	cat = next
	if cat == cat_target: cat_wait = 4.5 if called else rng.randf_range(1.8,3.8)
