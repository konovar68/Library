extends Control

const Catalog = preload("res://catalog.gd")
const WEEK = preload("res://assets/week.png")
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
var settings := false
var sound := preload("res://sound.gd").new()
var save_warning := ""
var arrival := Timer.new()
var quiet_line := ""
const PAUSES := [
	"Рыжик приоткрыл один глаз. Кажется, он услышал чьи-то шаги.",
	"За окном шуршат листья. На стойку ложится полоска солнечного света.",
	"Где-то между полками скрипнула половица. Кто же заглянет к нам?",
	"Рыжик прислушивается. У двери тихонько звякнул колокольчик.",
]

func _ready() -> void:
	if FileAccess.file_exists(save_path) and not story.restore(save_path):
		save_warning = "Не удалось прочитать сохранение"
	else:
		# Запомним порядок до первого нажатия, в том числе при переносе старой игры.
		persist()
	add_child(arrival)
	arrival.one_shot = true
	arrival.timeout.connect(render)
	add_child(sound)
	sound.update(story)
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
		sound.update(story, before.selected != story.selected or before.effects != story.effects)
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
	region.atlas = WEEK if index >= 5 else SHIFT
	if index >= 5:
		index -= 4
	var tile := region.atlas.get_size() / 2
	var origin := Vector2((index - 1) % 2, floori((index - 1) / 2.0)) * tile
	region.region = Rect2(origin, tile).grow(-3)
	region.filter_clip = true
	return region

func reaction(portrait: int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	if story.mood == Story.Mood.SURPRISED:
		texture.atlas = preload("res://assets/surprised.png")
	else:
		texture.atlas = preload("res://assets/disappointed.png")
	# В основных иллюстрациях слоты 3 и 4 заняты интерьером.
	var slot := portrait if portrait < 3 else portrait - 2
	var tile := texture.atlas.get_size() / Vector2(2, 3)
	var origin := Vector2(slot % 2, floori(slot / 2.0)) * tile
	texture.region = Rect2(origin, tile).grow(-3)
	texture.filter_clip = true
	return texture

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
	var ending := story.stage not in [Stage.REQUEST, Stage.THANKS]
	var room := story.stage in [Stage.HALL, Stage.MEMORY, Stage.GALLERY]
	var furnished := story.decor >= 0 or story.day > 1
	var scene: int = story.reader.portrait
	if story.stage == Stage.MORNING:
		scene = 0
	elif story.stage == Stage.FINAL:
		scene = 8
	elif room or (story.stage == Stage.SHOP and furnished):
		scene = 3 + story.item_index(1) % 2
	if settings and story.day > 1:
		scene = 3 + story.item_index(1) % 2
	var art := illustration(scene)
	if not settings:
		if not arrival.is_stopped():
			art = preload("res://assets/quiet.png")
		elif story.mood != Story.Mood.HAPPY:
			art = reaction(scene)
	picture(art, Rect2(0, 0, w, desk + 26))
	if scene in [3, 4]:
		draw_room(w, desk, story.day if story.decor >= 0 else story.day - 1)
	for i in ceili((h - desk) / 95):
		var y := desk + i * 95
		box(page, Rect2(0, y, w, 92), Color("#914f30") if i % 2 else Color("#84452b"))
		box(page, Rect2(0, y, w, 4), Color("#ae6339"))
		for j in 4:
			box(page, Rect2((i * 43 + j * 153) % 700, y + 15 + j * 19, 110 + j * 25, 3), Color("#1805001d"), 2)

	# Верхние счётчики оставляют центр свободным для выреза камеры.
	if story.stage != Stage.FINAL or settings:
		var display_day := 2 if story.stage in [Stage.MORNING, Stage.MEMORY] else story.day
		box(page, Rect2(20, 42, 187, 70), INK, 35, HONEY, 5)
		caption(page, Rect2(20, 42, 187, 70), "День %d/7" % display_day, 29, PAPER, true)
		box(page, Rect2(w - 148, 42, 122, 66), INK, 33, HONEY, 5)
		star(Vector2(w - 110, 75), 24)
		caption(page, Rect2(w - 88, 42, 48, 66), str(story.stars), 33, PAPER, true)

	if not settings:
		var menu_top := desk - 118 if story.stage == Stage.FINAL else 128.0
		box(page, Rect2(26, menu_top, 80, 80), INK, 40, HONEY, 4)
		for y in [25, 38, 51]:
			box(page, Rect2(46, menu_top + y, 40, 5), PAPER, 2)
		touch(page, Rect2(18, menu_top - 8, 96, 96), "Меню", toggle_menu)
	if not save_warning.is_empty():
		box(page, Rect2(center - 310, 120, 620, 60), INK, 18)
		caption(page, Rect2(center - 310, 120, 620, 60), save_warning, 26, PAPER)
	if settings:
		draw_menu(center, top, bottom)
		return
	if not arrival.is_stopped():
		draw_pause(center, top, bottom)
		return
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
	elif story.mood != Story.Mood.HAPPY:
		prompt = "Попробуйте другую книгу"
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
		action_button(center - 304, bottom, 608, next, finish_visit)
	elif reading:
		action_button(center - 320, bottom, 220, "Назад", deselect, true)
		action_button(center - 78, bottom, 398, "Выдать книгу", story.give)
	else:
		var question: String = "Вспомнить просьбу" if story.line == Story.Line.HINT else story.reader.question
		action_button(center - 318, bottom, 636, question, story.ask)

func finish_visit() -> void:
	story.advance()
	if story.stage == Stage.REQUEST:
		quiet_line = PAUSES.pick_random()
		arrival.start(randf_range(1.6, 3.8))

func draw_pause(cx: float, top: float, bottom: float) -> void:
	var cy := (top + bottom) / 2
	box(page, Rect2(cx - 329, top, 658, bottom - top - 40), PAPER, 32, HONEY, 8)
	caption(page, Rect2(cx - 290, cy - 216, 580, 76), "Минута тишины", 38, TEAL, true)
	caption(page, Rect2(cx - 273, cy - 126, 546, 156), quiet_line, 30, INK)
	caption(page, Rect2(cx - 280, cy + 61, 560, 66), "Выдано книг за смену · %d из 3" % story.issued, 27, INK, true)
	box(page, Rect2(cx - 199, cy + 169, 398, 12), Color("#e6cca2"), 6)
	var bar := box(page, Rect2(cx - 199, cy + 169, 398, 12), TEAL, 6)
	bar.scale.x = 1.0 - arrival.time_left / arrival.wait_time
	bar.create_tween().tween_property(bar, "scale:x", 1.0, arrival.time_left)
	action_button(cx - 290, bottom, 580, "Пропустить паузу", arrival.stop, true)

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
	var item: Dictionary = Catalog.DECOR[story.item_index(story.day)] if story.decor >= 0 else {}
	var heading := "Смена завершена"
	var note := "Три читателя нашли свои книги! Выберите один предмет для читального зала."
	if confirming_reset:
		heading = "Начать заново?"
		note = "Неделя начнётся с первого дня. Все украшения и подарки будут потеряны."
	elif story.stage == Stage.FINAL:
		heading = "Вечер чтений"
		note = "Костя читает, Тимур играет, а на стене плывёт кораблик Сони. Все шесть читателей снова вместе!"
	elif story.stage == Stage.GALLERY:
		heading = "Ваш зал"
		note = "Семь смен, семь покупок и один бумажный кораблик. Спасибо за эту неделю!"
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
	elif story.stage in [Stage.FINAL, Stage.GALLERY]:
		if story.stage == Stage.FINAL:
			caption(page, Rect2(cx - 292, cy - 137, 584, 76), "Неделя завершена", 37, TEAL, true)
			caption(page, Rect2(cx - 285, cy - 42, 570, 148), "Выдано книг — 21\nУкрашений в зале — 7\nА Рыжик проспал весь концерт.", 29, INK)
		else:
			draw_collection(cx, cy, Story.DAYS)
		var label := "В зал" if story.stage == Stage.FINAL else "На вечер"
		action_button(cx - 317, bottom, 300, label, story.toggle_hall)
		action_button(cx + 17, bottom, 300, "Заново", confirm_reset, true)
	elif story.stage == Stage.SHOP:
		draw_shop(cx, cy, bottom)
	elif story.stage == Stage.MEMORY:
		picture(preload("res://assets/boat.svg"), Rect2(cx - 111, cy - 148, 222, 111))
		caption(page, Rect2(cx - 300, cy - 12, 600, 112), item.name + " и кораблик Сони", 31, TEAL, true)
		action_button(cx - 317, bottom, 300, "К Соне", story.toggle_hall)
		action_button(cx + 17, bottom, 300, "К стойке", story.advance)
	elif story.stage == Stage.MORNING:
		picture(preload("res://assets/boat.svg"), Rect2(cx - 147, cy - 170, 294, 147))
		caption(page, Rect2(cx - 310, cy - 28, 620, 75), "Бумажный кораблик", 32, TEAL, true)
		caption(page, Rect2(cx - 281, cy + 47, 562, 125), "Подарок Сони останется в зале. Первая смена пройдена!", 28, INK)
		action_button(cx - 317, bottom, 300, "В зал", story.toggle_hall)
		action_button(cx + 17, bottom, 300, "К стойке", story.advance)
	else:
		caption(page, Rect2(cx - 290, cy - 161, 580, 68), "Книги за смену", 31, TEAL, true)
		for i in Catalog.READERS.size():
			var person := story.visit(i)
			var title: String = Catalog.BOOKS[person.answer].title.replace("\n", " ")
			caption(page, Rect2(cx - 300, cy - 88 + i * 58, 600, 58), "%s  ·  «%s»" % [person.name, title], 27, INK)
		caption(page, Rect2(cx - 300, cy + 98, 600, 66), "Покупка  ·  %s за 3 звезды" % item.name.to_lower(), 27, TEAL, true)
		action_button(cx - 306, bottom, 612, "На вечер чтений" if story.day == Story.DAYS else "На следующее утро", story.advance)

func draw_shop(cx: float, cy: float, bottom: float) -> void:
	for i in 2:
		var entry: Dictionary = Catalog.DECOR[(story.day - 1) * 2 + i]
		var x := cx - 303 + i * 311
		var rect := Rect2(x, cy - 169, 295, 270)
		var active := story.decor == i
		box(page, rect, TEAL if active else Color("#edd7ad"), 18, HONEY if active else Color("#d2ab75"), 4)
		if story.day == 1:
			picture(illustration(3 + i), Rect2(x + 10, cy - 159, 275, 183))
		else:
			box(page, Rect2(x + 10, cy - 159, 275, 183), Color("#5d3525"), 12)
			var art := Rect2(x + 72, cy - 155, 150, 170)
			ornament(entry.image, art)
		caption(page, Rect2(x, cy + 24, 295, 72), entry.name, 31, PAPER if active else INK, true)
		touch(page, rect, entry.name, story.preview.bind(i))
	caption(page, Rect2(cx - 300, cy + 113, 600, 65), "Стоимость  ·  %d звезды" % Story.PRICE, 29, INK, true)
	if story.decor == -1:
		caption(page, Rect2(cx - 320, bottom, 640, 96), "Нажмите, чтобы увидеть в зале", 28, PAPER, true)
		return
	var title: String = Catalog.DECOR[story.item_index(story.day)].name
	action_button(cx - 317, bottom, 634, "Купить · " + title, story.buy)

func ornament(texture: Texture2D, rect: Rect2) -> void:
	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_SCALE
	image.position = rect.position
	image.size = rect.size
	image.mouse_filter = MOUSE_FILTER_IGNORE
	page.add_child(image)

func draw_room(w: float, desk: float, count: int) -> void:
	var base := desk * 0.94
	var width := minf(w, 720)
	var slots := [
		Rect2(0.06, 0.65, 0.19, 0.36), Rect2(0.77, 0.29, 0.17, 0.29),
		Rect2(0, 0, 1, 0.70), Rect2(0.16, 0.25, 0.15, 0.37),
		Rect2(0.77, 0.68, 0.19, 0.32), Rect2(0.26, 0.88, 0.48, 0.22),
	]
	for number in range(2, count + 1):
		var slot: Rect2 = slots[number - 2]
		var scale_to := Vector2(width, base)
		var rect := Rect2(slot.position * scale_to + Vector2((w - width) / 2, 0), slot.size * scale_to)
		if number == 5:
			box(page, Rect2(rect.get_center().x - 1, 0, 2, rect.position.y + 2), Color("#e0ae61"))
		ornament(Catalog.DECOR[story.item_index(number)].image, rect)

func draw_collection(cx: float, cy: float, count: int) -> void:
	var items := PackedStringArray()
	for number in range(1, count + 1):
		items.append(Catalog.DECOR[story.item_index(number)].name)
	caption(page, Rect2(cx - 287, cy - 156, 574, 70), "Читальный зал", 32, TEAL, true)
	var summary := "  ·  ".join(items) if count else "После смены выберите первое украшение за три звезды."
	caption(page, Rect2(cx - 270, cy - 80, 540, 173), summary, 28, INK)
	if count > 0 and (story.day > 1 or story.stage in [Stage.MORNING, Stage.MEMORY]):
		picture(preload("res://assets/boat.svg"), Rect2(cx - 58, cy + 89, 116, 58))

func draw_menu(cx: float, top: float, bottom: float) -> void:
	box(page, Rect2(cx - 334, top, 668, bottom - top - 38), PAPER, 32, HONEY, 8)
	caption(page, Rect2(cx - 295, top + 18, 590, 75), "Настройки звука", 36, INK, true)
	for i in 2:
		var enabled := story.music if i == 0 else story.effects
		var text := ("Музыка" if i == 0 else "Страницы") + (" · вкл" if enabled else " · выкл")
		action_button(cx - 285, top + 105 + i * 112, 570, text, toggle_sound.bind(i), not enabled)
	var owned := story.day - 1 + int(story.stage not in [Stage.REQUEST, Stage.THANKS, Stage.SHOP])
	draw_collection(cx, (top + 321 + bottom - 38) / 2, owned)
	action_button(cx - 285, bottom, 570, "Продолжить", toggle_menu)

func toggle_menu() -> void:
	settings = not settings

func toggle_sound(index: int) -> void:
	if index == 0:
		story.music = 1 - story.music
	else:
		story.effects = 1 - story.effects

func confirm_reset() -> void:
	confirming_reset = true

func cancel_reset() -> void:
	confirming_reset = false

func restart() -> void:
	confirming_reset = false
	var previous := story
	story = Story.new()
	story.music = previous.music
	story.effects = previous.effects

func deselect() -> void:
	story.selected = -1

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if settings:
			toggle_menu()
		elif confirming_reset:
			cancel_reset()
		elif story.stage in [Stage.MEMORY, Stage.GALLERY]:
			story.toggle_hall()
			persist()
		elif story.selected >= 0:
			deselect()
			sound.update(story, true)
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
