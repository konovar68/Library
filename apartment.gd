extends RefCounted

enum Part { WALL, BED, CHAIR, RUG, CAT }
const PARTS := ["Обои", "Кровать", "Кресло", "Ковёр", "Рыжик"]
const ITEMS := [
	["Чайная роза", "Папоротник", "Звездопад"],
	["Клетка", "Изумруд", "Полночь"],
	["Лоза", "С пледом", "Бархат"],
	["Паркет", "Мята", "Рубин"],
	["Подушка", "Корзинка", "Домик"],
]
const PRICES := [[0, 3, 5], [0, 4, 6], [0, 3, 5], [0, 2, 3], [0, 2, 4]]
const TALES := [
	["Переезд", "В первый вечер Рыжик сам выбрал, где поставить кровать. Лёг посреди комнаты и уснул. Грузчики тихонько обошли его и поставили кровать там, где он оставил место."],
	["Тихий час", "В кресле нашлась записка от прежней хозяйки. «Если в доме слишком тихо, откройте окно». За окном шелестела берёза. Рыжик долго слушал, а потом перевернул страницу."],
	["Ночная смена", "В полночь Рыжик обошёл все полки и выдал луне книгу про солнце. К утру на подоконнике лежала тонкая полоска света. Луна вернула книгу с золотой закладкой."],
]

# У каждого раздела два бита покупок. Начальная обстановка всегда доступна.
var purchases := 0
var equipped := PackedInt32Array([0, 0, 0, 0, 0])

static func owns(mask: int, part: int, item: int) -> bool:
	return item == 0 or (mask & (1 << (part * 2 + item - 1))) != 0

static func cost(mask: int) -> int:
	var total := 0
	for part in PARTS.size():
		for item in [1, 2]:
			if owns(mask, part, item):
				total += PRICES[part][item]
	return total

func price(part: int, item: int) -> int:
	return 0 if owns(purchases, part, item) else PRICES[part][item]

func install(part: int, item: int, funds: int) -> bool:
	if part < 0 or part >= PARTS.size() or item < 0 or item >= ITEMS[part].size():
		return false
	if equipped[part] == item or price(part, item) > funds:
		return false
	if item > 0:
		purchases |= 1 << (part * 2 + item - 1)
	equipped[part] = item
	return true

func snapshot() -> Dictionary:
	return {"purchases": purchases, "equipped": equipped.duplicate()}

func restore(data: Dictionary) -> void:
	purchases = data.purchases
	equipped = data.equipped

static func valid(data) -> bool:
	if not data is Dictionary or not data.get("purchases") is int or not data.get("equipped") is PackedInt32Array:
		return false
	if data.purchases < 0 or data.purchases >= (1 << (2 * PARTS.size())) or data.equipped.size() != PARTS.size():
		return false
	for part in PARTS.size():
		var item: int = data.equipped[part]
		if item < 0 or item >= ITEMS[part].size() or not owns(data.purchases, part, item):
			return false
	return true
