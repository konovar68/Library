extends RefCounted

const Schedule = preload("res://schedule.gd")
const Night = preload("res://night.gd")
const REGULARS := 6
# Порядок соответствует первым шести читателям и семи гостям из книг.
# Номер каждого письма также задаёт его бит в сохранении.
const LETTERS := [
	["Внучка смотрителя", "Нашёл на чердаке твою жёлтую варежку. Приходи к маяку до заката, дочитаем морскую историю вместе.", "Дедушка вложил в варежку ракушку! Теперь море слышно даже под одеялом."],
	["Огород на окне", "Семена с твоего кухонного подоконника взошли и у нас. Сколько ещё ждать, пока перчики покраснеют?", "Я тоже заглядывал в горшок каждый час. Передайте им мою лейку с тонким носиком."],
	["Пекарня", "В субботу снова придём читать стихи у вашей печки. Оставьте нам завитки с корицей и один без изюма.", "Испекла ещё и съедобные буквы. Малыши сложили из них слово «дом» и тут же его съели."],
	["Модели кораблей", "На берегу пруда нашёлся пропавший парус. Приноси свою деревянную шхуну, ветер сегодня попутный!", "Узнал свой шов на парусе. А на корме теперь будет крошечный спасательный круг."],
	["Луговые цветы", "У тропинки снова зацвёл тот самый синий цветок с резными листьями. Захвати свой гербарий.", "Это василёк! В прошлый раз я его засушила, а сегодня нарисую прямо на лугу."],
	["Скрипач", "Я починила флейту. Настрой скрипку и захвати ноты нашего дуэта, сыграем у реки.", "В последнем такте мы замолчали. И тут с другого берега нам ответил соловей."],
	["Лунный пекарь", "Рыжий друг, сегодня я совсем тонкий месяц. Отрежь мне, пожалуйста, самый узкий ломтик пирога.", "Пришлось печь целых два. Один для месяца на небе, другой для его отражения в пруду."],
	["Звёздная сова", "Над гнездом погасла путеводная звезда. Отметьте наш дом на вашей карте севера, пока птенцы в пути.", "Нашла гнездо у самой кромки карты. Теперь там горит маленькое созвездие Ласточки."],
	["Призрак маяка", "Уважаемый смотритель, в густом тумане потерялась последняя страница. Зажгите над ней свой маяк.", "Поставил фонарь возле точки. Сразу нашлись и страница, и две заблудившиеся запятые."],
	["Дух зелёной крыши", "На крыше пересох сад. Принеси немного мха и те грибы, что растут у тебя на рожках.", "Уложил мох между черепицами. Утром на крыше вырос целый лес высотой в ладошку."],
	["Бумажная птица", "Твоё крыло помялось между страницами. Залетай в переплётную мастерскую, расправим складки.", "Мастер сложил мне из обрезков бумаги крошечного попутчика. Теперь летим вдвоём."],
	["Хранительница снов", "Пришли нам сон в конверте. Только высуши на крыльях дождевые стихи, иначе чернила потекут.", "Послала сон о лете. Если приложить конверт к уху, слышно, как дождь стучит по крыше."],
	["Театральный дракон", "У нашей ширмы погасла лампа. Выручай, нужна одна искорка твоего огненного дыхания для спектакля теней.", "Чихнул за кулисами и зажёг все лампы разом. Зрители решили, что взошло солнце!"],
]

enum Screen { CLOSED, LETTER, RESPONSE, ALBUM, REREAD }
var screen := Screen.CLOSED
var current := -1
var options: Array[int] = []
var missed := -1
var page := 0
var origin := Screen.LETTER
var opened_reply := -1

static func count(week:int) -> int:
	return REGULARS if week==1 else LETTERS.size()

static func reader(i:int) -> String:
	return Schedule.person(i).name if i<REGULARS else Night.GUESTS[i-REGULARS].name

static func face(i:int) -> int:
	return Schedule.person(i).portrait if i<REGULARS else Night.FIRST_PORTRAIT+i-REGULARS

static func delivered(mask:int,i:int) -> bool:
	return (mask & (1<<i)) != 0

static func total(mask:int) -> int:
	var n := 0
	for i in LETTERS.size():
		if delivered(mask,i): n += 1
	return n

func open(story) -> void:
	var mask:int = story.world.mail
	var available := count(story.week)
	var pending := []
	for i in available:
		if not delivered(mask,i): pending.append(i)
	missed = -1
	if pending.is_empty():
		current = -1
		album()
		return
	# Один и тот же конверт после выхода. Выбор не влияет на очередь у стойки.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7300 + mask + available
	current = pending[rng.randi_range(0,pending.size()-1)]
	options.assign([current])
	while options.size()<3:
		var i := rng.randi_range(0,available-1)
		if i not in options: options.insert(rng.randi_range(0,options.size()),i)
	screen = Screen.LETTER

func choose(story,i:int) -> void:
	if screen!=Screen.LETTER or i not in options or i>=count(story.week): return
	if i!=current:
		missed = i
		return
	if delivered(story.world.mail,i): return
	story.world.mail |= 1<<i
	story.world.tokens += 1
	screen = Screen.RESPONSE

func album() -> void:
	origin = screen if current>=0 else Screen.CLOSED
	page = int(current>=REGULARS)
	screen = Screen.ALBUM

func reread(i:int) -> void:
	opened_reply = i
	screen = Screen.REREAD

func back() -> void:
	match screen:
		Screen.REREAD: screen = Screen.ALBUM
		Screen.ALBUM: screen = origin
		_: screen = Screen.CLOSED
