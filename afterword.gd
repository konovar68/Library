extends RefCounted

# Три независимые истории за открытые финалы. Решённая доска остаётся на месте.
const TITLES := ["Письма из гнезда", "Почта над крышами", "Кит и звёзды", "Четвёртая полка"]
const START := [
	"На ветке у окна вырос почтовый ящик. Искорка носит в нём сказки малышам. Сегодня на дне гнезда лежат шесть писем.\n\n«Рыжик, помоги! За один рейс я унесу ровно три письма весом в десять пёрышек».",
	"Крылатая книга вышла в первый ночной рейс. Все окна на Чердачной улице тёмные.\n\n«Спят?» — шепнул Рыжик. Из темноты ответили шесть голосов. «Читаем! Только лампы снова перепутались».",
	"В полночь море затихло. Кит звал детёныша, но тот не слышал сквозь туман. Рыжик разглядел на мачте три зеркала.\n\n«Покажи ему мой путь светом Искорки», — попросил кит.",
]
const TASKS := [
	"Соберите три письма весом в десять пёрышек. Коснитесь письма ещё раз, чтобы отложить его.",
	"Зажгите все окна. Касание меняет свет в этом окне и у соседей по стороне.",
	"Поверните три луча по пути кита. Он нырнул, поплыл вправо и поднялся к звёздам.",
]
const HINTS := [
	"Начните с чистого листа. Самое лёгкое письмо весит 1, два других — 3 и 6.",
	"Сбросьте свет. Коснитесь верхнего левого окна, затем нижнего правого.",
	"Первый луч смотрит вниз, второй вправо, третий вверх. Каждый поворот — четверть круга.",
]
const END := [
	"Малыши прислали в ответ целую охапку рисунков. Рыжик бережно развесил их по веткам.\n\nНа самом маленьком листочке был нарисован стол с книгой. Внизу стояла печать в форме лапки.",
	"Шесть окон вспыхнули разом. С каждого подоконника взлетело по странице. Вместе они сложились в карту звёздной башни.\n\nКто-то аккуратно отметил на ней кошачий вход.",
	"Из воды вынырнул маленький фонтанчик. Киты запели дуэтом. Рыжик отбивал хвостом такт.\n\nПоследняя нота упала в лодку маленьким ключом от звёздной башни.",
	"Рисунок, карта и ключ привели Рыжика в башню. За тремя полками нашлась четвёртая. Там стояла книга про котёнка, который однажды поймал конверт.\n\nРыжик обмакнул лапу в чернила и поставил знакомую печать.",
]
const WEIGHTS := [4, 1, 8, 3, 9, 6]
const LIGHTS := [11, 23, 38, 25, 58, 52] # Окно и соседи по стороне на поле 3 × 2.
const ARROWS := ["↑", "→", "↓", "←"]
const SOLUTIONS := [0b101010, 0b111111, 0b000110]

var boards := PackedInt32Array([0, 0, 0])
var painting := -1

func solved(id: int) -> bool:
	return boards[id] == SOLUTIONS[id]

func count() -> int:
	return int(solved(0)) + int(solved(1)) + int(solved(2))

func display(id: int, unlocked: int) -> void:
	if id >= 0 and id < 3 and (unlocked & (1 << id)):
		painting = -1 if painting == id else id

func move(id: int, index: int, unlocked: int) -> void:
	if id < 0 or id > 2 or not (unlocked & (1 << id)) or solved(id):
		return
	if index < 0 or index >= (3 if id == 2 else 6):
		return
	match id:
		0: boards[0] ^= 1 << index
		1: boards[1] ^= LIGHTS[index]
		2:
			var shift := index * 2
			var turn := ((boards[2] >> shift) + 1) % 4
			boards[2] = (boards[2] & ~(3 << shift)) | (turn << shift)

func reset(id: int) -> void:
	if id >= 0 and id < 3 and not solved(id):
		boards[id] = 0

func snapshot() -> Dictionary:
	return {"boards": boards.duplicate(), "painting": painting}

func restore(data: Dictionary) -> void:
	boards = data.boards
	painting = data.painting

static func valid(data, unlocked: int) -> bool:
	if not data is Dictionary or not data.get("boards") is PackedInt32Array or data.boards.size() != 3:
		return false
	if not data.get("painting") is int or data.painting < -1 or data.painting >= 3:
		return false
	for i in 3:
		if data.boards[i] < 0 or data.boards[i] > 63:
			return false
		if not (unlocked & (1 << i)) and (data.boards[i] or i == data.painting):
			return false
	return true
