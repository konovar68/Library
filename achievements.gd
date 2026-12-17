extends RefCounted

const Friends = preload("res://friends.gd")
const Garden = preload("res://garden.gd")
const Letters = preload("res://letters.gd")
const Restoration = preload("res://restoration.gd")
const Schedule = preload("res://schedule.gd")
const POINTS := [10, 20, 30]
const MEDALS := ["Бронза", "Серебро", "Золото"]
const LEVELS := [0, 10, 60, 150, 300, 500, 750]
const TITLES := ["Книжный уголок", "Читальня", "Дом книги", "Клуб читателей", "Городской зал", "Храм историй", "Живая легенда"]
const REWARDS := ["Алое перо", "Глобус", "Полярка", "Фонарь", "Лунолис", "Король Рыжик"]
const GROUPS := ["За стойкой", "Коллекции", "В библиотеке", "Во дворике", "Книжные тайны"]
# Название, единица прогресса, три цели и подсказка. Каждый ряд даёт до 60 очков.
const GOALS := [
	["Из рук в руки", "Выдано книг", [1, 21, 84], "Подбирайте книги читателям за стойкой. Учитываются успешные выдачи за все недели."],
	["До закрытия", "Смен", [1, 7, 28], "После третьего читателя выберите украшение для зала или оставьте прежнее."],
	["Свои люди", "Друзей", [1, 5, 9], "Помогите одному читателю пять раз, чтобы подружиться. Список есть в меню «Друзья»."],
	["По следам Рыжика", "Закладок", [1, 4, 7], "В перерыве посмотрите, куда тянется Рыжик, и найдите закладку на полке."],
	["В любую погоду", "Портретов", [1, 2, 3], "Загляните к окну в дождь, листопад и снег. Выдайте книгу каждому гостю."],
	["Добрые вести", "Открыток", [1, 3, 6], "Откройте «Письма» в меню. Оставьте строчку на полях и дождитесь второго читателя."],
	["Летопись залов", "Записей", [1, 6, 12], "Откройте новое помещение и выполните задание. В каждой комнате три страницы дневника."],
	["Четыре сезона", "Полок", [1, 6, 12], "В разделе «Выставки» расставьте книги по подсказкам. Можно вернуться к прошлым сезонам."],
	["Угощение к книге", "Рецептов", [1, 5, 9], "Зайдите в «Книжное кафе» через кофейню и подберите каждому знакомому его угощение."],
	["Первый цвет", "Видов цветов", [1, 2, 3], "Во дворике посадите и полейте цветы. Они распустятся после следующей смены."],
	["Птичий хор", "Видов птиц", [1, 2, 3], "Откройте кормушку во дворике и найдите любимое угощение для каждой птицы."],
	["Лето на страницах", "Концовок", [1, 3, 6], "Поставьте скамейку во дворике и откройте «Летние чтения». У каждой истории два финала."],
	["Из книжных миров", "Находок", [1, 7, 14], "Со второй недели встречайте героев книг. За первый визит получите портрет, за второй — секрет."],
	["После полуночи", "Концовок", [1, 21, 42], "Соберите семь секретов и зайдите в «Ночные чтения» через альбом. У каждой пары два финала."],
	["Вторая жизнь", "Спасено книг", [1, 2, 3], "В мастерской очистите страницы, соберите рисунок и прошейте корешок. Копии не учитываются."],
]

var counts: Array
var tiers := PackedInt32Array()
var xp := 0
var medals := 0
var level := 1

# Считаем по постоянным результатам. Повторный просмотр и загрузка не дают очков.
func _init(data: Dictionary, completed: int, shifts: int) -> void:
	var friends := 0
	for i in Friends.PORTRAITS.size():
		if Friends.visits(i, data.week, data.order, completed, data.debut) >= Friends.MILESTONES[-1]:
			friends += 1
	var postcards := 0
	for i in Letters.MAIL.size():
		if Letters.choice(data.letters, i) >= 0 and Letters.progress(i, data.week, data.order, completed) == 2:
			postcards += 1
	var diary := 0
	for pages in data.rooms.progress:
		diary += maxi(0, pages)
	var shelves := 0
	for n in data.seasons.progress:
		shelves += n
	var garden := Garden.new()
	garden.restore(data.garden)
	var books := Restoration.new()
	books.restore(data.restoration)
	counts = [
		(data.week - 1) * Schedule.DAYS * Schedule.PER_DAY + completed, shifts, friends,
		data.bookmarks, Garden.count(data.weather.portraits), postcards,
		diary, shelves, Garden.count(data.recipes),
		garden.blossoms(shifts), Garden.count(garden.birds), Garden.count(garden.pages),
		Garden.count(data.album), Garden.count(data.readings), books.finished(),
	]
	for i in GOALS.size():
		var tier := 0
		for j in POINTS.size():
			if counts[i] >= GOALS[i][2][j]:
				xp += POINTS[j]
				tier += 1
		tiers.append(tier)
		medals += tier
	level = level_for(xp)

static func level_for(points: int) -> int:
	var result := 1
	for i in range(1, LEVELS.size()):
		if points >= LEVELS[i]:
			result = i + 1
	return result

func unlocked(id: int) -> bool:
	return id >= 0 and id < level - 1

func target(i: int) -> int:
	return GOALS[i][2][mini(2, tiers[i])]

func title() -> String:
	return "Ур. %d · %s" % [level, TITLES[level - 1]]
