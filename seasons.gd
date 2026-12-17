extends RefCounted

const NAMES := ["Весна", "Лето", "Осень", "Зима"]
const EVENTS := ["Праздник цветения", "Ночь светлячков", "Ярмарка урожая", "Ёлка желаний"]
const GIFTS := ["Яблоневый венок", "Фонарь светлячков", "Янтарная тыква", "Новогодняя ёлочка"]
const COLORS := [Color("#953f58"), Color("#295a64"), Color("#994324"), Color("#384e85")]
const PAUSES := [
	"Рыжик караулит бабочку. В раскрытую книгу медленно опускается розовый лепесток.",
	"Между полками зажглись светлячки. Один сел на кончик кошачьего уса.",
	"За окном летят кленовые листья. Рыжик спрятал самый большой под пледом.",
	"В камине потрескивают дрова. На ёлке тихонько звякнул шарик. Рыжик, это ты?",
]
const FINALES := [
	"Соня сплела венок из веточек. Пока его несли в зал, на последней почке раскрылся цветок.",
	"Светлячки выбрали фонарь у окна. Теперь даже ночью видно, где искать любимую полку.",
	"На ярмарке все спорили, настоящая ли тыква. Рыжик лизнул её и первым узнал ответ.",
	"Для верхней ветки не хватало звезды. К утру на ней светилась самая маленькая звезда Полярки.",
]
# Для каждого стеллажа книги перечислены в порядке разгадки, слева направо.
const PUZZLES := [
	[
		["Сад просыпается", "Начните с огорода на окне. За ним — сад на крыше, а дальше луг в цвету.", ["plants", "garden", "flowers"]],
		["Утро фотографа", "Между каплей росы и городом в лужах поставьте урок фотографии. Роса слева.", ["dew", "camera", "reflections"]],
		["Птичий хор", "Справа звучит музыка. Бумажных птиц сложим после знакомства с живыми.", ["birds", "paper", "notes"]],
	],
	[
		["К морю", "Сначала построим корабль. После плавания прочтём письма с маяка.", ["ship", "voyage", "light"]],
		["Огни города", "Башня с курантами — в центре. Слева от неё переулки, справа — звёзды.", ["city", "bells", "stars"]],
		["Ночной концерт", "Закончим театром теней. Перед дуэтом для скрипки и флейты откроем шкатулку.", ["box", "notes", "theater"]],
	],
	[
		["Угощение для соседей", "Из огорода возьмём начинку для пирога. Сладкие булочки оставим напоследок.", ["plants", "pie", "bread"]],
		["Краски осени", "В центре — рецепты красок. Слева ищем цветы, справа учимся вышивать.", ["flowers", "dye", "stitches"]],
		["Дождь на чердаке", "Стихи о дожде стоят левее книги о кошках. Кот спрятался слева от одеяла.", ["verse", "cat", "quilt"]],
	],
	[
		["Зимняя почта", "Сначала сложим конверт из бумаги. Снеговик отнесёт письмо на маяк.", ["paper", "winter", "light"]],
		["Пять минут до полуночи", "Справа звенит колокол. Карманные часы лежат между ним и музыкальной шкатулкой.", ["box", "watch", "bells"]],
		["Под ёлкой", "В центре — лисёнок, который печёт для луны. Слева звёзды, справа сцена с тенями.", ["stars", "fox", "theater"]],
	],
]
const ORDERS := [[0, 1, 2], [1, 0, 2], [0, 2, 1], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
const ROUNDS := 3

var progress := PackedInt32Array([0, 0, 0, 0])
var layout := PackedInt32Array([3, 5, 4, 2])
var hanging := -1

static func current(week: int) -> int:
	return (week - 1) % NAMES.size()

func book(id: int, slot: int) -> String:
	return PUZZLES[id][progress[id]][2][ORDERS[layout[id]][slot]]

func swap_books(id: int, a: int, b: int, week: int) -> void:
	if id < 0 or id >= mini(week, NAMES.size()) or progress[id] == ROUNDS:
		return
	if a not in [0, 1, 2] or b not in [0, 1, 2]:
		return
	var order: Array = ORDERS[layout[id]].duplicate()
	var first: int = order[a]
	order[a] = order[b]
	order[b] = first
	layout[id] = ORDERS.find(order)

func solve(id: int, week: int) -> bool:
	if id < 0 or id >= mini(week, NAMES.size()) or progress[id] == ROUNDS or layout[id] != 0:
		return false
	progress[id] += 1
	if progress[id] == ROUNDS:
		hanging = id
	else:
		layout[id] = 1 + (id + progress[id] * 2) % (ORDERS.size() - 1)
	return true

func toggle(id: int) -> void:
	if id >= 0 and id < NAMES.size() and progress[id] == ROUNDS:
		hanging = -1 if hanging == id else id

func snapshot() -> Dictionary:
	return {"progress": progress.duplicate(), "layout": layout.duplicate(), "hanging": hanging}

static func valid(data, week: int) -> bool:
	if not data is Dictionary or not data.get("hanging") is int:
		return false
	for key in ["progress", "layout"]:
		if not data.get(key) is PackedInt32Array or data[key].size() != NAMES.size():
			return false
	for i in NAMES.size():
		if data.progress[i] < 0 or data.progress[i] > ROUNDS or (i >= week and data.progress[i] != 0):
			return false
		if data.layout[i] < 0 or data.layout[i] >= ORDERS.size() or (data.progress[i] == ROUNDS and data.layout[i] != 0):
			return false
	return data.hanging == -1 or (data.hanging >= 0 and data.hanging < NAMES.size() and data.progress[data.hanging] == ROUNDS)

static func art(id: int, charm := false) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = preload("res://assets/charms.png") if charm else preload("res://assets/seasons.png")
	var tile := texture.atlas.get_size() / 2
	texture.region = Rect2(tile * Vector2(id % 2, floori(id / 2.0)), tile).grow(-4)
	texture.filter_clip = true
	return texture

static func window_material(id: int, lamp: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://hall_window.gdshader")
	material.set_shader_parameter("views", preload("res://assets/town_views.png"))
	material.set_shader_parameter("quadrant", Vector2(id % 2, floori(id / 2.0)))
	material.set_shader_parameter("lamp", lamp)
	return material
