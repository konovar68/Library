extends RefCounted

const Rooms = preload("res://rooms.gd")
const Cafe = preload("res://cafe.gd")
const BRICK := Color("#873c30")
var opened := false
var index := -1
var chapter := -1
var hint := false
var rewarded := false

func show_plan() -> void:
	opened = true
	index = -1
	select(-1)

func back() -> void:
	if index >= 0:
		show_plan()
	else:
		opened = false

func select(number: int) -> void:
	chapter = number
	hint = false
	rewarded = false

func enter(id: int, rooms) -> void:
	index = id
	select(rooms.progress[id] if rooms.available(id) else maxi(rooms.progress[id] - 1, 0))

func unlock(story) -> void:
	if story.rooms.purchase(index, story.shifts, story.staff.earnings):
		select(0)

func answer(choice: int, rooms) -> void:
	rewarded = rooms.solve(index, chapter, choice)
	hint = not rewarded

func shortcut(ui, cx: float, y: float, bonus := false) -> void:
	var r := Rect2(cx - 285, y, 570, 96)
	ui.box(ui.page, r, BRICK, 46, ui.HONEY, 5)
	var text := "Расширение · +%d за смену" % Rooms.BONUS if bonus else "Расширение библиотеки"
	ui.caption(ui.page, Rect2(cx - 263, y, 415, 96), text, 23 if bonus else 26, ui.PAPER, true)
	ui.box(ui.page, Rect2(cx + 165, y + 15, 103, 66), ui.INK, 33)
	ui.star(Vector2(cx + 190, y + 48), 19)
	ui.caption(ui.page, Rect2(cx + 209, y + 13, 53, 70), str(ui.story.savings), 19 if ui.story.savings > 999 else 24, ui.HONEY, true)
	ui.touch(ui.page, r, "Расширение", show_plan)

func draw(ui, cx: float, top: float, bottom: float) -> void:
	var cy := (top + bottom) / 2 - 19
	var title: String = "Новые помещения" if index == -1 else Rooms.NAMES[index]
	ui.box(ui.page, Rect2(24, 44, 265, 70), ui.INK, 35, ui.HONEY, 4)
	ui.star(Vector2(61, 79), 24)
	ui.caption(ui.page, Rect2(87, 44, 193, 70), "Копилка · %d" % ui.story.savings, 21 if ui.story.savings > 99 else 24, ui.PAPER, true)
	ui.box(ui.page, Rect2(cx - 334, top, 668, bottom - top - 38), ui.PAPER, 32, ui.HONEY, 8)
	var tag := Rect2(cx - 245, top - 35, 490, 70)
	ui.box(ui.page, tag, BRICK, 35, ui.HONEY, 5)
	ui.caption(ui.page, tag, title, 32, ui.PAPER, true)
	var label := "К помещениям"
	if index < 0:
		draw_plan(ui, cx, cy)
		label = "К меню" if ui.settings else "В зал"
	elif ui.story.rooms.progress[index] < 0:
		draw_offer(ui, cx, cy)
	else:
		draw_diary(ui, cx, cy)
	if index < 0:
		ui.action_button(cx - 319, bottom, 282, label, back, true)
		ui.action_button(cx - 22, bottom, 341, "Во дворик", ui.yard.show)
	elif index == Cafe.ROOM and ui.story.rooms.progress[index] >= 0:
		ui.action_button(cx - 319, bottom, 310, label, back, true)
		ui.action_button(cx + 2, bottom, 317, "Книжное кафе", ui.cafe.show.bind(ui.story))
	else:
		ui.action_button(cx - 285, bottom, 570, label, back, true)

func draw_plan(ui, cx: float, cy: float) -> void:
	var rooms = ui.story.rooms
	ui.team.shortcut(ui, cx)
	var note := "За смену в копилку идут %d звезды, за задание — ещё одна." % Rooms.BONUS
	if not rooms.progress.has(-1):
		var pages := 0
		for n in rooms.progress:
			pages += n
		note = "Все помещения открыты! Записей в дневниках · %d из 12" % pages
	ui.box(ui.page, Rect2(cx - 295, 179, 590, 104), Color("#372019e8"), 20, ui.HONEY)
	ui.caption(ui.page, Rect2(cx - 282, 183, 564, 96), note, 26, ui.PAPER)
	var label := "Мастерская · %d/3" % ui.story.restoration.finished()
	ui.action_button(cx - 298, cy - 278, 596, label, ui.workshop.show)
	for i in Rooms.NAMES.size():
		var x := cx - 304 + 311 * (i % 2)
		var y := cy - 170 + 235 * floori(i / 2.0)
		var rect := Rect2(x, y, 297, 222)
		var count: int = rooms.progress[i]
		var status := ""
		if count < 0:
			status = "Цена · %d %s" % [Rooms.PRICES[i], "звезды" if Rooms.PRICES[i] < 5 else "звёзд"]
		elif rooms.available(i):
			status = "Задание · %d из 3" % (count + 1)
		else:
			status = "Дневник · %d из 3" % count
		if i == Cafe.ROOM and count == Rooms.PAGES:
			status = "Рецепты · %d/9" % Cafe.count(ui.story.recipes)
		var ready: bool = count < 0 and ui.story.savings >= Rooms.PRICES[i]
		var color = ui.TEAL if count >= 0 else (BRICK if ready else ui.VIOLET)
		ui.box(ui.page, rect, color, 16, ui.HONEY, 4)
		ui.picture(Rooms.interior(i), Rect2(x + 7, y + 7, 283, 125))
		ui.caption(ui.page, Rect2(x, y + 134, 297, 40), Rooms.NAMES[i], 26, ui.PAPER, true)
		ui.caption(ui.page, Rect2(x, y + 174, 297, 40), status, 24, ui.HONEY)
		if ready or rooms.available(i):
			ui.star(Vector2(x + 265, y + 35), 23)
		ui.touch(ui.page, rect, Rooms.NAMES[i], enter.bind(i, rooms))

func draw_offer(ui, cx: float, cy: float) -> void:
	var cost: int = Rooms.PRICES[index]
	var left: int = ui.story.savings - cost
	ui.caption(ui.page, Rect2(cx - 293, cy - 254, 586, 174), Rooms.INVITATIONS[index], 30, ui.INK)
	ui.caption(ui.page, Rect2(cx - 295, cy - 54, 590, 112), "Три задания с иллюстрациями. По одному в игровой день.", 27, ui.TEAL, true)
	if left >= 0:
		ui.caption(ui.page, Rect2(cx - 290, cy + 81, 580, 76), "После покупки останется · %d" % left, 28, ui.INK)
		var price := "%d %s" % [cost, "звезды" if cost < 5 else "звёзд"]
		ui.action_button(cx - 280, cy + 183, 560, "Открыть за " + price, unlock.bind(ui.story))
	else:
		ui.caption(ui.page, Rect2(cx - 264, cy + 97, 528, 153), "В копилке %d из %d. Завершите смену или выполните задание." % [ui.story.savings, cost], 29, BRICK, true)

func draw_diary(ui, cx: float, cy: float) -> void:
	var rooms = ui.story.rooms
	var count: int = rooms.progress[index]
	var entry: Array = Rooms.TASKS[index][chapter]
	for j in Rooms.PAGES:
		var r := Rect2(cx - 205 + 142 * j, cy - 259, 126, 111)
		var allowed: bool = j < count or (j == count and rooms.available(index))
		ui.box(ui.page, r, ui.TEAL if j == chapter else Color("#d9b786"), 12, ui.HONEY, 3)
		if j < count:
			ui.picture(Rooms.entry(index, j), r.grow(-8))
		else:
			ui.caption(ui.page, r, str(j + 1), 35, ui.PAPER if allowed else ui.INK, true)
		if allowed:
			ui.touch(ui.page, r, "Страница %d" % (j + 1), select.bind(j))
	ui.caption(ui.page, Rect2(cx - 300, cy - 139, 600, 60), entry[0], 32, ui.TEAL, true)
	if chapter == count:
		ui.caption(ui.page, Rect2(cx - 292, cy - 78, 584, 143), entry[4] if hint else entry[1], 29, BRICK if hint else ui.INK)
		for j in 2:
			ui.action_button(cx - 283, cy + 78 + j * 111, 566, entry[2][j], answer.bind(j, rooms))
	else:
		ui.box(ui.page, Rect2(cx - 301, cy - 49, 225, 225), ui.INK, 10, ui.HONEY, 5)
		ui.picture(Rooms.entry(index, chapter), Rect2(cx - 293, cy - 41, 209, 209))
		ui.caption(ui.page, Rect2(cx - 60, cy - 71, 367, 270), entry[5], 26, ui.INK)
		if rooms.available(index):
			ui.action_button(cx - 274, cy + 195, 548, "К заданию", select.bind(count))
		else:
			var note := "Дневник заполнен!" if count == Rooms.PAGES else "Продолжение завтра"
			if rewarded:
				note = "+1 в копилку  ·  " + note
			ui.caption(ui.page, Rect2(cx - 310, cy + 203, 620, 86), note, 26, BRICK, true)
