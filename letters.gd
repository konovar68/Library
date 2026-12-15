extends RefCounted

const Night = preload("res://night.gd")
const Schedule = preload("res://schedule.gd")
const Catalog = preload("res://catalog.gd")

# Номера визитов постоянны, хотя их порядок случаен. Первое письмо
# появляется на первой неделе. Ответ приходит в ту же неделю или от ночного гостя.
const MAIL := [
	{"book": "fox", "first": 2, "second": 17,
	"note": "Я пеку пирог для луны. Только как позвать её к столу, если небо затянуло тучами?",
	"choices": ["Сыграем ей песню", "Оставим пирог на окне"],
	"replies": ["Сыграл ваш мотив на скрипке. Из-за тучи высунулся серебряный рожок. Дирижирует!",
		"К утру от пирога остался тонкий месяц. А луна за окном стала совсем круглой."]},
	{"book": "paper", "first": 6, "second": 19,
	"note": "Мой журавлик научился летать, пока я бежала домой. Куда теперь отправить целую стаю?",
	"choices": ["К кормушке за окном", "Под потолок библиотеки"],
	"replies": ["Синица принесла бумажным гостям семечко. Я спрятал его под крыло вожаку.",
		"Привязал птиц на ниточки. Когда открывают дверь, стая летит навстречу читателю."]},
	{"book": "theater", "first": 8, "second": 20,
	"note": "В спектакле есть море и корабль. А капитана всё нет. Кто возьмётся за штурвал?",
	"choices": ["Позовём Рыжика", "Дадим штурвал зрителю"],
	"replies": ["Рыжик сел у самой лампы. Такого огромного капитана даже дедушка не видел!",
		"Из первого ряда поднялась рука. На простыне она стала волной и понесла кораблик домой."]},
	{"book": "ship", "first": 3, "guest": 4,
	"note": "За мачтой есть тайник для груза размером с ноготь. Что отправим на другой берег?",
	"choices": ["Крошечное письмо", "Одно зёрнышко мака"],
	"replies": ["Развернул письмо. Там одно слово — «Жду». Сложил из него парус и поплыл обратно.",
		"Посадил мак у маяка. Теперь днём кораблям светит красный цветок, а ночью сам маяк."]},
	{"book": "notes", "first": 5, "guest": 5,
	"note": "В конце дуэта целый такт тишины. Какой звук вы слышите после последней ноты?",
	"choices": ["Шорох прибоя", "Вздох засыпающего кота"],
	"replies": ["Поднесла страницу к уху. Море! Сегодня всем, кто заснёт под эту музыку, приснится берег.",
		"Тихонько вписала в паузу «мур». Скрипач уснул первым. Мне пришлось досмотреть его сон."]},
	{"book": "plants", "first": 1, "guest": 3,
	"note": "Перец на подоконнике повернулся к соседнему окну. Как передать соседу привет?",
	"choices": ["Подарим ему росток", "Нарисуем солнце на стекле"],
	"replies": ["Мы поставили горшки друг напротив друга. Утром оба ростка помахали друг другу листьями.",
		"На том окне появилось второе солнце. За день перец покраснел сразу с двух сторон."]},
]

static func second_id(item: Dictionary) -> int:
	return Night.FIRST_GUEST + item.guest if item.has("guest") else item.second

static func author(item: Dictionary, reply: bool) -> Dictionary:
	if not reply:
		return Schedule.person(item.first)
	if item.has("guest"):
		return Night.GUESTS[item.guest]
	return Schedule.person(item.second)

static func title(index: int) -> String:
	return Catalog.BOOKS[MAIL[index].book].title.replace("\n", " ")

# Завершённые недели содержат все выдачи. Для текущей важна только
# уже обслуженная часть очереди, в том числе при обновлении игры.
static func progress(index: int, week: int, order: PackedInt32Array, completed: int) -> int:
	var item: Dictionary = MAIL[index]
	if week == 1 and order.find(item.first) >= completed:
		return 0
	var due := 2 if item.has("guest") else 1
	if week < due or (week == due and order.find(second_id(item)) >= completed):
		return 1
	return 2

static func event(week: int, visit: int) -> int:
	for i in MAIL.size():
		var item: Dictionary = MAIL[i]
		if week == 1 and visit == item.first:
			return i
		if week == (2 if item.has("guest") else 1) and visit == second_id(item):
			return i
	return -1

# Два бита на книгу. Ноль — пустое поле, один и два — выбранная строчка.
static func choice(bits: int, index: int) -> int:
	return ((bits >> (index * 2)) & 3) - 1

static func valid(bits: int, week: int, order: PackedInt32Array, completed: int) -> bool:
	if bits < 0 or bits >= (1 << (MAIL.size() * 2)):
		return false
	for i in MAIL.size():
		var line := choice(bits, i)
		if line > 1 or (line >= 0 and progress(i, week, order, completed) == 0):
			return false
	return true
