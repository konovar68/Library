extends RefCounted

const H=preload("res://hearth.gd")
const T=H.Text
const B=preload("res://breeze.gd")
const L=preload("res://legacy.gd")
const E=preload("res://era.gd")
const F=E.F
const K=preload("res://keepsake.gd")
const GREEN:=Color("#205349")
const BLUE:=Color("#433551")
const CLAY:=Color("#883d32")
const GOLD:=Color("#ffdd94")
const CHOC:=Color("#321e26ee")
enum { HOME,DESK,CHAT,DAY,WARDROBE,PRINT,GARDEN,NIGHT,LOST,TALE,NOTES,CAMERA,QUEUE }
const NAMES:=["Мой день","Стойка","Разговор","Распорядок","Гардероб","Издательство","Оранжерея","После заката","Находки","Кампания","Записки","Фото","Очередь"]
const PICS:=[0,0,2,5,4,3,6,8,1,12,14,7,2]
const SPECIES:=["Ромашки","Розы","Лаванда","Лилии","Мандарин","Сакура","Дуб","Звёзды","Саженец","Дорожка","Скамья","Беседка","Пруд"]
const NIGHT_ART:=[9,10,13,11,12]
var opened:=false
var screen:=HOME
var index:=-1
var tab:=0
var note:=""
var ui
var s
var h:H
var y:float
var cx:float
var top:float
var stack:=[]
var tool:=0
var cell:=0
var book:=0
var a:=0
var b:=0
var clean_view:=false
var outfit:=false

func open(where:=HOME,id:=-1) -> void:
	stack=[]
	opened=true
	clean_view=false
	screen=where
	select(id)
	if where==NOTES: book=maxi(id,0)

func select(i:int) -> void:
	index=i
	tab=0
	note=""

func go(where:int,id:=-1) -> void:
	stack.append([screen,index,tab])
	screen=where
	select(id)

func open_note(game,i:int) -> void:
	open(NOTES,i)
	if game.story.hearth.received.has(i): select_note(game.story.hearth.received.keys().find(i))

func back() -> void:
	if screen==NOTES and tab>0:
		tab=0
		index=-1
		note=""
		return
	if clean_view: clean_view=false
	elif screen in [PRINT,TALE] and tab>0: tab=0
	elif index>=0 and screen in [PRINT,NIGHT,LOST,QUEUE,DAY]: select(-1)
	elif stack:
		var old:Array=stack.pop_back()
		screen=old[0]
		index=old[1]
		tab=old[2]
	else: opened=false
	note=""

func home() -> void:
	open(HOME)

func counter() -> void:
	opened=false
	ui.apartment.opened=false
	ui.settings=false
	ui.atlas.go(ui.atlas.Page.CLOSED)
	ui.arrival.stop()
	h.arrived=1
	h.weekend=0

func pair(off:int,i:int,text:String,fn:Callable) -> void:
	ui.atlas.pair(ui,y+off,i,text,fn,i==1)

func row(off:int,text:String,fn:Callable,c:=GREEN) -> void:
	ui.atlas.row(ui,y+off,text,fn,c)

func line(off:int,height:int,text:String,bold:=false,pt:=26) -> void:
	ui.atlas.line(ui,y+off,height,text,pt,bold)

func button(r:Rect2,title:String,fn:Callable,c:=GREEN,pt:=24) -> void:
	ui.atlas.button(ui,r,title,fn,c,pt)

func name_entry(field:String,title:String,start:int,limit:int) -> void:
	var input:=LineEdit.new()
	input.name="Title70"
	input.position=Vector2(cx-289,y+start)
	input.size=Vector2(578,83)
	input.placeholder_text=title
	input.text=h.get(field)
	input.max_length=limit
	input.alignment=HORIZONTAL_ALIGNMENT_CENTER
	input.add_theme_font_size_override("font_size",28)
	input.text_changed.connect(func(value:String):
		h.set(field,value.strip_escapes().left(limit))
		ui.persist())
	ui.page.add_child(input)

func active() -> bool:
	return s.stage==s.Stage.REQUEST and s.hiding_place<0 and not h.weekend

func nickname() -> String:
	return h.name.strip_edges() if h.name.strip_edges() else "Друг"

func heading() -> String:
	if screen==TALE: return "Библиотека забытых душ"
	if screen==LOST and index>=0: return T.FINDS[index][0]
	if screen==NIGHT and index>=0: return T.NIGHTS[index][0]
	if screen==CHAT and active(): return s.reader.name+" · "+temper()
	if screen==HOME: return "Мой день · "+h.hours(s)
	if screen==DAY: return h.hours(s)
	if screen==DESK and active(): return s.reader.name+" · Билет № %03d" % (s.reader.portrait+1)
	return NAMES[screen]

func scene() -> Texture2D:
	var id:int=PICS[screen]
	match screen:
		CHAT:
			if active(): return ui.illustration(s.reader.portrait)
		DESK:
			if h.desk==1: id=1
		DAY:
			id=([15,4,2,7][index] if index>=0 else (8 if s.stage!=s.Stage.REQUEST else (5 if h.routine&1 else 4)))
		NIGHT:
			if index>=0: id=NIGHT_ART[index]
		LOST:
			if index>=0 and h.clues&(1<<index):
				if index==3: return B.tile("souls",4)
				if index==4: return ui.annals.art(12)
				id=[2,6,9,0,4,13,11][index]
		TALE:
			var page:int=T.CHAPTERS[h.chapter][2] if h.chapter<25 and tab<2 else [2,3,7,9,11,13,12,14][tab-2 if tab>=2 else h.ending()]
			return B.tile("souls",page)
		CAMERA:
			if tab>=16: return B.tile("souls",tab-16)
			id=tab
	return B.tile("scenes",id)

func draw(game,first:float,last:float) -> void:
	ui=game
	s=ui.story
	h=s.hearth
	cx=ui.size.x/2
	y=(first+last)/2-19
	top=first
	var frame:=Rect2(0,0,ui.size.x,ui.size.y if clean_view else top+2)
	var image=ui.picture(scene(),frame)
	var motion:bool=s.world.quality and s.legacy.options[1]
	if motion and screen in [HOME,NIGHT,TALE,CAMERA,DAY]:
		image.pivot_offset=frame.size/2
		image.create_tween().set_trans(Tween.TRANS_SINE).tween_property(image,"scale",Vector2.ONE*1.065,8.0)
		ui.page.add_child(B.new(B.EVENING if screen in [NIGHT,TALE] or (screen==CAMERA and tab>=8) else B.LIGHT,frame))
	var park:=screen==DAY and index==3 or screen==CAMERA and tab==7
	if s.legacy.options[3] and s.world.quality and (park or screen==HOME or screen==DAY and index<0):
		var glass:=frame if park else Rect2(frame.size*Vector2(0.27,0.0),frame.size*Vector2(0.46,0.48))
		if s.season<2: ui.page.add_child(ui.SeasonEffect.new(s.season,glass))
		else: ui.page.add_child(ui.WeatherEffect.new(ui.Weather.Condition.LEAVES if s.season==2 else ui.Weather.Condition.SNOW,glass))
	if screen==GARDEN or screen==CAMERA and tab==6: greenhouse(frame)
	if screen==WARDROBE: B.person(ui,Vector2(cx,top-39),minf(top-43,486))
	if screen==PRINT and index>=0: cover()
	if screen==DESK and active(): scanner()
	if screen==QUEUE: queue_scene()
	if screen==TALE or (screen==CAMERA and outfit):
		var dim:=minf(frame.size.y*0.52,322)
		B.person(ui,Vector2(dim*0.38,frame.size.y-(2 if clean_view else 38)),dim)
	if clean_view:
		ui.touch(ui.page,frame,"Вернуть интерфейс",set.bind("clean_view",false))
		return
	if screen==HOME:
		var r:=Rect2(cx-259,first-157,518,86)
		ui.box(ui.page,r,CHOC,36,GOLD,4)
		ui.caption(ui.page,r,nickname()+" · Штампов "+str(h.stamps),22,ui.PAPER,true)
	if screen==NIGHT and index==1 and motion:
		for i in 3:
			ui.ornament(B.tile("keeper",13),Rect2(77+i*202,first-210-i%2*98,117,105))
			var books=ui.page.get_child(-1)
			var tween=books.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			tween.tween_property(books,"position:y",books.position.y-71,1.3+0.2*i)
			tween.tween_property(books,"position:y",books.position.y,1.3+0.2*i)
	ui.box(ui.page,Rect2(cx-334,first,668,last-first-38),ui.PAPER,32,GOLD,7)
	var tag:=Rect2(cx-307,first-37,614,74)
	ui.box(ui.page,tag,BLUE,37,GOLD,5)
	ui.caption(ui.page,tag,heading(),26 if heading().length()<27 else 22,ui.PAPER,true)
	match screen:
		HOME: hub()
		DESK: desk()
		CHAT: chat()
		DAY: routine()
		WARDROBE: wardrobe()
		PRINT: press()
		GARDEN: garden()
		NIGHT: night()
		LOST: lost()
		TALE: tale()
		NOTES: letters()
		CAMERA: camera()
		QUEUE: queue()
	if screen==HOME: ui.action_button(cx-282,last,564,"Назад",back,true)
	else:
		ui.action_button(cx-294,last,278,"Назад",back,true)
		ui.action_button(cx+12,last,282,"Мой день",home)

func hub() -> void:
	for i in 12:
		var r:=Rect2(cx-300+203*(i%3),y-268+140*(i/3),194,132)
		var k:=i+1
		var text:String=NAMES[k]
		ui.box(ui.page,r,[GREEN,BLUE,CLAY][(i+i/3)%3],15,GOLD,4)
		var box:=Rect2(r.position+Vector2(5,5),Vector2(184,75))
		if k==LOST: ui.ornament(B.tile("keeper",15),box)
		elif k==NOTES: ui.ornament(B.tile("keeper",14),box)
		elif k==TALE: ui.picture(B.tile("souls",2),box)
		elif k==WARDROBE: B.person(ui,Vector2(r.get_center().x,r.position.y+79),75)
		else: ui.picture(B.tile("scenes",PICS[k]),box)
		ui.caption(ui.page,Rect2(r.position+Vector2(0,80),Vector2(194,50)),text,21,ui.PAPER,true)
		ui.touch(ui.page,r,text,go.bind(k))

func wait_notice() -> void:
	line(-208,256,"У стойки пока нет просьб. Вернитесь после паузы или начните следующую смену.")
	row(93,"К стойке",counter)

func queue_scene() -> void:
	for i in 3:
		var r:=Rect2(cx-327+i*221,top-404,212,214)
		ui.box(ui.page,r,BLUE if i<s.issued else GREEN,14,GOLD)
		ui.picture(ui.illustration(s.visit(i).portrait),r.grow(-6))
	if s.legacy.options[1] and s.world.quality:
		ui.page.add_child(ui.Wander.new(ui.Wander.Kind.WALK,Rect2(0,top-184,cx*2,146),s))

func queue() -> void:
	if index<0:
		line(-267,99,"Сегодня в зале · %d из 3 обслужено" % s.issued,true)
		for j in 3:
			var status:String="Спасибо!" if j<s.issued else ("Отложено" if h.holds[j]>=0 else ("У стойки" if j==s.visitor else "Ждёт"))
			row(-147+j*101,s.visit(j).name+" · "+status,select.bind(j),BLUE if j<s.issued else GREEN)
		line(161,134,"Откройте просьбу и отложите подходящую книгу. При выдаче получите монету.",false,24)
		return
	var reader:Dictionary=s.visit(index)
	if index<s.issued:
		line(-205,360,reader.name+" · "+reader.thanks if reader.has("thanks") else "Сегодня книга уже выдана.",true)
		return
	line(-266,161,reader.request,false,24)
	if h.holds[index]>=0:
		line(-78,136,"Отложено · "+E.title(350+h.holds[index]),true)
		if index==s.visitor: row(108,"Забрать для выдачи",go.bind(DESK))
	else:
		for i in 3: row(-84+98*i,s.Catalog.BOOKS[reader.options[i]].title.replace("\n"," "),reserve.bind(reader.options[i]),GREEN if i%2==0 else BLUE)
		line(210,84,note,true,22)

func reserve(key:String) -> void:
	if h.reserve(s,index,key):
		if index==s.visitor and h.desk==1: h.desk=2
	else: note="Эта книга не подходит. Попробуйте ещё."

func scanner() -> void:
	if h.desk==0:
		var card:=Rect2(cx-243,top-315,486,226)
		ui.box(ui.page,card,ui.PAPER,20,GOLD,6)
		ui.picture(ui.illustration(s.reader.portrait),Rect2(card.position+Vector2(13,15),Vector2(158,194)))
		ui.caption(ui.page,Rect2(card.position+Vector2(178,10),Vector2(291,66)),s.reader.name,29,GREEN,true)
		for i in 40:
			var width:int=2+posmod(5*i+int(s.reader.portrait)*3,5+i%2)
			ui.box(ui.page,Rect2(card.position+Vector2(191+i*6.7,85),Vector2(width,99)),BLUE)
		ui.touch(ui.page,card,"Билет",scan)
		if s.legacy.options[1]:
			var bar=ui.box(ui.page,Rect2(card.position+Vector2(182,85),Vector2(289,6)),Color("#c63731"))
			var tw=bar.create_tween().set_loops()
			tw.tween_property(bar,"position:y",bar.position.y+93,1.2)
			tw.tween_property(bar,"position:y",bar.position.y,1.2)
	elif h.desk>=2:
		ui.draw_book(s.book(s.reader.options.find(s.reader.answer)),Vector2(cx-99,top-350),false,Callable())
		if h.desk==2:
			ui.ornament(B.tile("keeper",12),Rect2(cx+108,top-263,145,145))
			ui.touch(ui.page,Rect2(cx+108,top-263,145,145),"Печать",stamp)
		else:
			var r:=Rect2(cx+65,top-191,197,91)
			ui.box(ui.page,r,ui.PAPER,19,CLAY)
			ui.caption(ui.page,r,"Сдать до\nдня "+str(H.Life.day(s)+3),23,CLAY,true)
			if s.legacy.options[1]: ui.page.add_child(B.new(B.STAMP,Rect2(cx+70,top-330,200,300)))

func scan() -> void:
	h.scan(s)
	if s.effects: ui.sound.bell.play()
	if h.holds[s.visitor]>=0: h.desk=2

func stamp() -> void:
	h.desk=3
	if s.effects: ui.sound.plank.play()

func hand() -> void:
	if s.selected!=s.reader.options.find(s.reader.answer): s.choose(s.reader.options.find(s.reader.answer))
	s.give()
	counter()

func desk() -> void:
	if not active():
		wait_notice()
		return
	var id:int=s.reader.portrait
	if h.desk==0:
		line(-266,103,"Коснитесь читательского билета или нажмите «Сканировать».",true,24)
		if s.world.loans[id]>=0:
			var late:=h.overdue(s,id)
			var label:="Принять возврат"+(" · просрочка "+str(late)+" дн." if late else "")
			row(-141,label,h.return_book.bind(s,id),CLAY)
		else: line(-146,95,"Возвратов нет",false,24)
		row(-30,"Сканировать",scan)
		pair(76,0,"Поговорить",go.bind(CHAT))
		pair(76,1,"Очередь",go.bind(QUEUE))
		row(187,"Быстрая выдача",counter,BLUE)
	elif h.desk==1:
		line(-269,157,s.reader.request,false,25)
		var keys:Array=s.Catalog.BOOKS.keys()
		var right:=keys.find(s.reader.answer)
		var slot:int=(s.reader.portrait+s.shifts)%6
		for i in 6:
			var k:String=keys[posmod(right+i-slot,keys.size())]
			var r:=Rect2(cx-299+201*(i%3),y-98+(i/3)*143,195,131)
			ui.box(ui.page,r,[GREEN,BLUE,CLAY][(i+i/3)%3],15,GOLD,5)
			ui.box(ui.page,Rect2(r.position+Vector2(8,5),Vector2(5,121)),GOLD)
			ui.caption(ui.page,Rect2(r.position+Vector2(17,4),Vector2(175,122)),s.Catalog.BOOKS[k].title,21,ui.PAPER,true)
			ui.touch(ui.page,r,s.Catalog.BOOKS[k].title,find_book.bind(k))
		line(194,104,note if note else "Найдите книгу на полках",true,22)
	else:
		line(-219,100,E.title(350+s.Catalog.BOOKS.keys().find(s.reader.answer)),true,29)
		line(-106,143,"Поставьте штамп со сроком возврата." if h.desk==2 else "Формуляр готов. За ручную выдачу библиотека получит монету.")
		if h.desk==2: row(81,"Поставить штамп",stamp,CLAY)
		else: row(81,"Передать книгу",hand)
		row(191,"Поговорить",go.bind(CHAT),BLUE)

func find_book(key:String) -> void:
	if key==s.reader.answer:
		h.desk=2
		note=""
		if s.effects: ui.sound.pages.play()
	else: note=s.reader.hint

func temper() -> String:
	if h.talked[s.reader.portrait]==H.Life.day(s): return ["Спокойствие","Радость","Воодушевление"][h.answers[s.reader.portrait]]
	if s.mood!=s.Mood.HAPPY: return "Растерянность"
	return ["Тревога","Надежда","Любопытство"][int(s.reader.portrait+s.shifts)%3]

func chat() -> void:
	if not active():
		wait_notice()
		return
	var id:int=s.reader.portrait
	var who:=L.Readers.find(id)
	var q:Array=T.DIALOG[who if who>=0 else 9]
	var old:=h.answers[id]
	var today:=h.talked[id]==H.Life.day(s)
	var intro:String=q[0]
	if old>=0 and not today:
		intro=["Я помню, как вы меня выслушали.","Тогда вы помогли мне найти нужную книгу.","Спасибо за знакомство с читателем."][old]
	if not today and h.met[id]>=0:
		intro="Помните наше знакомство? "+E.name_of(h.met[id])+" снова здесь!" if h.met[id] in [s.visit(0).portrait,s.visit(1).portrait,s.visit(2).portrait] else "Мы теперь читаем вместе. "+E.name_of(h.met[id])+" передаёт привет!"
	line(-269,158,intro,false,25)
	if today:
		line(-91,130,q[2] if old==0 else (s.reader.hint if old==1 else q[3]),true,24)
		line(48,96,"Доверие · %d ♥" % h.trust[id],true)
		row(177,"К стойке",counter)
	else:
		var friend:Dictionary=s.visit((s.visitor+1)%3)
		row(-87,q[1],h.answer.bind(s,0))
		row(13,"Поискать книгу вместе",h.answer.bind(s,1),BLUE)
		row(113,"Познакомить · "+friend.name,h.answer.bind(s,2),CLAY)
		line(207,87,"Доверие · %d ♥" % h.trust[id],true,23)

func routine() -> void:
	var day:=H.Life.day(s)
	var free:bool=s.shifts>=7 and (h.rest<0 or s.shifts-h.rest>=7)
	var morning:bool=s.stage==s.Stage.REQUEST and s.visitor==0 and not h.arrived
	if index>=0:
		var text:String=["В кафе"+[" пахнет яблочным пирогом."," тихо играет скрипка."," вас ждёт чай с мятой."][day%3],F.SHELF[day%maxi(1,s.world.volumes)][2],E.T.HOMES[day%9][1],["В парке распустилась сирень. Рыжик гоняется за шмелём.","Под старой липой расстелили плед. Пахнет сеном.","Под ногами шуршат листья. В луже отражается жёлтый клён.","На снегу видны следы белки. В цветочной лавке вам дарят ромашку."][s.season]][index]
		line(-218,227,text)
		line(24,118,["Отдых за чашкой кофе · +1 монета","Время для чтения · +1 том","Разговор с соседями · +2 монеты","Для букета · +1 ромашка"][index],true)
		row(170,"Вернуться",select.bind(-1))
		return
	if h.weekend or s.stage not in [s.Stage.REQUEST,s.Stage.THANKS]:
		line(-266,82,"День без смены" if h.weekend else "Вечерняя прогулка",true,28)
		for i in 4:
			var title:String=["В кафе","Почитать","В гости · "+L.NAMES[day%9],"В парк"][i]
			row(-192+94*i,title+(" ✓" if h.routine&(8<<i) else ""),outing.bind(i),BLUE if i%2 else GREEN)
		pair(184,0,"Завершить отдых",counter)
		pair(184,1,"Ночью",go.bind(NIGHT))
	elif morning:
		for i in 3:
			var label:String=["Проснуться","Покормить Рыжика","Приготовить завтрак"][i]
			row(-257+i*105,label+(" ✓" if h.routine&(1<<i) else ""),wake.bind(i),BLUE if i%2 else GREEN)
		line(61,106,note if note else "Каждые семь смен можно взять выходной.",false,24)
		pair(179,0,"На работу",counter)
		if free: pair(179,1,"Взять выходной",h.take_break.bind(s))
		else: pair(179,1,"Гардероб",go.bind(WARDROBE))
	else:
		line(-229,142,"Смена идёт. Вечером можно заглянуть в кафе, почитать или сходить в гости.")
		pair(-31,0,"Очередь",go.bind(QUEUE))
		pair(-31,1,"Гардероб",go.bind(WARDROBE))
		row(112,"К стойке",counter)

func wake(i:int) -> void:
	if i>0 and not h.routine&1:
		note="Сначала проснитесь."
		return
	h.act(i,s)
	note=["За окном новый день.","Рыжик вылизал миску до блеска.","Тёплый круассан и какао. +1 монета"][i]

func outing(i:int) -> void:
	h.act(i+3,s)
	select(i)

func wardrobe() -> void:
	name_entry("name","Имя библиотекаря",-261,16)
	pair(-145,0,"Облик · %d/4" % (h.look[0]+1),switch.bind(0,4))
	pair(-145,1,["Кардиган","Рубашка","Шарф","Куртка"][h.look[1]],switch.bind(1,4))
	pair(-35,0,"Очки"+(" ✓" if h.look[2] else ""),switch.bind(2,2))
	pair(-35,1,"Заколка"+(" ✓" if h.look[3] else ""),switch.bind(3,2))
	row(82,"Одеться по сезону",seasonal)
	line(183,109,"В этом образе вы появитесь в «Библиотеке забытых душ».",false,24)

func switch(i:int,n:int) -> void:
	h.look[i]=(h.look[i]+1)%n

func seasonal() -> void:
	h.look[1]=s.season

func cover() -> void:
	var draft:bool=index==12
	var c:PackedInt32Array=h.settings if draft else h.editions[index][1]
	var title:String=h.draft if draft else h.editions[index][0]
	var r:=Rect2(cx-134,top-391,268,335)
	var edge:Color=[Color("#79442e"),GOLD,Color("#9be2e4")][c[3]]
	ui.box(ui.page,r,[GREEN,BLUE,CLAY,Color("#253b71")][c[1]],13,edge,10)
	ui.box(ui.page,Rect2(r.position+Vector2(12,7),Vector2(7,321)),edge)
	ui.caption(ui.page,Rect2(r.position+Vector2(26,12),Vector2(230,96)),title if title else "Новая книга",21,ui.PAPER,true)
	ui.picture(B.tile("souls",[5,8,13,15][c[2]]),Rect2(r.position+Vector2(39,112),Vector2(200,148)))
	ui.caption(ui.page,Rect2(r.position+Vector2(19,258),Vector2(242,71)),"Соня" if c[5] else (nickname() if draft else h.editions[index][4]),20,GOLD,true)

func edit(i:int) -> void:
	if i==5 and s.legacy.dreams[0]>-2:
		note="Сначала помогите Соне в «Летописи»."
		return
	note=""
	h.settings[i]=(h.settings[i]+1)%[3,4,4,3,3,2][i]

func publish() -> void:
	if not h.draft.strip_edges(): note="Введите название"
	elif h.publish(s):
		select(h.editions.size()-1)
		if s.effects: ui.sound.bell.play()
	else: note="Проверьте бюджет"

func press() -> void:
	if index<0:
		if h.editions.size()<12: row(-265,"Создать издание",select.bind(12))
		else: line(-268,81,"Все 12 изданий в коллекции",true)
		if not h.editions:
			line(-135,324,"Выберите жанр, оформление и тираж. После смены читатели оставят отзывы. Автора сказки из «Летописи» можно пригласить в издательство.")
		for i in h.editions.size():
			button(Rect2(cx-300+304*(i%2),y-159+76*(i/2),296,72),h.editions[i][0],select.bind(i),GREEN if i%2==0 else BLUE,20)
	elif index==12:
		var c:=h.settings
		name_entry("draft","Название книги",-269,24)
		var labels:Array=[s.Life.News.GENRES[c[0]],["Изумруд","Слива","Терракота","Индиго"][c[1]],"Рисунок · "+str(c[2]+1),["Лён","Золото","Шёлк"][c[3]],"Тираж · "+str([5,15,30][c[4]]),"Автор · Соня" if c[5] else "Автор · Я"]
		for i in 6: pair(-168+95*(i/2),i%2,labels[i],edit.bind(i))
		line(117,73,note if note else "В бюджете · %d монет" % s.legacy.coins,true,21)
		row(194,"В печать · %d м." % h.cost(),publish)
	else:
		var entry:Array=h.editions[index]
		var c:PackedInt32Array=entry[1]
		line(-262,95,"%s · %d экз." % [s.Life.News.GENRES[c[0]],[5,15,30][c[4]]],true)
		if tab==1:
			line(-148,254,s.legacy.sonya_text() if c[5] else s.Life.News.STARTS[c[0]]+" "+s.Life.News.FINISHES[c[0]][c[2]%2],false,24)
			row(178,"Об издании",set.bind("tab",0))
			return
		if s.shifts<=entry[2]: line(-124,168,"Книги направлены в магазины. Вернитесь после смены.")
		elif not entry[3]: row(-79,"Получить отзыв и выручку",h.review.bind(index,s),CLAY)
		else:
			var text:String=["Уложить детей спать стало проще. Просят ещё одну главу!","Мы до утра спорили, кто оставил ключ на берегу.","Мы с дедом уже собираем рюкзаки."][c[0]]
			line(-152,219,L.NAMES[index%9]+" · «"+text+"»")
			line(73,79,"Выручка получена",true,23)
		row(181,"Открыть книгу",set.bind("tab",1),BLUE)

func greenhouse(frame:Rect2) -> void:
	var edit_mode:=screen==GARDEN
	var height:float=top-54 if edit_mode else frame.size.y-18
	var g:=Vector2((frame.size.x-32)/6,height/4)
	for i in 24:
		var r:=Rect2(Vector2(16,9)+Vector2(i%6,i/6)*g,g).grow(-2)
		if edit_mode: ui.box(ui.page,r,Color("#2d201d58"),9,GOLD if i==cell else Color("#ffecbb5e"))
		var id:=h.beds[i]
		if id>=0:
			var crop:bool=id<8 and h.water[i]>=0 and not h.mature(i,s)
			var side:=minf(r.size.x,r.size.y)
			ui.box(ui.page,Rect2(r.get_center()+Vector2(-0.4,0.27)*side,Vector2(0.8,0.14)*side),Color("#20182266"),13)
			ui.ornament(B.tile("garden",8 if crop else id),r.grow(-2))
			if id==12 and s.world.quality and s.legacy.options[1]:
				ui.page.add_child(B.new(B.POND,Rect2(r.get_center()-Vector2.ONE*side/2,Vector2.ONE*side)))
			if edit_mode and id<8:
				var indicator:=Color("#eaf7fb") if h.water[i]<0 else (GOLD if h.mature(i,s) else Color("#88dcff"))
				ui.box(ui.page,Rect2(r.end-Vector2(18,18),Vector2(13,13)),indicator,7,BLUE)
		if edit_mode: ui.touch(ui.page,r,"Участок "+str(i+1),plant.bind(i))
	if s.legacy.options[1] and s.world.quality:
		ui.page.add_child(B.new(B.GLASS,Rect2(0,0,cx*2,height+12)))

func plant(i:int) -> void:
	cell=i
	note=""
	if tool==-2:
		if h.beds[i] not in range(8):
			note="Выберите цветок или дерево."
			return
		var harvest:=h.mature(i,s)
		h.tend(i,s)
		note=("Фрукты · +2 монеты" if h.beds[i]>=4 else "Цветок для букета") if harvest else "Полито. Подождите одну смену для цветов и две для деревьев."
	elif tool==-1:
		h.plant(i,-1,s)
	elif h.beds[i]>=0: note="Сначала освободите участок лопаткой."
	elif not h.plant(i,tool,s): note="Нужен засушенный цветок из находок." if tool==3 else "Встретьтесь с гостем из зеркала."
	else: note=SPECIES[tool]+" · "+("Не забудьте полить." if tool<8 else "Готово!")

func choose_tool(id:int) -> void:
	tool=id
	note="Коснитесь участка · "+(SPECIES[id] if id>=0 else ("Лопатка" if id==-1 else "Уход"))

func bouquet() -> void:
	note="Букет готов · +4 монеты и том" if h.tie(s) else "Нужны три разных цветка. Сажайте, поливайте и собирайте их после смены."

func garden() -> void:
	line(-271,66,"Цветы · %d    Букеты · %d" % [h.flowers[0]+h.flowers[1]+h.flowers[2]+h.flowers[3],h.bouquets],true,24)
	for i in 12:
		var id:=i if i<8 else i+1
		var r:=Rect2(cx-295+149*(i%4),y-206+91*(i/4),141,87)
		ui.box(ui.page,r,GREEN if id==tool else Color("#e7d2a6"),15,CLAY if id==tool else GOLD)
		ui.ornament(B.tile("garden",id),r.grow(-2))
		ui.touch(ui.page,r,SPECIES[id],choose_tool.bind(id))
	line(72,113,note if note else "Выберите растение и участок. «Уход» поливает и собирает урожай.",false,22)
	for i in 3:
		button(Rect2(cx-296+200*i,y+197,193,90),["Уход","Лопатка","Букет"][i],[choose_tool.bind(-2),choose_tool.bind(-1),bouquet][i],BLUE if i==1 else GREEN)

func night() -> void:
	if s.shifts<1:
		line(-154,314,"Закончите первую смену. После закрытия библиотека оживает.",true)
		return
	if index<0:
		line(-272,77,"Ночные тайны · %d/5" % H.Life.bits(h.night),true)
		for i in 5: row(-186+i*97,T.NIGHTS[i][0]+(" ✓" if h.night&(1<<i) else ""),select.bind(i),BLUE if i%2 else GREEN)
		return
	var q:Array=T.NIGHTS[index]
	line(-211,201,q[1])
	if h.night&(1<<index):
		line(8,150,q[4+((h.night_choice>>index)&1)],true,24)
		if index==4: row(178,"Войти в библиотеку душ",go.bind(TALE))
	else:
		for i in 2: row(42+i*116,q[i+2],h.after_dark.bind(index,i,s),BLUE if i==0 else GREEN)

func lost() -> void:
	if index<0:
		line(-279,72,"Находки · %d/7" % H.Life.bits(h.finds),true)
		for i in 7:
			var title:String=T.FINDS[i][0]+(" ✓" if h.clues&(1<<i) else "") if h.finds&(1<<i) else "№ %d · Ещё в книге" % (i+1)
			button(Rect2(cx-287,y-201+i*72,574,69),title,select.bind(i),GREEN if h.finds&(1<<i) else BLUE)
		return
	if not h.finds&(1<<index):
		line(-158,317,"Выдавайте книги за стойкой. В день можно найти один предмет.")
		return
	if h.active==index and h.found_book>=0: line(-268,113,"Из книги «"+E.title(350+h.found_book)+"»",true,24)
	var item:Array=T.FINDS[index]
	if h.clues&(1<<index):
		line(-140,230,item[1])
		if index==1: row(154,"В оранжерею",go.bind(GARDEN))
		if index==5: row(154,"Играть за Рыжика",cat)
		if index==6:
			line(115,142,"В зеркале — часовщик. Он ждёт вас в главе 21 кампании.",true,24)
	else:
		line(-127,204,"Под обложкой что-то зашуршало. Заглянем внутрь?" if index!=6 else item[1])
		if index==6:
			pair(106,0,"За зеркалом",h.discover.bind(index,s))
			pair(106,1,"На кухне",set.bind("note","Прочтите запись ещё раз."))
			line(206,86,note,true,22)
		else: row(125,item[2],h.discover.bind(index,s))

func cat() -> void:
	opened=false
	ui.atlas.open_menu()
	ui.heritage.open()
	ui.heritage.go(ui.heritage.CAT)

func tale() -> void:
	if tab==1:
		line(-267,83,"Сохранённые финалы",true,28)
		for j in 8:
			var title:String=T.FINALS[j][0] if h.ends&(1<<j) else "№ %d · Не открыт" % (j+1)
			button(Rect2(cx-296+300*(j%2),y-159+111*(j/2),292,99),title,set.bind("tab",j+2 if h.ends&(1<<j) else 1),GREEN if h.ends&(1<<j) else BLUE,21)
		return
	if tab>=2:
		var finale:Array=T.FINALS[tab-2]
		line(-234,95,finale[0],true,29)
		line(-125,243,finale[1])
		row(168,"К финалам",set.bind("tab",1))
		return
	if h.ends: button(Rect2(cx*2-236,54,208,88),"Финалы · %d/8" % H.Life.bits(h.ends),set.bind("tab",1),BLUE,23)
	if h.chapter==25:
		var end:Array=T.FINALS[h.ending()]
		line(-259,89,end[0],true,29)
		line(-154,222,end[1])
		line(75,90,"За каждый новый финал · 12 монет",true,24)
		row(177,"Открыть книгу заново",h.replay)
		return
	var z:Array=T.CHAPTERS[h.chapter]
	line(-277,86,"%d / 25 · %s" % [h.chapter+1,z[0]],true,26)
	line(-184,188,z[1].replace("%s",nickname()),false,24)
	if h.step<3:
		var sentence:=PackedStringArray()
		for i in h.step: sentence.append(z[8][z[3+i]])
		line(2,89,"Соберите фразу" if not h.step else " ".join(sentence)+" …",true,24)
		for i in 3:
			var done:bool=i in z.slice(3,3+h.step)
			button(Rect2(cx-297+i*200,y+100,192,103),z[8][i],word.bind(i),BLUE if done else GREEN,21)
		line(208,93,note if note else "Касайтесь слов по порядку.",true,21)
	else:
		for i in 2: row(58+i*112,z[6+i],h.choose.bind(i,s),BLUE if i else GREEN)

func word(i:int) -> void:
	note="" if h.restore_word(i) else "Попробуйте другое слово."
	if not note and s.effects: ui.sound.pluck(h.chapter%3,h.step*2)

func camera() -> void:
	var total:=32 if h.ends else 16+int(T.CHAPTERS[h.chapter][2])+1
	line(-259,88,("Оранжерея" if tab==6 else "Открытка")+" · %d/%d" % [tab+1,total],true)
	pair(-150,0,"‹ Предыдущая",set.bind("tab",posmod(tab-1,total)))
	pair(-150,1,"Следующая ›",set.bind("tab",(tab+1)%total))
	row(-47,"Добавить себя"+(" ✓" if outfit else ""),set.bind("outfit",not outfit),BLUE)
	pair(63,0,"Скрыть меню",set.bind("clean_view",true))
	pair(63,1,"Снимок" if ui.browser else "Снимок PNG",photo)
	line(169,115,note if note else "Коснитесь экрана, чтобы вернуть управление.",false,22)

func photo() -> void:
	clean_view=true
	await RenderingServer.frame_post_draw
	if not is_instance_valid(ui) or not opened or not clean_view: return
	var image:Image=ui.get_viewport().get_texture().get_image()
	if image and not image.is_empty(): note=K.image_to_gallery(image)
	clean_view=false
	ui.render()

func letters() -> void:
	if book>=s.world.volumes: book=0
	if not s.world.volumes:
		line(-162,325,"Откройте первую книгу каталога. В неё можно вложить добрую записку для другого игрока.")
		return
	if tab==1:
		line(-251,183,"Для обмена скопируйте код и передайте его другу. В коде только номер тома и две выбранные фразы.",false,25)
		row(-47,"Показать код" if ui.browser else "Скопировать код",send_code)
		row(59,"Ввести код" if ui.browser else "Принять из буфера",receive_code,BLUE)
		line(162,122,note if note else "Полученная записка появится в своём томе.",true,22)
		return
	if tab==2:
		var ids:Array=h.received.keys()
		if not ids:
			line(-192,321,"Здесь будут письма из книг. Примите код друга в разделе «Обмен».")
		else:
			var id:int=ids[index%ids.size()]
			var v:int=h.received[id]
			line(-264,99,E.title(id),true)
			line(-152,226,T.START[v/10]+" "+T.END[v%10])
			pair(103,0,"‹ Раньше",select_note.bind(posmod(index-1,ids.size())))
			pair(103,1,"Позже ›",select_note.bind((index+1)%ids.size()))
		row(210,"К письмам",set.bind("tab",0),BLUE)
		return
	line(-274,80,"Том %d · %s" % [book+1,E.title(book)],true,23)
	line(-180,149,T.START[a]+" "+T.END[b],false,25)
	pair(-15,0,"Начало",set.bind("a",(a+1)%T.START.size()))
	pair(-15,1,"Окончание",set.bind("b",(b+1)%T.END.size()))
	pair(88,0,"Сменить книгу",set.bind("book",(book+1)%s.world.volumes))
	pair(88,1,"Обмен",set.bind("tab",1))
	row(196,"Входящие · %d" % h.received.size(),select_note.bind(0),BLUE)

func select_note(i:int) -> void:
	tab=2
	index=i
	note=""

func send_code() -> void:
	if ui.browser:
		ui.browser.api.codes("Код записки", H.letter(book,a,b))
		h.sent+=1
		return
	DisplayServer.clipboard_set(H.letter(book,a,b))
	h.sent+=1
	note="Код скопирован"

func receive_code() -> void:
	if ui.browser:
		ui.browser.ask("Код записки", accept_letter)
		return
	accept_letter(DisplayServer.clipboard_get().strip_edges())

func accept_letter(code: String) -> void:
	if h.accept(code):
		select_note(h.received.keys().find(code.substr(4,3).to_int()))
	else: note="Код не распознан или записка уже здесь."
