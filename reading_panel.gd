extends RefCounted

const Readings = preload("res://readings.gd")
const Night = preload("res://night.gd")
const DESK = preload("res://assets/moon_desk.png")
const CAST = preload("res://assets/story_guests.png")
const SHINE = preload("res://season_effect.gd")
const ROSE := Color("#85394b")

var opened := false
var first := -1
var second := -1
var chapter := -1
var ending := -1
var epilogue := 0

func show() -> void:
	opened = true
	first = -1
	second = -1
	chapter = -1
	ending = -1
	epilogue = 0

func invite(id: int) -> void:
	if first < 0 or first == id:
		first = -1 if first == id else id
	else:
		second = id
		chapter = Readings.pair(first, second)

func read(story, which: int) -> void:
	if story.record_reading(chapter, which):
		ending = which

func open_book(ui) -> void:
	epilogue = 1
	if ui.story.effects and Readings.count(ui.story.readings) == Readings.TALES.size():
		ui.sound.pet()

func toggle_page() -> void:
	epilogue = 2 if epilogue == 1 else 1

func close_book() -> void:
	epilogue = 0

func back() -> void:
	if epilogue:
		epilogue -= 1
	elif ending >= 0:
		ending = -1
	elif second >= 0:
		second = -1
		chapter = -1
	elif first >= 0:
		first = -1
	else:
		opened = false

static func sprite(id: int) -> AtlasTexture:
	# Высота рядов различается. Обрезаем прозрачные поля до соседних фигур.
	var row := floori(id / 3.0)
	var rect := Rect2([3, 420, 829][id % 3], [0, 421, 803][row],
		[409, 398, 423][id % 3], [409, 374, 444][row])
	var art := AtlasTexture.new()
	art.atlas = CAST
	art.region = rect
	art.filter_clip = true
	return art

func stage(ui, w: float, desk: float) -> void:
	var cx := w / 2
	var h := maxf(desk + 16, w / DESK.get_size().aspect())
	var width := h * DESK.get_size().aspect()
	var bottom := desk + 16
	var edge := bottom - h * 0.18
	var frame := Rect2(cx - width / 2, bottom - h, width, h)
	ui.picture(DESK, frame)
	var left := first
	var right := second
	if epilogue:
		left = 7 if Readings.count(ui.story.readings) == Readings.TALES.size() else 8
		right = -1
	var side := minf(319, desk * 0.72)
	if left >= 0:
		if right < 0:
			ui.ornament(sprite(left), Rect2(cx - side / 2, edge - side + 16, side, side))
		else:
			ui.ornament(sprite(left), Rect2(cx - side, edge - side + 16, side, side))
			ui.ornament(sprite(right), Rect2(cx, edge - side + 16, side, side))
	else:
		ui.ornament(sprite(8), Rect2(cx - side * 0.43, edge - side * 0.86, side * 0.86, side * 0.86))
	# Возвращаем передний план стола поверх лапок у раскрытой книги.
	var book := AtlasTexture.new()
	book.atlas = DESK
	book.region = Rect2(0, DESK.get_height() * 0.82, DESK.get_width(), DESK.get_height() * 0.18)
	ui.picture(book, Rect2(frame.position.x, edge, width, bottom - edge))
	ui.page.add_child(SHINE.new(1, Rect2(0, 0, w, desk)))

func draw(ui, cx: float, top: float, bottom: float) -> void:
	var cy := (top + bottom) / 2 - 19
	var bits: int = ui.story.readings
	var title := "Ночные чтения"
	if epilogue:
		title = "Лунная книга"
	elif chapter >= 0:
		title = Readings.TALES[chapter][2]
	ui.box(ui.page, Rect2(cx - 334, top, 668, bottom - top - 38), ui.PAPER, 32, ui.HONEY, 8)
	var tag := Rect2(cx - 305, top - 35, 610, 72)
	ui.box(ui.page, tag, ui.VIOLET, 36, ui.HONEY, 5)
	ui.caption(ui.page, tag, title, 30, ui.PAPER, true)
	if epilogue:
		draw_epilogue(ui, cx, cy, bits)
		if Readings.endings(bits) == Readings.TALES.size() * 2:
			ui.action_button(cx - 318, bottom, 310, "К гостям", close_book, true)
			ui.action_button(cx + 8, bottom, 310, "Дальше" if epilogue == 1 else "К началу", toggle_page)
		else:
			ui.action_button(cx - 285, bottom, 570, "К гостям", close_book, true)
	elif chapter >= 0:
		draw_story(ui, cx, cy, bottom, bits)
	else:
		draw_guests(ui, cx, cy, bits)
		ui.action_button(cx - 285, bottom, 570, "К альбому" if first < 0 else "Отменить выбор", back, true)

func draw_guests(ui, cx: float, cy: float, bits: int) -> void:
	var prompt := "Пригласите двух гостей на чтение"
	if first >= 0:
		prompt = "С кем будет читать " + Night.GUESTS[first].name + "?"
	ui.caption(ui.page, Rect2(cx - 312, cy - 266, 624, 64), prompt, 28, ui.VIOLET, true)
	var pairs := Readings.count(bits)
	for i in 8:
		var x := cx - 305 + (i % 4) * 155
		var y := cy - 191 + floori(i / 4.0) * 197
		var rect := Rect2(x, y, 145, 184)
		var book := i == 7
		var label: String = "Книга" if book else Night.GUESTS[i].name
		var tint: Color = ROSE if book or i == first else ui.VIOLET
		var progress := "%d/21" % pairs
		if not book:
			if i == first:
				progress = "Выбран"
			elif first < 0:
				progress = "%d/6" % Readings.count(bits, i)
			else:
				var seen := Readings.seen(bits, Readings.pair(first, i))
				progress = ["Новая", "1/2", "1/2", "2/2"][seen]
				if seen == 3:
					tint = ui.TEAL
		ui.box(ui.page, rect, tint, 15, ui.HONEY, 3)
		ui.ornament(sprite(i if not book else 8), Rect2(x + 10, y + 6, 125, 99))
		ui.caption(ui.page, Rect2(x, y + 104, 145, 38), label, 23, ui.PAPER, true)
		ui.caption(ui.page, Rect2(x, y + 143, 145, 35), progress, 22, ui.HONEY, true)
		if book:
			ui.touch(ui.page, rect, "Лунная книга", open_book.bind(ui))
		else:
			ui.touch(ui.page, rect, label, invite.bind(i))
	var status := "Встречи · %d/21     Концовки · %d/42" % [pairs, Readings.endings(bits)]
	if pairs == Readings.TALES.size():
		status = "Рыжик ждёт в Лунной книге!  ·  %d/42" % Readings.endings(bits)
	ui.caption(ui.page, Rect2(cx - 311, cy + 207, 622, 84), status, 26, ui.TEAL, true)

func draw_story(ui, cx: float, cy: float, bottom: float, bits: int) -> void:
	var tale: Array = Readings.TALES[chapter]
	var names: String = Night.GUESTS[first].name + " и " + Night.GUESTS[second].name
	ui.caption(ui.page, Rect2(cx - 300, cy - 265, 600, 58), names, 31, ROSE, true)
	if ending < 0:
		ui.caption(ui.page, Rect2(cx - 297, cy - 204, 594, 188), tale[3], 29, ui.INK)
		ui.caption(ui.page, Rect2(cx - 310, cy - 9, 620, 55), "Как продолжим главу?", 26, ui.TEAL, true)
		for i in 2:
			var y := cy + 61 + i * 115
			var known := (Readings.seen(bits, chapter) & (1 << i)) != 0
			ui.action_button(cx - 303, y, 606, tale[4 + i][0], read.bind(ui.story, i), known)
			if known:
				ui.star(Vector2(cx - 281, y + 17), 18)
		ui.action_button(cx - 285, bottom, 570, "Сменить гостя", back, true)
	else:
		ui.caption(ui.page, Rect2(cx - 299, cy - 193, 598, 80), tale[4 + ending][0], 26, ui.TEAL, true)
		ui.caption(ui.page, Rect2(cx - 283, cy - 103, 566, 247), tale[4 + ending][1], 30, ui.INK)
		ui.star(Vector2(cx, cy + 182), 26)
		var both := Readings.seen(bits, chapter) == 3
		var status := "Обе концовки открыты" if both else "В книге есть ещё одна концовка"
		ui.caption(ui.page, Rect2(cx - 307, cy + 215, 614, 75), status, 26, ui.VIOLET, true)
		ui.action_button(cx - 318, bottom, 310, "Перечитать", back, true)
		ui.action_button(cx + 8, bottom, 310, "К гостям", show)

func draw_epilogue(ui, cx: float, cy: float, bits: int) -> void:
	var unlocked := Readings.count(bits) == Readings.TALES.size()
	var heading := "Тайна последней страницы"
	var text := "За золотой застёжкой слышно мурчание. Пригласите 21 пару гостей, чтобы узнать, кто оставляет на полях следы лапок."
	var footer := "Встречи · %d/21" % Readings.count(bits)
	if unlocked:
		heading = "Восьмой читатель"
		text = "Рыжик расправил звёздный плащ. Всё это время он записывал ваши истории кончиком хвоста. На последней странице кот вывел одно слово и подвинул книгу к вам."
		footer = "«Ещё?»"
		if epilogue == 2:
			heading = "Сорок третья история"
			text = "Под обложкой нашёлся ещё один листок. На нём Рыжик нарисовал вас за стойкой, а вокруг — семерых друзей. Все смотрят на дверь. Кто же войдёт следующим?"
			footer = "Все 42 концовки прочитаны!"
	ui.caption(ui.page, Rect2(cx - 310, cy - 244, 620, 82), heading, 31, ROSE, true)
	ui.caption(ui.page, Rect2(cx - 286, cy - 145, 572, 297), text, 29, ui.INK)
	ui.caption(ui.page, Rect2(cx - 300, cy + 176, 600, 84), footer, 30, ui.TEAL, true)
