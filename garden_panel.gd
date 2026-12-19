extends RefCounted

const Garden = preload("res://garden.gd")
const Rooms = preload("res://rooms.gd")
const ITEMS = preload("res://assets/garden_items.png")
const COURT = preload("res://assets/courtyard.png")
const TITLES := ["Цветы", "Кормушка", "Скамейки", "Летние чтения"]
const BRICK := Color("#873c30")
enum { HOME = -1, FLOWERS, BIRDS, BENCHES, TALES }
class Shadow extends Node2D:
	func _draw() -> void:
		for i in 9:
			draw_circle(Vector2.ZERO, 1.0 - i * 0.075, Color(0.19, 0.08, 0.09, 0.065), true, -1, true)

var opened := false
var section := HOME
var index := -1
var ending := -1
var note := ""
var fed := false

func show() -> void:
	opened = true
	visit(HOME)

func visit(area: int, id := -1) -> void:
	section = area
	index = id
	ending = -1
	note = ""
	fed = false

func back() -> void:
	if ending >= 0:
		ending = -1
	elif index >= 0:
		visit(section)
	elif section != HOME:
		visit(HOME)
	else:
		opened = false

func choose(i: int, story) -> void:
	var garden = story.garden
	match section:
		FLOWERS:
			garden.tend(i, story.shifts)
			if garden.blooming(i, story.shifts):
				note = "Эти цветы уже распустились и будут цвести круглый год."
			elif garden.beds[i] == -1:
				note = "Росток на месте! Нажмите на него ещё раз, чтобы полить."
			else:
				note = "Земля влажная. Завершите одну смену, и цветы распустятся."
		BIRDS:
			visit(BIRDS, i)
		BENCHES:
			if garden.unlocked(i, story.shifts):
				garden.install(i, story.shifts)
				note = "Готово! Скамейку можно сменить в любой момент."
			else:
				note = "Вырастите все три вида цветов." if i == 1 else "Угостите всех трёх птиц."
		TALES:
			if garden.ready(i, story.shifts):
				visit(TALES, i)
			elif garden.bench < 0:
				note = "Сначала поставьте скамейку во дворике."
			elif not garden.blooming(i, story.shifts):
				note = "Нужны цветы для этой истории. Загляните в раздел «Цветы»."
			else:
				note = "Познакомьтесь с этой птицей у кормушки."

func sing(ui, id: int) -> void:
	if ui.story.effects:
		ui.sound.chirp(id)

func feed(ui, food: int) -> void:
	fed = ui.story.garden.feed(index, food)
	if fed:
		sing(ui, index)
	else:
		note = "Птичка ждёт другое угощение. Попробуйте ещё раз!"

func read(story, which: int) -> void:
	if story.garden.read(index, which, story.shifts):
		ending = which

static func item(id: int) -> AtlasTexture:
	var x := id % 3
	var y := floori(id / 3.0)
	var sprite := AtlasTexture.new()
	sprite.atlas = ITEMS
	sprite.region = Rect2([3, 365, 718][x], [58, 355, 751, 1072][y],
		[356, 351, 365][x], [257, 351, 295, 364][y])
	sprite.filter_clip = true
	return sprite

func place(ui, id: int, x: float, y: float, width: float) -> Rect2:
	var sprite := item(id)
	var h := width / sprite.get_size().aspect()
	var rect := Rect2(x - width / 2, y - h, width, h)
	if id < 6 or id >= 9:
		var shade := Shadow.new()
		shade.position = Vector2(x, y - h * 0.065)
		shade.scale = Vector2(width * (0.57 if id < 3 else 0.44), h * 0.12)
		ui.page.add_child(shade)
	ui.ornament(sprite, rect)
	return rect

func summer() -> bool:
	return section == TALES and index >= 0

func stage(ui, w: float, desk: float) -> void:
	var g = ui.story.garden
	var season: int = 1 if summer() else ui.story.season
	var view := Rooms.tile(COURT, Vector2(season % 2, floori(season / 2.0)), Vector2(2, 2))
	# Сохраняем площадку для скамьи при разной высоте экрана.
	var h := maxf(w / view.get_size().aspect(), desk + 12)
	var width := h * view.get_size().aspect()
	ui.picture(view, Rect2((w - width) / 2, desk + 12 - h, width, h))
	var cx := w / 2
	var floor_y := desk - 63
	var visitor: int = g.visitor
	if summer() or (section == BIRDS and index >= 0):
		visitor = index
	var feeder := place(ui, 9, cx + 234, floor_y - 33, 155)
	if g.bench >= 0:
		var seat := place(ui, g.bench, cx - 10, floor_y, 294)
		if section == HOME:
			ui.touch(ui.page, seat, "Сменить скамейку", visit.bind(BENCHES))
	if visitor >= 0:
		var bird := place(ui, 6 + visitor, feeder.get_center().x + 31, feeder.position.y + 43, 98)
		ui.touch(ui.page, bird.grow(10), "Пение", sing.bind(ui, visitor))
	if section == HOME:
		ui.touch(ui.page, Rect2(feeder.position + Vector2(0, 55), feeder.size - Vector2(0, 55)), "К птицам", visit.bind(BIRDS))
	for i in [0, 2, 1]:
		if g.beds[i] == 0:
			continue
		var grown: bool = g.blooming(i, ui.story.shifts)
		var pot := place(ui, 3 + i if grown else 10, cx + [-257, -163, 209][i],
			floor_y + [-20, 32, 29][i], [146, 127, 133][i] if grown else 91)
		if section == HOME:
			ui.touch(ui.page, pot, "К цветам " + str(i), visit.bind(FLOWERS))
		elif section == FLOWERS:
			ui.touch(ui.page, pot, "Росток " + Garden.FLOWERS[i], choose.bind(i, ui.story))

func draw(ui, cx: float, top: float, bottom: float) -> void:
	var cy := (top + bottom) / 2 - 19
	var title: String = "Библиотечный дворик" if section == HOME else TITLES[section]
	if index >= 0:
		title = Garden.BIRDS[index] if section == BIRDS else Garden.TALES[index][0]
	ui.box(ui.page, Rect2(cx - 334, top, 668, bottom - top - 38), ui.PAPER, 32, ui.HONEY, 8)
	var tag := Rect2(cx - 279, top - 35, 558, 70)
	ui.box(ui.page, tag, ui.TEAL, 35, ui.HONEY, 5)
	ui.caption(ui.page, tag, title, 32, ui.PAPER, true)
	var label := "Во дворик"
	if section == HOME:
		draw_home(ui, cx, cy)
		label = "К помещениям" if ui.expansion.opened else "К меню"
	elif index < 0:
		draw_list(ui, cx, cy)
	elif section == BIRDS:
		draw_bird(ui, cx, cy)
		label = "К кормушке"
	else:
		draw_tale(ui, cx, cy)
		label = "К историям" if ending < 0 else "Перечитать"
	ui.action_button(cx - 285, bottom, 570, label, back, true)

func draw_home(ui, cx: float, cy: float) -> void:
	var g = ui.story.garden
	var status := ["Цветут · %d/3" % g.blossoms(ui.story.shifts), "Птицы · %d/3" % Garden.count(g.birds),
		"Выбрать" if g.bench < 0 else Garden.BENCHES[g.bench], "Концовки · %d/6" % Garden.count(g.pages)]
	var season: String = ui.Seasons.NAMES[ui.story.season]
	var description := "Посадите цветы и позовите птиц."
	if g.pages == 63:
		description = "Все летние истории прочитаны!"
	elif g.bench < 0 and g.birds != 0:
		description = "Поставьте скамейку для чтений."
	elif g.beds.has(-1):
		description = "Ростки ждут полива."
	elif g.beds.has(ui.story.shifts + 1):
		description = "Ждём цветы после смены."
	elif g.blossoms(ui.story.shifts) > 0 and g.bench >= 0 and g.birds != 0:
		description = "Загляните в летние истории."
	ui.caption(ui.page, Rect2(cx - 304, cy - 271, 608, 88), season + " · " + description, 26, ui.INK)
	var icons := [11, 6 + maxi(0, g.visitor), maxi(0, g.bench)]
	for i in 4:
		var x := cx - 304 + i % 2 * 311
		var y := cy - 176 + floori(i / 2.0) * 238
		var r := Rect2(x, y, 297, 223)
		ui.box(ui.page, r, [ui.TEAL, ui.VIOLET, BRICK, ui.TEAL][i], 18, ui.HONEY, 4)
		if i == TALES:
			ui.picture(Rooms.tile(COURT, Vector2(1, 0), Vector2(2, 2)), Rect2(x + 9, y + 9, 279, 116))
		else:
			ui.ornament(item(icons[i]), Rect2(x + 24, y + 7, 249, 118))
		ui.caption(ui.page, Rect2(x, y + 128, 297, 48), TITLES[i], 26, ui.PAPER, true)
		ui.caption(ui.page, Rect2(x, y + 177, 297, 40), status[i], 24, ui.HONEY)
		ui.touch(ui.page, r, TITLES[i], visit.bind(i))

func draw_list(ui, cx: float, cy: float) -> void:
	var g = ui.story.garden
	var shifts: int = ui.story.shifts
	var prompt: String = ["Посадите цветы и полейте их. Бутоны раскроются после смены.",
		"Выберите птицу и угадайте, что она любит. Последняя останется в саду.",
		"Выберите скамейку для чтений. Первая уже ждёт вас.",
		"Нужны скамейка, цветы и знакомая птица. На страницах всегда лето."][section]
	ui.caption(ui.page, Rect2(cx - 302, cy - 276, 604, 109), prompt if note.is_empty() else note, 26, ui.INK if note.is_empty() else BRICK)
	for i in 3:
		var y := cy - 157 + i * 151
		var r := Rect2(cx - 303, y, 606, 140)
		var label: String = [Garden.FLOWERS[i], Garden.BIRDS[i], Garden.BENCHES[i], Garden.TALES[i][0]][section]
		var status := ""
		var active := true
		var icon: int = [3 + i, 6 + i, i, 6 + i][section]
		match section:
			FLOWERS:
				status = "Посадить"
				if g.beds[i] == -1:
					status = "Полить росток"
				elif g.beds[i] > 0:
					status = "Цветут" if g.blooming(i, shifts) else "Ждём конца смены"
					active = false
			BIRDS:
				status = "Позвать снова" if g.birds & (1 << i) else "Угостить"
			BENCHES:
				active = g.unlocked(i, shifts)
				status = "Установлена" if g.bench == i else "Поставить"
				if not active:
					status = "За три вида цветов" if i == 1 else "За трёх птиц"
			TALES:
				active = g.ready(i, shifts)
				status = Garden.FLOWERS[i] + " и " + Garden.BIRDS[i].to_lower()
				if active:
					status = "Прочитано · %d/2" % Garden.count((g.pages >> (2 * i)) & 3)
		ui.box(ui.page, r, ui.TEAL if active else ui.VIOLET, 18, ui.HONEY, 4)
		ui.ornament(item(icon), Rect2(cx - 288, y + 8, 151, 124))
		ui.caption(ui.page, Rect2(cx - 132, y + 10, 428, 61), label, 28, ui.PAPER, true)
		ui.caption(ui.page, Rect2(cx - 132, y + 72, 428, 55), status, 24, ui.HONEY)
		ui.touch(ui.page, r, label, choose.bind(i, ui.story))

func draw_bird(ui, cx: float, cy: float) -> void:
	if fed:
		ui.ornament(item(index + 6), Rect2(cx - 110, cy - 259, 220, 184))
		ui.caption(ui.page, Rect2(cx - 285, cy - 61, 570, 216), Garden.SONGS[index], 29, ui.INK)
		if ui.story.effects:
			ui.action_button(cx - 280, cy + 180, 560, "Послушать", sing.bind(ui, index))
		else:
			ui.caption(ui.page, Rect2(cx - 300, cy + 175, 600, 98), "Звуки выключены в меню", 27, BRICK)
		return
	ui.caption(ui.page, Rect2(cx - 292, cy - 271, 584, 151), Garden.CLUES[index], 28, ui.INK)
	ui.caption(ui.page, Rect2(cx - 305, cy - 116, 610, 78), "Что насыплем?" if note.is_empty() else note, 24, BRICK, true)
	for i in 3:
		ui.action_button(cx - 275, cy - 32 + 110 * i, 550, Garden.FOOD[i], feed.bind(ui, i))

func draw_tale(ui, cx: float, cy: float) -> void:
	var tale: Array = Garden.TALES[index]
	var mask: int = (ui.story.garden.pages >> (index * 2)) & 3
	if ending < 0:
		ui.caption(ui.page, Rect2(cx - 289, cy - 266, 578, 239), tale[1], 29, ui.INK)
		ui.caption(ui.page, Rect2(cx - 290, cy - 15, 580, 63), "Выберите продолжение", 27, BRICK, true)
		for i in 2:
			var known := (mask & (1 << i)) != 0
			var y := cy + 65 + i * 117
			ui.action_button(cx - 299, y, 598, tale[2 + i][0], read.bind(ui.story, i), known)
			if known:
				ui.star(Vector2(cx - 260, y + 48), 19)
	else:
		ui.caption(ui.page, Rect2(cx - 296, cy - 260, 592, 78), tale[2 + ending][0], 31, BRICK, true)
		ui.caption(ui.page, Rect2(cx - 292, cy - 173, 584, 245), tale[2 + ending][1], 29, ui.INK)
		ui.caption(ui.page, Rect2(cx - 310, cy + 83, 620, 78), "Обе концовки открыты" if mask == 3 else "Есть ещё одна концовка", 26, ui.TEAL, true)
		ui.action_button(cx - 278, cy + 181, 556, "К историям", visit.bind(TALES))
