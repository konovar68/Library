extends Control

const Story = preload("res://story.gd")
const SERIF = preload("res://assets/DejaVuSerif-Bold.ttf")
const INK := Color("#4b2a1e")
const PAPER := Color("#fff1d2")
const HONEY := Color("#ffd681")
const TEAL := Color("#205b52")
var story := Story.new()
var page: Control

func _ready() -> void:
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
		var was_complete: bool = story.completed
		action.call()
		render()
		if not was_complete and story.completed:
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
	var background := TextureRect.new()
	background.texture = preload("res://assets/sonya.png")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.size = Vector2(w, desk + 26)
	page.add_child(background)
	for i in ceili((h - desk) / 95):
		var y := desk + i * 95
		box(page, Rect2(0, y, w, 92), Color("#914f30") if i % 2 else Color("#84452b"))
		box(page, Rect2(0, y, w, 4), Color("#ae6339"))
		for j in 4:
			box(page, Rect2((i * 43 + j * 153) % 700, y + 15 + j * 19, 110 + j * 25, 3), Color("#1805001d"), 2)

	# Верхние счётчики оставляют центр свободным для выреза камеры.
	box(page, Rect2(26, 42, 168, 66), INK, 33, HONEY, 5)
	caption(page, Rect2(26, 42, 168, 66), "День 1", 31, PAPER, true)
	box(page, Rect2(w - 148, 42, 122, 66), INK, 33, HONEY, 5)
	star(Vector2(w - 110, 75), 24)
	caption(page, Rect2(w - 88, 42, 48, 66), str(int(story.completed)), 33, PAPER, true)

	var reading := story.selected >= 0
	var speaker := "Соня"
	var speech: String = story.speech
	if reading:
		var book: Dictionary = Story.BOOKS[story.selected]
		speaker = book.title.replace("\n", " ")
		speech = book.summary
	box(page, Rect2(center - 335, top, 670, card_h), PAPER, 32, Color("#efbb78"), 9)
	box(page, Rect2(center - 322, top + 13, 644, card_h - 26), Color.TRANSPARENT, 24, Color("#efd2a3"))
	var tag_width := maxf(174, SERIF.get_string_size(speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 80)
	box(page, Rect2(center - tag_width / 2, top - 36, tag_width, 68), TEAL, 32, HONEY, 4)
	caption(page, Rect2(center - tag_width / 2, top - 36, tag_width, 68), speaker, 32, PAPER, true)
	var message := caption(page, Rect2(center - 300, top + 33, 600, card_h - 58), speech, 29, INK)
	message.name = "Speech"

	var prompt := "Выберите книгу"
	if reading:
		prompt = "Выдать или выбрать другую?"
	elif story.completed:
		prompt = "Книга выдана  ·  +1 звезда"
	var instruction := caption(page, Rect2(0, top + card_h, w, 68), prompt, 27, PAPER, true)
	instruction.name = "Instruction"
	for i in Story.BOOKS.size():
		var chosen: bool = story.selected == i or (story.completed and Story.BOOKS[i].fits)
		var x := center + (i - 1) * 224 - 100
		draw_book(i, Vector2(x, shelf - 281 - (13 if chosen else 0)), chosen)
	box(page, Rect2(0, shelf, w, 40), Color("#502a20"), 0, Color.TRANSPARENT, 10)
	box(page, Rect2(0, shelf, w, 28), Color("#b86534"))
	box(page, Rect2(0, shelf, w, 8), Color("#e09854"))
	box(page, Rect2(0, shelf + 19, w, 3), Color("#914b2c"))

	if story.completed:
		action_button(center - 280, bottom, 560, "Сыграть ещё раз", restart)
	elif reading:
		action_button(center - 320, bottom, 220, "Назад", deselect, true)
		action_button(center - 78, bottom, 398, "Выдать книгу", story.give)
	elif story.asked:
		action_button(center - 280, bottom, 560, "Вспомнить просьбу" if story.speech == Story.HINT else "Куда хочется поехать?", recall)
	else:
		action_button(center - 318, bottom, 636, Story.QUESTION, story.ask)

func draw_book(index: int, pos: Vector2, chosen: bool) -> void:
	var book: Dictionary = Story.BOOKS[index]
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
	if not story.completed:
		touch(base, Rect2(Vector2.ZERO, rect.size), book.title, story.choose.bind(index))

func action_button(x: float, y: float, width: float, value: String, action: Callable, secondary := false) -> void:
	var rect := Rect2(x, y, width, 96)
	box(page, rect, PAPER if secondary else TEAL, 46, HONEY, 7)
	caption(page, rect, value, 30, INK if secondary else PAPER, true)
	touch(page, rect, value, action)

func restart() -> void:
	story = Story.new()

func deselect() -> void:
	story.selected = -1

func recall() -> void:
	story.speech = Story.REQUEST if story.speech == Story.HINT else Story.HINT

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if story.selected >= 0:
			deselect()
			render()
		else:
			get_tree().quit()

func celebrate() -> void:
	var reward := star(Vector2(size.x * 0.5, size.y * 0.64), 56)
	var tween := reward.create_tween().set_parallel()
	tween.tween_property(reward, "position", Vector2(size.x - 110, 75), 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(reward, "rotation", TAU, 0.75)
	tween.tween_property(reward, "scale", Vector2.ONE * 0.43, 0.75)
	tween.chain().tween_callback(reward.queue_free)
