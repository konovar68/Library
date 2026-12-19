extends RefCounted

const Books = preload("res://restoration.gd")
const Step = Books.Step
const Dust = preload("res://page_dust.gd")
const DESK = preload("res://assets/bindery.png")
const ART = preload("res://assets/pages.png")
const BRICK := Color("#873c30")
const STATUS := ["Очистить страницы", "Собрать рисунок", "Прошить корешок", "Прочесть записку"]

var opened := false
var id := -1
var selected := -1
var guide := false
var missed := false
var epilogue := false
var practice: Books

func show() -> void:
	opened = true
	choose(-1)

func choose(book: int) -> void:
	id = book
	selected = -1
	guide = false
	missed = false
	epilogue = false
	practice = null

func back() -> void:
	if selected >= 0:
		selected = -1
	elif guide:
		guide = false
	elif id >= 0 or epilogue:
		choose(-1)
	else:
		opened = false

func replay() -> void:
	choose(id)
	practice = Books.new()

func finish() -> void:
	epilogue = true

func progress(ui) -> Books:
	return practice if practice != null else ui.story.restoration

func toggle_guide() -> void:
	guide = not guide

func pick(ui, slot: int) -> void:
	var state := progress(ui)
	if selected < 0:
		selected = slot
	else:
		if selected != slot:
			state.swap(id, selected, slot)
			ui.sound.update(ui.story, true)
		selected = -1
		if state.step(id) == Step.SEW:
			guide = false

func sew(ui, hole: int) -> void:
	var state := progress(ui)
	missed = not state.stitch(id, hole)
	if not missed and ui.story.effects:
		ui.sound.pluck(id, state.sewn[id] - 1)

func clean(mask: int, ui, counter: Label) -> void:
	var state := progress(ui)
	for i in Books.SPOTS:
		if mask & (1 << i):
			state.brush(id, i)
	if practice == null:
		ui.persist()
	if mask == Books.CLEAN_MASK:
		ui.sound.update(ui.story, true)
		ui.render()
	else:
		counter.text = clean_text(mask)

static func clean_text(mask: int) -> String:
	return "Очищено · %d из 6" % spot_count(mask)

static func spot_count(mask: int) -> int:
	var total := 0
	for i in Books.SPOTS:
		total += (mask >> i) & 1
	return total

static func art(book: int, tile := -1) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = ART
	var row := Rect2(4, book * 512 + 4, 1016, 504)
	if tile >= 0:
		var grid: Vector2i = Books.GRIDS[book]
		var part := row.size / Vector2(grid)
		var offset := Vector2(tile % grid.x, floori(float(tile) / grid.x))
		row = Rect2(row.position + part * offset, part)
	texture.region = row
	texture.filter_clip = true
	return texture

static func cover(book: int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = DESK
	texture.region = Rect2(145 + book * 421, 177, 389, 580)
	texture.filter_clip = true
	return texture

func stage(ui, w: float, desk: float) -> void:
	var state := progress(ui)
	var full := id >= 0 and (guide or state.step(id) >= Step.SEW)
	# На высоких экранах оставляем все три тома в кадре.
	var h := minf(desk + 24, w / DESK.get_size().aspect())
	var y := (desk - h) / 2
	if y > 0:
		ui.picture(DESK, Rect2(0, 0, w, desk + 12)).modulate = Color("#664234")
		ui.box(ui.page, Rect2(0, y - 5, w, h + 10), ui.HONEY)
	ui.picture(DESK, Rect2(0, y, w, h)).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if full:
		ui.box(ui.page, Rect2(0, 0, w, desk), Color("#271109a0"))
		var width := minf(w - 46, (desk - 74) * 2.0)
		var frame := Rect2((w - width) / 2, (desk - width / 2) / 2 - 7, width, width / 2)
		ui.box(ui.page, frame.grow(8), ui.INK, 9, ui.HONEY, 6)
		ui.picture(art(id), frame)
	elif id < 0 and not epilogue:
		for i in 3:
			var rect := Rect2(w * (0.092 + i * 0.274), y + h * 0.17, w * 0.255, h * 0.58)
			if state.step(i) == Step.DONE:
				ui.star(rect.position + Vector2(26, 31), 23)
			ui.touch(ui.page, rect, "Обложка " + Books.TITLES[i], choose.bind(i))
	if epilogue:
		ui.page.add_child(ui.SeasonEffect.new(1, Rect2(0, 0, w, desk)))

func draw(ui, cx: float, top: float, bottom: float) -> void:
	var cy := (top + bottom) / 2 - 19
	var state := progress(ui)
	var title: String = Books.TITLES[id] if id >= 0 else "Мастерская"
	if epilogue:
		title = "Три записки"
	ui.box(ui.page, Rect2(cx - 334, top, 668, bottom - top - 38), ui.PAPER, 32, ui.HONEY, 8)
	var tag := Rect2(cx - 282, top - 35, 564, 70)
	ui.box(ui.page, tag, Books.COLORS[id] if id >= 0 else BRICK, 35, ui.HONEY, 5)
	ui.caption(ui.page, tag, title, 32, ui.PAPER, true)
	if epilogue:
		ui.star(Vector2(cx, cy - 184), 42)
		ui.caption(ui.page, Rect2(cx - 290, cy - 112, 580, 282), Books.EPILOGUE, 29, ui.INK)
		ui.caption(ui.page, Rect2(cx - 306, cy + 189, 612, 90), "Все три книги спасены!", 30, ui.TEAL, true)
	elif id < 0:
		draw_books(ui, cx, cy, state)
	else:
		match state.step(id):
			Step.CLEAN, Step.PUZZLE:
				draw_puzzle(ui, cx, cy, state)
			Step.SEW:
				draw_seam(ui, cx, cy, state)
			Step.DONE:
				draw_note(ui, cx, cy)
	if id < 0 and not epilogue:
		ui.action_button(cx - 285, bottom, 570, "К помещениям" if ui.expansion.opened else "К меню", back, true)
	else:
		ui.action_button(cx - 285, bottom, 570, "К книгам", choose.bind(-1), true)

func draw_books(ui, cx: float, cy: float, state: Books) -> void:
	var total := state.finished()
	ui.caption(ui.page, Rect2(cx - 305, cy - 275, 610, 74), "Реставрация · %d из 3" % total, 31, ui.TEAL, true)
	for i in 3:
		var y := cy - 194 + i * 127
		var rect := Rect2(cx - 302, y, 604, 117)
		ui.box(ui.page, rect, Books.COLORS[i], 15, ui.HONEY, 4)
		ui.ornament(cover(i), Rect2(cx - 280, y + 6, 78, 105))
		ui.caption(ui.page, Rect2(cx - 195, y + 6, 489, 55), Books.TITLES[i], 28, ui.PAPER, true)
		ui.caption(ui.page, Rect2(cx - 195, y + 63, 489, 45), STATUS[state.step(i)], 24, ui.HONEY)
		ui.touch(ui.page, rect, Books.TITLES[i], choose.bind(i))
	if total == 3:
		ui.action_button(cx - 275, cy + 193, 550, "Тайна трёх записок", finish)
	else:
		ui.caption(ui.page, Rect2(cx - 296, cy + 185, 592, 106), "Под каждым переплётом спрятана записка. Соберите все три.", 26, ui.INK)

func draw_puzzle(ui, cx: float, cy: float, state: Books) -> void:
	var cleaning := state.step(id) == Step.CLEAN
	var text := "1. Смахните пыль пальцем или коснитесь золотых кружков."
	if not cleaning:
		text = "2. Коснитесь двух фрагментов, чтобы поменять их местами."
		if selected >= 0:
			text = "Выберите второй фрагмент или нажмите ещё раз для отмены."
	ui.caption(ui.page, Rect2(cx - 303, cy - 271, 606, 108), text, 28, ui.INK)
	var frame := Rect2(cx - 304, cy - 151, 608, 306)
	ui.box(ui.page, frame.grow(7), ui.INK, 7, ui.HONEY, 5)
	var grid: Vector2i = Books.GRIDS[id]
	var part := frame.size / Vector2(grid)
	for pos in state.pieces[id].size():
		var xy := Vector2(pos % grid.x, floori(float(pos) / grid.x))
		var rect := Rect2(frame.position + xy * part, part)
		var tile: int = state.pieces[id][pos]
		if pos == selected:
			ui.box(ui.page, rect, Color("#ffe757"))
		ui.picture(art(id, tile), rect.grow(-8 if pos == selected else -2))
		if not cleaning:
			ui.touch(ui.page, rect, "Фрагмент %d" % (pos + 1), pick.bind(ui, pos))
	if cleaning:
		var counter: Label = ui.caption(ui.page, Rect2(cx - 290, cy + 185, 580, 94), clean_text(state.cleaned[id]), 30, ui.TEAL, true)
		var dust := Dust.new()
		dust.name = "Dust"
		dust.position = frame.position
		dust.size = frame.size
		dust.clip_contents = true
		dust.mask = state.cleaned[id]
		dust.swept.connect(clean.bind(ui, counter))
		ui.page.add_child(dust)
	else:
		var status := "На месте\n%d из %d" % [state.correct(id), state.pieces[id].size()]
		ui.caption(ui.page, Rect2(cx - 305, cy + 173, 235, 116), status, 26, ui.TEAL, true)
		ui.action_button(cx - 54, cy + 186, 356, "Скрыть образец" if guide else "Образец", toggle_guide)

func draw_seam(ui, cx: float, cy: float, state: Books) -> void:
	var count := state.sewn[id]
	var path: Array = Books.PATHS[id]
	var text := "3. Прошейте корешок. Нажимайте на отверстия по порядку."
	if missed:
		text = "Нить на месте. Продолжайте с номера %d." % (count + 1)
	ui.caption(ui.page, Rect2(cx - 298, cy - 267, 596, 116), text, 28, BRICK if missed else ui.INK)
	ui.box(ui.page, Rect2(cx - 306, cy - 134, 612, 282), Books.COLORS[id], 22, ui.HONEY, 5)
	ui.box(ui.page, Rect2(cx - 302, cy + 1, 604, 12), Color("#15050969"), 6)
	var thread := Line2D.new()
	thread.width = 8
	thread.default_color = ui.HONEY
	thread.antialiased = true
	ui.page.add_child(thread)
	for n in path.size():
		var hole: int = path[n]
		var at := Vector2(cx - 232 + hole % 5 * 116, cy - 59 + floori(hole / 5.0) * 135)
		if n < count:
			thread.add_point(at)
		var ring := Rect2(at - Vector2(39, 39), Vector2(78, 78))
		ui.box(ui.page, ring, ui.HONEY if n == count else ui.INK, 39, ui.HONEY)
		if n < count:
			ui.star(at, 19)
		else:
			ui.caption(ui.page, ring, str(n + 1), 32, ui.INK if n == count else ui.PAPER, true)
			ui.touch(ui.page, ring.grow(15), "Стежок %d" % (n + 1), sew.bind(ui, hole))
	ui.caption(ui.page, Rect2(cx - 293, cy + 174, 586, 114), "Проденьте нить · %d из 10" % (count + 1), 28, ui.TEAL, true)

func draw_note(ui, cx: float, cy: float) -> void:
	ui.caption(ui.page, Rect2(cx - 304, cy - 262, 608, 71), "Записка под переплётом", 29, BRICK, true)
	ui.caption(ui.page, Rect2(cx - 290, cy - 180, 580, 238), Books.NOTES[id], 29, ui.INK)
	ui.caption(ui.page, Rect2(cx - 305, cy + 71, 610, 90), Books.SIGNATURES[id], 27, ui.TEAL, true)
	ui.action_button(cx - 285, cy + 182, 570, "Повторить на копии", replay)
