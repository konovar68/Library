extends RefCounted

const Campaign = preload("res://mystery_panel.gd")
const Home = preload("res://apartment.gd")
const City = preload("res://city.gd")
const Rooms = preload("res://rooms.gd")
const WALLS = preload("res://assets/apartment.png")
const FURNITURE = preload("res://assets/furnishings.png")
const RUGS = [preload("res://assets/mint_rug.tres"), preload("res://assets/ruby_rug.tres")]
const BRICK := Color("#883e30")
const GOLD := Color("#ffd179")
const PURRS := [
	"Рыжик во сне поймал твой палец мягкой лапкой.",
	"Рыжик мурлычет. В корзинке нашлась ещё одна рыжая варежка!",
	"Из домика доносится тихое «мур». Заходи, если поместишься!",
]

var opened := false
var part := Home.Part.WALL
var preview := -1
var petted := false
var page := -1
var cutout := ShaderMaterial.new()

func _init() -> void:
	cutout.shader = preload("res://furnishing.gdshader")

func show() -> void:
	opened = true
	page = -1
	select(Home.Part.WALL)

func select(id: int) -> void:
	part = id
	preview = -1
	petted = false

func back() -> void:
	if page >= 0:
		page = -1
	elif preview >= 0:
		select(part)
	else:
		opened = false
	petted = false

func try_item(id: int, home: Home) -> void:
	preview = id if home.equipped[part] != id else -1
	petted = false

func install(ui) -> void:
	if ui.story.home.install(part, preview, ui.story.savings):
		select(part)
		if ui.story.effects:
			ui.sound.bell.play()

func pet(ui) -> void:
	ui.story.pet()
	petted = true
	if ui.story.effects:
		ui.sound.pet()

func turn(index: int, ui) -> void:
	preview = -1
	petted = false
	page = posmod(index, Home.TALES.size() + ui.story.city.count() + ui.story.life.books.size() + int(ui.story.legacy.dreams[0]<=-2))
	if ui.story.effects:
		ui.sound.pages.play()

func layout(home: Home) -> PackedInt32Array:
	var visible := home.equipped.duplicate()
	if preview >= 0:
		visible[part] = preview
	return visible

static func item(section: int, id: int) -> AtlasTexture:
	if section == Home.Part.WALL:
		return Rooms.tile(WALLS, Vector2(0, id), Vector2(1, 3))
	if section == Home.Part.RUG:
		if id == 0:
			var floor_art := AtlasTexture.new()
			floor_art.atlas = WALLS
			floor_art.region = Rect2(360, 385, 295, 119)
			return floor_art
		return RUGS[id - 1]
	var row := 2 if section == Home.Part.CAT else section - 1
	var sprite := AtlasTexture.new()
	sprite.atlas = FURNITURE
	sprite.region = Rect2(id * 418 + 3, row * 418 + 3, 412, 412)
	sprite.filter_clip = true
	return sprite

func furniture(ui, section: int, id: int, rect: Rect2) -> void:
	ui.ornament(item(section, id), rect)
	ui.page.get_child(-1).material = cutout

func stage(ui, w: float, desk: float) -> void:
	var visible := layout(ui.story.home)
	var wall := visible[Home.Part.WALL]
	var width := minf(w, 780)
	var cx := w / 2
	var base := desk * 0.90
	var background: TextureRect = ui.picture(item(Home.Part.WALL, wall), Rect2(0, 0, w, desk + 1))
	background.stretch_mode = TextureRect.STRETCH_SCALE
	var painting: int = ui.story.afterword.painting
	if painting >= 0:
		var size := Vector2(width * 0.254, width * 0.17)
		var frame := Rect2(Vector2(cx, desk * 0.29) - size / 2, size)
		for side in [-1, 1]:
			ui.box(ui.page, Rect2(cx + side * size.x * 0.34 - 2, 0, 4, frame.position.y), GOLD)
		ui.box(ui.page, frame.grow(10), Color("#723819"), 7, GOLD, 6)
		ui.box(ui.page, frame.grow(4), GOLD, 3)
		ui.picture(Campaign.illustration(7 + painting), frame).name = "StoryPainting"
	if visible[Home.Part.RUG] > 0:
		ui.ornament(item(Home.Part.RUG, visible[Home.Part.RUG]), Rect2(cx - width * 0.427, desk * 0.743, width * 0.854, desk * 0.228), true)
	var bed := width * 0.426
	var chair := width * 0.323
	var cat := width * 0.235
	furniture(ui, Home.Part.BED, visible[Home.Part.BED], Rect2(cx - width * 0.485, desk * 0.936 - bed, bed, bed))
	furniture(ui, Home.Part.CHAIR, visible[Home.Part.CHAIR], Rect2(cx + width * 0.148, base - chair, chair, chair))
	var cushion := Rect2(cx - cat * 0.38, desk * 0.949 - cat, cat, cat)
	furniture(ui, Home.Part.CAT, visible[Home.Part.CAT], cushion)
	if wall == 2:
		ui.page.add_child(ui.SeasonEffect.new(1, Rect2(0, 0, w, desk)))
	if petted:
		for i in 3:
			var pos := cushion.position + Vector2(cat * 0.5 + (i - 1) * 40, -42 if i != 1 else -68)
			var heart: Label = ui.caption(ui.page, Rect2(pos - Vector2(18, 19), Vector2(36, 38)), "♥", 29, Color("#ff8b84"))
			heart.add_theme_color_override("font_outline_color", Color("#7d2031"))
			heart.add_theme_constant_override("outline_size", 5)
			var rise := heart.create_tween().set_parallel()
			rise.tween_property(heart, "position:y", heart.position.y - 47, 1.5)
			rise.tween_property(heart, "modulate:a", 0.0, 0.75).set_delay(0.75)
	ui.touch(ui.page, cushion, "Погладить Рыжика", pet.bind(ui))

func draw(ui, cx: float, top: float, bottom: float) -> void:
	var cy := (top + bottom) / 2 - 19
	ui.box(ui.page, Rect2(cx - 334, top, 668, bottom - top - 38), ui.PAPER, 32, ui.HONEY, 8)
	var tag := Rect2(cx - 272, top - 35, 544, 70)
	ui.box(ui.page, tag, BRICK, 35, ui.HONEY, 5)
	if page >= 0:
		ui.caption(ui.page, tag, "Домашнее чтение", 31, ui.PAPER, true)
		draw_reading(ui, cx, cy, bottom)
		return
	ui.caption(ui.page, Rect2(cx - 259, top - 35, 362, 70), "Моя квартира", 31, ui.PAPER, true)
	ui.star(Vector2(cx + 143, top), 22)
	ui.caption(ui.page, Rect2(cx + 170, top - 35, 89, 70), str(ui.story.savings), 24 if ui.story.savings < 1000 else 18, GOLD, true)
	ui.atlas.button(ui,Rect2(26,37,220,86),"Гардероб",ui.hearth.open.bind(ui.hearth.WARDROBE),BRICK,23)
	var home: Home = ui.story.home
	for i in Home.PARTS.size():
		var tab := Rect2(cx + [-311, -202, -63, 73, 193][i], cy - 266, [101, 131, 128, 112, 118][i], 87)
		ui.box(ui.page, tab, ui.TEAL if i == part else Color("#f3d4a3"), 17, ui.HONEY, 3)
		ui.caption(ui.page, tab, Home.PARTS[i], 23, ui.PAPER if i == part else ui.INK, true)
		ui.touch(ui.page, tab, Home.PARTS[i], select.bind(i))
	for id in 3:
		draw_card(ui, home, id, cx - 304 + 206 * id, cy - 156)
	if preview >= 0:
		draw_offer(ui, cx, cy, home)
	else:
		var message: String = PURRS[home.equipped[Home.Part.CAT]] if petted else "Выберите вариант, чтобы примерить его в комнате."
		ui.caption(ui.page, Rect2(cx - 289, cy + 74, 578, 108), message, 26, ui.INK)
		ui.action_button(cx - 279, cy + 192, 558, "Погладить кота", pet.bind(ui))
	ui.action_button(cx - 318, bottom, 282, "К меню", show_menu, true)
	ui.action_button(cx - 19, bottom, 337, "Почитать", turn.bind(0, ui))

func show_menu() -> void:
	opened = false

func draw_card(ui, home: Home, id: int, x: float, y: float) -> void:
	var current := home.equipped[part] == id
	var cost := home.price(part, id)
	var rect := Rect2(x, y, 196, 218)
	var color: Color = BRICK if preview == id else (ui.TEAL if current else ui.VIOLET)
	ui.box(ui.page, rect, color, 18, ui.HONEY, 4)
	if part == Home.Part.WALL:
		ui.picture(item(part, id), Rect2(x + 10, y + 10, 176, 112))
	elif part == Home.Part.RUG:
		ui.ornament(item(part, id), Rect2(x + 9, y + 27, 178, 80), true)
	else:
		furniture(ui, part, id, Rect2(x + 37, y + 6, 122, 122))
	ui.caption(ui.page, Rect2(x, y + 128, 196, 43), Home.ITEMS[part][id], 23, ui.PAPER, true)
	var status := "Выбрано" if current else "В наличии"
	if cost > 0:
		status = "%d %s" % [cost, "звезды" if cost < 5 else "звёзд"]
	ui.caption(ui.page, Rect2(x, y + 171, 196, 41), status, 23, GOLD)
	ui.touch(ui.page, rect, Home.ITEMS[part][id], try_item.bind(id, home))

func draw_offer(ui, cx: float, cy: float, home: Home) -> void:
	var cost := home.price(part, preview)
	var left: int = ui.story.savings - cost
	var message := "Примерка · " + str(Home.ITEMS[part][preview])
	if cost > 0:
		message += "\nОстанется в копилке · %d" % left if left >= 0 else "\nВ копилке %d из %d. Завершите смену." % [ui.story.savings, cost]
	ui.caption(ui.page, Rect2(cx - 300, cy + 72, 600, 110), message, 26, ui.INK)
	if left < 0:
		ui.action_button(cx - 268, cy + 192, 536, "Отмена", back, true)
	else:
		ui.action_button(cx - 309, cy + 192, 192, "Отмена", back, true)
		var label := "Применить" if cost == 0 else "Купить за %d %s" % [cost, "звезды" if cost < 5 else "звёзд"]
		ui.action_button(cx - 100, cy + 192, 409, label, install.bind(ui))

func draw_reading(ui, cx: float, cy: float, bottom: float) -> void:
	var library := Home.TALES.duplicate()
	var city: City = ui.story.city
	for i in City.BOOKS.size():
		if city.owns(i):
			library.append([City.BOOKS[i][0], City.BOOKS[i][5]])
	for entry in ui.story.life.books:
		library.append([entry.title,preload("res://writer.gd").story(entry)])
	var sonya:bool=ui.story.legacy.dreams[0]<=-2
	if sonya:
		library.append(["Огонёк для двоих",ui.story.legacy.sonya_text()])
	var source := "Домашняя полка"
	ui.caption(ui.page, Rect2(cx - 305, cy - 255, 610, 56), "%s · %d/%d" % [source, page + 1, library.size()], 26, ui.TEAL, true)
	ui.caption(ui.page, Rect2(cx - 305, cy - 195, 610, 71), library[page][0], 22 if library[page][0].length() > 19 else 30, BRICK, true)
	ui.caption(ui.page, Rect2(cx - 286, cy - 122, 572, 279), library[page][1], 28, ui.INK)
	var note := "Книги с прогулок появляются здесь.\nСобрано · %d/9" % city.count()
	if sonya and page==library.size()-1:
		note="Соня · Тому, кто научил меня читать вслух"
	elif page >= Home.TALES.size() + city.count():
		note = "Ваша книга · " + str(preload("res://gazette.gd").GENRES[ui.story.life.books[page-Home.TALES.size()-city.count()].genre])
	ui.caption(ui.page, Rect2(cx - 291, cy + 166, 582, 110), note, 25, ui.TEAL)
	ui.action_button(cx - 314, bottom, 128, "‹", turn.bind(page - 1, ui))
	ui.action_button(cx - 167, bottom, 334, "В квартиру", back, true)
	ui.action_button(cx + 186, bottom, 128, "›", turn.bind(page + 1, ui))
