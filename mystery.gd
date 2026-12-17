extends RefCounted

enum Phase { STORY, LOCK, CHOICE, RESULT, FINISHED }
const TITLE := "Тайна старой библиотеки"
const TITLES := ["Письмо без марки", "Забытый каталог", "Маяк для кита", "Сад за калиткой", "Трамвай над городом", "Зал последних строк"]
const STORIES := [
	"Из-под двери скользнул конверт. Рыжик прижал его лапой. На сургуче дрожала крошечная бумажная птица.\n\n«Я летаю между страницами уже сто лет. Помогите мне закончить полёт».",
	"За часами открылась лестница в тайную картотеку. Сотни ящиков тихонько тикали.\n\nВ одном лежали три книги и записка от Ильи, Лиды и Егора, основателей библиотеки.",
	"Рыжик ступил на синюю страницу. Брызги тут же намочили ему усы. На скалах погас маяк.\n\n«Я помню голос смотрителя», — пропел кит. В ответ из тумана донеслись четыре гудка.",
]
const CLUES := [
	"Соберите последние буквы строк.\nЗа переплётом прячется ключ\nВ окошко заглянула луна\nНа полке дремлет рыжий лис\nКуда ведут его следы?",
	"«Открой путеводные книги по порядку. Сад идёт сразу после моря. Последним звенит трамвай».",
	"Кит поёт. Ответьте ему в том же порядке. Высокую ноту отмечает звезда, низкую — волна.",
	"Коснитесь печатей в порядке роста яблони. Начните с того, что прячется в земле.",
	"Билет годится на обратный путь. Наберите номера остановок от последней к первой.\n\nТуда  ·  7 → 2 → 9 → 4",
	"На полях три обрывка имени. Сначала идёт слог из маяка, затем из сада, в конце из трамвая.\n\nВспомните, что нашёл Рыжик.",
]
const KEYS := [
	["С", "Ы", "Ч", "А"], ["Сад", "Трамвай", "Маяк"], ["Звезда", "Волна"],
	["Цветок", "Яблоко", "Семя", "Росток"], ["2", "4", "7", "9"], ["КА", "ИС", "КОР"],
]
const CODES := [[2, 3, 0, 1], [2, 0, 1], [0, 1, 1, 0], [2, 3, 0, 1], [1, 3, 0, 2], [1, 2, 0]]
const HINTS := [
	"Что тикает и показывает время? Слово начинается на «Ч» и заканчивается на «Ы».",
	"Сначала маяк у моря, затем сад и трамвай.",
	"Звезда, две волны и снова звезда.",
	"Из семени вырастет росток. После цветения появится плод.",
	"Читайте справа налево. Сначала 4, потом 9, 2 и 7.",
	"Маяк — ИС, сад — КОР, трамвай — КА.",
]
const QUESTIONS := [
	"Маяк вспыхнул. В его луче проступило «ИС». Бумажная ласточка села на плечо Рыжика.\n\n«Куда мне светить?» — спросил маяк.",
	"Пакетик раскрылся. На сгибе бумаги виднелось «КОР». Ласточка подхватила клювом семечко.\n\nГде вырастет новая яблоня?",
	"Билет звякнул, как монетка. На обороте стояло «КА». За стеклом показалась библиотека.\n\nГде прозвенит звонок трамвая?",
]
const OPTIONS := [
	["Осветить родную бухту", "Проложить путь за горизонт"],
	["У окна библиотеки", "На далёком острове"],
	["У библиотечного крыльца", "Высоко над крышами"],
]
const RESULTS := [
	["Из конверта выпала минутная стрелка. Рыжик встал на задние лапы и вставил её в старые часы. На тринадцатом ударе распахнулась потайная дверь."],
	["Книги раскрылись веером. Между ними металась бумажная ласточка. На её крыльях бледнели чернила.\n\n«У меня было имя. Наши трое друзей спрятали его по кусочкам в своих книгах»."],
	["Кит проводил лодки в бухту. Рыжик унёс с причала тёплый огонёк в стеклянной банке.", "Луч лёг золотой дорожкой на море. Кит поплыл по ней, а Рыжик подобрал карту далёких островов."],
	["Корни обняли фундамент. В открытое окно потянулась ветка, на которой можно свить гнездо.", "Ветер унёс семечко за море. На далёком острове впервые зацвела яблоня. Лис помахал ей хвостом."],
	["На крыльцо выбежали читатели. Каждый держал по листочку бумаги для ласточкиного гнезда.", "Звонок разбудил перелётных птиц. Они выстроились над крышами, готовые показать ласточке дорогу."],
	["«Искорка!» Ласточка встрепенулась. На белых страницах проявились ваши следы.\n\n«Теперь я знаю, как закончить сказку. Вы уже написали последнюю строчку своими поступками»."],
]
const FRAGMENTS := ["ИС", "КОР", "КА"]
const END_NAMES := ["Гнездо у окна", "Крылатая библиотека", "Новое созвездие"]
const ENDINGS := [
	"В свете маяка Искорка увидела знакомое крыльцо. На яблоневой ветке её ждало гнездо из писем.\n\nТеперь по утрам Рыжик находит в нём свежую сказку. Иногда совсем короткую, длиной в одно «мур».",
	"Искорке хотелось и в путь, и домой. Она подарила крылья четвёртой книге. С тех пор та поутру развозит сказки по городу, а к вечеру возвращается на полку.\n\nРыжик записался в экипаж.",
	"Маяк осветил дорогу к острову. Под звон трамвая Искорка взлетела выше птиц и рассыпалась звёздами.\n\nВ море появилось новое созвездие. Теперь даже в самую тёмную ночь кит находит дорогу к цветущей яблоне.",
]
const END_HINTS := ["Трижды позовите ласточку домой.", "Оставьте место и дому, и дороге.", "Трижды выберите дальний путь."]

var chapter := 0
var phase := Phase.STORY
var matched := 0
var decisions := 0
var endings := 0

static func ending(route: int) -> int:
	if route == 0:
		return 0
	return 2 if route == 7 else 1

func ending_count() -> int:
	return int(endings & 1) + int((endings >> 1) & 1) + int((endings >> 2) & 1)

func has_ending(i: int) -> bool:
	return i >= 0 and i < END_NAMES.size() and (endings & (1 << i)) != 0

func story_text() -> String:
	# Предыдущий выбор меняет встречу в следующей книге.
	if chapter == 3:
		var object := "Огонёк из бухты согрел замок калитки." if (decisions & 1) == 0 else "На карте островов Рыжик нашёл зелёную калитку."
		return object + "\n\nЛис протянул пакетик семян. «Лида велела открыть его, когда сад расскажет, как рождается яблоко»."
	if chapter == 4:
		var scent := "Цветы с ветки у окна" if (decisions & 2) == 0 else "Лепестки с далёкого острова"
		return scent + " легли на рельсы. Из пурпурной страницы выехал трамвай. В фуражке Егора нашлась записка.\n\n«Последний рейс. Довезите птицу до конца»."
	if chapter == 5:
		var help := "Читатели распахнули дверь." if (decisions & 4) == 0 else "Птицы подхватили вагон."
		return help + " В тайном зале лежала четвёртая книга.\n\n«Мы придумали ласточку. Куда ей лететь, решит тот, кто вспомнит её имя»."
	return STORIES[chapter]

func result_text() -> String:
	var branch := (decisions >> (chapter - 2)) & 1 if chapter in [2, 3, 4] else 0
	return RESULTS[chapter][branch]

func advance() -> void:
	if phase == Phase.STORY:
		phase = Phase.LOCK
	elif phase == Phase.RESULT:
		if chapter == TITLES.size() - 1:
			phase = Phase.FINISHED
			endings |= 1 << ending(decisions)
		else:
			chapter += 1
			phase = Phase.STORY

func press_key(key: int) -> bool:
	if phase != Phase.LOCK or CODES[chapter][matched] != key:
		return false
	matched += 1
	if matched == CODES[chapter].size():
		matched = 0
		phase = Phase.CHOICE if chapter in [2, 3, 4] else Phase.RESULT
	return true

func choose(i: int) -> void:
	if phase != Phase.CHOICE or i not in [0, 1]:
		return
	decisions |= i << (chapter - 2)
	phase = Phase.RESULT

func replay() -> void:
	if phase == Phase.FINISHED:
		chapter = 0
		phase = Phase.STORY
		decisions = 0
		matched = 0

func snapshot() -> Dictionary:
	return {"chapter": chapter, "phase": phase, "matched": matched, "decisions": decisions, "endings": endings}

func restore(data: Dictionary) -> void:
	chapter = data.chapter
	phase = data.phase
	matched = data.matched
	decisions = data.decisions
	endings = data.endings

static func valid(data) -> bool:
	if not data is Dictionary:
		return false
	for field in ["chapter", "phase", "matched", "decisions", "endings"]:
		if not data.get(field) is int:
			return false
	if data.chapter < 0 or data.chapter >= TITLES.size() or data.phase not in Phase.values():
		return false
	if data.phase == Phase.CHOICE and data.chapter not in [2, 3, 4]:
		return false
	if data.matched < 0 or data.matched >= CODES[data.chapter].size() or (data.phase != Phase.LOCK and data.matched != 0):
		return false
	var choices := clampi(data.chapter - 2 + int(data.phase == Phase.RESULT), 0, 3)
	if data.decisions < 0 or data.decisions >= (1 << choices) or data.endings < 0 or data.endings > 7:
		return false
	return data.phase != Phase.FINISHED or (data.chapter == 5 and (data.endings & (1 << ending(data.decisions))) != 0)

# Записи выводятся из текущего прохождения. Варианты из других веток не раскрываем.
func clue_count() -> int:
	return chapter + int(phase in [Phase.CHOICE, Phase.RESULT, Phase.FINISHED])

func journal_entry(i: int) -> String:
	if i < 0 or i >= clue_count():
		return ""
	if i == 0:
		return "ЧАСЫ · За циферблатом нашлась лестница."
	if i == 1:
		return "Каталог · Маяк, сад, трамвай."
	if i == 5:
		return "Зал · Имя ласточки — Искорка."
	var picked := "Решение впереди"
	if i < chapter or phase == Phase.RESULT:
		picked = OPTIONS[i - 2][(decisions >> (i - 2)) & 1]
	return "%s · %s" % [FRAGMENTS[i - 2], picked]
