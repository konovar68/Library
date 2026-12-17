extends RefCounted

const Tale = preload("res://mystery.gd")
const Phase = Tale.Phase
const Rooms = preload("res://rooms.gd")
const Workshop = preload("res://workshop.gd")
const HALLS = preload("res://assets/mystery.png")
const WORLDS = preload("res://assets/bookworlds.png")
const PLUM := Color("#4c315c")
const RUST := Color("#86382b")
const GOLD := Color("#ffcf72")
const ACTIONS := ["Вскрыть конверт", "Прочесть записку", "Послушать кита", "Осмотреть печати", "Взять билет", "Собрать имя"]
const NEXT := ["Спуститься по лестнице", "Войти в первую книгу", "Открыть книгу сада", "Сесть в трамвай", "Войти в тайный зал", "Прочесть последнюю строчку"]
enum Screen { COVER, CHAPTER, ARCHIVE, MEMORY }
var sequel := preload("res://afterword_panel.gd").new()
var journal := false
var opened := false
var screen := Screen.COVER
var memory := -1
var hint := false
var play_signal := false

func show() -> void:
	opened = true
	journal = false
	sequel.id = -1
	screen = Screen.COVER
	hint = false
	play_signal = false

func back() -> void:
	if journal:
		journal = false
		return
	if sequel.id >= 0:
		sequel.back()
		return
	match screen:
		Screen.COVER: opened = false
		Screen.MEMORY: screen = Screen.ARCHIVE
		_: show()

func resume(ui) -> void:
	var run: Tale = ui.story.mystery
	screen = Screen.CHAPTER
	play_signal = run.chapter == 2 and run.phase == Phase.LOCK
	if ui.story.effects:
		ui.sound.pages.play()

func replay(ui) -> void:
	ui.story.mystery.replay()
	resume(ui)

func open_journal() -> void:
	journal = true

func archive() -> void:
	screen = Screen.ARCHIVE

func recall(i: int, run: Tale) -> void:
	if run.has_ending(i):
		memory = i
		screen = Screen.MEMORY

func advance(ui) -> void:
	var run: Tale = ui.story.mystery
	run.advance()
	hint = false
	play_signal = run.chapter == 2 and run.phase == Phase.LOCK
	if ui.story.effects:
		if run.phase == Phase.FINISHED:
			ui.sound.bell.play()
		else:
			ui.sound.pages.play()

func choose(i: int, ui) -> void:
	ui.story.mystery.choose(i)
	if ui.story.effects:
		ui.sound.pet()

func try_key(i: int, ui) -> void:
	var run: Tale = ui.story.mystery
	hint = not run.press_key(i)
	if ui.story.effects and not hint:
		if run.phase != Phase.LOCK:
			ui.sound.bell.play()
		elif run.chapter == 2:
			ui.sound.pluck(0, 2 if i == 0 else 0)
		else:
			ui.sound.pluck(1, run.matched)

func listen() -> void:
	play_signal = true

func shortcut(ui, cx: float, top: float) -> void:
	var run: Tale = ui.story.mystery
	var rect := Rect2(cx + 8, top - 128, 326, 106)
	ui.box(ui.page, rect, PLUM, 28, ui.HONEY, 5)
	ui.caption(ui.page, Rect2(cx + 11, top - 124, 320, 49), "Тайна библиотеки", 25, ui.PAPER, true)
	var label := "Сюжет · глава %d/6  ›" % (run.chapter + 1)
	if run.phase == Phase.FINISHED:
		label = "Финалы · %d/3  ›" % run.ending_count()
	ui.caption(ui.page, Rect2(cx + 11, top - 75, 320, 46), label, 24, GOLD)
	ui.touch(ui.page, rect, Tale.TITLE, show)

static func illustration(scene: int) -> AtlasTexture:
	if scene <= 3:
		return Rooms.tile(HALLS, Vector2(scene % 2, floori(scene / 2.0)), Vector2(2, 2))
	var index := scene - 4
	return Rooms.tile(WORLDS, Vector2(index % 2, floori(index / 2.0)), Vector2(2, 3))

func stage(ui, w: float, desk: float) -> void:
	var run: Tale = ui.story.mystery
	var scene := 0
	if screen == Screen.CHAPTER:
		scene = [0, 2, 4, 5, 6, 3][run.chapter]
		if run.chapter == 0 and run.phase == Phase.RESULT:
			scene = 1
		elif run.phase == Phase.FINISHED:
			scene = 7 + Tale.ending(run.decisions)
	elif screen == Screen.ARCHIVE:
		scene = 3
	elif screen == Screen.MEMORY:
		scene = 7 + memory
	var art := sequel.art(sequel.id) if sequel.id >= 0 else illustration(scene)
	ui.picture(art, Rect2(0, 0, w, desk + 2))
	ui.page.add_child(ui.SeasonEffect.new(1, Rect2(0, 0, w, desk)))

func draw(ui, cx: float, top: float, bottom: float) -> void:
	var run: Tale = ui.story.mystery
	var cy := (top + bottom) / 2 - 19
	var title := Tale.TITLE
	if screen == Screen.ARCHIVE:
		title = "Все финалы · %d/3" % run.ending_count()
	elif screen == Screen.MEMORY:
		title = Tale.END_NAMES[memory]
	elif screen == Screen.CHAPTER:
		title = Tale.END_NAMES[Tale.ending(run.decisions)] if run.phase == Phase.FINISHED else Tale.TITLES[run.chapter]
	ui.box(ui.page, Rect2(cx - 334, top, 668, bottom - top - 38), ui.PAPER, 32, ui.HONEY, 8)
	var tag := Rect2(cx - 304, top - 35, 608, 70)
	ui.box(ui.page, tag, PLUM, 35, ui.HONEY, 5)
	if sequel.id >= 0:
		sequel.draw(ui, cx, cy, top, bottom)
		return
	if journal:
		draw_journal(ui, run, cx, cy, tag, bottom)
		return
	if screen in [Screen.COVER, Screen.CHAPTER]:
		var badge := Rect2(cx - 331, 52, 267, 89)
		ui.box(ui.page, badge, PLUM, 43, ui.HONEY, 5)
		ui.caption(ui.page, badge, "Дневник улик", 26, ui.PAPER, true)
		ui.touch(ui.page, badge, "Дневник улик", open_journal)
	ui.caption(ui.page, tag, title, 32, ui.PAPER, true)
	match screen:
		Screen.COVER: draw_cover(ui, run, cx, cy)
		Screen.ARCHIVE: draw_archive(ui, run, cx, cy)
		Screen.MEMORY: draw_ending(ui, run, memory, cx, cy)
		Screen.CHAPTER:
			if run.phase == Phase.FINISHED:
				draw_ending(ui, run, Tale.ending(run.decisions), cx, cy)
			else:
				draw_chapter(ui, run, cx, cy)
	var label := "К меню" if screen == Screen.COVER else ("К финалам" if screen == Screen.MEMORY else "К обложке")
	ui.action_button(cx - 285, bottom, 570, label, back, true)

func draw_cover(ui, run: Tale, cx: float, cy: float) -> void:
	var done := run.phase == Phase.FINISHED
	var header := "Кампания завершена" if done else "Глава %d из 6 · %s" % [run.chapter + 1, Tale.TITLES[run.chapter]]
	ui.caption(ui.page, Rect2(cx - 317, cy - 266, 634, 69), header, 25, ui.TEAL, true)
	var intro := "Рыжик нашёл письмо без марки. За старыми часами кто-то просит о помощи. Три книги хранят одно забытое имя."
	if done:
		intro = "Ваш финал — «%s». Пройдите историю снова и попробуйте сделать другой выбор. Открытые финалы сохранятся." % Tale.END_NAMES[Tale.ending(run.decisions)]
	elif run.chapter > 0 or run.phase != Phase.STORY:
		intro = "Закладка на месте. Возвращайтесь к тайне в любое время. Три решения в книжных мирах определят судьбу ласточки."
	ui.caption(ui.page, Rect2(cx - 280, cy - 192, 560, 211), intro, 28, ui.INK)
	draw_progress(ui, run, cx, cy + 56)
	var action := "Начать историю" if run.chapter == 0 and run.phase == Phase.STORY else "Продолжить историю"
	if done:
		action = "Пройти ещё раз"
	ui.action_button(cx - 281, cy + 99, 562, action, replay.bind(ui) if done else resume.bind(ui))
	ui.action_button(cx - 281, cy + 211, 562, "Финалы · %d/3" % run.ending_count(), archive, true)

func draw_progress(ui, run: Tale, cx: float, y: float) -> void:
	ui.box(ui.page, Rect2(cx - 202, y - 2, 404, 4), Color("#c49761"))
	for i in 6:
		var x := cx - 200 + i * 80
		var done := run.phase == Phase.FINISHED or i < run.chapter
		var color: Color = ui.TEAL if done else (PLUM if i == run.chapter else Color("#debc8b"))
		ui.box(ui.page, Rect2(x - 20, y - 20, 40, 40), color, 20, ui.HONEY)
		if done:
			ui.star(Vector2(x, y), 13)
		else:
			ui.caption(ui.page, Rect2(x - 20, y - 20, 40, 40), str(i + 1), 21, ui.PAPER if run.chapter == i else ui.INK, true)

func draw_chapter(ui, run: Tale, cx: float, cy: float) -> void:
	var status: String = ["История", "Загадка", "Ваш выбор", "Разгадка"][run.phase]
	if run.phase == Phase.RESULT and run.chapter in [2, 3, 4]:
		status = "Фрагмент · " + Tale.FRAGMENTS[run.chapter - 2]
	ui.caption(ui.page, Rect2(cx - 300, cy - 282, 600, 54), "Глава %d/6  ·  %s" % [run.chapter + 1, status], 27, ui.TEAL, true)
	if run.phase == Phase.LOCK:
		draw_lock(ui, run, cx, cy)
	elif run.phase == Phase.CHOICE:
		ui.caption(ui.page, Rect2(cx - 290, cy - 214, 580, 252), Tale.QUESTIONS[run.chapter - 2], 28, ui.INK)
		for i in 2:
			var option: String = Tale.OPTIONS[run.chapter - 2][i]
			ui.action_button(cx - 305, cy + 72 + 122 * i, 610, option, choose.bind(i, ui), i == 1)
	else:
		var story := run.phase == Phase.STORY
		var body := run.story_text() if story else run.result_text()
		ui.caption(ui.page, Rect2(cx - 290, cy - 207, 580, 311), body, 28, ui.INK)
		draw_progress(ui, run, cx, cy + 145)
		var action: String = ACTIONS[run.chapter] if story else NEXT[run.chapter]
		ui.action_button(cx - 305, cy + 200, 610, action, advance.bind(ui))

func draw_lock(ui, run: Tale, cx: float, cy: float) -> void:
	var id := run.chapter
	var code: Array = Tale.CODES[id]
	var keys: Array = Tale.KEYS[id]
	var text: String = Tale.HINTS[id] if hint else Tale.CLUES[id]
	ui.caption(ui.page, Rect2(cx - 293, cy - 223, 586, 124 if id == 2 else 219), text, 26, RUST if hint else ui.INK)
	var pitch := 480.0 / code.size()
	for i in code.size():
		var x := cx - 240 + pitch * (i + 0.5)
		var rect := Rect2(x - pitch * 0.46, cy + 9, pitch * 0.92, 63)
		var filled := i < run.matched
		ui.box(ui.page, rect, ui.TEAL if filled else Color("#efd3a7"), 17)
		var word: String = keys[code[i]] if filled else "·"
		if id == 2 and filled:
			word = "Выс." if code[i] == 0 else "Низ."
		ui.caption(ui.page, rect, word, 23 if id in [1, 3] else 27, ui.PAPER if filled else ui.INK, true)
	var step := 612.0 / keys.size()
	for i in keys.size():
		var rect := Rect2(cx - 306 + step * i + 6, cy + 107, step - 12, 168)
		ui.box(ui.page, rect, PLUM if i % 2 == 0 else ui.TEAL, 21, ui.HONEY, 5)
		var word: String = keys[i]
		var at := rect.get_center()
		match id:
			1: ui.ornament(Workshop.cover([1, 2, 0][i]), Rect2(at.x - 39, at.y - 72, 78, 105))
			2:
				if i == 0:
					ui.star(at - Vector2(0, 27), 41)
				else:
					ui.caption(ui.page, Rect2(at.x - 63, at.y - 75, 126, 91), "≈", 77, GOLD, true)
			3: ui.caption(ui.page, Rect2(at.x - 60, at.y - 74, 120, 84), ["✿", "●", "•", "♧"][i], 54, GOLD)
		if id in [1, 2, 3]:
			ui.caption(ui.page, Rect2(rect.position.x, at.y + 35, rect.size.x, 47), word, 25, ui.PAPER, true)
		else:
			ui.caption(ui.page, rect, word, 44, ui.PAPER, true)
		ui.touch(ui.page, rect, word, try_key.bind(i, ui))
	if id == 2:
		draw_signal(ui, cx, cy)

func draw_signal(ui, cx: float, cy: float) -> void:
	# При смене страницы прерываем проигрывание вместе с её анимацией.
	var button := Rect2(cx - 242, cy - 94, 484, 86)
	ui.box(ui.page, button, RUST, 38, ui.HONEY, 4)
	var label: Label = ui.caption(ui.page, button, "Повторить сигнал", 26, ui.PAPER, true)
	ui.touch(ui.page, button, "Повторить сигнал", listen)
	if not play_signal:
		return
	play_signal = false
	var tune = ui.page.create_tween()
	for key in Tale.CODES[2]:
		tune.tween_interval(0.35)
		tune.tween_callback(note.bind(label, key, ui))
		tune.tween_interval(0.52)
		tune.tween_callback(label.set_text.bind("·"))
	tune.tween_callback(label.set_text.bind("Повторить сигнал"))

func note(label: Label, key: int, ui) -> void:
	label.text = Tale.KEYS[2][key]
	if ui.story.effects:
		ui.sound.pluck(0, 2 if key == 0 else 0)

func draw_ending(ui, run: Tale, id: int, cx: float, cy: float) -> void:
	ui.caption(ui.page, Rect2(cx - 283, cy - 274, 566, 60), "Финал %d из 3" % (id + 1), 29, ui.TEAL, true)
	ui.caption(ui.page, Rect2(cx - 288, cy - 210, 576, 351), Tale.ENDINGS[id], 26, ui.INK)
	var progress = ui.story.afterword
	var title := "Снять картину" if progress.painting == id else "Повесить дома"
	for i in 2:
		var rect := Rect2(cx - 312 + 319 * i, cy + 187, 305, 96)
		var action: Callable = progress.display.bind(id, run.endings) if i == 0 else sequel.open.bind(id, ui)
		var label := title if i == 0 else "Послесловие"
		ui.box(ui.page, rect, PLUM if i == 0 else ui.TEAL, 43, ui.HONEY, 5)
		ui.caption(ui.page, rect, label, 26, ui.PAPER, true)
		ui.touch(ui.page, rect, label, action)

func draw_archive(ui, run: Tale, cx: float, cy: float) -> void:
	var progress = ui.story.afterword
	if progress.count() == 3:
		ui.action_button(cx - 280, cy - 273, 560, "В звёздную башню", sequel.open.bind(3, ui))
	else:
		var tip := "Три решения меняют последнюю страницу."
		if run.endings:
			tip = "Откройте финал · Послесловия %d/3" % progress.count()
		ui.caption(ui.page, Rect2(cx - 297, cy - 272, 594, 70), tip, 25, ui.INK)
	for i in Tale.END_NAMES.size():
		var y := cy - 163 + i * 158
		var rect := Rect2(cx - 303, y, 606, 151)
		if run.has_ending(i):
			ui.box(ui.page, rect, ui.TEAL, 16, ui.HONEY, 4)
			ui.picture(illustration(7 + i), Rect2(cx - 295, y + 9, 178, 133))
			ui.caption(ui.page, Rect2(cx - 110, y, 401, 151), Tale.END_NAMES[i] + ("  ★" if progress.solved(i) else "  ›"), 24, ui.PAPER, true)
			ui.touch(ui.page, rect, Tale.END_NAMES[i], recall.bind(i, run))
		else:
			ui.box(ui.page, rect, PLUM, 16, ui.HONEY, 4)
			ui.caption(ui.page, Rect2(cx - 284, y + 7, 568, 53), "Финал %d · Закрыт" % (i + 1), 25, GOLD, true)
			ui.caption(ui.page, Rect2(cx - 278, y + 61, 556, 85), Tale.END_HINTS[i], 24, ui.PAPER)

func draw_journal(ui, run: Tale, cx: float, cy: float, tag: Rect2, bottom: float) -> void:
	ui.caption(ui.page, tag, "Дневник улик · %d/6" % run.clue_count(), 30, ui.PAPER, true)
	for i in 6:
		var rect := Rect2(cx - 306, cy - 265 + 91 * i, 612, 84)
		var found := i < run.clue_count()
		ui.box(ui.page, rect, ui.TEAL if found else Color("#edd2a6"), 16)
		var line := run.journal_entry(i) if found else "Глава %d · Пока нет записи" % (i + 1)
		if i == run.chapter and not found:
			line = "Сейчас · " + Tale.TITLES[i]
		ui.caption(ui.page, rect.grow(-6), line, 25, ui.PAPER if found else ui.INK)
	ui.action_button(cx - 280, bottom, 560, "Закрыть дневник", back, true)
