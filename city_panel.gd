extends RefCounted

const City = preload("res://city.gd")
const Rooms = preload("res://rooms.gd")
const SCENES = preload("res://assets/city.png")
const ART = preload("res://assets/trail.png")
const COLORS := [Color("#874031"), Color("#195e51"), Color("#4c416c")]
const GOLD := Color("#ffd179")
enum Screen { MAP, SEARCH, SHELF, PAGE, FINALE }
var opened := false
var screen := Screen.MAP
var place := -1
var book := -1
var hint := false
var from_shelf := false

func show() -> void:
	opened = true
	screen = Screen.MAP
	place = -1
	hint = false

func back() -> void:
	if screen == Screen.MAP:
		opened = false
	elif screen == Screen.FINALE or (screen == Screen.PAGE and from_shelf):
		shelf()
	else:
		show()

func visit(i: int, city: City) -> void:
	place = i
	hint = false
	if city.current(i) < 0:
		shelf(i)
	else:
		screen = Screen.SEARCH

func shelf(focus := -1) -> void:
	screen = Screen.SHELF
	place = focus

func read(id: int, ui, collected := false) -> void:
	if not ui.story.city.owns(id):
		return
	book = id
	place = floori(id / 3.0)
	screen = Screen.PAGE
	from_shelf = not collected
	if ui.story.effects:
		if collected:
			ui.sound.bell.play()
		else:
			ui.sound.pages.play()

func finale(ui) -> void:
	if ui.story.city.count() == City.BOOKS.size():
		screen = Screen.FINALE
		place = -1
		if ui.story.effects:
			ui.sound.pet()

func pick(item: int, ui) -> void:
	var city: City = ui.story.city
	var id := city.current(place)
	if screen != Screen.SEARCH or id < 0:
		return
	hint = not city.search(place, item)
	if hint:
		return
	if city.owns(id):
		read(id, ui, true)
	elif ui.story.effects:
		ui.sound.pet()

static func scene(i: int) -> AtlasTexture:
	return Rooms.tile(SCENES, Vector2((i + 1) % 2, floori((i + 1) / 2.0)), Vector2(2, 2))

static func icon(i: int) -> AtlasTexture:
	return Rooms.tile(ART, Vector2(i % 3, floori(i / 3.0)), Vector2(3, 3))

func stage(ui, w: float, desk: float) -> void:
	var art: Texture2D = preload("res://assets/club.png") if screen == Screen.FINALE else scene(place)
	ui.picture(art, Rect2(0, 0, w, desk + 4)).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if place in [-1, 1]:
		ui.page.add_child(ui.SeasonEffect.new(1, Rect2(0, 0, w, desk)))
	if screen == Screen.PAGE:
		ui.box(ui.page, Rect2(0, 0, w, desk), Color("#24133192"))
		var side := minf(385, desk * 0.665)
		book_cover(ui, book, Vector2(w / 2, desk / 2 - 8), side, true)

func book_cover(ui, id: int, center: Vector2, side: float, owned: bool) -> void:
	var color: Color = COLORS[floori(id / 3.0)] if owned else Color("#67503f")
	var rect := Rect2(center - Vector2(side * 0.47, side * 0.56), Vector2(side * 0.94, side * 1.12))
	ui.box(ui.page, rect, color, 9, GOLD if owned else Color("#a0805f"), 6)
	var x := rect.position.x
	var y := rect.position.y
	ui.box(ui.page, Rect2(x + side * 0.1, y + 3, 4, rect.size.y - 6), Color("#2c160e65"))
	for pos in [0.09, 0.98]:
		ui.box(ui.page, Rect2(x, y + side * pos, side * 0.10, side * 0.05), ui.HONEY)
	center.x += side * 0.045
	if owned:
		var frame := Rect2(center - Vector2.ONE * side * 0.355, Vector2.ONE * side * 0.71)
		ui.box(ui.page, frame.grow(3), GOLD, 3)
		ui.picture(icon(id), frame)
		for dir in [-1, 1]:
			ui.star(center + Vector2(0, side * 0.455 * dir), side * 0.057)
	else:
		ui.caption(ui.page, rect, "?", 44, ui.HONEY, true)

func draw(ui, cx: float, top: float, bottom: float) -> void:
	var city: City = ui.story.city
	var cy := (top + bottom) / 2 - 19
	var title := "Прогулки с Рыжиком"
	match screen:
		Screen.SEARCH: title = City.NEIGHBORS[place]
		Screen.SHELF: title = "Редкие книги · %d/9" % city.count()
		Screen.PAGE: title = City.BOOKS[book][0]
		Screen.FINALE: title = "Клуб на нижней полке"
	ui.box(ui.page, Rect2(cx - 334, top, 668, bottom - top - 38), ui.PAPER, 32, ui.HONEY, 8)
	var tag := Rect2(cx - 289, top - 35, 578, 70)
	ui.box(ui.page, tag, COLORS[place] if place >= 0 else ui.TEAL, 35, ui.HONEY, 5)
	ui.caption(ui.page, tag, title, 32, ui.PAPER, true)
	match screen:
		Screen.MAP:
			draw_map(ui, cx, cy, city)
			ui.action_button(cx - 319, bottom, 245, "К меню", back, true)
			ui.action_button(cx - 58, bottom, 377, "Редкие книги · %d/9" % city.count(), shelf)
		Screen.SEARCH:
			draw_search(ui, cx, cy, city)
			ui.action_button(cx - 285, bottom, 570, "К городу", back, true)
		Screen.SHELF:
			draw_shelf(ui, cx, cy, city)
			ui.action_button(cx - 285, bottom, 570, "К городу", back, true)
		Screen.PAGE, Screen.FINALE:
			draw_page(ui, cx, cy, bottom, city)

func draw_map(ui, cx: float, cy: float, city: City) -> void:
	ui.caption(ui.page, Rect2(cx - 303, cy - 282, 606, 62), "Куда пойдём за редкой книгой?", 29, ui.INK, true)
	for i in City.PLACES.size():
		var y := cy - 208 + i * 168
		var rect := Rect2(cx - 303, y, 606, 155)
		ui.box(ui.page, rect, COLORS[i], 20, ui.HONEY, 5)
		ui.picture(scene(i), Rect2(cx - 292, y + 10, 193, 135))
		ui.caption(ui.page, Rect2(cx - 98, y + 14, 349, 63), City.PLACES[i], 29, ui.PAPER, true)
		var status := "Найдено книг · %d/3" % city.found(i)
		if city.found(i) == 3:
			status = "На полку · 3/3"
		elif city.progress[i] % 2 == 1:
			status = "Продолжить · шаг 2"
		ui.caption(ui.page, Rect2(cx - 96, y + 79, 347, 57), status, 26, GOLD)
		ui.caption(ui.page, Rect2(cx + 252, y, 45, 155), "›", 47, ui.PAPER, true)
		ui.touch(ui.page, rect, City.PLACES[i], visit.bind(i, city))

func draw_search(ui, cx: float, cy: float, city: City) -> void:
	var id := city.current(place)
	var step := city.progress[place] % 2
	var entry: Array = City.BOOKS[id]
	var status := "Книга %d/3  ·  Найдите предмет %d/2" % [city.found(place) + 1, step + 1]
	ui.caption(ui.page, Rect2(cx - 309, cy - 277, 618, 48), status, 25, ui.TEAL, true)
	var clue: String = City.HINTS[city.answer(place)] if hint else entry[2 + step]
	ui.caption(ui.page, Rect2(cx - 292, cy - 226, 584, 130), clue, 27, COLORS[0] if hint else ui.INK)
	for j in 6:
		var item: int = entry[4][j]
		var x := cx - 302 + (j % 3) * 204
		var y := cy - 86 + floori(j / 3.0) * 193
		var taken: bool = step == 1 and item == entry[1]
		var rect := Rect2(x, y, 196, 184)
		ui.box(ui.page, rect, ui.TEAL if taken else Color("#eac18b"), 18, ui.HONEY if taken else Color("#ae7644"), 3)
		ui.picture(icon(item), Rect2(x + 32, y + 8, 132, 128))
		ui.caption(ui.page, Rect2(x, y + 138, 196, 45), City.ITEMS[item], 24, ui.PAPER if taken else ui.INK, true)
		if taken:
			ui.star(Vector2(x + 27, y + 28), 21)
		else:
			ui.touch(ui.page, rect, City.ITEMS[item], pick.bind(item, ui))

func draw_shelf(ui, cx: float, cy: float, city: City) -> void:
	for row in 3:
		var y := cy - 205 + 166 * row
		ui.box(ui.page, Rect2(cx - 306, y - 81, 612, 166), Color("#382119"), 11, GOLD if row == place else Color("#bb8053"))
		ui.box(ui.page, Rect2(cx - 312, y + 70, 624, 17), Color("#915330"), 5, Color("#ce9156"), 3)
		for col in 3:
			var id := row * 3 + col
			var x := cx + (col - 1) * 191
			book_cover(ui, id, Vector2(x, y - 5), 122, city.owns(id))
			var rect := Rect2(x - 85, y - 78, 170, 147)
			if city.owns(id):
				ui.touch(ui.page, rect, City.BOOKS[id][0], read.bind(id, ui))
			else:
				ui.touch(ui.page, rect, City.PLACES[row] + " · поиск " + str(col + 1), visit.bind(row, city))
	if city.count() == City.BOOKS.size():
		ui.action_button(cx - 259, cy + 221, 518, "Последняя история", finale.bind(ui))
	else:
		ui.caption(ui.page, Rect2(cx - 301, cy + 231, 602, 65), "Откройте книгу или выберите «?» для поиска", 24, ui.TEAL)

func draw_page(ui, cx: float, cy: float, bottom: float, city: City) -> void:
	var ending := screen == Screen.FINALE
	var header: String = "Все девять книг дома!" if ending else City.PLACES[place] + " · Книга %d/3" % (book % 3 + 1)
	ui.caption(ui.page, Rect2(cx - 306, cy - 253, 612, 70), header, 27, ui.TEAL, true)
	var text: String = City.FINALE if ending else City.BOOKS[book][5]
	ui.caption(ui.page, Rect2(cx - 285, cy - 167, 570, 354), text, 30, ui.INK)
	for x in [-1, 1]:
		ui.box(ui.page, Rect2(cx + x * 114 - 69, cy + 220, 138, 3), Color("#ce9156"))
	ui.star(Vector2(cx, cy + 221), 22)
	if ending or from_shelf:
		ui.action_button(cx - 285, bottom, 570, "На полку", back, true)
		return
	ui.action_button(cx - 318, bottom, 285, "К городу", show, true)
	if city.current(place) >= 0:
		ui.action_button(cx - 17, bottom, 335, "Искать ещё", visit.bind(place, city))
	else:
		ui.action_button(cx - 17, bottom, 335, "На полку", shelf.bind(place))
