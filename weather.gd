extends RefCounted

enum Condition { RAIN, LEAVES, SNOW }
enum View { CLOSED, WINDOW, READER }
const NAMES := ["Дождь", "Листопад", "Снег"]
const GUESTS := ["Капелька", "Клёна", "Пушок"]
const NOTES := [
	"Капли бегут по стеклу наперегонки. На подоконнике раскрылся красный зонтик.",
	"За окном кружатся кленовые листья. В ворохе листвы мелькнул рыжий хвост.",
	"Под фонарём танцуют снежинки. От сугроба к окну ведут следы маленьких лап.",
]
const TASKS := [
	[
		["Капли стучат в такт. Хочу сочинить стихотворение о дожде!",
		"Я ищу стихи с упражнениями. Как подобрать рифму к слову «лужа»?",
		"«Лужа, стужа…» Зонтик, ты только послушай!", ["verse", "notes", "light"]],
		["Вчерашняя лужа стала морем! Как сложить флотилию из бумаги?",
		"У меня всего лист бумаги. Хочу сложить кораблик без клея.",
		"Поплыли! Зонтик будет нашим маяком.", ["paper", "ship", "voyage"]],
	],
	[
		["Ветер унёс мои орехи! Хочу угостить друзей булочками с корицей.",
		"Нужен рецепт сладких завитков из теста с корицей.",
		"Первую булочку оставлю у вас на окошке!", ["bread", "pie", "garden"]],
		["На стене пляшут тени листьев. Покажем бельчатам спектакль?",
		"Есть лампа и простыня. Нужна пьеса для театра теней.",
		"Из кленового листа выйдет отличный дракон!", ["theater", "fox", "paper"]],
	],
	[
		["Снежинки замели дорогу. Почитаем втроём сказку про снеговика с почтой?",
		"Нужна зимняя сказка на три голоса. Про письма!",
		"Я буду почтальоном! Первое письмо уже для вас.", ["winter", "light", "fox"]],
		["В снегу воробьям не найти зёрнышек. Как сделать для них столовую?",
		"Покажите чертёж кормушки для птиц, пожалуйста.",
		"На обед уже прилетели три синицы!", ["birds", "plants", "ship"]],
	],
]

var forecast := PackedInt32Array()
var portraits := 0
var helped := false
var view := View.CLOSED
var selected := -1
var retry := false

func _init() -> void:
	new_week()

func new_week() -> void:
	var previous := forecast[-1] if not forecast.is_empty() else -1
	forecast = PackedInt32Array()
	while forecast.size() < 7:
		var group := Condition.values()
		group.shuffle()
		if group[0] == previous:
			group.reverse()
		for sky in group:
			forecast.append(sky)
			previous = sky
			if forecast.size() == 7:
				break
	new_day()

func new_day() -> void:
	helped = false
	retry = false
	selected = -1
	view = View.CLOSED

func task(day: int, week: int) -> Dictionary:
	var sky := forecast[day - 1]
	var visit := forecast.slice(0, day - 1).count(sky)
	var entry: Array = TASKS[sky][(visit + week - 1) % 2]
	var options: Array = entry[3].duplicate()
	for i in (day + week + sky) % 3:
		options.push_back(options.pop_front())
	return {"request": entry[0], "hint": entry[1], "thanks": entry[2],
		"options": options, "answer": entry[3][0]}

func back() -> void:
	if selected >= 0:
		selected = -1
	elif view == View.READER:
		view = View.WINDOW
	else:
		view = View.CLOSED

func choose(index: int) -> void:
	if view == View.READER and not helped and index in [0, 1, 2]:
		selected = -1 if selected == index else index

func give(day: int, week: int) -> void:
	if view != View.READER or selected < 0 or helped:
		return
	var current := task(day, week)
	helped = current.options[selected] == current.answer
	selected = -1
	retry = not helped
	if helped:
		portraits |= 1 << forecast[day - 1]

func snapshot() -> Dictionary:
	return {"forecast": forecast, "portraits": portraits, "view": view,
		"selected": selected, "helped": helped, "retry": retry}

static func valid(data, day: int) -> bool:
	if not data is Dictionary or not data.get("forecast") is PackedInt32Array or data.forecast.size() != 7:
		return false
	for i in 7:
		if data.forecast[i] not in Condition.values() or (i > 0 and data.forecast[i] == data.forecast[i - 1]):
			return false
	if not data.get("portraits") is int or data.portraits < 0 or data.portraits > 7:
		return false
	if not data.get("view") is int or data.view not in View.values():
		return false
	if not data.get("selected") is int or data.selected not in [-1, 0, 1, 2]:
		return false
	if not data.get("helped") is bool or not data.get("retry") is bool:
		return false
	if data.selected >= 0 and (data.view != View.READER or data.helped):
		return false
	if data.helped and (data.retry or (data.portraits & (1 << data.forecast[day - 1])) == 0):
		return false
	return true

func restore(data: Dictionary) -> void:
	forecast = data.forecast
	portraits = data.portraits
	view = data.view
	selected = data.selected
	helped = data.helped
	retry = data.retry

static func art(sky: int, pose := 0) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = preload("res://assets/weather.png")
	var size := texture.atlas.get_size() / 3
	texture.region = Rect2(Vector2(pose, sky) * size, size).grow(-4)
	texture.filter_clip = true
	return texture
