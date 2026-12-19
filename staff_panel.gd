extends RefCounted

const Staff = preload("res://staff.gd")
const ART = preload("res://assets/staff.png")
const WINE := Color("#853832")
const HELP := ["Уход за двориком", "Помощь с книгой", "Заказ в кафе"]
const EMPTY := ["Цветы политы, все птицы сыты.", "Все три книги восстановлены.", "Для новых заказов познакомьтесь с читателями за стойкой."]
var opened := false
var index := 0

func show(team: Staff) -> void:
	opened = true
	index = maxi(team.assigned, 0)

func back() -> void:
	opened = false

func select(i: int) -> void:
	index = i

func portrait(i: int, small := false) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = ART
	var h := ART.get_height() / 3.0
	texture.region = Rect2(0, i * h, ART.get_width(), h).grow(-5)
	if small:
		texture.region = Rect2(330, i * h + 8, 364, 226)
	texture.filter_clip = true
	return texture

func stage(ui, w: float, desk: float) -> void:
	ui.picture(portrait(index), Rect2(0, 0, w, desk + 5))
	if index == Staff.Worker.GARDENER:
		ui.page.add_child(ui.SeasonEffect.new(0, Rect2(0, 0, w, desk)))

func shortcut(ui, cx: float) -> void:
	var team: Staff = ui.story.staff
	var rect := Rect2(cx + 12, 32, 314, 96)
	ui.box(ui.page, rect, ui.TEAL, 46, ui.HONEY, 5)
	var label := "Помощники  ›"
	if team.assigned >= 0:
		label = Staff.NAMES[team.assigned] + " за делом  ›"
	ui.caption(ui.page, rect, label, 26, ui.PAPER, true)
	ui.touch(ui.page, rect, "Помощники", show.bind(team))

func draw(ui, cx: float, top: float, bottom: float) -> void:
	var team: Staff = ui.story.staff
	var cy := (top + bottom) / 2 - 19
	ui.box(ui.page, Rect2(cx - 334, top, 668, bottom - top - 38), ui.PAPER, 32, ui.HONEY, 8)
	var tag := Rect2(cx - 270, top - 35, 540, 70)
	ui.box(ui.page, tag, WINE, 35, ui.HONEY, 5)
	ui.caption(ui.page, tag, Staff.NAMES[index] + " · " + Staff.ROLES[index], 30, ui.PAPER, true)
	for i in Staff.NAMES.size():
		var x := cx - 302 + i * 204
		var tab := Rect2(x, cy - 266, 196, 146)
		var tint = WINE if index == i else (ui.TEAL if team.jobs[i] >= 0 else ui.VIOLET)
		ui.box(ui.page, tab, tint, 15, ui.HONEY, 4)
		ui.picture(portrait(i, true), Rect2(x + 7, cy - 259, 182, 91))
		ui.caption(ui.page, Rect2(x, cy - 168, 196, 47), Staff.NAMES[i], 25, ui.PAPER, true)
		if team.assigned == i:
			ui.star(Vector2(x + 27, cy - 238), 19)
		ui.touch(ui.page, tab, Staff.NAMES[i], select.bind(i))
	if team.jobs[index] < 0:
		invite(ui, cx, cy, team)
	else:
		orders(ui, cx, cy, team)
	ui.action_button(cx - 285, bottom, 570, "К помещениям" if ui.expansion.opened else "К меню", back, true)

func invite(ui, cx: float, cy: float, team: Staff) -> void:
	ui.caption(ui.page, Rect2(cx - 287, cy - 111, 574, 160), Staff.INTRO[index], 28, ui.INK)
	ui.caption(ui.page, Rect2(cx - 303, cy + 56, 606, 62), HELP[index] + " или звёзды", 26, ui.TEAL, true)
	if team.can_hire(index, ui.story):
		ui.caption(ui.page, Rect2(cx - 294, cy + 123, 588, 55), "Одно поручение на всю команду за смену", 24, ui.INK)
		ui.action_button(cx - 286, cy + 186, 572, "Нанять бесплатно", team.hire.bind(index, ui.story))
	else:
		var lock := "Завершите первую смену." if index == 1 else "Откройте кофейню за 6 звёзд."
		ui.caption(ui.page, Rect2(cx - 287, cy + 130, 574, 131), lock, 28, WINE, true)

func orders(ui, cx: float, cy: float, team: Staff) -> void:
	var done := team.jobs[index]
	var skill := Staff.skill(done)
	var progress := str(done)
	if skill < 3:
		progress += "/%d" % (2 if skill == 1 else 5)
	ui.caption(ui.page, Rect2(cx - 303, cy - 114, 606, 54), "%s · Поручений %s" % [Staff.RANKS[skill - 1], progress], 26, ui.TEAL, true)
	var task := team.next_task(index, ui.story)
	var status := "Выберите одно дело до конца смены"
	if team.assigned == index:
		status = "Поручение принято до закрытия"
		task = team.target if team.pending(index, team.target, ui.story) else Staff.SALE
	elif team.assigned >= 0:
		status = "Сейчас работает " + Staff.NAMES[team.assigned] + ". Заменить?"
	ui.caption(ui.page, Rect2(cx - 304, cy - 58, 608, 55), status, 25, WINE, true)
	var sale := "%s · +%d в копилку" % [Staff.SALES[index], skill]
	var detail: String = sale if task == Staff.SALE else (Staff.description(index, task) if task >= 0 else EMPTY[index])
	if task == Staff.NONE and index == 2 and ui.story.recipes == Staff.Cafe.COMPLETE:
		detail = "Все девять рецептов собраны."
	if team.assigned == index:
		var tip: String = ["Соберу букеты для соседей.", "Сошью блокноты из обрезков бумаги.", "Сварю какао для вечерних гостей."][index]
		if task >= 0:
			tip = "Если вы справитесь раньше, я заработаю звёзды для библиотеки."
		ui.caption(ui.page, Rect2(cx - 303, cy + 2, 606, 83), detail, 27, ui.INK)
		ui.caption(ui.page, Rect2(cx - 284, cy + 88, 568, 87), tip, 24, ui.TEAL)
		ui.action_button(cx - 288, cy + 182, 576, "Отменить поручение", team.cancel)
		return
	ui.caption(ui.page, Rect2(cx - 302, cy + 1, 604, 83), detail, 26, ui.INK)
	if task >= 0:
		ui.action_button(cx - 295, cy + 87, 590, HELP[index], team.assign.bind(index, task, ui.story))
	ui.action_button(cx - 295, cy + 194, 590, sale, team.assign.bind(index, Staff.SALE, ui.story), task >= 0)
