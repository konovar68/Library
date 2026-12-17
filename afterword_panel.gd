extends RefCounted

const Tale = preload("res://mystery.gd")
const Story = preload("res://afterword.gd")
const Rooms = preload("res://rooms.gd")
const IMAGES = preload("res://assets/afterword.png")
const PLUM := Color("#4c315c")
const RUST := Color("#86382b")
const NAMES := ["Письмо", "Окно", "Луч"]

enum Page { INTRO, PUZZLE, RESULT }
var id := -1
var page := Page.INTRO
var hint := false

static func art(index: int) -> AtlasTexture:
	return Rooms.tile(IMAGES, Vector2(index % 2, floori(index / 2.0)), Vector2(2, 2))

func open(index: int, ui) -> void:
	var progress: Story = ui.story.afterword
	if index == 3:
		if progress.count() != 3:
			return
	elif not ui.story.mystery.has_ending(index):
		return
	id = index
	hint = false
	page = Page.RESULT if id == 3 or progress.solved(id) else Page.INTRO
	if ui.story.effects:
		ui.sound.pages.play()

func back() -> void:
	if page == Page.PUZZLE:
		page = Page.INTRO
		hint = false
	else:
		id = -1

func begin() -> void:
	page = Page.PUZZLE

func toggle_hint() -> void:
	hint = not hint

func tap(index: int, ui) -> void:
	var progress: Story = ui.story.afterword
	progress.move(id, index, ui.story.mystery.endings)
	if progress.solved(id):
		page = Page.RESULT
		if ui.story.effects:
			ui.sound.bell.play()
	elif ui.story.effects:
		ui.sound.pluck(id, index)

func draw(ui, cx: float, cy: float, top: float, bottom: float) -> void:
	var progress: Story = ui.story.afterword
	ui.caption(ui.page, Rect2(cx - 303, top - 35, 606, 70), Story.TITLES[id], 32, ui.PAPER, true)
	var label := "Назад" if id == 3 else "К развязке"
	if page == Page.PUZZLE:
		label = "К рассказу"
		draw_board(ui, cx, cy, progress)
	else:
		var message: String = "После финала · " + Tale.END_NAMES[id] if id < 3 else "Секрет звёздной башни"
		ui.caption(ui.page, Rect2(cx - 313, cy - 275, 626, 60), message, 24, ui.TEAL, true)
		var text: String = Story.START[id] if page == Page.INTRO else Story.END[id]
		ui.caption(ui.page, Rect2(cx - 298, cy - 204, 596, 357), text, 27, ui.INK)
		if page == Page.INTRO:
			ui.action_button(cx - 284, cy + 188, 568, "Продолжить" if progress.boards[id] else "Помочь Рыжику", begin)
		elif id < 3 and progress.count() == 3:
			ui.action_button(cx - 287, cy + 188, 574, "В звёздную башню", open.bind(3, ui))
		elif id < 3:
			ui.caption(ui.page, Rect2(cx - 292, cy + 167, 584, 116), "Находки для башни · %d/3\nОткройте другие финалы" % progress.count(), 26, ui.TEAL)
		else:
			for i in 3:
				ui.star(Vector2(cx + 72 * (i - 1), cy + 231), 25)
	ui.action_button(cx - 286, bottom, 572, label, back, true)

func draw_board(ui, cx: float, cy: float, progress: Story) -> void:
	var board := progress.boards[id]
	var text: String = Story.HINTS[id] if hint else Story.TASKS[id]
	ui.caption(ui.page, Rect2(cx - 286, cy - 269, 572, 134), text, 26, RUST if hint else ui.INK)
	var count := 0
	var weight := 0
	for i in (3 if id == 2 else 6):
		var x := cx - 295 + 199 * (i % 3)
		var y := cy - 66 + 114 * floori(i / 3.0)
		var rect := Rect2(x, y, 191, 102 if id != 2 else 212)
		var active := (board & (1 << i)) != 0
		if id == 2:
			ui.box(ui.page, rect, PLUM, 28, ui.HONEY, 6)
			ui.caption(ui.page, Rect2(x, y + 9, 191, 127), Story.ARROWS[(board >> (2 * i)) & 3], 86, ui.HONEY)
			ui.caption(ui.page, Rect2(x, y + 138, 191, 57), "Луч %d" % (i + 1), 25, ui.PAPER, true)
		else:
			count += int(active)
			if active:
				weight += Story.WEIGHTS[i]
			if id == 0:
				ui.box(ui.page, rect, ui.TEAL if active else PLUM, 16, ui.HONEY, 4)
				ui.caption(ui.page, rect, ("✓  " if active else "") + str(Story.WEIGHTS[i]), 38, ui.PAPER)
			else:
				ui.box(ui.page, rect, RUST, 16, ui.HONEY, 4)
				for k in 4:
					ui.box(ui.page, Rect2(x + 13 + (k % 2) * 86, y + 10 + 44 * floori(k / 2.0), 79, 38), ui.HONEY if active else Color("#24213d"), 5)
		ui.touch(ui.page, rect, "%s %d" % [NAMES[id], i + 1], tap.bind(i, ui))
	var status: String = ["Писем · %d/3     Вес · %d/10" % [count, weight], "Горит окон · %d/6" % count, "Коснитесь зеркала, чтобы повернуть"][id]
	ui.caption(ui.page, Rect2(cx - 300, cy - 133, 600, 58), status, 24, ui.TEAL, true)
	ui.action_button(cx - 295, cy + 183, 270, "Сбросить", progress.reset.bind(id), true)
	ui.action_button(cx - 11, cy + 183, 306, "Задание" if hint else "Подсказка", toggle_hint)
