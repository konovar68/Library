extends RefCounted

const Friends = preload("res://friends.gd")
const ROSE := Color("#873b49")
const BLUSH := Color("#ff97a2")
var opened := false
var index := -1
var chapter := -1
var shortcut := false

func show_list() -> void:
	opened = true
	index = -1
	chapter = -1

func show_reader(id: int, count: int, direct := false) -> void:
	opened = true
	index = id
	shortcut = direct
	chapter = maxi(0, Friends.level(count) - 1)

func select_chapter(value: int) -> void:
	chapter = value

func close() -> void:
	opened = false
	shortcut = false
	index = -1
	chapter = -1

func back() -> void:
	if shortcut or index < 0:
		close()
	else:
		show_list()

static func heart(parent: Control, at: Vector2, radius: float, color: Color) -> Polygon2D:
	var shape := Polygon2D.new()
	var path := PackedVector2Array()
	for step in 48:
		var t := TAU * step / 48.0
		var x := 16 * pow(sin(t), 3)
		var y := 13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)
		path.append(Vector2(x, -y - 2) * (radius / 16.0))
	shape.position = at
	shape.color = color
	shape.polygon = path
	parent.add_child(shape)
	return shape

func badge(ui, id: int, top: float) -> void:
	var count: int = ui.story.visits(id)
	var rect := Rect2(24, top, 132, 72)
	ui.box(ui.page, rect, ROSE, 36, ui.HONEY, 4)
	heart(ui.page, Vector2(59, top + 36), 21, BLUSH)
	ui.caption(ui.page, Rect2(77, top, 70, 72), "%d/5" % mini(count, 5), 27, ui.PAPER, true)
	ui.touch(ui.page, rect.grow(10), "Дружба · " + Friends.person(id).name, show_reader.bind(id, count, true))

func draw(ui, cx: float, top: float, bottom: float) -> void:
	var cy := (top + bottom) / 2 - 20
	ui.box(ui.page, Rect2(cx - 334, top, 668, bottom - top - 38), ui.PAPER, 32, ui.HONEY, 8)
	var title := "Друзья библиотеки"
	if index >= 0:
		title = Friends.person(index).name + "  ·  " + Friends.LEVELS[Friends.level(ui.story.visits(index))]
	var tab := Rect2(cx - 262, top - 35, 524, 70)
	ui.box(ui.page, tab, ROSE, 35, ui.HONEY, 5)
	ui.caption(ui.page, tab, title, 31, ui.PAPER, true)
	if index < 0:
		draw_list(ui, cx, cy)
		ui.action_button(cx - 285, bottom, 570, "К меню", back)
	else:
		draw_letter(ui, cx, cy)
		ui.action_button(cx - 285, bottom, 570, "К стойке" if shortcut else "К друзьям", back)

func draw_list(ui, cx: float, cy: float) -> void:
	for i in Friends.PORTRAITS.size():
		var count: int = ui.story.visits(i)
		var name: String = Friends.person(i).name
		var x := cx - 297 + 201 * (i % 3)
		var y := cy - 271 + 189 * floori(i / 3.0)
		var card := Rect2(x, y, 191, 177)
		ui.box(ui.page, card, ROSE if count else ui.VIOLET, 14, ui.HONEY, 4)
		ui.picture(ui.illustration(Friends.PORTRAITS[i]), Rect2(x + 6, y + 6, 179, 95))
		ui.caption(ui.page, Rect2(x, y + 101, 191, 40), name, 27, ui.PAPER, true)
		for j in 5:
			heart(ui.page, Vector2(x + 36 + j * 30, y + 154), 10.5, BLUSH if j < count else Color("#452538"))
		if count >= Friends.MILESTONES[-1]:
			ui.star(Vector2(x + 165, y + 28), 21)
		ui.touch(ui.page, card, name, show_reader.bind(i, count))

func draw_letter(ui, cx: float, cy: float) -> void:
	var count: int = ui.story.visits(index)
	var level := Friends.level(count)
	for j in 5:
		heart(ui.page, Vector2(cx - 104 + j * 52, cy - 218), 19, ROSE if j < count else Color("#dfc5a1"))
	for j in 3:
		var rect := Rect2(cx - 308 + j * 208, cy - 169, 200, 86)
		var selected := chapter == j
		ui.box(ui.page, rect, ui.TEAL if selected else Color("#f3d9aa"), 21, ui.HONEY, 3)
		ui.caption(ui.page, rect, Friends.CHAPTERS[j], 25, ui.PAPER if selected else ui.INK, true)
		ui.touch(ui.page, rect.grow(3), Friends.CHAPTERS[j], select_chapter.bind(j))
	if level <= chapter:
		var need: int = Friends.MILESTONES[chapter]
		var line := "Подберите первую книгу, чтобы познакомиться."
		if chapter == 0 and Friends.PORTRAITS[index] >= Friends.Town.FIRST and ui.story.wave == 0:
			line = "Знакомство впереди! С начала недели %d в библиотеку придут Ася, Марк и Зоя." % ui.story.debut
		if chapter > 0:
			line = "История откроется после третьей книги." if need == 3 else "После пятой книги читатель подарит картину для зала."
		ui.caption(ui.page, Rect2(cx - 263, cy - 35, 526, 190), line, 31, ui.INK)
		ui.caption(ui.page, Rect2(cx - 260, cy + 177, 520, 67), "Выдано книг · %d из %d" % [count, need], 27, ROSE, true)
		return
	var letter: Array = Friends.LETTERS[index]
	if chapter < 2:
		ui.caption(ui.page, Rect2(cx - 290, cy - 55, 580, 237), letter[chapter + 1], 30, ui.INK)
		var note := "История после третьей книги" if level == 1 else "Картина после пятой книги"
		if level == 3:
			note = "Картина для зала уже у вас!"
		ui.caption(ui.page, Rect2(cx - 296, cy + 196, 592, 82), note, 25, ROSE, true)
		return
	frame(ui, Rect2(cx - 296, cy - 38, 210, 210), index)
	ui.caption(ui.page, Rect2(cx - 78, cy - 58, 389, 80), letter[0], 28, ui.TEAL, true)
	ui.caption(ui.page, Rect2(cx - 64, cy + 17, 360, 165), letter[3], 25, ui.INK)
	var action := "Снять картину" if ui.story.framed == index else "Повесить в зале"
	ui.action_button(cx - 258, cy + 193, 516, action, ui.story.hang.bind(index))

static func frame(ui, rect: Rect2, id: int) -> void:
	ui.box(ui.page, rect, ui.INK, 6, ui.HONEY, 5).name = "FriendGift"
	ui.box(ui.page, rect.grow(-6), ui.HONEY, 3)
	ui.picture(Friends.gift(id), rect.grow(-10))
