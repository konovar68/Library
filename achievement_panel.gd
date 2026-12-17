extends RefCounted

const Awards = preload("res://achievements.gd")
const PRIZES = preload("res://assets/prizes.png")
const ALCOVE = preload("res://assets/alcove.png")
const BRICK := Color("#873c30")
const GOLD := Color("#ffcd68")
const NAMES := ["Перо", "Глобус", "Полярка", "Фонарь", "Лунолис", "Рыжик"]

var opened := false
var group := 0
var goal := -1
var preview := -1

func show() -> void:
	opened = true
	group = 0
	goal = -1
	preview = -1

func back() -> void:
	if preview >= 0:
		preview = -1
	elif goal >= 0:
		goal = -1
	else:
		opened = false

func turn(direction: int) -> void:
	group = posmod(group + direction, Awards.GROUPS.size())

func details(id: int) -> void:
	goal = id

func select(id: int) -> void:
	preview = id

static func item(id: int) -> AtlasTexture:
	var x := id % 3
	var y := floori(id / 3.0)
	var sprite := AtlasTexture.new()
	sprite.atlas = PRIZES
	sprite.region = Rect2([38, 425, 843][x], [4, 414, 824][y], [372, 385, 375][x], [402, 399, 418][y])
	sprite.filter_clip = true
	return sprite

func stage(ui, w: float, desk: float) -> void:
	var stats: Awards = ui.story.achievements()
	var id := preview
	if goal >= 0:
		id = 6 + maxi(0, stats.tiers[goal] - 1)
	elif id < 0:
		id = maxi(0, stats.level - 2)
	var h := maxf(desk + 12, w / ALCOVE.get_size().aspect())
	var width := h * ALCOVE.get_size().aspect()
	var y := desk + 12 - h
	ui.picture(ALCOVE, Rect2((w - width) / 2, y, width, h)).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var side := minf(400, h * 0.56)
	var base := y + h * 0.71
	ui.ornament(item(id), Rect2((w - side) / 2, base - side, side, side))
	ui.page.add_child(ui.SeasonEffect.new(1, Rect2(0, 0, w, desk)))

func counter(ui, w: float, desk: float) -> void:
	var id: int = ui.story.statuette
	if id < 0:
		return
	var side := minf(154, desk - 319)
	var rect := Rect2(w - side - 15, desk - side - 2, side, side)
	ui.ornament(item(id), rect)
	ui.page.get_child(-1).name = "CounterPrize"

func shortcut(ui, cx: float, top: float) -> void:
	var stats: Awards = ui.story.achievements()
	var rect := Rect2(cx - 248, top - 128, 496, 106)
	ui.box(ui.page, rect, Color("#30201aeb"), 32, ui.HONEY, 5)
	ui.ornament(item(maxi(0, stats.level - 2)), Rect2(rect.position.x + 14, top - 119, 90, 86))
	ui.caption(ui.page, Rect2(cx - 141, top - 124, 371, 49), stats.title(), 26, ui.PAPER, true)
	ui.caption(ui.page, Rect2(cx - 141, top - 75, 371, 46), "Достижения · %d/45  ›" % stats.medals, 25, GOLD)
	ui.touch(ui.page, rect, "Достижения", show)

func notify_gain(ui, before: Awards, after: Awards) -> void:
	if after.xp <= before.xp:
		return
	var desk: float = 437 + (ui.size.y - 1280) * 0.62
	var rect := Rect2(ui.size.x / 2 - 207, desk - 132, 414, 88)
	var banner: Panel = ui.box(ui.page, rect, Color("#352339f5"), 25, ui.HONEY, 5)
	banner.name = "MedalNotice"
	var id := 0
	for i in after.tiers.size():
		if after.tiers[i] > before.tiers[i]:
			id = i
			break
	var text: String = Awards.GOALS[id][0]
	var detail := "+%d опыта" % (after.xp - before.xp)
	if after.level > before.level:
		text = after.title()
		detail += " · " + Awards.REWARDS[after.level - 2]
	var medal := TextureRect.new()
	medal.texture = item(5 + after.tiers[id])
	medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	medal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	medal.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medal.position = Vector2(10, 8)
	medal.size = Vector2(71, 72)
	banner.add_child(medal)
	ui.caption(banner, Rect2(78, 3, 326, 38), text, 21, ui.PAPER, true)
	ui.caption(banner, Rect2(78, 45, 326, 37), detail, 21, GOLD)
	var fade := banner.create_tween()
	fade.tween_interval(2.2)
	fade.tween_property(banner, "modulate:a", 0.0, 0.4)
	fade.tween_callback(banner.queue_free)

func draw(ui, cx: float, top: float, bottom: float) -> void:
	var stats: Awards = ui.story.achievements()
	var cy := (top + bottom) / 2 - 19
	var title := stats.title()
	if goal >= 0:
		title = Awards.GOALS[goal][0]
	elif preview >= 0:
		title = Awards.REWARDS[preview]
	ui.box(ui.page, Rect2(cx - 334, top, 668, bottom - top - 38), ui.PAPER, 32, ui.HONEY, 8)
	var tag := Rect2(cx - 278, top - 35, 556, 70)
	ui.box(ui.page, tag, ui.VIOLET, 35, ui.HONEY, 5)
	ui.caption(ui.page, tag, title, 31, ui.PAPER, true)
	if preview >= 0:
		draw_rewards(ui, cx, cy, stats)
	elif goal >= 0:
		draw_goal(ui, cx, cy, stats)
	else:
		draw_list(ui, cx, cy, stats)
		ui.action_button(cx - 319, bottom, 282, "К меню", back, true)
		ui.action_button(cx - 21, bottom, 340, "Витрина", select.bind(ui.story.statuette if ui.story.statuette >= 0 else maxi(0, stats.level - 2)))
		return
	ui.action_button(cx - 285, bottom, 570, "К достижениям", back, true)

func draw_list(ui, cx: float, cy: float, stats: Awards) -> void:
	var next: int = Awards.LEVELS[stats.level] if stats.level < Awards.LEVELS.size() else 900
	var label := "Опыт · %d / %d" % [stats.xp, next]
	if stats.level == Awards.LEVELS.size():
		label = "%d из 900 · Высший уровень" % stats.xp
	ui.caption(ui.page, Rect2(cx - 304, cy - 278, 608, 52), label, 28, ui.TEAL, true)
	var start: int = Awards.LEVELS[stats.level - 1]
	var fraction := float(stats.xp - start) / (next - start)
	ui.box(ui.page, Rect2(cx - 284, cy - 220, 568, 18), Color("#e5c597"), 9)
	if fraction > 0:
		ui.box(ui.page, Rect2(cx - 284, cy - 220, 568 * fraction, 18), ui.TEAL, 9)
	for dir in [-1, 1]:
		var rect := Rect2(cx + dir * 251 - 50, cy - 192, 100, 91)
		ui.box(ui.page, rect, ui.TEAL, 28, ui.HONEY, 3)
		ui.caption(ui.page, rect, "‹" if dir < 0 else "›", 44, ui.PAPER, true)
		ui.touch(ui.page, rect, "Назад по разделам" if dir < 0 else "Дальше по разделам", turn.bind(dir))
	ui.caption(ui.page, Rect2(cx - 196, cy - 195, 392, 53), Awards.GROUPS[group], 28, BRICK, true)
	ui.caption(ui.page, Rect2(cx - 196, cy - 142, 392, 39), "Раздел %d из 5" % (group + 1), 22, ui.INK)
	for i in 3:
		var id := 3 * group + i
		var tier := stats.tiers[id]
		var y := cy - 89 + i * 128
		var rect := Rect2(cx - 303, y, 606, 117)
		ui.box(ui.page, rect, ui.TEAL if tier == 3 else ui.VIOLET, 17, ui.HONEY, 4)
		ui.ornament(item(6 + maxi(0, tier - 1)), Rect2(cx - 294, y + 9, 97, 98))
		if tier == 0:
			ui.page.get_child(-1).modulate.a = 0.45
		var status := "%s · %d/%d" % [Awards.GOALS[id][1], mini(stats.counts[id], stats.target(id)), stats.target(id)]
		ui.caption(ui.page, Rect2(cx - 193, y + 4, 446, 51), Awards.GOALS[id][0], 27, ui.PAPER, true)
		ui.caption(ui.page, Rect2(cx - 193, y + 56, 446, 51), status, 24, GOLD)
		ui.caption(ui.page, Rect2(cx + 255, y, 41, 117), "›", 38, ui.PAPER, true)
		ui.touch(ui.page, rect, Awards.GOALS[id][0], details.bind(id))

func draw_goal(ui, cx: float, cy: float, stats: Awards) -> void:
	var entry: Array = Awards.GOALS[goal]
	ui.caption(ui.page, Rect2(cx - 304, cy - 273, 608, 61), "%s · %d" % [entry[1], stats.counts[goal]], 29, ui.TEAL, true)
	ui.caption(ui.page, Rect2(cx - 289, cy - 209, 578, 166), entry[3], 27, ui.INK)
	for i in 3:
		var x := cx - 302 + i * 204
		var earned := stats.tiers[goal] > i
		ui.box(ui.page, Rect2(x, cy - 34, 196, 243), ui.TEAL if earned else ui.VIOLET, 17, ui.HONEY, 4)
		ui.ornament(item(i + 6), Rect2(x + 36, cy - 27, 124, 108))
		if not earned:
			ui.page.get_child(-1).modulate.a = 0.56
		ui.caption(ui.page, Rect2(x, cy + 84, 196, 41), Awards.MEDALS[i], 24, ui.PAPER, true)
		ui.caption(ui.page, Rect2(x, cy + 126, 196, 38), "Цель · %d" % entry[2][i], 23, ui.PAPER)
		ui.caption(ui.page, Rect2(x, cy + 165, 196, 38), "+%d опыта" % Awards.POINTS[i], 22, GOLD, true)
	var status := "Получено медалей · %d из 3" % stats.tiers[goal]
	ui.caption(ui.page, Rect2(cx - 305, cy + 219, 610, 74), status, 27, BRICK, true)

func draw_rewards(ui, cx: float, cy: float, stats: Awards) -> void:
	var equipped: int = ui.story.statuette
	var can_use := stats.unlocked(preview)
	var text := "Уровень %d · %d опыта" % [preview + 2, Awards.LEVELS[preview + 1]]
	if can_use:
		text = "На стойке" if equipped == preview else "Доступно с уровня %d" % (preview + 2)
	ui.caption(ui.page, Rect2(cx - 306, cy - 275, 612, 64), text, 28, BRICK, true)
	for i in Awards.REWARDS.size():
		var x := cx - 305 + (i % 3) * 206
		var y := cy - 201 + floori(i / 3.0) * 183
		var rect := Rect2(x, y, 198, 172)
		var tint: Color = BRICK if i == preview else (ui.TEAL if stats.unlocked(i) else ui.VIOLET)
		ui.box(ui.page, rect, tint, 17, ui.HONEY, 3)
		ui.ornament(item(i), Rect2(x + 38, y + 6, 122, 116))
		if not stats.unlocked(i):
			ui.page.get_child(-1).modulate.a = 0.56
		if equipped == i:
			ui.star(Vector2(x + 24, y + 25), 16)
		var label: String = NAMES[i] if stats.unlocked(i) else "Ур. %d" % (i + 2)
		ui.caption(ui.page, Rect2(x, y + 122, 198, 45), label, 23, ui.PAPER, true)
		ui.touch(ui.page, rect, Awards.REWARDS[i], select.bind(i))
	if can_use:
		var action := "Убрать со стойки" if equipped == preview else "На стойку"
		ui.action_button(cx - 283, cy + 184, 566, action, ui.story.display_reward.bind(preview))
	else:
		var left: int = Awards.LEVELS[preview + 1] - stats.xp
		ui.caption(ui.page, Rect2(cx - 304, cy + 168, 608, 119), "До открытия · %d опыта" % left, 28, ui.TEAL, true)
