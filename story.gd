extends RefCounted

const REQUEST := "Мы с дедушкой хотим почитать про путешествия. Только до сна у нас всего десять минут!"
const QUESTION := "А куда хочется отправиться?"
const HINT := "К морю! Дедушка раньше работал на маяке. Вот бы успеть прочитать целую историю перед сном!"
const BOOKS := [
	{
		"title": "За синим\nгоризонтом",
		"cover": preload("res://assets/voyage.svg"),
		"summary": "Большой роман о кругосветном плавании. От первой до последней страницы — ни одной остановки!",
		"reply": "Целый роман за десять минут? Мы же уснём на первой странице! Есть что-нибудь покороче?",
		"fits": false,
	},
	{
		"title": "Письма\nс маяка",
		"cover": preload("res://assets/light.svg"),
		"summary": "Семь коротких историй о море и старом маяке. Каждую можно прочитать за пять минут.",
		"reply": "Успеем прочесть даже две! А потом дедушка расскажет про свой маяк. Спасибо!",
		"fits": true,
	},
	{
		"title": "Сад\nна крыше",
		"cover": preload("res://assets/garden.svg"),
		"summary": "Короткие рассказы о соседях, которые вырастили сад на крыше городского дома.",
		"reply": "Какой чудесный сад! Но дедушка так скучает по морю… Может, найдётся что-то о нём?",
		"fits": false,
	},
]

var selected := -1
var asked := false
var completed := false
var speech := REQUEST

func ask() -> void:
	if not completed and not asked:
		asked = true
		selected = -1
		speech = HINT

func choose(index: int) -> void:
	if not completed and index >= 0 and index < BOOKS.size():
		selected = -1 if selected == index else index

func give() -> void:
	if completed or selected == -1:
		return
	var book: Dictionary = BOOKS[selected]
	speech = book.reply
	completed = book.fits
	selected = -1
