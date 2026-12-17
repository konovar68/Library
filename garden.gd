extends RefCounted

const FLOWERS := ["Ромашки", "Лаванда", "Подсолнухи"]
const BIRDS := ["Воробей", "Синица", "Снегирь"]
const FOOD := ["Рябина", "Просо", "Семечки"]
const FAVORITES := [1, 2, 0]
const CLUES := [
	"Воробей ищет мелкие круглые зёрнышки. Вчера он нашёл их в метёлке злака.",
	"Синица ловко раскалывает клювом полосатую скорлупку. Что осталось от подсолнуха?",
	"Снегирь помнит дерево с алыми гроздьями. Ему по вкусу семена внутри ягод.",
]
const SONGS := [
	"Воробей склевал просо и принялся купаться в пыли. Теперь у него светлые брови!",
	"Синица придержала семечко лапкой. Тук-тук! Из библиотеки ей ответили часы Марка.",
	"Снегирь расправил алый жилет. На ветке было три ягоды, а издалека теперь видно четыре.",
]
const BENCHES := ["Дубовая", "Изумрудная", "С пледом"]
const TALES := [
	["Билет на облако", "Соня сплела венок из ромашек. Воробей уронил в него билет на облако. На билете осталось вписать одно слово. Куда летим?",
	["К морю", "С высоты дедушкин маяк оказался крошечным. Соня надела на него венок. Теперь у моря есть своё маленькое солнце."],
	["К луне", "Соня разбудила месяц. Он зацепил венок кончиком рожка и до утра крутил его, как обруч. Лепестки падали звёздами."]],
	["Лиловая пауза", "Тимур сыграл для синицы все ноты, кроме одной. Последняя уснула в лаванде. Чем закончим концерт?",
	["Сыграть тишину", "Тимур опустил смычок. Слушатели услышали, как лопаются семенные коробочки. Впервые у тишины попросили бис."],
	["Позвать синицу", "Синица пропела две ноты вместо одной. Лаванда качнулась в такт. Весь обратный путь зрители тихонько свистели."]],
	["Солнце в кармане", "Вера рисовала подсолнух, когда снегирь принёс ей письмо от зимы. Зима ни разу не видела лета. Что положим в конверт?",
	["Горсть семечек", "В декабре на морозном стекле вырос целый сад. У каждого ледяного подсолнуха в серединке горел крошечный огонёк."],
	["Рисунок Веры", "Зима прислала ответ на первом снегу. На белой дорожке перед библиотекой следы птиц сложились в огромный подсолнух."]],
]

# 0 — пусто, -1 — посадка, положительное число — смена, после которой ждём цветы.
var beds := PackedInt32Array([0, 0, 0])
var birds := 0
var visitor := -1
var bench := -1
var pages := 0

func tend(i: int, shifts: int) -> void:
	if i < 0 or i >= beds.size() or beds[i] > 0:
		return
	beds[i] = -1 if beds[i] == 0 else shifts + 1

func blooming(i: int, shifts: int) -> bool:
	return beds[i] > 0 and beds[i] <= shifts

func blossoms(shifts: int) -> int:
	var total := 0
	for i in beds.size():
		total += int(blooming(i, shifts))
	return total

func feed(i: int, food: int) -> bool:
	if i < 0 or i >= BIRDS.size() or food != FAVORITES[i]:
		return false
	birds |= 1 << i
	visitor = i
	return true

func unlocked(i: int, shifts: int) -> bool:
	return i == 0 or (i == 1 and blossoms(shifts) == 3) or (i == 2 and birds == 7)

func install(i: int, shifts: int) -> void:
	if unlocked(i, shifts):
		bench = i

func ready(i: int, shifts: int) -> bool:
	return i >= 0 and i < TALES.size() and bench >= 0 and blooming(i, shifts) and (birds & (1 << i)) != 0

func read(i: int, choice: int, shifts: int) -> bool:
	if not ready(i, shifts) or choice not in [0, 1]:
		return false
	pages |= 1 << (i * 2 + choice)
	return true

static func count(mask: int) -> int:
	var n := 0
	while mask > 0:
		n += mask & 1
		mask >>= 1
	return n

func snapshot() -> Dictionary:
	return {"beds": beds.duplicate(), "bench": bench, "birds": birds, "visitor": visitor, "pages": pages}

func restore(data: Dictionary) -> void:
	beds = data.beds
	bench = data.bench
	birds = data.birds
	visitor = data.visitor
	pages = data.pages

static func valid(data, shifts: int) -> bool:
	if not data is Dictionary or not data.get("beds") is PackedInt32Array or data.beds.size() != 3:
		return false
	for key in ["bench", "birds", "visitor", "pages"]:
		if not data.get(key) is int:
			return false
	for n in data.beds:
		if n < -1 or n > shifts + 1:
			return false
	if data.birds < 0 or data.birds > 7 or data.pages < 0 or data.pages > 63:
		return false
	if data.birds == 0:
		if data.visitor != -1:
			return false
	elif data.visitor not in [0, 1, 2] or (data.birds & (1 << data.visitor)) == 0:
		return false
	var garden := new()
	garden.restore(data)
	if garden.bench != -1 and not garden.unlocked(garden.bench, shifts):
		return false
	for i in TALES.size():
		if (garden.pages & (3 << (2 * i))) != 0 and not garden.ready(i, shifts):
			return false
	return true
