extends RefCounted

const Hall = preload("res://hall_view.gd")
var hall_state: Hall.Visit
const Fireside = preload("res://fireside.gd")
const Rooms = preload("res://rooms.gd")
const Life = preload("res://life.gd")
const Text = preload("res://chronicle.gd")
const Library = preload("res://folio.gd")
const Motion = preload("res://living_scene.gd")
const TOWN = preload("res://assets/district.png")
const MOON = preload("res://assets/midnight.png")
const EMERALD := Color("#164d48")
const PLUM := Color("#493153")
const CLAY := Color("#8c3d2c")
const GOLD := Color("#ffd88d")
const COCOA := Color("#321c22ed")
enum Page { CLOSED, TITLE, MENU, NEWS, MAP, GARDEN, BOOKS, EVENTS, QUEST, CAT, REST, PROFILE, SLOTS, OPTIONS, RETURN, LIVE }
const NAMES := ["","Между полок","Библиотека","Открытия","Карта города","Сад","Каталог","Вечера","Полночная библиотека","Рыжик","У камина","Мой профиль","Библиотеки","Настройки","Возврат книги","Живой зал"]
var nav := preload("res://navigation.gd").new()
var options_from_menu := false
var mode := Page.TITLE
var source := Page.TITLE
var index := -1
var shelf := 0
var note := ""
var quiet := false
var ending := -1
var read := false

static func prop(id:int) -> AtlasTexture:
	return Rooms.tile(preload("res://assets/lockets.png"),Vector2(id%4,id/4),Vector2(4,4))

static func tile(id:int) -> AtlasTexture:
	if id<9: return Rooms.tile(TOWN,Vector2(id%3,id/3),Vector2(3,3))
	id -= 9
	return Rooms.tile(MOON,Vector2(id%4,id/4),Vector2(4,4))

func go(to:int) -> void:
	hall_state = Hall.Visit.new() if to == Page.LIVE else null
	if to in [Page.LIVE,Page.PROFILE,Page.REST,Page.QUEST,Page.CAT,Page.MAP,Page.BOOKS,Page.GARDEN,Page.EVENTS]:
		source=mode
	mode=to
	select(-1)
	quiet=false

func select(i:int) -> void:
	index=i
	ending=-1
	note=""
	read=false

func back() -> void:
	if mode==Page.LIVE and hall_state.mail.screen!=Hall.Post.Mail.Screen.CLOSED:
		hall_state.mail.back()
	elif mode==Page.REST and quiet:
		quiet=false
	elif mode==Page.REST and ending>=0:
		select(index)
	elif index>=0:
		select(-1)
	elif mode==Page.OPTIONS and options_from_menu: go(Page.MENU)
	elif mode in [Page.OPTIONS,Page.SLOTS]: go_profile()
	elif mode==Page.MENU and nav.overlay>=0: nav.close_overlay()
	elif mode==Page.NEWS: go(Page.MENU)
	elif mode in [Page.MENU,Page.RETURN]: go(Page.CLOSED)
	else: go(source)

func go_profile() -> void:
	mode=Page.PROFILE
	select(-1)

func open_menu() -> void:
	nav.reset()
	go(Page.MENU)

func open_options() -> void:
	options_from_menu = mode==Page.MENU
	go(Page.OPTIONS)

func change(obj,key:String,modulus:int) -> void:
	obj.set(key,(obj.get(key)+1)%modulus)

func line(ui,y:float,h:float,label:String,sz:=28,bold:=false) -> void:
	ui.caption(ui.page,Rect2(ui.size.x/2-289,y,578,h),label,sz,EMERALD if bold else ui.INK,bold)

func button(ui,r:Rect2,label:String,fn:Callable,c:=EMERALD,sz:=26) -> void:
	ui.bulletin.button(ui,r,label,fn,c,sz)

func row(ui,y:float,label:String,fn:Callable,c:=EMERALD) -> void:
	button(ui,Rect2(ui.size.x/2-291,y,582,88),label,fn,c)

func pair(ui,y:float,i:int,label:String,fn:Callable,on:=false) -> void:
	button(ui,Rect2(ui.size.x/2-297+i*302,y,292,91),label,fn,CLAY if on else EMERALD,24)

func card(ui,y:float,i:int,label:String,img:int,fn:Callable) -> void:
	var r := Rect2(ui.size.x/2-301+(i%2)*307,y+(i/2)*185,294,173)
	ui.box(ui.page,r,PLUM if i%2 else EMERALD,18,GOLD,4)
	ui.picture(tile(img),Rect2(r.position+Vector2(6,6),Vector2(282,105)))
	ui.caption(ui.page,Rect2(r.position+Vector2(0,111),Vector2(294,60)),label,26,ui.PAPER,true)
	ui.touch(ui.page,r,label,fn)

func title(ui,cx:float,h:float) -> void:
	var d=ui.story.world
	ui.picture(preload("res://assets/welcome.png"),Rect2(0,0,ui.size.x,h))
	if d.quality and ui.story.legacy.options[1]: ui.page.add_child(Motion.new(Motion.Kind.CURTAINS,Rect2(0,0,ui.size.x,h)))
	var welcome:bool = ui.story.lesson==ui.Story.Lesson.NEW and not ui.profiles.protected_file
	if welcome:
		nav.mentor.invite(ui,cx)
	else:
		ui.box(ui.page,Rect2(cx-310,107,620,194),COCOA,46,GOLD,9)
		ui.caption(ui.page,Rect2(cx-285,127,570,47),"БИБЛИОТЕКА",23,GOLD,true)
		for side in [-1, 1]:
			ui.star(Vector2(cx + side * 133, 150), 11)
		ui.caption(ui.page,Rect2(cx-296,172,592,109),d.library if d.library else "Между полок",48 if d.library.length()<15 else 34,ui.PAPER,true)
	if not ui.profiles.protected_file:
		button(ui,Rect2(cx-295,h-597,384,69),"Карта библиотеки",ui.haven.show.bind(ui.haven.PORT),EMERALD,25)
		ui.haven.greeting(ui,cx,h,welcome)
		button(ui,Rect2(cx-294,h-697,363,85),("Как ты сегодня?" if ui.haven.start_mood and ui.story.skyline.f.prompt else "Просто побыть здесь"),ui.haven.show.bind(ui.haven.FEEL),EMERALD,24)
		button(ui,Rect2(cx+81,h-697,214,85),"Мой вечер",ui.haven.show.bind(ui.haven.EVENING),PLUM,24)
	button(ui,Rect2(cx+105,h-597,190,69),"Русский" if ui.story.festival.f.language else "English",ui.switch_language,PLUM,23)
	var y:=h-406
	button(ui,Rect2(cx-295,y-106,288,87),"Живой зал",go.bind(Page.LIVE),PLUM,25)
	if not ui.profiles.protected_file:
		button(ui,Rect2(cx+7,y-106,288,87),"Наш дом",ui.haven.show.bind(ui.haven.HOME130),EMERALD,26)
	ui.box(ui.page,Rect2(cx-320,y,640,327),COCOA,36,GOLD,10)
	ui.caption(ui.page,Rect2(cx-300,y+9,600,76),ui.save_warning if ui.save_warning else "%s  ·  Неделя %d  ·  День %d" % [ui.Seasons.NAMES[ui.story.season],ui.story.week,ui.story.day],25,ui.PAPER,true)
	if not ui.profiles.protected_file:
		row(ui,y+89,"Играть без обучения" if welcome else "Открыть библиотеку",nav.mentor.start.bind(ui,false))
	pair(ui,y+200,0,"Мой профиль",go.bind(Page.PROFILE),true)
	pair(ui,y+200,1,"У камина",go.bind(Page.REST))

func scene(ui) -> int:
	match mode:
		Page.QUEST: return 9+mini(9,ui.story.world.chapter)
		Page.MAP: return 6 if index<0 else index
		Page.GARDEN: return 8
		Page.EVENTS: return 20
		Page.NEWS: return 6
		Page.BOOKS: return 10
	return 7

func heading(ui) -> String:
	if mode==Page.MAP and index>=0: return Text.STREETS[index][0]
	if mode==Page.GARDEN and index>=0: return Text.FLOWERS[index]
	if mode==Page.EVENTS and index>=0: return Text.PARTIES[index][0]
	return NAMES[mode]

func draw(ui,top:float,bottom:float) -> void:
	var s=ui.story
	var d=s.world
	var cx:float=ui.size.x*0.5
	if mode==Page.TITLE:
		title(ui,cx,ui.size.y)
		return
	if mode==Page.LIVE:
		if hall_state.mail.screen==Hall.Post.Mail.Screen.CLOSED:
			Hall.new().setup(ui,hall_state)
		else:
			Hall.Post.draw(ui,hall_state.mail)
		return
	if mode==Page.REST:
		rest(ui,Rect2(Vector2.ZERO,ui.size))
		return
	if mode==Page.MENU:
		nav.draw(ui)
		return
	var frame := Rect2(0,0,ui.size.x,top+3)
	if mode==Page.RETURN:
		ui.picture(ui.illustration(s.reader.portrait),frame)
		companion(ui,top)
	elif mode==Page.CAT: ui.picture(ui.bulletin.scene(6),frame)
	else: ui.picture(tile(scene(ui)),frame)
	if mode==Page.PROFILE:
		button(ui,Rect2(28,top-181,251,93),"Параметры",ui.annals.open.bind(ui.annals.Screen.SETTINGS,true),PLUM,24)
	if mode in [Page.PROFILE,Page.SLOTS]:
		ui.ornament(prop(d.avatar),Rect2(ui.size.x-237,top-249,204,204))
	if mode in [Page.GARDEN,Page.CAT,Page.QUEST,Page.MAP] and d.quality and ui.story.legacy.options[3]:
		if mode==Page.GARDEN: ui.page.add_child(Motion.new(Motion.Kind.GARDEN,frame))
		elif mode!=Page.MAP: ui.page.add_child(ui.SeasonEffect.new(1,frame))
	if mode==Page.MAP and index<0: pins(ui,top)
	if mode==Page.CAT:
		ui.page.add_child(Motion.new(Motion.Kind.WALK,Rect2(0,0,ui.size.x,top-32),d.collar+4*int(bool(d.purchases&2))))
		if read: ui.page.add_child(Motion.new(Motion.Kind.BALL,frame,d.toy))
		if d.find_day==Life.day(s): ui.ornament(prop(15),Rect2(35,52,162,162))
	var cy:float=(top+bottom)/2-19
	ui.box(ui.page,Rect2(cx-334,top,668,bottom-top-38),ui.PAPER,32,GOLD,8)
	var tag := Rect2(cx-307,top-37,614,74)
	ui.box(ui.page,tag,PLUM,37,GOLD,5)
	ui.caption(ui.page,tag,heading(ui),29 if heading(ui).length()<20 else 25,ui.PAPER,true)
	if ui.save_warning and mode!=Page.RETURN:
		ui.box(ui.page,Rect2(cx-314,35,628,70),COCOA,24)
		ui.caption(ui.page,Rect2(cx-314,35,628,70),ui.save_warning,22,ui.PAPER)
	match mode:
		Page.NEWS:
			for i in 6:
				card(ui,cy-258,i,["Карта города","Сад","Каталог","Вечера","Рыжик","Дизайнер"][i],[6,8,10,20,7,23][i],discover.bind(ui,i))
		Page.MAP: town(ui,d,cy)
		Page.GARDEN: garden(ui,d,cy)
		Page.EVENTS: events(ui,d,cy)
		Page.QUEST: quest(ui,d,cy)
		Page.CAT: cat(ui,d,cy)
		Page.BOOKS: catalogue(ui,d,cy)
		Page.RETURN: visit(ui,d,cy)
		Page.PROFILE, Page.SLOTS, Page.OPTIONS: profile(ui,d,cy)
	var label := "К стойке" if mode==Page.RETURN else "Назад"
	ui.action_button(cx-282,bottom,564,label,back,true)

func discover(ui,i:int) -> void:
	if i==5:
		nav.board(ui,ui.bulletin.Page.FLOOR)
	else:
		go([Page.MAP,Page.GARDEN,Page.BOOKS,Page.EVENTS,Page.CAT][i])

func pins(ui,h:float) -> void:
	for i in 6:
		var r := Rect2(ui.size.x*[0.22,0.49,0.8,0.14,0.39,0.7][i]-42,h*(0.29 if i<3 else 0.68)-42,84,84)
		button(ui,r,str(i+1),select.bind(i),EMERALD if ui.story.world.streets&(1<<i) else CLAY)

func town(ui,d,y:float) -> void:
	if index<0:
		line(ui,y-266,68,"Жетоны · %d" % d.tokens,29,true)
		for i in 6:
			var r := Rect2(ui.size.x/2-292,y-188+i*81,584,76)
			var label := "%d  ·  %s" % [i+1,Text.STREETS[i][0]]
			button(ui,r,label,select.bind(i),EMERALD if d.streets&(1<<i) else PLUM)
		return
	var a:Array=Text.STREETS[index]
	line(ui,y-262,77,"%s    ·    %d жет." % [a[1],d.tokens],30,true)
	if not d.streets & (1<<index):
		quiz(ui,y,a,2)
	else:
		line(ui,y-171,134,"Спасибо за помощь!\n"+a[7],30,true)
		line(ui,y-12,139,a[8])
		if d.purchases & (1<<index): line(ui,y+152,99,"Уже куплено",28,true)
		elif d.tokens>=3: row(ui,y+152,"Купить за 3 жетона",d.buy.bind(index))
		else: line(ui,y+143,126,"За каждую выдачу книги вы получите жетон.")

func quiz(ui,y:float,a:Array,offset:int) -> void:
	line(ui,y-178,176,note if note else a[offset],26)
	var n:=3 if offset==2 else 2
	for i in n:
		row(ui,y+6+i*96,a[offset+i+1],answer.bind(ui,i,a[offset+n+1]),PLUM if i==1 else EMERALD)

func answer(ui,i:int,target:int) -> void:
	if i!=target:
		note="Попробуйте ещё раз. "+(Text.STREETS[index][2] if mode==Page.MAP else Text.PARTIES[index][1])
		return
	note=""
	if mode==Page.MAP: ui.story.world.solve_place(index)
	else:
		ui.story.world.host(index,Life.day(ui.story))
		read=true
	if ui.story.effects: ui.sound.bell.play()

func garden(ui,d,y:float) -> void:
	if index<0:
		line(ui,y-265,88,"В корзине · %d  /  3 вида" % Life.bits(d.basket),26,true)
		for i in 6:
			var state := "семена" if d.sown[i]<0 else ("полить" if not d.watered & (1<<i) else ("срезать" if ui.story.shifts>d.sown[i] else "растут"))
			if i>=4 and not d.purchases&1: state="редкие"
			pair(ui,y-147+(i/2)*105,i%2,Text.FLOWERS[i]+"\n"+state,select.bind(i),bool(d.basket&(1<<i)))
		if Life.bits(d.basket)>=3: row(ui,y+184,"Собрать букет для стойки",d.arrange,CLAY)
		elif d.vase: row(ui,y+184,"Убрать букет",d.set.bind("vase",0),PLUM)
		else: line(ui,y+168,122,"Соберите три разных цветка для букета.")
	elif index>=4 and not d.purchases&1:
		line(ui,y-156,289,"Редкие семена продаёт Ива. Загляните в цветочную на карте города.")
	else:
		var growth:=0 if d.sown[index]<0 else (1 if not d.watered & (1<<index) else (2 if ui.story.shifts==d.sown[index] else 3))
		if growth==3: ui.ornament(prop(14 if index>=4 else 12+index%2),Rect2(ui.size.x/2-110,y-250,220,220))
		else: ui.page.add_child(Motion.new(Motion.Kind.FLOWER,Rect2(ui.size.x/2-110,y-250,220,220),index+growth*6))
		line(ui,y-20,127,["Выберите для семян солнечное место.","Земля сухая. Пора полить росток.","После смены цветы распустятся.","Срежьте цветы и положите в корзину."][growth])
		if growth!=2: row(ui,y+154,["Посадить","Полить","","Срезать"][growth],d.tend.bind(index,ui.story.shifts))

func events(ui,d,y:float) -> void:
	var today := Life.day(ui.story)
	if index<0:
		line(ui,y-270,81,"Сегодня зал занят" if today==d.host_day else "Устройте один вечер в день",26,true)
		for i in 6:
			button(ui,Rect2(ui.size.x/2-291,y-198+i*85,582,80),Text.PARTIES[i][0]+("  ✓" if d.parties&(1<<i) else ""),select.bind(i),PLUM if i%2 else EMERALD)
	elif read or today==d.host_day:
		line(ui,y-210,328,Text.PARTIES[index][5] if d.parties&(1<<index) else "Сегодня уже прошёл один вечер. Возвращайтесь завтра.")
		if read: line(ui,y+127,118,"Вечер удался!  +2 жетона",27,true)
	else:
		line(ui,y-265,72,"Подготовьте зал",29,true)
		quiz(ui,y,Text.PARTIES[index],1)

func quest(ui,d,y:float) -> void:
	if d.chapter==10:
		var e:Array=Text.ENDS[d.ending()]
		line(ui,y-260,84,e[0],32,true)
		line(ui,y-158,196,e[1],27)
		line(ui,y+52,115,"%s\nФиналы · %d/3" % [e[2],Life.bits(d.endings)],26,true)
		row(ui,y+192,"Пройти заново",d.replay)
		return
	var a:Array=Text.TALE[d.chapter]
	line(ui,y-277,78,"%d / 10   ·   %s" % [d.chapter+1,a[0]],28,true)
	if d.riddle==0:
		var echo:String=Text.TALE[d.chapter-1][9+((d.choices>>(d.chapter-1))&1)] if d.chapter else ""
		line(ui,y-178,310,(echo+"\n" if echo else "")+a[1],28)
		row(ui,y+172,"Разгадать",d.set.bind("riddle",1))
	elif d.riddle==1:
		line(ui,y-190,156,a[2],26)
		for i in 3:
			button(ui,Rect2(ui.size.x/2-296+i*199,y+34,191,110),a[3+i],guess.bind(d,i),PLUM,22)
		line(ui,y+164,103,note,24,true)
	else:
		line(ui,y-154,112,"Что вы сделаете?",29,true)
		for i in 2: row(ui,y+i*121,a[7+i],d.resolve.bind(i),PLUM if i else EMERALD)

func guess(d,i:int) -> void:
	if i==Text.TALE[d.chapter][6]:
		note=""
		d.riddle=2
	else: note="Стекло потемнело. Попробуйте снова."

func catalogue(ui,d,y:float) -> void:
	var cx:float=ui.size.x/2
	if index<0:
		line(ui,y-278,71,"В коллекции · %d/350" % d.volumes,28,true)
		for j in 10:
			var id:=shelf*10+j
			var label:String=Library.SHELF[id][0] if id<d.volumes else "№ %d  ·  ?" % (id+1)
			var r:=Rect2(cx-300+(j%2)*304,y-191+(j/2)*76,296,73)
			if id<d.volumes:
				button(ui,r,label,select.bind(id),[EMERALD,PLUM,CLAY,Color("#234575"),Color("#662046")][Library.grade(id)],21)
			else:
				ui.box(ui.page,r,Color("#e4cda9"),16)
				ui.caption(ui.page,r,label,24,ui.INK)
		button(ui,Rect2(cx-295,y+210,113,88),"‹",turn.bind(-1))
		button(ui,Rect2(cx+182,y+210,113,88),"›",turn.bind(1))
		ui.caption(ui.page,Rect2(cx-172,y+189,344,102),"Выдавайте книги\nПолка %d/35" % (shelf+1),22,EMERALD,true)
	else:
		var book:Array=Library.SHELF[index]
		var received:bool=ui.story.hearth.received.has(index)
		var label:="Записка в книге" if received else "Оставить записку"
		button(ui,Rect2(cx-166,y-(ui.size.y-1280)*0.14-486,332,85),label,ui.hearth.open_note.bind(ui,index),CLAY,23)
		var series:Array=Library.SERIES[index/10]
		var cover:=Rect2(cx-280,y-256,191,258)
		ui.box(ui.page,cover,Color.from_hsv(fmod(index*0.382,1.0),0.60,0.42),12,GOLD,6)
		ui.picture(tile([0,8,7,6,4,1,11,10,5,12][(index/10)%10]),Rect2(cx-270,y-142,171,133))
		ui.caption(ui.page,Rect2(cx-270,y-249,171,103),book[0],20,ui.PAPER,true)
		ui.caption(ui.page,Rect2(cx-74,y-254,364,82),"№ %d · %s" % [index+1,Library.RARITY[Library.grade(index)]],23,PLUM,true)
		ui.caption(ui.page,Rect2(cx-69,y-163,358,146),book[1],27,ui.INK)
		line(ui,y+22,154,"«%s»" % book[2] if read else series[0]+". "+series[1]+".",26)
		pair(ui,y+198,0,"Об издании" if read else "Читать отрывок",flip.bind(ui))
		pair(ui,y+198,1,"Формуляр",ui.heritage.open.bind(index),true)

func turn(n:int) -> void:
	shelf=posmod(shelf+n,35)

func flip(ui) -> void:
	read=not read
	if ui.story.effects: ui.sound.pages.play()

func cat(ui,d,y:float) -> void:
	var day:=Life.day(ui.story)
	var status_text:String=["Рыжик слушает, как капли стучат по стеклу.","Рыжик охотится за листьями у окна.","Рыжик греет лапы у камина."][ui.story.sky]
	line(ui,y-267,116,note if note else status_text,26)
	row(ui,y-124,"Ошейник · "+["Лесной","Янтарный","Лунный","Звёздный"][d.collar],outfit.bind(d,true))
	row(ui,y-18,"Игрушка · "+["Клубок","Мышка","Комета"][d.toy],outfit.bind(d,false),PLUM)
	pair(ui,y+96,0,"Поиграть",play.bind(ui))
	pair(ui,y+96,1,"Поискать",find.bind(d,day),true)
	line(ui,y+199,105,"Находки · %d/6" % d.lost if not d.lost else "Находки · %d/6 · %s" % [d.lost,Text.FOUND[d.lost-1]],23,true)

func outfit(d,collar:bool) -> void:
	note=""
	if collar:
		if not d.endings: note="Пройдите «Полночь» за новым ошейником."
		for i in 4:
			d.collar=(d.collar+1)%4
			if not d.collar or d.endings & (1<<(d.collar-1)): break
	else:
		if not d.purchases&36: note="Ищите игрушки в пекарне и обсерватории."
		for i in 3:
			d.toy=(d.toy+1)%3
			if not d.toy or d.purchases & (4 if d.toy==1 else 32): break

func play(ui) -> void:
	read=true
	note=["Рыжик размотал весь клубок!","У мышки пропал хвост!","Комета пролетела под шкафом."][ui.story.world.toy]
	if ui.story.effects: ui.sound.pet()

func find(d,day:int) -> void:
	if d.find_day==day: note="На сегодня хватит. Поищем завтра!"
	elif d.lost==6: note="Все потери нашлись!"
	else:
		d.search(day)
		note="Рыжик принёс находку и жетон!"

func rest(ui,frame:Rect2) -> void:
	var d=ui.story.world
	var room := ui.picture(preload("res://assets/fireside.png"),frame) as TextureRect
	room.name = "Fireside"
	if d.fire:
		var light := ShaderMaterial.new()
		light.shader = preload("res://firelight.gdshader")
		var detailed := bool(d.quality and not d.battery)
		light.set_shader_parameter("detailed", detailed)
		light.set_shader_parameter("animate", detailed and ui.story.legacy.options[1])
		room.material = light
	if quiet:
		ui.touch(ui.page,frame,"Показать кнопки",set.bind("quiet",false))
		return
	if index>=0:
		draw_tale(ui,d,frame.size)
		return
	var y:=frame.size.y-242
	if not ui.profiles.protected_file:
		button(ui,Rect2(ui.size.x/2-268,y-281,536,76),"Абсолютное спокойствие",ui.haven.show.bind(ui.haven.QUIET),PLUM,26)
	pair(ui,y-109,0,"Сказки Рыжика",select.bind(Fireside.first_unfinished(d)),true)
	var sound_label:String="Звук · "+Fireside.SOUNDS[d.rest_sound] if ui.story.effects else "Звуки отключены"
	var action:=change.bind(d,"rest_sound",Fireside.SOUNDS.size()) if ui.story.effects else set.bind("note","Включите звуки в настройках.")
	pair(ui,y-109,1,sound_label,action)
	if note:
		ui.box(ui.page,Rect2(ui.size.x/2-300,y-191,600,68),COCOA,18)
		ui.caption(ui.page,Rect2(ui.size.x/2-295,y-190,590,66),note,24,ui.PAPER,true)
	pair(ui,y,0,"Камин · "+("вкл" if d.fire else "выкл"),change.bind(d,"fire",2))
	pair(ui,y,1,"Спрятать кнопки",set.bind("quiet",true),true)
	row(ui,y+109,"Назад",back,PLUM)
	if d.purchases&16 and ui.story.effects: row(ui,65,"Позвать синицу",ui.sound.chirp.bind(1))

func choose_tale(d,choice:int) -> void:
	ending=choice
	note="Обе развязки · +1 жетон" if Fireside.finish(d,index,choice) else "Развязка сохранена"

func draw_tale(ui,d,screen:Vector2) -> void:
	var tale:Array=Fireside.TALES[index]
	var seen:=Fireside.found(d,index)
	var cx:=screen.x/2
	var y:=screen.y-674
	var count:=Fireside.TALES.size()
	ui.box(ui.page,Rect2(cx-322,y,644,620),COCOA,34,GOLD,8)
	var status:=note if ending>=0 else "Сказка %d из %d  ·  Развязки %d/2" % [index+1,count,int(seen&1)+(seen>>1)]
	ui.caption(ui.page,Rect2(cx-296,y+16,592,46),status,23,GOLD,true)
	ui.caption(ui.page,Rect2(cx-300,y+64,600,60),tale[0],36,ui.PAPER,true)
	var text:String=tale[1] if ending<0 else tale[4+ending]
	ui.caption(ui.page,Rect2(cx-280,y+123,560,245),text,27,ui.PAPER).name="TaleText"
	if ending<0:
		for i in 2:
			var done:=bool(seen&(1<<i))
			var rect:=Rect2(cx-293+i*300,y+385,286,91)
			var label:String=tale[2+i]
			ui.box(ui.page,rect,CLAY if done else EMERALD,24,ui.HONEY,5)
			ui.caption(ui.page,rect.grow(-5),label,22,ui.PAPER,true)
			if done: ui.star(rect.position+Vector2(24,9),16)
			ui.touch(ui.page,rect,label+(" · прочитано" if done else ""),choose_tale.bind(d,i))
	else:
		pair(ui,y+385,0,"Другой выбор",back)
		pair(ui,y+385,1,"Следующая",select.bind((index+1)%count),true)
	button(ui,Rect2(cx-294,y+502,120,88),"←",select.bind(posmod(index-1,count)),PLUM,34)
	button(ui,Rect2(cx-158,y+502,316,88),"К камину",select.bind(-1),PLUM)
	button(ui,Rect2(cx+174,y+502,120,88),"→",select.bind((index+1)%count),PLUM,34)

func companion(ui,top:float) -> void:
	var id:int=ui.story.reader.portrait
	if id==0 or ui.story.world.regulars[id]%2==1:
		var r:=Rect2(ui.size.x-217,top-247,184,184)
		ui.box(ui.page,r,PLUM,8,GOLD)
		ui.picture(ui.bulletin.scene(7) if id==0 else ui.illustration(0),r.grow(-6))

func visit(ui,d,y:float) -> void:
	var id:int=ui.story.reader.portrait
	var b:int=d.loans[id] if d.loans[id]>=0 else d.returned
	if b<0: return
	var title:String=ui.Catalog.BOOKS.values()[b].title.replace("\n"," ")
	var friend:= " Со мной Соня." if d.regulars[id]%2==1 else ""
	if id==0: friend=" Сегодня со мной дедушка."
	line(ui,y-268,86,ui.story.reader.name+" · «"+title+"»",25,true)
	var review:="Сразу угадали, что мне нужно!" if not d.mistakes&(1<<id) else "Пришлось поискать, но эта книга мне подошла!"
	var news:String=Text.NEWS.get(id,"Вечером читаем всей семьёй.")
	if id<=7 and id in ui.Friends.PORTRAITS:
		var j:int=ui.Friends.PORTRAITS.find(id)
		if ui.story.life.people[j]==-2:
			news=["Дедушка принёс наш маяк и просит ещё одну сказку!","Сосед выиграл в шахматы и подарил нам перец.","Я записала ваш рецепт на последней странице.","Наш парусник проплыл через весь пруд!","Первый василёк в новом гербарии!","Мои ученики уже играют вместе."][j]
	if d.regulars[id]>2 and d.regulars[id]%2==0:
		news="В этот раз я оставил"+("а" if id in [0,2,6,10,14,18,20] else "")+" записку следующему читателю. Ищите её на полях!"
	var delay:int=ui.story.hearth.overdue(ui.story,id)
	if delay>0: news="Срок возврата прошёл. Дней просрочки · %d. Штрафа нет." % delay
	line(ui,y-148,287,review+friend+"\n"+news,26)
	if d.loans[id]>=0:
		row(ui,y+173,"Принять книгу",ui.story.hearth.return_book.bind(ui.story,id))
	else:
		line(ui,y+152,112,"Книга вернулась. Подарок · 2 жетона" if d.regulars[id]==2 else "Книга снова на полке",25,true)


func profile(ui,d,y:float) -> void:
	var p=ui.profiles
	if mode==Page.PROFILE:
		line(ui,y-267,57,"Название библиотеки",24,true)
		var field:=LineEdit.new()
		field.name="LibraryName"
		field.size=Vector2(574,86)
		field.position=Vector2(ui.size.x/2-287,y-201)
		field.alignment=HORIZONTAL_ALIGNMENT_CENTER
		var style:=StyleBoxFlat.new()
		style.bg_color=EMERALD
		style.set_corner_radius_all(18)
		style.set_border_width_all(3)
		style.border_color=GOLD
		field.add_theme_stylebox_override("normal",style)
		field.add_theme_color_override("font_color",ui.PAPER)
		field.add_theme_font_size_override("font_size",29)
		field.text=d.library
		field.placeholder_text="Между полок"
		field.max_length=22
		ui.page.add_child(field)
		field.text_changed.connect(func(value):
			d.library=value
			ui.persist())
		field.text_submitted.connect(func(_value):field.release_focus())
		row(ui,y-85,"Библиотекарь · %d/6" % (d.avatar+1),change.bind(d,"avatar",6),CLAY)
		row(ui,y+19,"Профили и копии",go.bind(Page.SLOTS))
		row(ui,y+124,"Графика и музыка",open_options,PLUM)
		line(ui,y+226,64,"Профиль %d · %d жет." % [p.active+1,d.tokens],25,true)
	elif mode==Page.SLOTS:
		if index>=0:
			line(ui,y-218,249,"Заменить прогресс этого профиля сохранённой вручную копией?")
			row(ui,y+98,"Восстановить копию",recover.bind(ui),CLAY)
			return
		for i in 3:
			row(ui,y-256+101*i,"%d  ·  %s" % [i+1,p.label(i)],switch.bind(ui,i),CLAY if i==p.active else EMERALD)
		pair(ui,y+68,0,"Сделать копию",backup.bind(ui))
		pair(ui,y+68,1,"Восстановить",select.bind(0))
		line(ui,y+175,122,note if note else "Копии хранятся на этом устройстве. Удаление игры сотрёт их.",24)
	else:
		row(ui,y-248,"Графика · "+("высокая" if d.quality else "простая"),change.bind(d,"quality",2))
		row(ui,y-141,"Экономия заряда · "+("вкл" if d.battery else "выкл"),change.bind(d,"battery",2),PLUM)
		row(ui,y-34,"Музыка по сезонам · "+("вкл" if d.seasonal else "выкл"),change.bind(d,"seasonal",2))
		row(ui,y+73,"Музыка · "+("вкл" if ui.story.music else "выкл"),ui.toggle_sound.bind(0),PLUM)
		row(ui,y+180,"Звуки · "+("вкл" if ui.story.effects else "выкл"),ui.toggle_sound.bind(1))

func switch(ui,i:int) -> void:
	ui.profiles.load_slot(ui,i)
	go(Page.TITLE)

func backup(ui) -> void:
	note=ui.profiles.backup(ui)

func recover(ui) -> void:
	select(-1)
	note=ui.profiles.recover(ui)
	source=Page.TITLE
