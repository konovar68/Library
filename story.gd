extends RefCounted

const Catalog = preload("res://catalog.gd")
const PRICE := 3
enum Stage { REQUEST, THANKS, SHOP, HALL, MORNING, MEMORY }
enum Line { REQUEST, HINT, FEEDBACK }

var stage := Stage.REQUEST
var visitor := 0
var line := Line.REQUEST
var selected := -1
var last_try := -1
var decor := -1

var reader: Dictionary:
	get: return Catalog.READERS[visitor]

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
	get: return issued - (PRICE if stage in [Stage.HALL, Stage.MORNING, Stage.MEMORY] else 0)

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
	if stage == Stage.HALL:
		stage = Stage.MORNING
	elif stage == Stage.THANKS:
		if issued == Catalog.READERS.size():
			stage = Stage.SHOP
		else:
			visitor += 1
			stage = Stage.REQUEST
			last_try = -1
			line = Line.REQUEST

func preview(index: int) -> void:
	if stage == Stage.SHOP and index >= 0 and index < Catalog.DECOR.size():
		decor = index

func buy() -> void:
	if stage == Stage.SHOP and decor >= 0 and stars >= PRICE:
		stage = Stage.HALL

func toggle_hall() -> void:
	if stage == Stage.MORNING:
		stage = Stage.MEMORY
	elif stage == Stage.MEMORY:
		stage = Stage.MORNING

func snapshot() -> Dictionary:
	return {"version": 1, "visitor": visitor, "stage": stage, "line": line,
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
	if not data is Dictionary or not valid(data):
		return false
	visitor = data.visitor
	stage = data.stage
	line = data.line
	selected = data.selected
	last_try = data.last_try
	decor = data.decor
	return true

func valid(data: Dictionary) -> bool:
	for field in snapshot():
		if not data.get(field) is int:
			return false
	if data.version != 1 or data.visitor < 0 or data.visitor >= Catalog.READERS.size():
		return false
	if data.stage not in Stage.values() or data.line not in Line.values():
		return false
	if data.decor < -1 or data.decor >= Catalog.DECOR.size():
		return false
	if data.stage in [Stage.HALL, Stage.MORNING, Stage.MEMORY] and data.decor == -1:
		return false
	var person: Dictionary = Catalog.READERS[data.visitor]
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
