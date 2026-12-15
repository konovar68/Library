extends RefCounted

const Town = preload("res://town.gd")
const Catalog = preload("res://catalog.gd")
const FIRST_GUEST := 14
const FIRST_PORTRAIT := 9
const GUESTS := [
	{
		"name": "Лунолис", "source": "fox", "title": "Рыжий пекарь",
		"secret": "Каждое полнолуние он оставляет на подоконнике пирог. К утру от него остаётся только тонкий месяц.",
		"requests": [{
			"request": "В мой лунный пирог попала тень! Хочу испечь новый, с овощами.", "question": "Что будет внутри?",
			"hint": "Перец и зелень. Нужен рецепт несладкой начинки.", "books": ["pie","bread","fox"],
			"thanks": "Луна съела два куска! Держите на память мой портрет.",
		}, {
			"request": "У луны день рождения! Она хочет сладкие завитки вместо пирога.", "question": "Чем они пахнут?",
			"hint": "Корицей. Хочу свернуть тесто улиткой.", "books": ["bread","fox","pie"],
			"thanks": "Угощу даже самую дальнюю звезду!",
		}],
	},
	{
		"name": "Полярка", "source": "stars", "title": "Хранительница севера",
		"secret": "Она отмечает гнёзда на звёздной карте. Если птица сбилась с пути, над её домом загорается звезда.",
		"requests": [{
			"request": "Слышу щебет из другой главы. Кто поселился за моим окном?", "question": "Что вы слышите?",
			"hint": "Птичий свист. Хочу узнать птицу по голосу и сделать кормушку.", "books": ["birds","stars","cat"],
			"thanks": "Синицы! Оставлю им крошки на краю созвездия.",
		}, {
			"request": "Ветер растрепал мою карту. Не найду дорогу к северу!", "question": "Откуда вы смотрите?",
			"hint": "С крыши. Вижу ковш и ищу Полярную звезду.", "books": ["stars","city","birds"],
			"thanks": "Спасибо! Теперь у меня снова есть путеводная звезда.",
		}],
	},
	{
		"name": "Фонарик", "source": "light", "title": "Призрак смотрителя",
		"secret": "Смотритель зажигает на полях крошечные маяки. Их свет видят все, кто потерял нужную страницу.",
		"requests": [{
			"request": "Сто лет стерегу маяк. Хочу узнать, что там за горизонтом.", "question": "Надолго уедете?",
			"hint": "У меня целая вечность. Дайте большой роман о кругосветке.", "books": ["voyage","light","ship"],
			"thanks": "Наконец-то я сам отправлюсь в плавание!",
		}, {
			"request": "Вчера из моря приплыло письмо без адреса. Кто довезёт его зимой?", "question": "Какой нужен почтальон?",
			"hint": "Снежный! Прочтём эту сказку на три голоса.", "books": ["winter","light","verse"],
			"thanks": "Снеговик точно не растает в моём тумане.",
		}],
	},
	{
		"name": "Мшистик", "source": "garden", "title": "Дух зелёной крыши",
		"secret": "Ему хватает горсти земли между двумя страницами. Там даже зимой пахнет тёплой травой.",
		"requests": [{
			"request": "Принёс с крыши крошечное семечко. Как вырастить перец в горшке?", "question": "Где он будет расти?",
			"hint": "На окне. Мне нужны рисунки и советы о поливе.", "books": ["plants","garden","flowers"],
			"thanks": "Поставлю рядом со своими грибами. Будем расти вместе!",
		}, {
			"request": "На моих рожках расцвёл незнакомый цветок. Хочу узнать его имя.", "question": "Где вы гуляли?",
			"hint": "На лугу. Помогут рисунки листьев и лепестков.", "books": ["flowers","plants","garden"],
			"thanks": "Ромашка! А я думал, на голове поселилось солнце.",
		}],
	},
	{
		"name": "Складик", "source": "paper", "title": "Бумажный странник",
		"secret": "Он умеет прятаться под видом закладки. Когда книгу открывают, на полях остаются следы птичьих лапок.",
		"requests": [{
			"request": "Боюсь промочить крылья. На чём можно пересечь пруд?", "question": "Что у вас есть?",
			"hint": "Кусочек дерева. Хочу построить модель корабля с мачтой.", "books": ["ship","paper","voyage"],
			"thanks": "Ура! Под парусом мои крылья останутся сухими.",
		}, {
			"request": "Хочу показать на стене, как я летал над городом.", "question": "Что есть под рукой?",
			"hint": "Только лампа и простыня. Нужен спектакль с силуэтами.", "books": ["theater","paper","city"],
			"thanks": "Моя тень такая большая! В неё поместится целая стая.",
		}],
	},
	{
		"name": "Сонница", "source": "verse", "title": "Собирательница снов",
		"secret": "Сонница сушит на крыльях дождевые стихи. Если уснуть под их шорох, во сне можно гулять по облакам.",
		"requests": [{
			"request": "Буквы устали и не могут уснуть. Сыграем им колыбельную?", "question": "Какие инструменты?",
			"hint": "Скрипка и флейта. Только ноты, никаких слов.", "books": ["notes","verse","fox"],
			"thanks": "Слышите? Даже запятые перестали ворочаться.",
		}, {
			"request": "Тучи загрустили. Хочу написать им стихи о весеннем ливне.", "question": "Помочь с рифмой?",
			"hint": "Да! Ищу примеры стихов и упражнения для начинающих.", "books": ["verse","notes","winter"],
			"thanks": "«Капли скачут по стеклу…» Дальше я сама!",
		}],
	},
	{
		"name": "Искрик", "source": "theater", "title": "Дракон из-за ширмы",
		"secret": "Когда у Искрика начинается икота, из пасти вылетают светлячки. Они освещают самые тёмные главы.",
		"requests": [{
			"request": "Рыжик машет хвостом. Это он зовёт меня в свою пещеру?", "question": "Что сделал Рыжик?",
			"hint": "Прижал уши. Мне бы совет врача о поведении котов.", "books": ["cat","fox","birds"],
			"thanks": "Ох, надо дать ему выспаться! Я пока посторожу.",
		}, {
			"request": "Я маленький, но моя тень уже выросла. Она убежала за башню!", "question": "Какую башню?",
			"hint": "С часами. Нужна карта переулков от библиотеки до башни.", "books": ["city","theater","stars"],
			"thanks": "Вот же она, ждёт меня у поворота!",
		}],
	},
]

# У каждой просьбы первая книга подходит. На полке порядок меняется.
const NEIGHBORS := [
	[0, {
			"request": "На кораблике кончилось место для слов. Расскажу сказку одними тенями!", "question": "Что понадобится?",
			"hint": "Лампа, белая простыня и шаблоны для спектакля.", "books": ["theater","paper","winter"],
			"thanks": "Дедушка будет морем, а я — чайкой!",
		}],
	[1, {
			"request": "Синицы съели весь корм. Пока я за зерном, надо занять Рыжика.", "question": "Что он делает?",
			"hint": "Бьёт хвостом по стеклу. Хочу понять кошачьи привычки.", "books": ["cat","birds","plants"],
			"thanks": "Лучше я оставлю ему коробку у окна.",
		}],
	[2, {
			"request": "К нам на чтения придёт целая семья. Какую сказку можно читать втроём?", "question": "О чём мечтают дети?",
			"hint": "О снеге и письмах. И чтобы у всех была роль.", "books": ["winter","fox","light"],
			"thanks": "Сделаю снеговика из трёх булочек!",
		}],
	[5, {
			"request": "Из окна видна башня. Хочу провести друзей к ней короткой дорогой.", "question": "Куда пойдёте?",
			"hint": "К часам через старый город. Нужна карта улиц.", "books": ["city","stars","garden"],
			"thanks": "Путь проходит прямо мимо пекарни!",
		}],
	[6, {
			"request": "В чайной коробке нашла целую пачку цветной бумаги. Сделаю букет.", "question": "Бумагу будем резать?",
			"hint": "Нет, хочу сложить цветы из квадратов без ножниц.", "books": ["paper","flowers","theater"],
			"thanks": "Васильки из бумаги не завянут.",
		}],
	[7, {
			"request": "Дождь отбивает такт по крыше. Хочу превратить его в песню.", "question": "Не хватает нот?",
			"hint": "Музыка есть. Нужны рифмы и стихи про дождь.", "books": ["verse","notes","light"],
			"thanks": "Напишем с Верой новый куплет.",
		}],
	[0, {
			"request": "У нас с дедушкой есть пять минут до автобуса. Почитаем?", "question": "Что вам по душе?",
			"hint": "Море и маяки. Одну короткую историю, пожалуйста!", "books": ["light","voyage","ship"],
			"thanks": "Как раз успеем до остановки.",
		}],
	[1, {
			"request": "Мы устроили собрание садоводов. Как подружить новых соседей?", "question": "О чём им рассказать?",
			"hint": "О том, как люди вместе создали сад на крыше.", "books": ["garden","flowers","plants"],
			"thanks": "Прочту первую историю за чаем.",
		}],
	[2, {
			"request": "У пекарни появились маленькие гости с крыльями. Хочу их подкормить.", "question": "Кто прилетает?",
			"hint": "Городские птицы. Нужна схема кормушки.", "books": ["birds","bread","cat"],
			"thanks": "Повешу за окном, подальше от кота.",
		}],
	[5, {
			"request": "На этот раз в плавание беру младшую сестру. Хочу развеселить её.", "question": "Чем её рассмешить?",
			"hint": "Она любит подпевать лисёнку, который печёт для луны.", "books": ["fox","pie","notes"],
			"thanks": "Петь будем на весь пруд!",
		}],
	[6, {
			"request": "На кухне остался сладкий перец. Хочется испечь что-нибудь с ним.", "question": "Сладкое к чаю?",
			"hint": "Лучше сытный пирог с овощами и травами.", "books": ["pie","bread","plants"],
			"thanks": "Принесу тёплый кусочек библиотекарю.",
		}],
	[7, {
			"request": "Меня позвали в школу музыки. Будем играть с юной флейтисткой.", "question": "Какой нужен дуэт?",
			"hint": "Для скрипки и флейты. О море и ветре, без слов.", "books": ["notes","verse","voyage"],
			"thanks": "Вместе у нас получится настоящий прибой!",
		}],
	[0, {
			"request": "Наш кораблик теперь плывёт по ночному небу. Как узнать, где север?", "question": "Чем будем искать?",
			"hint": "По звёздам! Нужен атлас с рисунками созвездий.", "books": ["stars","city","light"],
			"thanks": "Покажу дедушке небесный ковш.",
		}],
	[5, {
			"request": "Хочу устроить регату во дворе. Нужны корабли для всех друзей.", "question": "Из чего их сделать?",
			"hint": "Из дерева. Нужны чертежи мачты и корпуса.", "books": ["ship","paper","voyage"],
			"thanks": "Отправлю приглашения капитанам!",
		}],
]

# wave = 0 сохраняет старую очередь. В первую неделю знакомства
# новые читатели приходят по одному разу, в следующие — по два.
static func generate(wave := 0) -> PackedInt32Array:
	var people := []
	for start in [0, 6, 12]:
		var group := range(start, mini(start + 6, FIRST_GUEST))
		if (start == 0 and wave > 0) or (start == 6 and wave > 1):
			var first := group.slice(0, 3)
			var second := group.slice(3)
			first.shuffle()
			second.shuffle()
			group.clear()
			for i in 3:
				group.append_array([first[i], second[i]])
		else:
			group.shuffle()
		if not people.is_empty() and portrait(people[-1], wave) == portrait(group[0], wave):
			group.reverse()
		people.append_array(group)
	var guests := range(FIRST_GUEST, FIRST_GUEST + GUESTS.size())
	guests.shuffle()
	var result := PackedInt32Array()
	for i in GUESTS.size():
		var today := [people[i * 2], people[i * 2 + 1], guests[i]]
		today.shuffle()
		if not result.is_empty() and portrait(result[-1], wave) == portrait(today[0], wave):
			today.reverse()
		result.append_array(PackedInt32Array(today))
	return result

static func portrait(id: int, wave := 0) -> int:
	if id >= FIRST_GUEST:
		return FIRST_PORTRAIT + id - FIRST_GUEST
	var slot := Town.SLOTS.find(id)
	if slot >= 0 and slot < mini(wave, 2) * 3:
		return Town.FIRST + slot % 3
	return NEIGHBORS[id][0]

static func valid(order: PackedInt32Array, wave := 0) -> bool:
	if order.size() != FIRST_GUEST + GUESTS.size():
		return false
	var seen := {}
	var last := -1
	for day in GUESTS.size():
		var visitors := []
		var guests := 0
		var newcomers := 0
		for i in 3:
			var id := order[day * 3 + i]
			if id < 0 or id >= order.size() or seen.has(id):
				return false
			if wave > 0 and id < FIRST_GUEST and floori(id / 6.0) != floori(day / 3.0):
				return false
			seen[id] = true
			var face := portrait(id, wave)
			if face in visitors or face == last:
				return false
			newcomers += int(face >= Town.FIRST)
			last = face
			visitors.append(face)
			guests += int(id >= FIRST_GUEST)
		if guests != 1 or newcomers != int(day < mini(wave, 2) * 3):
			return false
	return true

static func person(id: int, week: int, position: int, wave := 0) -> Dictionary:
	var face := portrait(id, wave)
	if face >= Town.FIRST:
		var index := face - Town.FIRST
		var visit := 0 if wave == 1 else 1 + (wave - 2) * 2 + int(id >= 6)
		var stories: Array = Town.STORIES[index]
		var line: Array = stories[visit % stories.size()]
		var options: Array = line[3].duplicate()
		var replies: Array = line[4].duplicate()
		for i in (position + week + id + index) % 3:
			options.push_back(options.pop_front())
			replies.push_back(replies.pop_front())
		return {"name": Town.NAMES[index], "portrait": face, "request": line[0], "question": line[1],
			"hint": line[2], "options": options, "answer": line[3][0], "surprise": line[3][1], "replies": replies}
	var task: Dictionary
	var name: String
	if id >= FIRST_GUEST:
		var guest: Dictionary = GUESTS[id - FIRST_GUEST]
		name = guest.name
		task = guest.requests[week % 2]
	else:
		name = Catalog.READERS[face].name if face < 3 else Catalog.LATER_VISITS[face - 5].name
		# Две группы по шесть просьб идут в одинаковом порядке по портретам.
		# Когда остаётся один из двух визитов, чередуем просьбы по неделям.
		var request_id := id
		if wave >= 2 and id < 12 and (id >= 6) == (wave % 2 == 0):
			request_id = (id + 6) % 12
		task = NEIGHBORS[request_id][1]
	var books: Array = task.books.duplicate()
	var replies := [task.thanks, "Хм… " + task.hint, "Почти! " + task.hint]
	for i in (position + week + id) % 3:
		books.push_back(books.pop_front())
		replies.push_back(replies.pop_front())
	return {"name": name, "portrait": face, "request": task.request, "hint": task.hint,
		"question": task.question, "options": books, "answer": task.books[0],
		"surprise": task.books[1], "replies": replies}
