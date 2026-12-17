extends RefCounted

enum Mode { CLOSED, GUIDE, LEVELS }
enum Step { REQUEST, SELECT, SUMMARY, SUCCESS, NEXT }
const BOOKS := ["garden", "fox", "bread"]
const PLUM := Color("#4c315c")
var mode := Mode.CLOSED
var step := Step.REQUEST
var selected := -1
var retry := false

func show(which: int) -> void:
	mode = which
	step = Step.REQUEST
	selected = -1
	retry = false

func back() -> void:
	if mode == Mode.GUIDE and step == Step.SUMMARY:
		step = Step.SELECT
	else:
		mode = Mode.CLOSED

func shortcuts(ui, cx: float, top: float) -> void:
	for i in 2:
		var rect := Rect2(cx - 334 if i == 0 else cx + 108, top - 238, 226, 88)
		var title := "Обучение" if i == 0 else "Громкость"
		ui.box(ui.page, rect, Color("#422823f8"), 44, ui.HONEY, 5)
		ui.caption(ui.page, rect, title, 26, ui.PAPER, true)
		ui.touch(ui.page, rect, title, show.bind(Mode.GUIDE if i == 0 else Mode.LEVELS))

func change_step(next: int) -> void:
	step = next

func inspect_book(i: int) -> void:
	selected = i
	step = Step.SUMMARY

func give(ui) -> void:
	retry = selected != 1
	step = Step.SELECT if retry else Step.SUCCESS
	if ui.story.effects and not retry:
		ui.sound.pet()

func draw(ui, cx: float, top: float, bottom: float) -> void:
	var cy := (top + bottom) / 2 - 19
	ui.box(ui.page, Rect2(cx - 334, top, 668, bottom - top - 38), ui.PAPER, 32, ui.HONEY, 8)
	var tag := Rect2(cx - 275, top - 35, 550, 70)
	ui.box(ui.page, tag, PLUM, 35, ui.HONEY, 5)
	ui.caption(ui.page, tag, "Пробная смена" if mode == Mode.GUIDE else "Громкость", 32, ui.PAPER, true)
	if mode == Mode.LEVELS:
		draw_levels(ui, cx, cy)
	else:
		draw_lesson(ui, cx, cy)
	ui.action_button(cx - 280, bottom, 560, "К книгам" if mode == Mode.GUIDE and step == Step.SUMMARY else "К меню", back, true)

func draw_lesson(ui, cx: float, cy: float) -> void:
	var title: String = ["Сначала уточните просьбу", "Выберите обложку", "Прочтите аннотацию", "Книга подошла!", "После смены"][step]
	ui.caption(ui.page, Rect2(cx - 307, cy - 273, 614, 60), title, 29, ui.TEAL, true)
	var body := Rect2(cx - 287, cy - 193, 574, 328)
	var text := ""
	match step:
		Step.REQUEST:
			text = "Рыжик впервые в роли читателя.\n\n«Хочу почитать про что-нибудь вкусное перед сном. Только у меня лапы в муке!»\n\nЭта встреча не тратит ход."
			ui.action_button(cx - 294, cy + 177, 588, "Что ты будешь печь?", change_step.bind(Step.SELECT))
		Step.SELECT:
			text = "«Я хочу сказку в стихах про лисёнка, который печёт пирог для луны»."
			if retry:
				text = "«Мне бы сказку про пирог для луны!» Попробуйте ещё раз. Звёзды за ошибки не снимают."
			body = Rect2(cx - 280, cy - 200, 560, 159)
			for i in 3:
				var book: Dictionary = ui.Catalog.BOOKS[BOOKS[i]]
				ui.draw_book(book, Vector2(cx - 302 + i * 206, cy - 12), false, inspect_book.bind(i), 0.96)
		Step.SUMMARY:
			text = ui.Catalog.BOOKS[BOOKS[selected]].summary + "\n\nРыжик ищет сказку про пирог для луны."
			ui.action_button(cx - 280, cy + 177, 560, "Выдать книгу", give.bind(ui))
		Step.SUCCESS:
			text = "«Мур! А последнюю строчку я прочту луне с подоконника».\n\nУ стойки за удачную рекомендацию вы получите звезду. Три читателя — и можно закрывать смену."
			ui.action_button(cx - 280, cy + 177, 560, "Что дальше?", change_step.bind(Step.NEXT))
		Step.NEXT:
			text = "За три звезды выберите украшение зала. Звёзды в копилке можно тратить на комнаты и мебель.\n\nВ меню есть «Тайна библиотеки». Начните с письма и загляните в дневник улик."
			ui.action_button(cx - 280, cy + 177, 560, "Повторить урок", show.bind(Mode.GUIDE))
	ui.caption(ui.page, body, text, 26, ui.INK)

func set_level(channel: int, value: int, ui) -> void:
	var s = ui.story
	if channel == 0:
		s.music = int(value != 0)
		if value:
			s.music_level = value
	else:
		s.effects = int(value != 0)
		if value:
			s.effects_level = value
			ui.sound.update(s)
			ui.sound.pluck(0, 1)

func draw_levels(ui, cx: float, cy: float) -> void:
	var s = ui.story
	for i in 2:
		var level: int = s.music * s.music_level if i == 0 else s.effects * s.effects_level
		var title := "Музыка" if i == 0 else "Звуки"
		var y := cy - 268 + 214 * i
		ui.caption(ui.page, Rect2(cx - 285, y, 570, 68), title + (" · %d %%" % (level * 20) if level else " · выкл"), 30, ui.INK, true)
		for n in 6:
			var rect := Rect2(cx - 298 + 100 * n, y + 78, 94, 103)
			var color: Color = PLUM if n == level else (ui.TEAL if n < level and n > 0 else Color("#edd2a6"))
			ui.box(ui.page, rect, color, 18, ui.HONEY, 4)
			ui.caption(ui.page, rect, str(n * 20), 26, ui.INK if n > level or (n == 0 and level) else ui.PAPER, true)
			ui.touch(ui.page, rect, title + " " + str(n * 20), set_level.bind(i, n, ui))
	ui.caption(ui.page, Rect2(cx - 283, cy + 150, 566, 125), "Ноль выключает звук. Кнопки в меню вернут последнюю громкость.", 25, ui.INK)
