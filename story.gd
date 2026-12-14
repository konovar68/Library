extends RefCounted

const Catalog = preload("res://catalog.gd")
const Schedule = preload("res://schedule.gd")
const PRICE := 3
const DAYS := Schedule.DAYS
enum Stage { REQUEST, THANKS, SHOP, HALL, MORNING, MEMORY, FINAL, GALLERY }
enum Mood { HAPPY, SURPRISED, DISAPPOINTED }
enum Line { REQUEST, HINT, FEEDBACK }

var order := Schedule.generate()
var day := 1
# Один бит на смену. 0 — левый предмет, 1 — правый.
var choices := 0
var music := 1
var effects := 1
var stage := Stage.REQUEST
var visitor := 0
var line := Line.REQUEST
var selected := -1
var last_try := -1
var decor := -1

var reader: Dictionary:
	get: return visit(visitor)

func visit(index: int) -> Dictionary:
	return Schedule.person(order[(day - 1) * Schedule.PER_DAY + index])

var mood: Mood:
	get:
		if stage != Stage.REQUEST or line != Line.FEEDBACK or selected >= 0:
			return Mood.HAPPY
		return Mood.SURPRISED if reader.options[last_try] == reader.surprise else Mood.DISAPPOINTED

var speech: String:
	get:
		match line:
			Line.HINT: return reader.hint
			Line.FEEDBACK: return reader.replies[last_try]
			_: return reader.request

# Выдачи идут строго по порядку. Повторное открытие экрана не меняет баланс.
var issued: int:
	get: return visitor + int(stage != Stage.REQUEST)

var stars: int:
	get: return issued - (PRICE if stage in [Stage.HALL, Stage.MORNING, Stage.MEMORY, Stage.FINAL, Stage.GALLERY] else 0)

func book(index: int) -> Dictionary:
	return Catalog.BOOKS[reader.options[index]]

func ask() -> void:
	if stage == Stage.REQUEST:
		line = Line.REQUEST if line == Line.HINT else Line.HINT

func choose(index: int) -> void:
	if stage == Stage.REQUEST and index >= 0 and index < reader.options.size():
		selected = -1 if selected == index else index

func give() -> void:
	if stage != Stage.REQUEST or selected == -1:
		return
	last_try = selected
	selected = -1
	line = Line.FEEDBACK
	if reader.options[last_try] == reader.answer:
		stage = Stage.THANKS

func advance() -> void:
	if stage == Stage.HALL and day == DAYS:
		stage = Stage.FINAL
	elif stage == Stage.HALL and day == 1:
		stage = Stage.MORNING
	elif stage in [Stage.HALL, Stage.MORNING, Stage.MEMORY]:
		day += 1
		visitor = 0
		last_try = -1
		line = Line.REQUEST
		stage = Stage.REQUEST
		decor = -1
	elif stage == Stage.THANKS:
		if issued == Catalog.READERS.size():
			stage = Stage.SHOP
		else:
			visitor += 1
			stage = Stage.REQUEST
			last_try = -1
			line = Line.REQUEST

func preview(index: int) -> void:
	if stage == Stage.SHOP and index >= 0 and index < 2:
		decor = index

func buy() -> void:
	if stage == Stage.SHOP and decor >= 0 and stars >= PRICE:
		choices |= decor << (day - 1)
		stage = Stage.HALL

func item_index(number: int) -> int:
	var side := (choices >> (number - 1)) & 1
	if number == day and stage == Stage.SHOP:
		side = decor
	return (number - 1) * 2 + side

func toggle_hall() -> void:
	if stage == Stage.FINAL:
		stage = Stage.GALLERY
	elif stage == Stage.GALLERY:
		stage = Stage.FINAL
	if stage == Stage.MORNING:
		stage = Stage.MEMORY
	elif stage == Stage.MEMORY:
		stage = Stage.MORNING

func snapshot() -> Dictionary:
	return {"version": 3, "order": order, "day": day, "choices": choices,
		"music": music, "effects": effects, "visitor": visitor, "stage": stage, "line": line,
		"selected": selected, "last_try": last_try, "decor": decor}

func save(path: String) -> Error:
	var file := ConfigFile.new()
	file.set_value("game", "shift", snapshot())
	var error := file.save(path + ".tmp")
	if error != OK:
		return error
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"),
		ProjectSettings.globalize_path(path))

func restore(path: String) -> bool:
	var file := ConfigFile.new()
	if not FileAccess.file_exists(path) or file.load(path) != OK:
		return false
	var data = file.get_value("game", "shift", {})
	if not data is Dictionary:
		return false
	if data.get("version") == 1:
		if data.get("stage") not in [Stage.REQUEST, Stage.THANKS, Stage.SHOP, Stage.HALL, Stage.MORNING, Stage.MEMORY]:
			return false
		data.version = 2
		data.day = 1
		data.choices = int(data.stage >= Stage.HALL and data.get("decor") == 1)
		data.music = 1
		data.effects = 1
	if data.get("version") == 2:
		if not data.get("day") is int or data.day < 1 or data.day > DAYS:
			return false
		data.order = Schedule.generate(data.day)
		data.version = 3
	if not valid(data):
		return false
	order = data.order
	day = data.day
	choices = data.choices
	music = data.music
	effects = data.effects
	visitor = data.visitor
	stage = data.stage
	line = data.line
	selected = data.selected
	last_try = data.last_try
	decor = data.decor
	return true

func valid(data: Dictionary) -> bool:
	if not data.get("order") is PackedInt32Array or not Schedule.valid(data.order):
		return false
	for field in snapshot():
		if field != "order" and not data.get(field) is int:
			return false
	if data.version != 3 or data.visitor < 0 or data.visitor >= Catalog.READERS.size():
		return false
	if data.stage not in Stage.values() or data.line not in Line.values():
		return false
	if data.day < 1 or data.day > DAYS or data.music not in [0, 1] or data.effects not in [0, 1]:
		return false
	if data.stage in [Stage.MORNING, Stage.MEMORY] and data.day != 1:
		return false
	if data.stage in [Stage.FINAL, Stage.GALLERY] and data.day != DAYS:
		return false
	var paid: bool = data.stage in [Stage.HALL, Stage.MORNING, Stage.MEMORY, Stage.FINAL, Stage.GALLERY]
	if data.decor not in [-1, 0, 1] or data.choices < 0 or data.choices >= (1 << (data.day - 1 + int(paid))):
		return false
	if paid and data.decor != (data.choices >> (data.day - 1)):
		return false
	if data.stage in [Stage.REQUEST, Stage.THANKS] and data.decor != -1:
		return false
	var person := Schedule.person(data.order[(data.day - 1) * Schedule.PER_DAY + data.visitor])
	for index in [data.selected, data.last_try]:
		if index < -1 or index >= person.options.size():
			return false
	if data.line == Line.FEEDBACK and data.last_try == -1:
		return false
	var correct: bool = data.last_try >= 0 and person.options[data.last_try] == person.answer
	if data.stage == Stage.REQUEST:
		return not correct
	if data.stage != Stage.THANKS and data.visitor != Catalog.READERS.size() - 1:
		return false
	return correct and data.selected == -1 and data.line == Line.FEEDBACK
