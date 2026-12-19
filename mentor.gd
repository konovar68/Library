extends RefCounted

const GREEN := Color("#164d48")
const PLUM := Color("#493153")
const GOLD := Color("#ffd88d")
const CREAM := Color("#fff1d2")
const IDLE_SECONDS := 20.0
const ARTICLES := [
	["Как получить звёзды?", "За каждую подходящую книгу вы получаете звезду. Ошибаться можно сколько угодно.\n\nПосле третьего читателя нажмите «Итоги смены». Выберите украшение и подтвердите покупку за три звезды.", "К моей смене", 10],
	["Как открыть комнату?", "После покупки украшения в копилку идут ещё две звезды. Их можно потратить на комнаты и мебель.\n\nОткройте план помещений и выберите комнату. Для детского уголка хватит двух звёзд.", "К помещениям", 7],
	["Где найти ночных гостей?", "Завершите семь смен и начните вторую неделю. Герои книг сами придут к стойке.\n\nПодберите гостю книгу, чтобы добавить портрет в альбом. При следующей встрече можно узнать его секрет.", "В альбом гостей", 13],
	["Как подружиться?", "Помогайте одному читателю несколько раз. Сердце рядом с портретом показывает ваш прогресс.\n\nПосле трёх встреч откроется история, после пяти — подарок для зала.", "К друзьям", 2],
	["Как начать расследование?", "В «Тайне старой библиотеки» откройте письмо без марки. Дальше вас ждут загадки и выборы.\n\nВ дневнике улик можно освежить в памяти находки и продолжить с места остановки.", "К первой тайне", 11],
	["Как перенести игру?", "Игра сохраняется на устройстве автоматически. В профиле можно сделать запасную копию.\n\nДля другого устройства получите код здесь и введите его в разделе переноса на новом устройстве. Храните код в секрете.", "Перенос сохранения", 12]
]
var article := 0
var requested := false

func invite(ui,cx:float) -> void:
	var name:String = ui.story.world.library if ui.story.world.library else "Между полок"
	ui.box(ui.page,Rect2(cx-310,62,620,322),Color("#301e29f5"),38,GOLD,7)
	ui.caption(ui.page,Rect2(cx-295,74,590,96),name,44 if name.length()<15 else 32,GOLD,true)
	ui.caption(ui.page,Rect2(cx-283,165,566,88),"Мяу! Я Рыжик. Помогу с первой сменой.\nНачнём с простого меню?",25,CREAM)
	ui.atlas.button(ui,Rect2(cx-282,267,564,90),"Начать с Рыжиком",start.bind(ui,true),GREEN,29)

func start(ui, guided:bool) -> void:
	var s = ui.story
	if guided or s.lesson==s.Lesson.NEW:
		if guided and s.lesson==s.Lesson.NEW: s.simple_menu = 1
		s.lesson = s.Lesson.ACTIVE if guided else s.Lesson.DONE
	resume(ui)

func resume(ui, hint:=false) -> void:
	requested = hint
	ui.atlas.go(ui.atlas.Page.CLOSED)

func toggle_mode(ui) -> void:
	ui.story.simple_menu = 1-ui.story.simple_menu
	ui.atlas.nav.reset()

func stop(ui) -> void:
	ui.story.lesson = ui.story.Lesson.DONE

func open_tasks(ui) -> void:
	ui.atlas.open_menu()
	ui.atlas.nav.choose(ui.atlas.nav.TASKS)

func progress(s) -> Array:
	return [s.issued>=1,s.issued==3,s.pet_day==s.calendar_day,s.stage in s.PAID]

func badge(ui) -> void:
	var s = ui.story
	if s.week>1 and ui.mail.pending(s)>0: return
	var r := Rect2(ui.size.x-215,225,190,75)
	ui.box(ui.page,r,PLUM,32,GOLD,4)
	ui.caption(ui.page,r,"Дела · %d/4" % progress(s).count(true),24,CREAM,true)
	ui.touch(ui.page,r,"Задания",open_tasks.bind(ui))

func advice(ui) -> Array:
	var s = ui.story
	if s.stage==s.Stage.REQUEST:
		if s.selected>=0:
			return ["Подходит? Выдай книгу. Можно выбрать другую.",["Выдать книгу"]]
		if s.line==s.Line.REQUEST:
			return ["Задай вопрос внизу, чтобы узнать больше.",[s.reader.question]]
		var covers := []
		for i in s.reader.options.size():
			if i!=s.last_try: covers.append(s.book(i).title)
		if s.line==s.Line.FEEDBACK:
			return ["Ничего страшного! Попробуй другую книгу.",covers]
		return ["Коснись обложки, чтобы прочесть описание.",covers]
	if s.stage==s.Stage.THANKS:
		if s.issued==3: return ["Три звезды! Пора выбрать украшение.",["Итоги смены"]]
		return ["Книга подошла! Ты получаешь звезду.",["Следующий читатель"]]
	if s.stage==s.Stage.SHOP:
		var i:int = (s.day-1)*2
		if s.decor<0:
			return ["Примерь украшение. Выбор можно изменить.",[ui.Catalog.DECOR[i].name,ui.Catalog.DECOR[i+1].name]]
		var verb := "Купить" if s.week==1 else ("Оставить" if ((s.choices>>(s.day-1))&1)==s.decor else "Заменить")
		return ["Отдай три звезды. Ещё две пойдут в копилку.",[verb+" · "+ui.Catalog.DECOR[i+s.decor].name]]
	if s.stage==s.Stage.HALL:
		return ["Украшение в зале! Продолжим?",["На следующее утро" if s.day<7 else ("На вечер чтений" if s.week==1 else "На ночную встречу")]]
	if s.stage in [s.Stage.FINAL,s.Stage.GALLERY]:
		return ["Впереди новая неделя и гости из книг.",["На вечер" if s.stage==s.Stage.GALLERY else "Начать неделю %d" % (s.week+1)]]
	return ["Подарок останется в зале. Пора к читателям!",["К стойке"]]

func coach(ui,top:float) -> void:
	if ui.confirming_reset: return
	if ui.story.lesson==ui.Story.Lesson.ACTIVE or requested:
		requested = false
		show_tip(ui,top)
	elif ui.story.idle_tips:
		# Уход с экрана уничтожает таймер вместе со старой страницей.
		var idle := Timer.new()
		idle.name = "IdleTip"
		idle.one_shot = true
		ui.page.add_child(idle)
		idle.timeout.connect(show_tip.bind(ui,top))
		idle.start(IDLE_SECONDS)

func show_tip(ui,top:float) -> void:
	if ui.page.has_node("MentorTip"): return
	var info := advice(ui)
	var marks := Control.new()
	marks.name = "MentorTip"
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.page.add_child(marks)
	for b in ui.page.find_children("*","Button",true,false):
		if b.accessibility_name in info[1]:
			var r:Rect2 = b.get_global_rect().grow(6)
			var radius := 18 if r.size.y>150 else 50
			ui.box(marks,r,Color.TRANSPARENT,radius,Color("#fff6a0"))
			ui.box(marks,r.grow(3),Color.TRANSPARENT,radius,Color("#ffb748"))
	var x:float = ui.size.x/2-174
	var y := top-144
	ui.box(marks,Rect2(x,y,514,101),Color("#302033f5"),25,GOLD,4)
	var icon = ui.picture(ui.Ginger.cat(-1),Rect2(x+10,y+11,80,80))
	icon.reparent(marks)
	ui.caption(marks,Rect2(x+99,y+5,343,91),info[0],22,CREAM)
	var close := Rect2(x+441,y+8,69,85)
	ui.caption(marks,close,"×",36,GOLD,true)
	var dismiss := Button.new()
	dismiss.flat = true
	dismiss.accessibility_name = "Скрыть подсказку"
	dismiss.position = close.position
	dismiss.size = close.size
	dismiss.pressed.connect(marks.queue_free)
	marks.add_child(dismiss)

func recommendation(ui) -> Array:
	var s = ui.story
	var nav = ui.atlas.nav
	if s.stage not in s.PAID:
		if s.hiding_place>=0 or ui.found>=0: return ["Рыжик нашёл закладку","Вернуться к коту",resume.bind(ui)]
		if s.stage==s.Stage.SHOP: return ["Выберите украшение","В зале ждёт обновка",resume.bind(ui,true)]
		if s.stage==s.Stage.THANKS: return ["Книга подошла!","К итогам" if s.issued==3 else "К следующему читателю",resume.bind(ui,true)]
		if s.selected>=0: return ["Книга уже в руках","Вернуться к выбору",resume.bind(ui,true)]
		if s.line==s.Line.FEEDBACK: return ["Попробуйте ещё раз","Ошибки не отнимают звёзды",resume.bind(ui,true)]
		if s.line==s.Line.HINT: return ["Просьба стала понятнее","Загляните под обложку",resume.bind(ui,true)]
		return ["Вас ждёт "+s.reader.name,"Уточните просьбу читателя",resume.bind(ui,true)]
	if s.pet_day!=s.calendar_day: return ["Загляните к Рыжику","Погладьте кота в тайнике",nav.panel.bind(ui,ui.open_hideout)]
	if s.calendar_day>=5 and s.rooms.progress[0]<0 and s.savings>=2:
		return ["Откройте детский уголок","В копилке хватит звёзд",nav.panel.bind(ui,ui.expansion.show_plan)]
	if s.week>1 and s.portrait_count()>0: return ["Гости из книг","Посмотреть портреты",nav.panel.bind(ui,ui.open_album)]
	return ["Все дела сделаны","Отдохнуть у камина",ui.atlas.go.bind(ui.atlas.Page.REST)]

func tasks(ui,cx:float,bottom:float) -> void:
	var s = ui.story
	var nav = ui.atlas.nav
	var done := progress(s)
	var intro := "Неделя %d  ·  День %d  ·  Готово %d/4" % [s.week,s.day,done.count(true)]
	ui.caption(ui.page,Rect2(cx-308,142,616,76),intro,26,GOLD,true)
	var rec := recommendation(ui)
	ui.box(ui.page,Rect2(cx-312,230,624,154),GREEN,20,GOLD,4)
	ui.picture(ui.Ginger.cat(-1),Rect2(cx-296,246,125,121))
	ui.caption(ui.page,Rect2(cx-165,240,464,67),rec[0],26,CREAM,true)
	ui.caption(ui.page,Rect2(cx-165,307,464,64),rec[1]+"  ›",23,GOLD)
	ui.touch(ui.page,Rect2(cx-312,230,624,154),rec[0],rec[2])
	var titles := ["Помочь первому читателю","Выдать три книги","Погладить Рыжика","Украсить зал" if s.week==1 else "Обновить зал"]
	var step := (bottom-440)/4
	for i in 4:
		var r := Rect2(cx-310,410+i*step,620,step-12)
		var mid := r.get_center().y
		ui.box(ui.page,r,CREAM,18,GOLD,3)
		ui.box(ui.page,Rect2(cx-288,mid-30,60,60),GREEN if done[i] else PLUM,30)
		ui.caption(ui.page,Rect2(cx-288,mid-30,60,60),"✓" if done[i] else str(i+1),32,CREAM)
		var note:String = ["К стойке","Выдано %d из 3" % s.issued,"В тайник кота","После трёх выдач" if s.issued<3 else "К выбору украшения"][i]
		ui.caption(ui.page,Rect2(cx-211,mid-48,513,50),titles[i],25,ui.INK,true)
		ui.caption(ui.page,Rect2(cx-211,mid+4,513,43),"Готово" if done[i] else note+"  ›",23,GREEN)
		if not done[i]:
			ui.touch(ui.page,r,titles[i],nav.panel.bind(ui,ui.open_hideout) if i==2 else resume.bind(ui,true))

func path_rows(ui) -> Array:
	var nav = ui.atlas.nav
	return [
		["Живой зал","Читатели, Рыжик и почта",ui.atlas.Hall.HALL,ui.atlas.go.bind(ui.atlas.Page.LIVE)],
		["Украшения","Каждый вечер после трёх выдач",5,resume.bind(ui,true)],
		["Друзья","Знакомства и подарки",2,nav.panel.bind(ui,ui.friends.show_list)],
		["В город","Прогулка по улицам",6,nav.panel.bind(ui,ui.walk.show)],
		["Расширение","Комнаты и дворик",7,nav.panel.bind(ui,ui.expansion.show_plan)],
		["Мастерская","Реставрация и коллекции",10,nav.panel.bind(ui,ui.workshop.show)],
		["Первая тайна","Письмо без марки",11,nav.panel.bind(ui,ui.campaign.show)],
		["Ночные гости","Портреты героев книг",13,nav.panel.bind(ui,ui.open_album)]
	]

func path(ui,cx:float,bottom:float) -> void:
	var rows := path_rows(ui)
	var count := mini(ui.story.calendar_day,rows.size())
	var note:String = "Завтра · "+rows[count][0] if count<rows.size() else "Все разделы недели открыты"
	ui.caption(ui.page,Rect2(cx-308,138,616,87),note,27,GOLD,true)
	var step := (bottom-358)/8
	for i in count:
		var r := Rect2(cx-309,227+(count-1-i)*step,618,step-7)
		var row:Array = rows[i]
		var current := i==count-1
		ui.box(ui.page,r,CREAM if current else GREEN,16,GOLD,2)
		ui.caption(ui.page,Rect2(r.position.x+5,r.position.y,151,r.size.y),"Сегодня" if current and ui.story.calendar_day<=8 else ("День %d" % (i+1) if i<7 else "Нед. 2"),22,PLUM if current else GOLD,true)
		var title_h := r.size.y if r.size.y<106 else r.size.y*0.55
		ui.caption(ui.page,Rect2(r.position.x+151,r.position.y,455,title_h),row[0]+"  ›",27,ui.INK if current else CREAM,true)
		if title_h<r.size.y:
			ui.caption(ui.page,Rect2(r.position.x+151,r.position.y+title_h,455,r.size.y-title_h),row[1],22,GREEN if current else GOLD)
		ui.touch(ui.page,r,row[0],row[3])
	if count<6:
		var top := 240+count*step
		var art_h := minf(442,bottom-top-285)
		top += (bottom-top-285-art_h)/2
		var image = rows[count-1][2]
		ui.picture(image if image is Texture2D else ui.atlas.tile(image),Rect2(cx-218,top,436,art_h))
		ui.caption(ui.page,Rect2(cx-291,top+art_h+9,582,133),"Каждый день я покажу новое место.\nВ полном меню уже есть всё!",24,CREAM)
		ui.atlas.button(ui,Rect2(cx-306,bottom-118,612,83),"Полное меню",toggle_mode.bind(ui),PLUM,26)
	else:
		ui.atlas.button(ui,Rect2(cx-310,bottom-118,300,83),"Коллекции",ui.atlas.nav.choose.bind(ui.atlas.nav.SHELVES),GREEN,24)
		ui.atlas.button(ui,Rect2(cx+5,bottom-118,305,83),"Полное меню",toggle_mode.bind(ui),PLUM,24)

func read_article(ui,cx:float,bottom:float) -> void:
	var item:Array = ARTICLES[article]
	var nav = ui.atlas.nav
	var actions := [resume.bind(ui,true),nav.panel.bind(ui,ui.expansion.show_plan),nav.panel.bind(ui,ui.open_album),nav.panel.bind(ui,ui.friends.show_list),nav.panel.bind(ui,ui.campaign.show),ui.annals.open.bind(ui.annals.Screen.TRANSFER,false,true)]
	ui.picture(ui.atlas.tile(item[3]),Rect2(cx-309,157,618,202))
	ui.box(ui.page,Rect2(cx-310,377,620,bottom-533),CREAM,24,GOLD)
	ui.caption(ui.page,Rect2(cx-294,394,588,92),item[0],30,GREEN,true)
	ui.caption(ui.page,Rect2(cx-279,490,558,bottom-681),item[1],26,ui.INK)
	ui.atlas.button(ui,Rect2(cx-309,bottom-134,618,96),item[2],actions[article],GREEN,28)
