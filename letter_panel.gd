extends RefCounted

const Letters = preload("res://letters.gd")
const SHEET := preload("res://assets/postcards.png")
const SEAL := Color("#913943")
var opened := false
var index := -1
var direct := false

func show(id := -1, shortcut := false) -> void:
	opened = true
	index = id
	direct = shortcut

func back() -> void:
	opened = not direct and index >= 0
	index = -1
	direct = false

func postcard(id: int) -> AtlasTexture:
	var art := AtlasTexture.new()
	art.atlas = SHEET
	var tile := SHEET.get_size() / Vector2(2, 3)
	art.region = Rect2(tile * Vector2(id % 2, floori(id / 2.0)), tile).grow(-5)
	art.filter_clip = true
	return art

func complete(story, id: int) -> bool:
	return story.letter_progress(id) == 2 and Letters.choice(story.letters, id) >= 0

func illustration(ui) -> Texture2D:
	if complete(ui.story, index):
		return postcard(index)
	return ui.illustration(Letters.author(Letters.MAIL[index], false).portrait)

func draw(ui, cx: float, top: float, bottom: float) -> void:
	var cy := (top + bottom) / 2.0 - 19
	ui.box(ui.page, Rect2(cx - 334, top, 668, bottom - top - 38), ui.PAPER, 32, ui.HONEY, 8)
	var tag := Rect2(cx - 257, top - 36, 514, 72)
	ui.box(ui.page, tag, SEAL, 36, ui.HONEY, 5)
	ui.caption(ui.page, tag, "Письма на полях" if index < 0 else Letters.title(index), 32, ui.PAPER, true)
	if index < 0:
		draw_collection(ui, cx, cy)
	else:
		draw_page(ui, cx, cy)
	var label := "К стойке" if direct or not ui.settings else "К меню"
	if index >= 0 and not direct:
		label = "К письмам"
	ui.action_button(cx - 285, bottom, 570, label, back, true)

func draw_collection(ui, cx: float, cy: float) -> void:
	var count: int = ui.story.postcard_count()
	var line := "Открытки · %d из %d" % [count, Letters.MAIL.size()]
	if count == Letters.MAIL.size():
		line = "Все шесть открыток собраны!"
	ui.caption(ui.page, Rect2(cx - 310, cy - 272, 620, 52), line, 29, ui.TEAL, true)
	for i in Letters.MAIL.size():
		var x := cx - 302 + 206 * (i % 3)
		var y := cy - 205 + 214 * floori(i / 3.0)
		var rect := Rect2(x, y, 192, 200)
		var ready: bool = ui.story.letter_progress(i) > 0
		var waiting := Letters.choice(ui.story.letters, i) >= 0
		var done := complete(ui.story, i)
		var color: Color = ui.TEAL if done else (SEAL if ready and not waiting else ui.VIOLET)
		ui.box(ui.page, rect, color, 16, ui.HONEY, 3)
		if done:
			ui.picture(postcard(i), Rect2(x + 8, y + 8, 176, 114))
		else:
			envelope(ui, Vector2(x + 96, y + 52), ready)
			var state := "В пути" if waiting else ("Ответить" if ready else "Закрыто")
			ui.caption(ui.page, Rect2(x, y + 89, 192, 33), state, 23, ui.HONEY, true)
		var title: String = Letters.Catalog.BOOKS[Letters.MAIL[i].book].title
		ui.caption(ui.page, Rect2(x + 4, y + 128, 184, 66), title, 23, ui.PAPER, true)
		if ready:
			ui.touch(ui.page, rect, Letters.title(i), show.bind(i))
	var hint := "Выдавайте книги за стойкой. Между страницами вас ждут записки."
	if count == Letters.MAIL.size():
		hint = "Коснитесь открытки, чтобы перечитать переписку."
	elif pending(ui.story) > 0:
		hint = "Откройте конверт с красной печатью и оставьте свою строчку."
	ui.caption(ui.page, Rect2(cx - 304, cy + 218, 608, 85), hint, 26, ui.INK)

func pending(story) -> int:
	var total := 0
	for i in Letters.MAIL.size():
		if Letters.choice(story.letters, i) == -1 and story.letter_progress(i) > 0:
			total += 1
	return total

func badge(ui, width: float) -> void:
	var count := pending(ui.story)
	if count == 0:
		return
	var rect := Rect2(width - 211, 229, 185, 74)
	ui.box(ui.page, rect, SEAL, 37, ui.HONEY, 4)
	ui.caption(ui.page, rect, "Письма · %d" % count, 25, ui.PAPER, true)
	ui.touch(ui.page, rect.grow(8), "Письма на полях", show)

func envelope(ui, at: Vector2, ready: bool) -> void:
	var paper := Color("#ffe4aa") if ready else Color("#c1ab9b")
	ui.box(ui.page, Rect2(at - Vector2(60, 34), Vector2(120, 72)), paper, 7, ui.INK, 3)
	var flap := Polygon2D.new()
	flap.position = at
	flap.polygon = PackedVector2Array([Vector2(-56, -30), Vector2(56, -30), Vector2(0, 10)])
	flap.color = ui.PAPER if ready else Color("#ecd7bc")
	ui.page.add_child(flap)
	ui.box(ui.page, Rect2(at - Vector2(16, 10), Vector2(32, 32)), SEAL if ready else ui.VIOLET, 16, ui.HONEY, 2)
	if ready:
		ui.star(at + Vector2(0, 6), 10)

func draw_page(ui, cx: float, cy: float) -> void:
	var item: Dictionary = Letters.MAIL[index]
	var choice := Letters.choice(ui.story.letters, index)
	var arrived: bool = ui.story.letter_progress(index) == 2
	ui.caption(ui.page, Rect2(cx - 300, cy - 267, 600, 48), Letters.author(item, false).name, 30, SEAL, true)
	ui.caption(ui.page, Rect2(cx - 289, cy - 217, 578, 139), item.note, 29, ui.INK)
	ui.box(ui.page, Rect2(cx - 270, cy - 66, 540, 3), Color("#e9be78"))
	if choice < 0:
		var prompt := "Какую строчку оставить в книге?"
		ui.caption(ui.page, Rect2(cx - 300, cy - 52, 600, 62), prompt, 27, ui.TEAL, true)
		for i in 2:
			ui.action_button(cx - 300, cy + 22 + 113 * i, 600, item.choices[i], ui.story.write_letter.bind(index, i))
		var hint := "Ответ уже ждёт вас!" if arrived else "Ответ придёт, когда книгу возьмут снова."
		ui.caption(ui.page, Rect2(cx - 300, cy + 239, 600, 52), hint, 24, ui.INK)
		return
	ui.box(ui.page, Rect2(cx - 300, cy - 45, 600, 92), Color("#f7dca7"), 18)
	ui.caption(ui.page, Rect2(cx - 288, cy - 44, 576, 90), "Вы · " + item.choices[choice], 27, ui.TEAL, true)
	if arrived:
		ui.caption(ui.page, Rect2(cx - 300, cy + 63, 600, 52), Letters.author(item, true).name, 30, SEAL, true)
		ui.caption(ui.page, Rect2(cx - 289, cy + 116, 578, 165), item.replies[choice], 29, ui.INK)
	else:
		envelope(ui, Vector2(cx, cy + 113), true)
		var wait := "На второй неделе за этой книгой придёт ночной гость." if item.has("guest") else "Ещё один читатель попросит эту книгу на первой неделе."
		ui.caption(ui.page, Rect2(cx - 289, cy + 160, 578, 126), wait, 28, ui.INK)
