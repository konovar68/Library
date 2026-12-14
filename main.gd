extends Control

const Catalog = preload("res://catalog.gd")
const SHIFT = preload("res://assets/shift.png")
const Story = preload("res://story.gd")
const Stage = Story.Stage
const SERIF = preload("res://assets/DejaVuSerif-Bold.ttf")
const INK := Color("#4b2a1e")
const PAPER := Color("#fff1d2")
const HONEY := Color("#ffd681")
const TEAL := Color("#205b52")
var story := Story.new()
var page: Control
var save_path := "user://shift.cfg"
var confirming_reset := false
var save_warning := ""

func _ready() -> void:
	if FileAccess.file_exists(save_path) and not story.restore(save_path):
		save_warning = "Не удалось прочитать сохранение"
	resized.connect(render)
	render()

func box(parent: Control, rect: Rect2, color: Color, radius := 0, border := Color.TRANSPARENT, shadow := 0) -> Panel:
	var panel := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	if border.a > 0:
		style.set_border_width_all(3)
		style.border_color = border
	if shadow > 0:
		style.shadow_color = Color(0.13, 0.045, 0.015, 0.45)
		style.shadow_size = shadow
		style.shadow_offset = Vector2(0, shadow)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	return panel

func caption(parent: Control, rect: Rect2, value: String, points: int, color: Color, serif := false) -> Label:
	var label := Label.new()
	if serif:
		label.add_theme_font_override("font", SERIF)
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	label.position = rect.position
	label.size = rect.size
	label.text = value
	return label

func touch(parent: Control, rect: Rect2, title: String, action: Callable) -> void:
	var button := Button.new()
	button.flat = true
	button.accessibility_name = title
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	parent.add_child(button)
	button.position = rect.position
	button.size = rect.size
	button.pressed.connect(func():
		var before := story.snapshot()
		action.call()
		if before != story.snapshot():
			persist()
		render()
		if before.stage == Stage.REQUEST and story.stage == Stage.THANKS:
			celebrate()
	)
	for state in ["hover", "pressed", "hover_pressed"]:
		var overlay := StyleBoxFlat.new()
		overlay.bg_color = Color(1, 0.9, 0.65, 0.13 if state == "hover" else 0.3)
		overlay.set_corner_radius_all(16)
		button.add_theme_stylebox_override(state, overlay)

func star(at: Vector2, radius: float) -> Polygon2D:
	var shape := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 10:
		points.append(Vector2.UP.rotated(i * PI / 5) * radius * (1 if i % 2 == 0 else 0.54))
	shape.polygon = points
	shape.position = at
	shape.color = Color("#ffc44d")
	page.add_child(shape)
	return shape

func persist() -> void:
	save_warning = "" if story.save(save_path) == OK else "Не удалось сохранить игру"

func illustration(index: int) -> Texture2D:
	if index == 0:
		return preload("res://assets/sonya.png")
	var region := AtlasTexture.new()
	region.atlas = SHIFT
	var tile := SHIFT.get_size() / 2
	var origin := Vector2((index - 1) % 2, floori((index - 1) / 2.0)) * tile
	region.region = Rect2(origin, tile).grow(-3)
	region.filter_clip = true
	return region

func picture(texture: Texture2D, rect: Rect2) -> void:
	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.position = rect.position
	image.size = rect.size
	image.mouse_filter = MOUSE_FILTER_IGNORE
	page.add_child(image)

func render() -> void:
	if page:
		remove_child(page)
		page.queue_free()
	page = Control.new()
	add_child(page)
	page.size = size
	var w := size.x
	var h := size.y
	var center := w / 2
	var extra := h - 1280
	var desk := 437 + extra * 0.62
	var bottom := h - 146 - extra * 0.06
	var shelf := bottom - 113 - extra * 0.03
	var top := desk + 12
	var gap := shelf - top - 298
	var card_h := gap - 76

	box(page, Rect2(0, 0, w, h), Color("#703b27"))
	var ending := story.stage in [Stage.SHOP, Stage.HALL, Stage.MORNING, Stage.MEMORY]
	var scene := story.visitor
	if story.stage == Stage.MORNING:
		scene = 0
	elif ending and story.decor >= 0:
		scene = 3 + story.decor
	picture(illustration(scene), Rect2(0, 0, w, desk + 26))
	for i in ceili((h - desk) / 95):
		var y := desk + i * 95
		box(page, Rect2(0, y, w, 92), Color("#914f30") if i % 2 else Color("#84452b"))
		box(page, Rect2(0, y, w, 4), Color("#ae6339"))
		for j in 4:
			box(page, Rect2((i * 43 + j * 153) % 700, y + 15 + j * 19, 110 + j * 25, 3), Color("#1805001d"), 2)

	# Верхние счётчики оставляют центр свободным для выреза камеры.
	box(page, Rect2(26, 42, 168, 66), INK, 33, HONEY, 5)
	caption(page, Rect2(26, 42, 168, 66), "День 2" if story.stage in [Stage.MORNING, Stage.MEMORY] else "День 1", 31, PAPER, true)
	box(page, Rect2(w - 148, 42, 122, 66), INK, 33, HONEY, 5)
	star(Vector2(w - 110, 75), 24)
	caption(page, Rect2(w - 88, 42, 48, 66), str(story.stars), 33, PAPER, true)

	if not save_warning.is_empty():
		box(page, Rect2(center - 310, 120, 620, 60), INK, 18)
		caption(page, Rect2(center - 310, 120, 620, 60), save_warning, 26, PAPER)
	if ending:
		draw_ending(center, top, bottom)
		return

	var reading := story.selected >= 0
	var speaker: String = story.reader.name
	var speech: String = story.speech
	if reading:
		var book: Dictionary = story.book(story.selected)
		speaker = book.title.replace("\n", " ")
		speech = book.summary
	box(page, Rect2(center - 335, top, 670, card_h), PAPER, 32, Color("#efbb78"), 9)
	box(page, Rect2(center - 322, top + 13, 644, card_h - 26), Color.TRANSPARENT, 24, Color("#efd2a3"))
	var tag_width := maxf(174, SERIF.get_string_size(speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 80)
	box(page, Rect2(center - tag_width / 2, top - 36, tag_width, 68), TEAL, 32, HONEY, 4)
	caption(page, Rect2(center - tag_width / 2, top - 36, tag_width, 68), speaker, 32, PAPER, true)
	var message := caption(page, Rect2(center - 300, top + 33, 600, card_h - 58), speech, 29, INK)
	message.name = "Speech"

	var prompt := "Читатель %d из %d  ·  Выберите книгу" % [story.visitor + 1, Catalog.READERS.size()]
	if reading:
		prompt = "Выдать или выбрать другую?"
	elif story.stage == Stage.THANKS:
		prompt = "Книга выдана  ·  +1 звезда"
	var instruction := caption(page, Rect2(0, top + card_h, w, 68), prompt, 27, PAPER, true)
	instruction.name = "Instruction"
	for i in range(story.reader.options.size()):
		var chosen: bool = story.selected == i or (story.stage == Stage.THANKS and story.last_try == i)
		var x := center + (i - 1) * 224 - 100
		draw_book(i, Vector2(x, shelf - 281 - (13 if chosen else 0)), chosen)
	box(page, Rect2(0, shelf, w, 40), Color("#502a20"), 0, Color.TRANSPARENT, 10)
	box(page, Rect2(0, shelf, w, 28), Color("#b86534"))
	box(page, Rect2(0, shelf, w, 8), Color("#e09854"))
	box(page, Rect2(0, shelf + 19, w, 3), Color("#914b2c"))

	if story.stage == Stage.THANKS:
		var next := "Итоги смены" if story.issued == Catalog.READERS.size() else "Следующий читатель"
		action_button(center - 304, bottom, 608, next, story.advance)
	elif reading:
		action_button(center - 320, bottom, 220, "Назад", deselect, true)
		action_button(center - 78, bottom, 398, "Выдать книгу", story.give)
	else:
		var question: String = "Вспомнить просьбу" if story.line == Story.Line.HINT else story.reader.question
		action_button(center - 318, bottom, 636, question, story.ask)

func draw_book(index: int, pos: Vector2, chosen: bool) -> void:
	var book: Dictionary = story.book(index)
	var rect := Rect2(pos, Vector2(200, 278))
	var base := box(page, rect, Color("#422523"), 10, Color.TRANSPARENT, 8)
	if chosen:
		box(base, Rect2(-7, -7, 214, 295), HONEY, 14)
	box(base, Rect2(2, 8, 198, 278), Color("#f1cf94"), 8, INK)
	var cover := TextureRect.new()
	cover.texture = book.cover
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.size = rect.size
	base.add_child(cover)
	var title := caption(base, Rect2(20, 42, 168, 63), book.title, 22, Color("#fff4d5"), true)
	title.add_theme_constant_override("line_spacing", 0)
	if story.stage == Stage.REQUEST:
		touch(base, Rect2(Vector2.ZERO, rect.size), book.title, story.choose.bind(index))

func action_button(x: float, y: float, width: float, value: String, action: Callable, secondary := false) -> void:
	var rect := Rect2(x, y, width, 96)
	box(page, rect, PAPER if secondary else TEAL, 46, HONEY, 7)
	caption(page, rect, value, 30, INK if secondary else PAPER, true)
	touch(page, rect, value, action)

func draw_ending(cx: float, top: float, bottom: float) -> void:
	var item: Dictionary = Catalog.DECOR[story.decor] if story.decor >= 0 else {}
	var heading := "Смена завершена"
	var note := "Три читателя нашли свои книги! Выберите один предмет для читального зала."
	if confirming_reset:
		heading = "Начать заново?"
		note = "Смена начнётся с первого читателя. Украшение и подарок Сони будут удалены."
	elif story.stage in [Stage.HALL, Stage.MEMORY]:
		heading = "Читальный зал"
		note = item.note
	elif story.stage == Stage.MORNING:
		heading = "Соня"
		note = "Мы прочли две истории! Дедушка научил меня складывать кораблики. Этот — для вас!"

	box(page, Rect2(cx - 334, top, 668, bottom - top - 38), PAPER, 32, HONEY, 8)
	box(page, Rect2(cx - 244, top - 37, 488, 76), TEAL, 38, HONEY, 4)
	caption(page, Rect2(cx - 244, top - 37, 488, 76), heading, 34, PAPER, true)
	caption(page, Rect2(cx - 298, top + 50, 596, 150), note, 29, INK)
	var area_top := top + 218
	var area_bottom := bottom - 65
	var cy := (area_top + area_bottom) / 2
	if confirming_reset:
		picture(preload("res://assets/boat.svg"), Rect2(cx - 132, cy - 66, 264, 132))
		action_button(cx + 14, bottom, 304, "Отмена", cancel_reset)
		action_button(cx - 318, bottom, 304, "Заново", restart, true)
	elif story.stage == Stage.SHOP:
		draw_shop(cx, cy, bottom)
	elif story.stage == Stage.MEMORY:
		picture(preload("res://assets/boat.svg"), Rect2(cx - 111, cy - 148, 222, 111))
		caption(page, Rect2(cx - 300, cy - 12, 600, 112), item.name + " и кораблик Сони", 31, TEAL, true)
		action_button(cx - 317, bottom, 300, "К Соне", story.toggle_hall)
		action_button(cx + 17, bottom, 300, "Заново", confirm_reset, true)
	elif story.stage == Stage.MORNING:
		picture(preload("res://assets/boat.svg"), Rect2(cx - 147, cy - 170, 294, 147))
		caption(page, Rect2(cx - 310, cy - 28, 620, 75), "Бумажный кораблик", 32, TEAL, true)
		caption(page, Rect2(cx - 281, cy + 47, 562, 125), "Подарок Сони останется в зале. Первая смена пройдена!", 28, INK)
		action_button(cx - 317, bottom, 300, "В зал", story.toggle_hall)
		action_button(cx + 17, bottom, 300, "Заново", confirm_reset, true)
	else:
		caption(page, Rect2(cx - 290, cy - 161, 580, 68), "Книги за смену", 31, TEAL, true)
		for i in Catalog.READERS.size():
			var person: Dictionary = Catalog.READERS[i]
			var title: String = Catalog.BOOKS[person.answer].title.replace("\n", " ")
			caption(page, Rect2(cx - 300, cy - 88 + i * 58, 600, 58), "%s  ·  «%s»" % [person.name, title], 27, INK)
		caption(page, Rect2(cx - 300, cy + 98, 600, 66), "Покупка  ·  %s за 3 звезды" % item.name.to_lower(), 27, TEAL, true)
		action_button(cx - 306, bottom, 612, "На следующее утро", story.advance)

func draw_shop(cx: float, cy: float, bottom: float) -> void:
	for i in Catalog.DECOR.size():
		var entry: Dictionary = Catalog.DECOR[i]
		var x := cx - 303 + i * 311
		var rect := Rect2(x, cy - 169, 295, 270)
		var active := story.decor == i
		box(page, rect, TEAL if active else Color("#edd7ad"), 18, HONEY if active else Color("#d2ab75"), 4)
		picture(illustration(3 + i), Rect2(x + 10, cy - 159, 275, 183))
		caption(page, Rect2(x, cy + 24, 295, 72), entry.name, 31, PAPER if active else INK, true)
		touch(page, rect, entry.name, story.preview.bind(i))
	caption(page, Rect2(cx - 300, cy + 113, 600, 65), "Стоимость  ·  %d звезды" % Story.PRICE, 29, INK, true)
	if story.decor == -1:
		caption(page, Rect2(cx - 320, bottom, 640, 96), "Нажмите, чтобы увидеть в зале", 28, PAPER, true)
		return
	var title: String = Catalog.DECOR[story.decor].name.to_lower()
	action_button(cx - 317, bottom, 634, "Купить " + title, story.buy)

func confirm_reset() -> void:
	confirming_reset = true

func cancel_reset() -> void:
	confirming_reset = false

func restart() -> void:
	confirming_reset = false
	story = Story.new()

func deselect() -> void:
	story.selected = -1

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if confirming_reset:
			cancel_reset()
		elif story.stage == Stage.MEMORY:
			story.toggle_hall()
			persist()
		elif story.selected >= 0:
			deselect()
			persist()
		else:
			get_tree().quit()
		render()

func celebrate() -> void:
	var reward := star(Vector2(size.x * 0.5, size.y * 0.64), 56)
	var tween := reward.create_tween().set_parallel()
	tween.tween_property(reward, "position", Vector2(size.x - 110, 75), 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(reward, "rotation", TAU, 0.75)
	tween.tween_property(reward, "scale", Vector2.ONE * 0.43, 0.75)
	tween.chain().tween_callback(reward.queue_free)
