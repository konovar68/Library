extends RefCounted

const Seasons = preload("res://seasons.gd")
const Catalog = preload("res://catalog.gd")

var index := -1
var selected := -1
var feedback := ""
var opened: bool:
	get: return index >= 0

func show(id: int) -> void:
	index = id
	selected = -1
	feedback = ""

func back() -> void:
	if selected >= 0:
		selected = -1
	else:
		show(-1)

func pick(slot: int, story) -> void:
	feedback = ""
	if selected == -1:
		selected = slot
	else:
		story.seasons.swap_books(index, selected, slot, story.week)
		selected = -1

func check_order(story) -> void:
	selected = -1
	if story.seasons.solve(index, story.week):
		feedback = "Готово! Расставьте книги на новой полке."
	else:
		var step: int = story.seasons.progress[index]
		var order: Array = Seasons.ORDERS[story.seasons.layout[index]]
		var slot := 0 if order[0] != 0 else 2
		var book: String = Seasons.PUZZLES[index][step][2][slot]
		var title: String = Catalog.BOOKS[book].title.replace("\n", " ")
		feedback = "«%s» — %s." % [title, "слева" if slot == 0 else "справа"]

func draw(ui, cx: float, top: float, bottom: float) -> void:
	var story = ui.story
	var state = story.seasons
	var cy := (top + bottom) / 2.0 - 19
	ui.box(ui.page, Rect2(cx - 334, top, 668, bottom - top - 38), ui.PAPER, 32, ui.HONEY, 8)
	for i in Seasons.NAMES.size():
		var tab := Rect2(cx - 324 + i * 164, top - 38, 156, 80)
		var active := i == index
		var color: Color = Seasons.COLORS[i] if active else Color("#edd7ad")
		ui.box(ui.page, tab, color, 28, ui.HONEY, 5)
		ui.caption(ui.page, tab, Seasons.NAMES[i], 28, ui.PAPER if active else ui.INK, true)
		ui.touch(ui.page, tab, Seasons.NAMES[i], show.bind(i))
	var color: Color = Seasons.COLORS[index]
	var step: int = state.progress[index]
	var locked: bool = index >= story.week
	var done := step == Seasons.ROUNDS
	var title: String = Seasons.EVENTS[index]
	if not done and not locked:
		title += "  ·  %d/3" % (step + 1)
	ui.caption(ui.page, Rect2(cx - 316, cy - 266, 632, 60), title, 32, color, true)
	var close := "К меню" if ui.settings else "В игру"
	if locked or done:
		var text: String = Seasons.FINALES[index] if done else "Выставка откроется на неделе %d. Подготовьте три книжные полки и получите украшение для зала." % (index + 1)
		ui.caption(ui.page, Rect2(cx - 290, cy - 199, 580, 150), text, 28, ui.INK)
		ui.ornament(Seasons.art(index, true), Rect2(cx - 119, cy - 33, 238, 238))
		ui.caption(ui.page, Rect2(cx - 310, cy + 213, 620, 68), Seasons.GIFTS[index], 32, color, true)
		if locked:
			ui.action_button(cx - 260, bottom, 520, close, back, true)
			return
		var action := "Снять украшение" if state.hanging == index else "Повесить в зале"
		ui.action_button(cx - 91, bottom, 413, action, state.toggle.bind(index))
	else:
		draw_puzzle(ui, cx, cy, step)
		ui.action_button(cx - 91, bottom, 413, "Проверить", check_order.bind(story))
	ui.action_button(cx - 322, bottom, 215, close, show.bind(-1), true)

func draw_puzzle(ui, cx: float, cy: float, step: int) -> void:
	var task: Array = Seasons.PUZZLES[index][step]
	var w: float = ui.SERIF.get_string_size(task[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 62
	var tag := Rect2(cx - w / 2, 45, w, 62)
	ui.box(ui.page, tag, ui.INK, 31, ui.HONEY, 5)
	ui.caption(ui.page, tag, task[0], 26, ui.PAPER, true)
	ui.caption(ui.page, Rect2(cx - 300, cy - 203, 600, 150), task[1], 28, ui.INK)
	for i in 3:
		var id: String = ui.story.seasons.book(index, i)
		var pos := Vector2(cx - 90 + (i - 1) * 207, cy - 37 - (12 if selected == i else 0))
		ui.draw_book(Catalog.BOOKS[id], pos, selected == i, pick.bind(i, ui.story), 0.9)
	ui.box(ui.page, Rect2(cx - 312, cy + 214, 624, 14), Color("#8d4929"), 6, Color("#bd7a40"), 3)
	var note := "Коснитесь двух книг, чтобы поменять их местами."
	if selected >= 0:
		note = "С какой книгой поменять местами?"
	elif not feedback.is_empty():
		note = feedback
	ui.caption(ui.page, Rect2(cx - 309, cy + 240, 618, 75), note, 24, ui.TEAL, true)
