extends RefCounted

const PLACES := ["Слева", "В центре", "Справа"]
const POSES := [0, 2, 1]
const HINTS := [
	"Рыжик тянет лапку к книгам слева. Там шуршит ленточка!",
	"Рыжик уткнулся носом в самую середину полки. Что там блестит?",
	"Рыжик повернулся вправо. За бабочкой мелькнула ленточка!",
]
const HABITS := [
	"Рыжик прячет нос у вас в ладони. Ур-р-р…",
	"Рыжик трётся щекой о палец и подставляет вторую щёку.",
	"Рыжик перебирает лапками и тихонько звенит бубенчиком.",
	"Рыжик медленно моргает. По-кошачьи это значит «люблю».",
]
const FINDS := [
	["Первый лист", "Рыжик поймал этот лист в день, когда впервые зашёл в библиотеку. С тех пор осенью он дежурит у двери."],
	["Лунная регата", "На обороте Соня нарисовала крошечного капитана. У него рыжие усы и очень важный вид."],
	["Дом на грибке", "В окошке горит свет. Если постучать коготком по странице, кто-то тихонько постучит в ответ."],
	["Фонарь в дождь", "Под этим фонарём Рыжик однажды ждал, пока библиотекарь найдёт ключи. Ключи лежали под котом."],
	["Гостья из сада", "Бабочка перелетает с цветка на цветок. Но только пока книга закрыта."],
	["Белое крыло", "Сова знает, кто по ночам переставляет книги. За одно белое пёрышко Рыжик обещал хранить её секрет."],
	["Чай с корицей", "На стойке две чашки. В одной остывает чай, в другой дрожит отражение кошачьих усов."],
	["Хранитель полок", "Все семь закладок на месте! Рыжик оставил вам свой портрет. Вместо подписи на обороте отпечаток лапки."],
]

static func tile(sheet: Texture2D, index: int, columns: int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = sheet
	var size := sheet.get_size() / Vector2(columns, 2)
	var origin := Vector2(index % columns, floori(float(index) / columns)) * size
	texture.region = Rect2(origin, size).grow(-4)
	texture.filter_clip = true
	return texture

static func cat(place := -1) -> AtlasTexture:
	return tile(preload("res://assets/ginger.png"), 3 if place < 0 else POSES[place], 2)

static func bookmark(index: int) -> AtlasTexture:
	return tile(preload("res://assets/bookmarks.png"), index, 4)

# Три ряда переплётов на одной полке. У каждого ряда своя область касания.
static func draw_shelf(ui, cx: float, y: float, misses: Array) -> void:
	var colors := [Color("#8f3945"), Color("#275d59"), Color("#4c416c"), Color("#a65126"), Color("#2e4f6e")]
	ui.box(ui.page, Rect2(cx - 307, y, 614, 230), Color("#462421"), 18, Color("#ba763e"))
	for i in 3:
		var x := cx - 293 + 198 * i
		for j in 4:
			var height := 130 + ((i * 3 + j * 2) % 5) * 13
			var rect := Rect2(x + 11 + j * 41, y + 208 - height, 40, height)
			var color: Color = colors[(i * 2 + j) % colors.size()]
			var spine = ui.box(ui.page, rect, color, 6, Color("#4b2720"))
			for stripe in [12, 20, height - 23, height - 15]:
				ui.box(spine, Rect2(4, stripe, 32, 3), ui.HONEY, 1)
			var gem = ui.box(spine, Rect2(20, height / 2.0 - 11, 16, 16), Color.TRANSPARENT, 2, ui.HONEY)
			gem.rotation = PI / 4
		var label := Rect2(x, y + 242, 190, 66)
		var tried := i in misses
		ui.box(ui.page, label, Color("#ead5b1") if tried else ui.TEAL, 33, ui.HONEY, 3)
		ui.caption(ui.page, label, "Пусто" if tried else PLACES[i], 26, ui.INK if tried else ui.PAPER, true)
		if not tried:
			ui.touch(ui.page, Rect2(x, y, 190, 312), PLACES[i], ui.check_shelf.bind(i))
	ui.box(ui.page, Rect2(cx - 312, y + 208, 624, 24), Color("#a5532a"), 6, Color("#e49f60"), 3)
