extends RefCounted

const Cafe = preload("res://cafe.gd")
const Friends = Cafe.Friends
const DESK = preload("res://assets/cafe_desk.png")
const BRICK := Color("#873c30")
var opened := false
var guest := -1
var base := -1
var extra := -1
var hint := ""
var served := false
var fresh := false
var book := false
var page := -1
var note := ""

func show(story) -> void:
	opened = true
	guest = -1
	next(story)

func next(story) -> void:
	var waiting := []
	var familiar := []
	for i in Cafe.ORDERS.size():
		if story.visits(i) == 0:
			continue
		if not (story.recipes & (1 << i)):
			waiting.append(i)
		elif i != guest:
			familiar.append(i)
	if not waiting.is_empty():
		invite(waiting.pick_random())
	elif not familiar.is_empty():
		invite(familiar.pick_random())
	elif guest >= 0:
		invite(guest)
	else:
		open_book()

func invite(id: int) -> void:
	guest = id
	base = -1
	extra = -1
	hint = ""
	served = false
	book = false
	page = -1

func choose(i: int) -> void:
	if i < 3:
		base = i
	else:
		extra = i - 3
	hint = ""

func serve(ui) -> void:
	fresh = (ui.story.recipes & (1 << guest)) == 0
	served = ui.story.serve(guest, base, extra)
	if served:
		if ui.story.effects:
			ui.sound.bell.play()
		return
	var dish: int = Cafe.ORDERS[guest][0]
	var row := floori(dish / 3.0)
	var col := dish % 3
	if base != row and extra != col:
		hint = "Сегодня мне хочется другого. Можно %s?" % Cafe.DISHES[dish].to_lower()
	elif base != row:
		hint = "Добавка как раз та! Вот бы ещё поменять угощение на %s." % Cafe.BASES[row].to_lower()
	else:
		hint = "Основа мне нравится! Осталась добавка. Пусть это будет %s." % Cafe.EXTRAS[col].to_lower()

func open_book() -> void:
	book = true
	page = -1
	note = ""

func browse(story, id: int) -> void:
	if story.recipes & (1 << id):
		page = id
	elif story.visits(id) > 0:
		invite(id)
	else:
		note = "Сначала выдайте этому читателю книгу за стойкой."

func back() -> void:
	if page >= 0:
		open_book()
	elif book and guest >= 0:
		book = false
	else:
		opened = false

func pet(ui) -> void:
	ui.story.pet()
	note = "Мур-р! Из-под лап Рыжика разлетелись золотые искорки."
	if ui.story.effects:
		ui.sound.pet()

func stage(ui, w: float, desk: float) -> void:
	var rect := Rect2(0, 0, w, desk + 26)
	if not book and not served:
		ui.picture(ui.illustration(Friends.PORTRAITS[guest]), rect)
		return
	ui.picture(DESK, rect)
	var side := minf(desk - 56, w - 80)
	var card := Rect2((w - side) / 2, desk - side - 36, side, side)
	if book and page < 0:
		var chef: bool = ui.story.recipes == Cafe.COMPLETE
		var length := side if chef else side * 0.9
		var at := Vector2(w / 2, desk * 0.88)
		var shadow := Rect2(at.x - length * 0.32, at.y - 20, length * 0.64, 25)
		ui.box(ui.page, shadow, Color("#3911098a"), 13)
		var figure := Rect2(at.x - length / 2, at.y - length * 0.94, length, length)
		ui.ornament(Cafe.icon(6 if chef else 7), figure)
		if chef:
			ui.touch(ui.page, figure, "Погладить Рыжика", pet.bind(ui))
			if not note.is_empty():
				ui.page.add_child(ui.SeasonEffect.new(1, rect))
		return
	var id := page if book else guest
	ui.box(ui.page, card.grow(9), ui.INK, 10, ui.HONEY, 6)
	ui.picture(Cafe.dish(Cafe.ORDERS[id][0]), card)

func draw(ui, cx: float, top: float, bottom: float) -> void:
	var cy := (top + bottom) / 2 - 19
	var count := Cafe.count(ui.story.recipes)
	var title := "Книга рецептов · %d/9" % count
	if page >= 0 or not book:
		var id := page if book else guest
		title = Cafe.ORDERS[id][1] if book or served else "Заказ · " + Friends.person(id).name
	ui.box(ui.page, Rect2(cx - 334, top, 668, bottom - top - 38), ui.PAPER, 32, ui.HONEY, 8)
	var tag := Rect2(cx - 278, top - 35, 556, 70)
	ui.box(ui.page, tag, BRICK, 35, ui.HONEY, 5)
	ui.caption(ui.page, tag, title, 30, ui.PAPER, true)
	if book and page < 0:
		draw_book(ui, cx, cy)
		var label := "К кофейне" if guest < 0 else ("К угощению" if served else "К заказу")
		ui.action_button(cx - 285, bottom, 570, label, back, true)
		return
	if served or book:
		draw_recipe(ui, cx, cy, count)
	else:
		draw_order(ui, cx, cy)
	if book:
		ui.action_button(cx - 285, bottom, 570, "К рецептам", back, true)
	else:
		ui.action_button(cx - 316, bottom, 292, "К кофейне", back, true)
		ui.action_button(cx - 12, bottom, 328, "Рецепты · %d/9" % count, open_book, true)

func draw_order(ui, cx: float, cy: float) -> void:
	var text: String = Cafe.ORDERS[guest][2] if hint.is_empty() else hint
	ui.caption(ui.page, Rect2(cx - 297, cy - 271, 594, 133), text, 28, ui.INK if hint.is_empty() else BRICK)
	for i in 6:
		var col := i % 3
		var selected := (base if i < 3 else extra) == col
		var label: String = (Cafe.BASES if i < 3 else Cafe.EXTRAS)[col]
		var x := cx - 303 + col * 205
		var y := cy - 130 + (151 if i >= 3 else 0)
		var r := Rect2(x, y, 195, 141)
		ui.box(ui.page, r, ui.TEAL if selected else Color("#f1d4a3"), 17, ui.HONEY if selected else Color("#cb9253"), 3)
		ui.ornament(Cafe.icon(i), Rect2(x + 33, y + 6, 129, 90))
		ui.caption(ui.page, Rect2(x, y + 96, 195, 41), label, 25, ui.PAPER if selected else ui.INK, true)
		if selected:
			ui.star(Vector2(x + 24, y + 25), 16)
		ui.touch(ui.page, r, label, choose.bind(i))
	if base >= 0 and extra >= 0:
		ui.action_button(cx - 275, cy + 185, 550, "Подать", serve.bind(ui))
		ui.ornament(Cafe.icon(8), Rect2(cx - 198, cy + 193, 81, 78))
	else:
		var prompt := "Выберите основу и добавку"
		if base >= 0:
			prompt = "Что добавим?"
		elif extra >= 0:
			prompt = "Выберите основу"
		ui.caption(ui.page, Rect2(cx - 304, cy + 182, 608, 99), prompt, 27, ui.TEAL, true)

func draw_recipe(ui, cx: float, cy: float, count: int) -> void:
	var id := page if book else guest
	var item: Array = Cafe.ORDERS[id]
	var dish: int = item[0]
	ui.caption(ui.page, Rect2(cx - 303, cy - 264, 606, 70), Cafe.DISHES[dish], 34, ui.TEAL, true)
	var label: String = Friends.person(id).name
	if book:
		label = "Любимый рецепт · " + label
	ui.caption(ui.page, Rect2(cx - 305, cy - 189, 610, 56), label, 27, BRICK, true)
	ui.caption(ui.page, Rect2(cx - 290, cy - 128, 580, 194), item[4] if book else item[3], 29, ui.INK)
	if book:
		for i in 2:
			var icon := floori(dish / 3.0) if i == 0 else 3 + dish % 3
			ui.ornament(Cafe.icon(icon), Rect2(cx - 136 + i * 161, cy + 68, 111, 95))
		ui.caption(ui.page, Rect2(cx - 23, cy + 78, 46, 63), "+", 34, BRICK, true)
		ui.action_button(cx - 275, cy + 185, 550, "Пригласить снова", invite.bind(id))
	else:
		var message := "Рецепт уже в книге"
		if fresh:
			message = "Новый рецепт в книге!"
		if count == Cafe.ORDERS.size():
			message = "Рыжик ждёт в книге рецептов!"
		ui.caption(ui.page, Rect2(cx - 311, cy + 74, 622, 96), message, 26, BRICK, true)
		ui.action_button(cx - 275, cy + 185, 550, "Следующий гость", next.bind(ui.story))

func next_guest_missing(story) -> bool:
	for i in Cafe.ORDERS.size():
		if story.visits(i) > 0 and not (story.recipes & (1 << i)):
			return false
	return story.recipes != Cafe.COMPLETE

func draw_book(ui, cx: float, cy: float) -> void:
	var prompt := note
	if prompt.is_empty():
		prompt = "Выберите портрет для заказа или угощение для рецепта."
		if next_guest_missing(ui.story):
			prompt = "Вы уже угостили всех знакомых! Новые гости ждут за стойкой."
		if ui.story.recipes == Cafe.COMPLETE:
			prompt = "Все рецепты собраны! Погладьте нового шеф-повара."
	ui.caption(ui.page, Rect2(cx - 302, cy - 270, 604, 88), prompt, 26, BRICK if not note.is_empty() else ui.INK)
	for i in Cafe.ORDERS.size():
		var known: bool = (ui.story.recipes & (1 << i)) != 0
		var x := cx - 304 + i % 3 * 206
		var y := cy - 175 + floori(i / 3.0) * 157
		var r := Rect2(x, y, 196, 146)
		var name: String = Friends.person(i).name
		ui.box(ui.page, r, ui.TEAL if known else ui.VIOLET, 13, ui.HONEY, 3)
		if known or ui.story.visits(i) > 0:
			var art: Texture2D = Cafe.dish(Cafe.ORDERS[i][0]) if known else ui.illustration(Friends.PORTRAITS[i])
			ui.picture(art, Rect2(x + 7, y + 7, 182, 95))
		else:
			ui.caption(ui.page, Rect2(x, y, 196, 100), "?", 45, ui.HONEY, true)
		ui.caption(ui.page, Rect2(x, y + 102, 196, 41), name, 25, ui.PAPER, true)
		ui.touch(ui.page, r, name, browse.bind(ui.story, i))
