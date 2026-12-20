extends RefCounted

# Меню запоминает место только до возвращения за стойку.
enum { HOME, LIBRARY, STORIES, COLLECTIONS, SETTINGS, SEARCH, HELP, TASKS, PATH, BOOK, ARTICLE, SHELVES, PINS }
var mentor := preload("res://mentor.gd").new()
var trail := []
const TABS := ["Главное", "Места и друзья", "Кампании", "Коллекции"]
const GREEN := Color("#164d48")
const PLUM := Color("#493153")
const GOLD := Color("#ffd88d")
const CREAM := Color("#fff1d2")
const ROWS := 6
var tab := HOME
var overlay := -1
var query := ""
var page := 0

func reset() -> void:
	tab = HOME
	trail.clear()
	mentor.requested = false
	close_overlay()

func close_overlay() -> void:
	overlay = -1 if trail.is_empty() else trail.pop_back()
	if overlay<0:
		query = ""
		page = 0

func choose(i:int) -> void:
	if i < SETTINGS: tab = i
	else:
		if overlay>=0: trail.append(overlay)
		overlay = i

func read(i:int) -> void:
	mentor.article = i
	choose(ARTICLE)

func simple(ui) -> Array:
	var s = ui.story
	return [
		["Моя смена",resume_hint(ui),10,mentor.resume.bind(ui,true)],
		["Библиотека","Открыто мест · %d из 8" % mini(8,s.calendar_day),ui.atlas.Hall.HALL,choose.bind(PATH)],
		["Задания","Сегодня готово · %d из 4" % mentor.progress(s).count(true),1,choose.bind(TASKS)],
		["Рыжик","Погладить кота и найти закладки",ui.bulletin.scene(6),panel.bind(ui,ui.open_hideout)],
		["Настройки","Звук, графика и текст",5,choose.bind(SETTINGS)]
	]

func help_rows(ui) -> Array:
	var s = ui.story
	var active:bool = s.lesson==s.Lesson.ACTIVE
	return [
		["Справочник","Ответы и переходы к разделам",10,choose.bind(BOOK)],
		["Задания","Что делать дальше?",1,choose.bind(TASKS)],
		["Завершить урок" if active else "Смена с Рыжиком","Подсказки во время игры",ui.bulletin.scene(6),mentor.stop.bind(ui) if active else mentor.start.bind(ui,true)],
		["Обучение","Потренироваться без затрат",7,panel.bind(ui,ui.guide.show.bind(ui.guide.Mode.GUIDE))],
		["Подсказки · "+("вкл" if s.idle_tips else "выкл"),"Советы после паузы в игре",2,ui.atlas.change.bind(s,"idle_tips",2)],
		["Полное меню" if s.simple_menu else "Простое меню","Переключить вид меню",6,mentor.toggle_mode.bind(ui)]
	]

func panel(ui, action:Callable) -> void:
	ui.settings = true
	ui.atlas.go(ui.atlas.Page.CLOSED)
	action.call()

func board(ui, i:int) -> void:
	panel(ui, ui.bulletin.show)
	ui.bulletin.enter(i, ui.story)

func room(ui, i:int) -> void:
	panel(ui, ui.expansion.show_plan)
	ui.expansion.enter(i, ui.story.rooms)
	if i == ui.expansion.Cafe.ROOM and ui.story.rooms.progress[i] >= 0:
		ui.cafe.show(ui.story)

func mail(ui) -> void:
	ui.atlas.go(ui.atlas.Page.LIVE)
	ui.atlas.Hall.Post.open(ui, ui.atlas.hall_state.mail)

# Заголовок, подсказка, иллюстрация, переход и дополнительные слова для поиска.
func sections(ui, group:int) -> Array:
	var a = ui.atlas
	var p = a.Page
	var s = ui.story
	match group:
		HOME: return [
			["Мой день","Планы, разговоры и очередь",7,ui.hearth.open,"расписание"],
			["Живой зал","Читатели, Рыжик и почта",a.Hall.HALL,a.go.bind(p.LIVE)],
			["Открытия","Карта города, сад и каталог",6,a.go.bind(p.NEWS)],
			["У камина","Отдохните с котом под сказку",19,a.go.bind(p.REST),"камин отдых"],
			["Обучение","Как подобрать и выдать книгу",10,panel.bind(ui,ui.guide.show.bind(ui.guide.Mode.GUIDE)),"помощь начать"],
			["Мой профиль","Имя, аватар и копии игры",12,a.go.bind(p.PROFILE),"сохранения"]
		]
		LIBRARY: return [
			["Расширение","Комнаты, дворик и мастерская",7,panel.bind(ui,ui.expansion.show_plan),"помещения"],
			["Читальный зал","Книги, выданные за неделю",10,panel.bind(ui,ui.show_collection)],
			["Друзья","Знакомые читатели и дружба",2,panel.bind(ui,ui.friends.show_list)],
			["Афиша","Праздники, этажи и библиобус",20,panel.bind(ui,ui.bulletin.show)],
			["В город","Прогулки по улицам",6,panel.bind(ui,ui.walk.show)],
			["Домой","Обустроить квартиру",5,panel.bind(ui,ui.apartment.show),"дом мебель"]
		]
		STORIES: return [
			[ui.Story.Mystery.TITLE,"Расследование и улики",11,panel.bind(ui,ui.campaign.show),"сюжет кампания"],
			["Событие дня","Сегодняшняя встреча",3,ui.annals.open.bind(ui.annals.Screen.EVENT,false,true)],
			["Полночь","Загадки ночной библиотеки",9,a.go.bind(p.QUEST)],
			["Кампания","Главы из «Моего дня»",15,ui.hearth.open.bind(ui.hearth.TALE)],
			["Летопись","Мечты, магия и награды",17,ui.annals.open],
			["Наследие","Миры, поколения и судьбы",18,ui.heritage.open]
		]
		COLLECTIONS: return [
			["Каталог","Книги и заметки читателей",10,a.go.bind(p.BOOKS)],
			["Тайник Рыжика · %d/7" % s.bookmarks,"Собранные закладки",ui.bulletin.scene(6),panel.bind(ui,ui.open_hideout),"кот"],
			["Альбом гостей · %d/7" % s.portrait_count(),"Портреты ночных посетителей",13,panel.bind(ui,ui.open_album)],
			["Письма на полях","Открытки · %d/6" % s.postcard_count(),1,panel.bind(ui,ui.mail.show)],
			["Выставки","Календарь времён года",8,panel.bind(ui,ui.exhibition.show.bind(s.season)),"сезоны"],
			["Достижения","Ваши успехи и награды",21,panel.bind(ui,ui.honors.show)]
		]
		SETTINGS: return [
			["Музыка · "+("вкл" if s.music else "выкл"),"Включить или выключить",19,ui.toggle_sound.bind(0),"звук"],
			["Звуки · "+("вкл" if s.effects else "выкл"),"Эффекты и звуки зала",4,ui.toggle_sound.bind(1)],
			["Мелодия · "+ui.sound.TITLES[s.track],"Выбрать следующую мелодию",20,ui.change_track,"музыка"],
			["Громкость","Настроить музыку и звуки",3,panel.bind(ui,ui.guide.show.bind(ui.guide.Mode.LEVELS))],
			["Графика и музыка","Качество и экономия заряда",6,a.open_options,"батарея"],
			["Параметры","Размер текста и перенос игры",10,ui.annals.open.bind(ui.annals.Screen.SETTINGS,true),"шрифт настройки"]
		]
	return []

func directory(ui) -> Array:
	var all := []
	for i in SEARCH: all.append_array(sections(ui,i))
	all.append(["Почта у окна","Живой зал",ui.atlas.Hall.Post.BIRD,mail.bind(ui),"воробей письмо"])
	for i in [0,1,3,4,5]:
		all.append([["Карта города","Сад","","Вечера","Рыжик","Дизайнер"][i],"Открытия",[6,8,10,20,ui.bulletin.scene(6),23][i],ui.atlas.discover.bind(ui,i)])
	for i in range(1,ui.hearth.NAMES.size()):
		if i!=ui.hearth.TALE:
			all.append([ui.hearth.NAMES[i],"Мой день",ui.hearth.PICS[i],ui.hearth.open.bind(i)])
	for i in range(1,ui.annals.Screen.SETTINGS):
		if i!=ui.annals.Screen.EVENT:
			all.append([ui.annals.LABELS[i],"Летопись",11,ui.annals.open.bind(i,false,true)])
	for i in range(1,ui.bulletin.Page.INDEX):
		all.append([ui.bulletin.NAMES[i],"Афиша",20,board.bind(ui,i)])
	for i in ui.expansion.Rooms.NAMES.size():
		var title:String = "Книжное кафе" if i==ui.expansion.Cafe.ROOM else ui.expansion.Rooms.NAMES[i]
		all.append([title,"Расширение",7,room.bind(ui,i),ui.expansion.Rooms.NAMES[i]])
	all.append(["Библиотечный дворик","Расширение",8,panel.bind(ui,ui.yard.show),"двор"])
	all.append(["Мастерская","Реставрация книг",5,panel.bind(ui,ui.workshop.show)])
	all.append(["Помощники","Сотрудники библиотеки",2,panel.bind(ui,ui.team.show.bind(ui.story.staff)),"команда"])
	all.append(["Справочник","Советы для новичков",10,choose.bind(BOOK),"помощь Рыжика"])
	all.append(["Задания","Дела и подсказки на сегодня",7,choose.bind(TASKS),"цели"])
	all.append(["Помощь","Вид меню и подсказки",ui.bulletin.scene(6),choose.bind(HELP),"простое меню"])
	all.append(["Город читателей","Гости, прогулки и фестиваль",6,ui.district.open,"витрина клуб газета чернильный город"])
	all.append(["Размер и копии","Масштаб и история сохранений",12,ui.district.open.bind(ui.district.COPIES),"настройки профиль резерв"])
	for i in ui.district.TITLES.size():
		all.append([ui.district.TITLES[i],"Город читателей",6,ui.district.open.bind(i)])
	for route in ui.year.ROUTES:
		all.append([route[0],route[1],11,ui.year.show.bind(route[2])])
	for route in ui.haven.ROUTES110+ui.haven.ROUTES120+ui.haven.ROUTES130:
		all.append([route[0],route[1],11,ui.haven.show.bind(route[2])])
	for i in all.size():
		if all[i].size()==4: all[i].append("")
		all[i].append(i)
	return all

func resume_hint(ui) -> String:
	var s = ui.story
	if s.hiding_place >= 0 or ui.found >= 0: return "К Рыжику"
	if not ui.arrival.is_stopped(): return "Ждём читателя"
	match s.stage:
		ui.Stage.REQUEST, ui.Stage.THANKS: return "К стойке · "+s.reader.name
		ui.Stage.SHOP: return "К выбору украшения"
		ui.Stage.FINAL: return "К итогам недели"
		ui.Stage.HALL: return "В зал после смены"
	return "В библиотеку"

func draw(ui) -> void:
	var cx:float = ui.size.x/2
	var bottom:float = ui.size.y-154
	var y := 414.0 if overlay<0 else 248.0
	ui.picture(preload("res://assets/live_hall.png"),Rect2(Vector2.ZERO,ui.size))
	ui.box(ui.page,Rect2(Vector2.ZERO,ui.size),Color("#21182798"),0)
	ui.box(ui.page,Rect2(cx-337,43,674,bottom-54),Color("#301e29ee"),32,GOLD,6)
	var basic:bool = ui.story.simple_menu and overlay<0
	var title:String = {SEARCH:"Поиск",SETTINGS:"Настройки",HELP:"Помощь",TASKS:"Задания",PATH:"Библиотека",BOOK:"Справочник",ARTICLE:"Справочник",PINS:"Избранное",SHELVES:"Коллекции"}.get(overlay,"Меню")
	if overlay<0:
		ui.atlas.button(ui,Rect2(cx-316,57,304,78),"Город читателей",ui.district.open,GREEN,24)
		var pin:=Rect2(cx,57,84,78)
		ui.box(ui.page,pin,PLUM,20,GOLD)
		ui.star(pin.get_center(),26)
		ui.touch(ui.page,pin,"Избранное",choose.bind(PINS))
	else:
		ui.caption(ui.page,Rect2(cx-306,58,355,74),title,35,CREAM,true).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	if basic:
		ui.atlas.button(ui,Rect2(cx+96,57,223,78),"Помощь",choose.bind(HELP),PLUM,25)
		ui.atlas.button(ui,Rect2(cx+144,150,172,80),"Карта",ui.haven.show.bind(ui.haven.PORT),GREEN,25)
		ui.atlas.button(ui,Rect2(cx-315,150,440,80),"Справочник",choose.bind(BOOK),GREEN,26)
	elif overlay<0:
		ui.atlas.button(ui,Rect2(cx+96,57,223,78),"Настройки",choose.bind(SETTINGS),PLUM,25)
		ui.atlas.button(ui,Rect2(cx-316,150,270,80),"Поиск по игре",choose.bind(SEARCH),PLUM,25)
		ui.atlas.button(ui,Rect2(cx-35,150,168,80),"Помощь",choose.bind(HELP),PLUM,25)
		ui.atlas.button(ui,Rect2(cx+144,150,172,80),"Карта",ui.haven.show.bind(ui.haven.PORT),GREEN,25)
		for i in TABS.size():
			var r := Rect2(cx-316+(i%2)*320,244+(i/2)*82,312,76)
			ui.box(ui.page,r,GOLD if tab==i else GREEN,14)
			ui.caption(ui.page,r,TABS[i],24,PLUM if tab==i else CREAM,true)
			ui.touch(ui.page,r,TABS[i],choose.bind(i))
	else:
		ui.atlas.button(ui,Rect2(cx+56,57,263,78),"К меню" if trail.is_empty() else "Назад",close_overlay,PLUM,25)
	if overlay<0:
		var labels:=["Библиотека","Город","Стойка","Истории","Профиль"]
		var routes:=[ui.year.LIB,ui.year.CITY,-1,ui.year.STORIES,ui.year.ME]
		for k in 5:
			var r:=Rect2(cx-331+k*133,bottom,130,114)
			ui.box(ui.page,r,GREEN if k==2 else PLUM,21,GOLD,4)
			ui.picture(ui.year.place([0,5,2,13,11][k]),Rect2(r.position.x+29,bottom+10,72,52))
			ui.caption(ui.page,Rect2(r.position.x,bottom+62,130,45),labels[k],16 if k==0 else 21,CREAM,true)
			ui.touch(ui.page,r,"Продолжить" if k==2 else "Раздел · "+labels[k],mentor.resume.bind(ui) if k==2 else ui.year.show.bind(routes[k]))
	else:
		var resume := Rect2(cx-330,bottom,660,114)
		ui.box(ui.page,resume,GREEN,32,GOLD,6)
		var label := "Свернуть" if overlay==TASKS else "Продолжить"
		ui.caption(ui.page,Rect2(cx-310,bottom+7,620,54),label,33,CREAM,true)
		ui.caption(ui.page,Rect2(cx-312,bottom+59,624,45),resume_hint(ui),25,GOLD)
		ui.touch(ui.page,resume,label,mentor.resume.bind(ui))
	if basic:
		draw_rows(ui,simple(ui),248,bottom-138,5)
		ui.atlas.button(ui,Rect2(cx-306,bottom-118,612,83),"Полное меню",mentor.toggle_mode.bind(ui),PLUM,26)
	elif overlay==TASKS: mentor.tasks(ui,cx,bottom)
	elif overlay==PATH: mentor.path(ui,cx,bottom)
	elif overlay==ARTICLE: mentor.read_article(ui,cx,bottom)
	elif overlay==SHELVES: draw_rows(ui,sections(ui,COLLECTIONS),154,bottom-24)
	elif overlay==BOOK:
		var list := []
		for i in mentor.ARTICLES.size():
			var item:Array = mentor.ARTICLES[i]
			list.append([item[0],item[2],item[3],read.bind(i)])
		draw_rows(ui,list,154,bottom-24)
	elif overlay==HELP:
		draw_rows(ui,help_rows(ui),154,bottom-24)
	elif overlay==PINS:
		var list:=[]
		var all:=directory(ui)
		for index in ui.story.district.state.pins:
			if index<all.size(): list.append(all[index])
		ui.atlas.button(ui,Rect2(cx-316,150,632,80),"Выбрать в поиске",choose.bind(SEARCH),GREEN)
		if list.is_empty():
			ui.caption(ui.page,Rect2(cx-268,290,536,260),"Нажмите звезду рядом с разделом в поиске. Здесь поместятся шесть любимых разделов.",28,CREAM,true)
		draw_rows(ui,list,248,bottom-24)
	elif overlay==SEARCH:
		search_field(ui,cx)
	else:
		if overlay==SETTINGS:
			ui.atlas.button(ui,Rect2(cx-316,150,314,80),"К заставке",ui.atlas.go.bind(ui.atlas.Page.TITLE),GREEN,24)
			ui.atlas.button(ui,Rect2(cx+10,150,306,80),"Размер и копии",ui.district.open.bind(ui.district.COPIES),GREEN,24)
		draw_rows(ui,sections(ui,tab if overlay<0 else overlay),y,bottom-24)

func draw_rows(ui, items:Array, top:float, bottom:float, count:=ROWS) -> void:
	var cx:float = ui.size.x/2
	var step := (bottom-top)/count
	for i in items.size():
		var entry:Array = items[i]
		var y := top+i*step
		var r := Rect2(cx-315,y,630,step-10)
		var mid := r.get_center().y
		ui.box(ui.page,r,CREAM,18,GOLD,3)
		var image:Texture2D = entry[2] if entry[2] is Texture2D else ui.atlas.tile(entry[2])
		ui.picture(image,Rect2(cx-300,mid-41,90,82))
		var label:String = entry[0]
		var title = ui.caption(ui.page,Rect2(cx-192,mid-45,463,49),label,28 if label.length()<22 else 24,ui.INK,true)
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		var hint = ui.caption(ui.page,Rect2(cx-192,mid+4,460,40),entry[1],23,GREEN)
		hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		if overlay in [SEARCH,PINS]:
			var id:int=entry[5]
			var pins:PackedInt32Array=ui.story.district.state.pins
			var pin:=Rect2(cx+233,mid-39,78,78)
			ui.box(ui.page,pin,GREEN if id in pins else PLUM,18)
			var icon=ui.star(pin.get_center(),25)
			if id not in pins: icon.color=Color("#917b99")
			ui.touch(ui.page,pin,"Закрепить · "+label,toggle_pin.bind(ui,id))
			r.size.x-=84
			title.size.x=420
			hint.size.x=420
			if title.get_minimum_size().y>50: title.add_theme_font_size_override("font_size",21)
			if hint.get_minimum_size().y>40: hint.add_theme_font_size_override("font_size",19)
		else:
			ui.caption(ui.page,Rect2(cx+264,mid-36,46,68),"›",44,GREEN,true)
		ui.touch(ui.page,r,label,entry[3])

func toggle_pin(ui,id:int) -> void:
	var pins:PackedInt32Array=ui.story.district.state.pins
	if id<0: return
	if id in pins: pins.remove_at(pins.find(id))
	elif pins.size()<6: pins.append(id)
	else: overlay=PINS
	ui.story.district.state.pins=pins

func search_field(ui,cx:float) -> void:
	var field := LineEdit.new()
	field.name = "SectionSearch"
	field.position = Vector2(cx-313,149)
	field.size = Vector2(626,83)
	field.placeholder_text = "Например, кафе или Рыжик"
	field.accessibility_name = "Поиск по игре"
	field.clear_button_enabled = true
	field.max_length = 48
	var style := StyleBoxFlat.new()
	style.bg_color = GREEN
	style.border_color = GOLD
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.content_margin_left = 22
	style.content_margin_right = 16
	field.add_theme_stylebox_override("normal",style)
	field.add_theme_color_override("font_color",CREAM)
	field.add_theme_color_override("font_placeholder_color",CREAM)
	field.add_theme_font_size_override("font_size",28)
	field.text = query
	ui.page.add_child(field)
	field.text_submitted.connect(func(_value): field.release_focus())
	var first:int = ui.page.get_child_count()
	field.text_changed.connect(filter.bind(ui,first))
	results(ui)

func filter(value:String,ui,first:int) -> void:
	query = value
	page = 0
	# Поле и мобильная клавиатура остаются на месте при наборе.
	while ui.page.get_child_count()>first:
		var old = ui.page.get_child(first)
		ui.page.remove_child(old)
		old.queue_free()
	results(ui)

func turn(delta:int) -> void:
	page += delta

func normalized(text:String) -> String:
	return text.strip_edges().to_lower().replace("ё","е")

func results(ui) -> void:
	var cx:float = ui.size.x/2
	var y:float = ui.size.y-266
	var exact := []
	var matches := []
	var rest := []
	var term := normalized(query)
	for item in directory(ui):
		if term == normalized(ui.localize(item[0])) or term==normalized(item[0]): exact.append(item)
		elif term.is_empty() or term in normalized(item[0]) or term in normalized(ui.localize(item[0])): matches.append(item)
		elif term in normalized(item[1]+" "+item[4]+" "+ui.localize(item[1])): rest.append(item)
	matches = exact + matches + rest
	if matches.is_empty():
		ui.caption(ui.page,Rect2(cx-286,281,572,169),"Ничего не нашли.\nПопробуйте «сад» или «книги».",29,CREAM,true)
		return
	var pages := ceili(float(matches.size())/ROWS)
	page = clampi(page,0,pages-1)
	draw_rows(ui,matches.slice(page*ROWS,(page+1)*ROWS),249,y-10)
	if page>0: ui.atlas.button(ui,Rect2(cx-310,y,201,82),"Раньше",turn.bind(-1),PLUM,23)
	if pages>1: ui.caption(ui.page,Rect2(cx-108,y,216,82),"%d из %d" % [page+1,pages],25,CREAM,true)
	if page+1<pages: ui.atlas.button(ui,Rect2(cx+109,y,201,82),"Дальше",turn.bind(1),PLUM,23)
