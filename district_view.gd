extends RefCounted

const D=preload("res://district.gd")
const Keepsake=preload("res://keepsake.gd")
const TITLES=["Гость витрины","Витрина","Прогулка","Книжный клуб","Книги с секретом","Ночь Рыжика","Между строк","Чернильный город","Книжный фестиваль"]
enum { GUEST, WINDOW, WALK, CLUB, SECRET, CAT, PRESS, INK, FAIR, HUB, COPIES, INVITE, PHOTO, TOWER, SQUARE }
const DAYS=[1,1,1,2,2,3,1,4,7]
const ART=[1,0,6,15,9,3,2,13,14]
const RUST=Color("#924334")
const DARK=Color("#321e2d")
const ORNAMENTS=[preload("res://assets/peonies.tres"),preload("res://assets/candles.tres"),preload("res://assets/ginger.png"),preload("res://assets/fairy_lights.tres")]
const SCENES=[1,0,3,7]
const AUTHORS=["Поэт из порта","Сказочница","Летописец"]
const EXHIBITS=["Картины","Старые карты","Редкие книги"]
const CONTESTS=["Рифмы","Загадки","Скороговорки"]
const PRIZES=["Медная лапка","Лунный клубок","Ключ от чердака"]
var opened:=false
var screen:=HUB
var ui
var s
var d:D
var a:Dictionary
var x:float
var h:float
var note:=""
var index:=0
var result:=-1
var target:=""
var exporting:=false
var extras:Texture2D
var faces:Texture2D
var places:Texture2D
var motion:bool

func open(where:=HUB) -> void:
	opened=true
	go(where)

func go(where:int) -> void:
	screen=where
	index=0
	result=-1
	note=""
	target=""

func back() -> void:
	if exporting: return
	if screen==HUB: opened=false
	elif screen==INVITE: go(CLUB)
	elif screen in [SQUARE,PHOTO]: go(FAIR)
	elif screen==TOWER: go(INK)
	elif target: target=""
	else: go(HUB)

func music() -> int:
	if not opened or screen==COPIES: return -1
	if screen in [SECRET,CAT,INK,TOWER]: return 10
	if screen in [FAIR,PHOTO,SQUARE,CLUB,INVITE]: return 11
	return 9

func place(i:int) -> AtlasTexture:
	if not places: places=load("res://assets/town90.png")
	return ui.atlas.Rooms.tile(places,Vector2(i%4,i/4),Vector2(4,4))

func extra(i:int) -> AtlasTexture:
	if not extras: extras=load("res://assets/extra90.png")
	return ui.atlas.Rooms.tile(extras,Vector2(i%4,i/4),Vector2(4,4))

func face(i:int,happy:=false) -> AtlasTexture:
	if not faces: faces=load("res://assets/guests90.png")
	return ui.atlas.Rooms.tile(faces,Vector2(i%4,(i/4)*2+int(happy)),Vector2(4,4))

func portrait(i:int,r:Rect2,happy:=false) -> void:
	ui.box(ui.page,r.grow(5),ui.HONEY,6)
	var image=ui.picture(face(i,happy),r)
	if note and screen==GUEST and not happy:
		image.texture=extra(i)
		if motion:
			var shake=image.create_tween()
			for offset in [6,-6,3,0]:
				shake.tween_property(image,"position:x",r.position.x+offset,0.08)
	elif motion and not happy:
		var blink=image.create_tween().set_loops()
		blink.tween_interval(randf_range(3.2,5.3))
		blink.tween_callback(image.set.bind("texture",face(i,true)))
		blink.tween_interval(0.20)
		blink.tween_callback(image.set.bind("texture",face(i)))
	if motion and happy:
		image.pivot_offset=r.size/2
		image.scale=Vector2(0.92,0.92)
		image.create_tween().tween_property(image,"scale",Vector2.ONE,0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func ornament(id:int,r:Rect2) -> void:
	ui.ornament(ui.Ginger.cat(1) if id==2 else ORNAMENTS[id],r)

func line(y:float,height:float,text:String,pt:=27,bold:=false,color:=Color("#492c25")) -> void:
	var l=ui.caption(ui.page,Rect2(x-295,y,590,height),text,pt,color,bold)
	while l.get_minimum_size().y>height and pt>18:
		pt-=1
		l.add_theme_font_size_override("font_size",pt)

func button(y:float,text:String,fn:Callable,col:=Color("#205b52"),side:=-1,pt:=25) -> void:
	var r:=Rect2(x-305,y,610,86) if side<0 else Rect2(x-305+side*311,y,299,86)
	ui.atlas.button(ui,r,text,fn,col,pt)

func hero(title:String,art:int,sub:String) -> void:
	ui.picture(place(art),Rect2(x-341,36,682,364))
	ui.box(ui.page,Rect2(x-341,300,682,110),Color("#301b28ee"),12)
	line(305,54,title,33,true,ui.PAPER)
	line(357,44,sub,24,false,ui.HONEY)
	ui.box(ui.page,Rect2(x-341,418,682,h-590),ui.PAPER,26,ui.HONEY,6)

func draw(game) -> void:
	ui=game
	s=ui.story
	d=s.district
	a=d.state
	x=ui.size.x/2
	h=ui.size.y
	motion=s.legacy.options[1] and s.world.quality and not s.world.battery
	ui.picture(preload("res://assets/live_hall.png"),Rect2(Vector2.ZERO,ui.size))
	ui.box(ui.page,Rect2(Vector2.ZERO,ui.size),Color("#231729cc"))
	if not exporting:
		button(h-138,"В меню" if screen==HUB else "Назад",back,ui.VIOLET)
	if screen<HUB and s.calendar_day<DAYS[screen]:
		hero(TITLES[screen],ART[screen],"Откроется в день %d" % DAYS[screen])
		line(460,220,"Завершайте смены у стойки. Сейчас идёт день %d. Пока можно познакомиться с гостем витрины." % s.calendar_day)
		button(750,"К витрине",go.bind(WINDOW))
		return
	match screen:
		HUB: hub()
		GUEST: guest()
		WINDOW: window()
		WALK: walk()
		CLUB,INVITE: club()
		SECRET: secrets()
		CAT: cat()
		PRESS: paper()
		INK,TOWER: ink()
		FAIR,PHOTO: fair()
		SQUARE: square()
		COPIES: copies()

func hub() -> void:
	line(42,72,"Город читателей",42,true,ui.PAPER)
	line(114,54,"День %d   ·   Встречи %d из 40" % [s.calendar_day,total()],25,false,ui.HONEY)
	var step:float=(h-345)/5
	for i in TITLES.size():
		var r:=Rect2(x-329+335*(i%2),177+step*(i/2),323 if i<8 else 658,step-14)
		var locked:bool=s.calendar_day<DAYS[i]
		var who:=d.guest(s.week)
		var tile=face(who) if i==0 and who>=0 else place(ART[i])
		ui.box(ui.page,r,DARK if locked else ui.TEAL,16,ui.HONEY,5)
		ui.picture(tile,Rect2(r.position+Vector2(5,5),r.size-Vector2(10,61)))
		if i==CAT: ui.ornament(ui.Ginger.cat(1),Rect2(r.get_center()-Vector2(65,86),Vector2(130,112)))
		if locked:
			ui.box(ui.page,r.grow(-3),Color("#281c32a6"),12)
			ui.caption(ui.page,Rect2(r.position,r.size-Vector2(0,50)),"С %d-го дня" % DAYS[i],23,ui.PAPER,true)
		ui.caption(ui.page,Rect2(r.position.x,r.end.y-56,r.size.x,50),TITLES[i],23,ui.PAPER,true)
		ui.touch(ui.page,r,TITLES[i],go.bind(i))

func total() -> int:
	var n:=0
	for i in 8: n+=d.visits(i)
	return n

func offer(i:int,k:int) -> void:
	if d.recommend(i,k):
		result=i
		note=d.recall(i,d.visits(i)-1)
		if d.visits(i)==5: s.festival.f.dates[i]=s.calendar_day+2
		if s.effects: ui.sound.pages.play()
	else:
		note="Я немного растерялся… Попробуем другую?" if i in [0,2,4,6] else "Ох, это совсем другая история… Можно ещё одну?"

func guest() -> void:
	var i:=result if result>=0 else d.guest(s.week)
	if i<0:
		hero("До новых встреч",15,"Прочитано историй · %d" % total())
		line(470,195,"Со второй недели ждите Луми и Хранительницу снов." if s.week==1 else "Все восемь историй завершены. На прогулке можно перечитать, как сложилась жизнь каждого.")
		button(720,"Прогулка",go.bind(WALK))
		button(824,"Новые встречи",ui.year.show.bind(ui.year.RETURNS))
		return
	var n:=d.visits(i)
	hero(D.NAMES[i],i,"Встреча %d из 5   ·   %s" % [n+int(result<0),D.THEMES[i]])
	portrait(i,Rect2(x-124,43,248,248),result>=0)
	if result>=0:
		line(450,201,note,32,true)
		line(665,120,"На прогулке появилось новое воспоминание.",25,false,ui.TEAL)
		button(h-400,"Навестить в городе",visit.bind(i))
		button(h-300,"Следующая встреча",go.bind(GUEST),RUST)
		return
	var row:Array=D.TALES[i][n]
	line(438,132,row[0],28,true)
	line(574,121,note if note else ("После прошлой книги · "+d.recall(i,n-1) if n else "Подойдут две книги. Выбор изменит историю."),24,false,RUST if note else ui.TEAL)
	var options:=[row[1],row[2],D.WRONG[(i+n+4)%5]]
	var step:=(h-908.0)/3.0
	for j in 3:
		var k:=(j+i+n)%3
		var r:=Rect2(x-304,710+j*step,608,step-16)
		var art:=(i+3*k+2*n)%8
		var colors:=[Color("#244763"),ui.TEAL,RUST,Color("#253b62"),Color("#7e2936"),Color("#823321"),Color("#1c5658"),ui.VIOLET]
		ui.box(ui.page,r,colors[art],14,ui.HONEY,5)
		var side:=minf(r.size.y-16,185)
		ui.picture(extra(8+art),Rect2(r.position.x+9,r.get_center().y-side/2,side,side))
		var label:=Rect2(r.position.x+side+24,r.position.y+7,548-side,r.size.y-14)
		ui.caption(ui.page,label,options[k],26,ui.PAPER,true)
		for dy in [-1,1]:
			ui.box(ui.page,Rect2(label.get_center().x-42,label.get_center().y+dy*(r.size.y/2-13),84,2),ui.HONEY)
		ui.touch(ui.page,r,options[k],offer.bind(i,k))
	if motion and n>0 and not note:
		ui.page.add_child(ui.Motion.new(ui.Motion.Kind.PAGE,Rect2(x-330,440,660,h-641)))

func window() -> void:
	var i:int=a.theme
	hero("Витрина",SCENES[a.backdrop],"Книга приглашает читателя с похожими интересами")
	ornament(a.decor,Rect2(x+83,115,200,170))
	portrait(i,Rect2(x-288,61,215,215))
	var book:=Rect2(x-46,94,126,180)
	ui.box(ui.page,book,RUST,8,ui.HONEY,5)
	ui.box(ui.page,book.grow(-8),ui.TEAL,4,ui.HONEY)
	ui.picture(extra(8+i),Rect2(x-35,131,104,104))
	line(440,98,"«"+D.BOOKS[i]+"»",29,true)
	var next:=d.guest(s.week)
	line(536,108,("В гостях · "+D.NAMES[next] if next>=0 else "Все доступные встречи завершены") + ("\nВолшебные гости придут со второй недели." if i>=6 and s.week==1 else ""),24)
	var space:=(h-1280)/4
	button(655+space,"Тема · "+D.THEMES[i],d.cycle.bind("theme"))
	button(755+space*2,"Фон · "+D.PLACES[SCENES[a.backdrop]],d.cycle.bind("backdrop"))
	button(855+space*3,"Декор · "+D.DECO[a.decor],d.cycle.bind("decor"))
	button(h-292,"Встретить гостя",go.bind(GUEST),RUST)

func visit(i:int) -> void:
	go(WALK)
	index=i

func walk() -> void:
	var n:=d.visits(index)
	var art:=index if n else 6
	hero(D.PLACES[index],art,D.NAMES[index]+"   ·   %d из 5" % n)
	if n: portrait(index,Rect2(x-296,100,175,175),n==5)
	if n==5:
		var last_choice:int=a.paths[index]&1
		var badge:=Rect2(x-54,169,114,114)
		ui.box(ui.page,badge.grow(4),ui.HONEY,6)
		ui.picture(extra(8+(index+3*last_choice)%8),badge)
	if n>=3: ornament(index%4,Rect2(x+128,124,170,155))
	var news:=""
	if a.club and index in D.members(a.invites): news="После клуба · "+D.RELATIONS[a.club-1]
	if index==5 and n>=2: news="Соня зовёт на литературный вечер в театре."
	if index==2 and n>=2: news="Пекарь получил рецепт и печёт булочки с маком."
	if not n:
		line(470,211,"Здесь пока тихо. Положите в витрину книгу «%s», чтобы познакомиться." % D.BOOKS[index])
		button(742,"Выставить книгу",attract)
	else:
		for j in n:
			line(438+84*j,79,d.recall(index,j),24,j==n-1)
		if n==5: button(859,"Продолжение истории",ui.year.show.bind(ui.year.RETURNS,index))
		else: line(858,97,news,23,false,RUST)
	button(h-291,"‹ Раньше",visit.bind(posmod(index-1,8)),ui.TEAL,0)
	button(h-291,"Дальше ›",visit.bind((index+1)%8),ui.TEAL,1)

func attract() -> void:
	a.theme=index
	go(WINDOW)

func club() -> void:
	var group:=D.members(a.invites)
	hero("Книжный клуб",15,"Неделя %d   ·   Один вечер в неделю" % s.week)
	ornament(a.table,Rect2(x+144,93,154,180))
	for j in group.size():
		portrait(group[j],Rect2(x-310+114*j,164,103,103),a.club>0)
	if screen==INVITE:
		line(430,92,"Выберите от двух до четырёх гостей · %d" % group.size(),25,true)
		for i in 8:
			var r:=Rect2(x-310+(i%2)*315,535+(i/2)*105,306,95)
			var lock:bool=s.week==1 and i>=6
			ui.box(ui.page,r,ui.TEAL if i in group else DARK,14)
			ui.picture(face(i,i in group),Rect2(r.position+Vector2(7,7),Vector2(81,81)))
			ui.caption(ui.page,Rect2(r.position+Vector2(94,2),Vector2(202,90)),"Со 2-й недели" if lock else D.NAMES[i],20,ui.PAPER,true)
			if not lock: ui.touch(ui.page,r,D.NAMES[i],d.invite.bind(i))
		button(h-285,"Готово",go.bind(CLUB))
	elif not a.club:
		line(429,98,"Тема · "+D.THEMES[a.topic]+"\nУгощение и декор влияют на настроение.",24)
		button(535,"Книга · "+D.BOOKS[a.topic],d.cycle.bind("topic"))
		button(635,"К столу · "+D.TREATS[a.treat],d.cycle.bind("treat"))
		button(735,"Декор · "+D.DECO[a.table],d.cycle.bind("table"))
		button(835,"Приглашения · %d/4" % group.size(),go.bind(INVITE))
		button(h-285,"Начать встречу" if group.size()>=2 else "Выбрать гостей",d.meet if group.size()>=2 else go.bind(INVITE),RUST)
	else:
		line(430,72,"«"+D.BOOKS[a.topic]+"»",29,true)
		var quotes=["А я вижу финал иначе!","Дадите почитать ещё?","Как хорошо, что мы здесь.","Напишем продолжение?"]
		for j in group.size():
			var i:int=group[j]
			line(512+j*78,76,D.NAMES[i]+" · "+quotes[mini(3,d.affinity(i))],24)
		var pairs:=[]
		for i in group:
			for j in group:
				if j>i: pairs.append([i,j])
		var pair:Array=pairs[index%pairs.size()]
		var status:int=a.bonds[pair[0]*8+pair[1]]
		line(832,125,D.NAMES[pair[0]]+" и "+D.NAMES[pair[1]]+"\n"+["Спорят о герое","Подружились и меняются книгами","Вместе пишут сборник сказок"][maxi(0,status-1)],24,true)
		if pairs.size()>1: button(h-285,"Следующая пара",turn.bind(1,pairs.size()))
		else: line(h-293,88,"Новая встреча на следующей неделе.",24)

func turn(delta:int,count:int) -> void:
	index=posmod(index+delta,count)

func reveal(choice:int) -> void:
	if choice==D.ANSWERS[a.secret]:
		note=D.RELICS[a.secret][4]
		a.secret+=1
		a.news|=64
		if s.effects: ui.sound.pages.play()
	else: note="Страница молчит. Вглядитесь в подсказку."

func secrets() -> void:
	var n:int=a.secret
	hero("Книги с секретом",[0,1,10,13,3,12,13][n],"Находки · %d из 6" % n)
	if n==6:
		line(472,160,D.RELICS[5][4],29,true)
		line(633,140,"В башне вас ждёт ещё один финал. Там пригодится помощь Рыжика.",25)
		button(831,"Чернильный город",go.bind(INK))
		return
	var row:Array=D.RELICS[n]
	line(455,70,row[0],32,true)
	line(535,171,row[1],28)
	line(725,125,note if note else "Что сделаем с книгой?",25,false,RUST)
	for j in 2: button(h-391+100*j,row[2+j],reveal.bind(j))
	if n==5 and motion:
		var deer=ui.picture(place(12),Rect2(x-310,99,153,153))
		var tw=deer.create_tween().set_loops()
		tw.tween_property(deer,"position:x",x+157,4.0)
		tw.tween_property(deer,"position:x",x-310,4.0)

func step(p:int) -> void:
	note=d.step(p)
	if s.effects and note: ui.sound.pet()

func cat() -> void:
	var level:int=a.level
	if level==3:
		hero("Тайный чердак",3,"Рыжик помог всем трём мышкам")
		ui.ornament(ui.Ginger.cat(2),Rect2(x-133,57,266,227))
		for j in 3:
			ui.ornament(ui.Ginger.bookmark(j+1),Rect2(x-222,451+j*129,99,108))
			line(459+j*129,96,"           "+PRIZES[j],24,true)
		line(862,99,"Ключ откроет тайну в Чернильной башне.",24)
		button(h-286,"К башне",go.bind(INK))
		return
	line(35,75,"Ночь Рыжика",39,true,ui.PAPER)
	line(115,66,["Книжные полки","Читальный зал","Под лестницей"][level]+"   ·   %d/3" % (level+1),26,true,ui.HONEY)
	line(185,112,note if note else "Касайтесь соседних клеток. Найдите две звезды, спасите мышку и дойдите до двери.",25,false,ui.PAPER)
	var y:=310.0+(h-1280)*0.35
	for p in 25:
		var r:=Rect2(x-317+(p%5)*128,y+(p/5)*128,122,122)
		var cell:=d.square(p)
		ui.box(ui.page,r,ui.TEAL if d.near(p) else DARK,13,ui.HONEY if d.near(p) else Color("#926a54"))
		if cell=="#": ui.picture(preload("res://assets/live_hall.png"),r.grow(-3))
		elif p==a.pos: ui.ornament(ui.Ginger.cat(1),r.grow(-3))
		elif cell=="*" and not a.found&(1 if p<10 else 2): ui.star(r.get_center(),35)
		elif cell=="M" and not a.found&4:
			for side in [-1,1]:
				ui.box(ui.page,Rect2(r.position+Vector2(43+side*25,22),Vector2(36,36)),Color("#edb7ac"),18)
			ui.box(ui.page,Rect2(r.position+Vector2(27,41),Vector2(68,59)),Color("#b7a5a1"),28)
			ui.caption(ui.page,r,"•  •",29,DARK,true)
			ui.box(ui.page,Rect2(r.position+Vector2(54,79),Vector2(14,11)),DARK,5)
		elif cell=="D":
			ui.picture(place(13),r.grow(-5))
			ui.caption(ui.page,r,"Дверь",23,ui.PAPER,true)
		if cell!="#": ui.touch(ui.page,r,"Шаг %d" % p,step.bind(p))
	line(y+651,87,"Звёзды · %d/2     Мышка · %s" % [int(a.found&1)+int((a.found>>1)&1),"спасена" if a.found&4 else "ждёт"],25,true,ui.HONEY)
	if level: line(y+745,51,"Награда · "+PRIZES[level-1],24,false,ui.PAPER)

func paper() -> void:
	var page:PackedInt32Array=d.issue(s.week) if not index else a.archive[-index]
	hero("Между строк",2,"Выпуск № %d   ·   %s" % [page[0],"В печати" if index==0 else "Архив"])
	line(441,120,"Выбор недели\n«"+d.bestseller(page[1])+"»" if page[1] else "Редакция ждёт первых рекомендаций",28,true)
	var items:=[]
	if page[2]&1: items.append(D.NAMES[page[5]]+" уходит с новой книгой.")
	if page[3]: items.append("Книжный клуб · "+D.RELATIONS[page[3]-1]+".")
	if page[2]&4: items.append("Рыжик нашёл тайный ход.")
	if page[2]&16: items.append("К городу вернулись имена!")
	elif page[2]&8: items.append("На улицах таинственно исчезают буквы.")
	if page[2]&32: items.append("На площади прошёл фестиваль.")
	if page[2]&64: items.append("В старом томе обнаружена улика.")
	if page[2]&128: items.append("Старые друзья вернулись в библиотеку.")
	if not items: items.append("Загляните к гостю витрины или соберите книжный клуб. Выпуск попадёт в архив в конце недели.")
	line(578,364,"\n".join(items),26)
	if index<a.archive.size(): button(h-289,"‹ Старше",turn.bind(1,a.archive.size()+1),ui.TEAL,0)
	if index>0: button(h-289,"Новее ›",turn.bind(-1,a.archive.size()+1),ui.TEAL,1)

func answer(k:int) -> void:
	note="" if d.solve(k) else "Чернила расплылись. Попробуйте ещё."
	if s.effects: ui.sound.pages.play()

func replay() -> void:
	a.finale=0
	a.puzzle=0
	go(INK)

func ink() -> void:
	var n:int=a.puzzle
	if screen==TOWER:
		hero("Чернильная башня",13,"Собранные финалы")
		for i in 4:
			if a.endings&(1<<i):
				button(461+i*110,D.ENDINGS[i][0],choose_ending.bind(i))
			else: line(461+i*110,85,"Запертая рукопись",25)
		line(910,147,D.ENDINGS[index][1] if a.endings&(1<<index) else "Коснитесь названия, чтобы перечитать.",24)
		return
	if a.finale:
		var end:Array=D.ENDINGS[a.finale-1]
		hero(end[0],13,"Чернильный город   ·   Финал %d из 4" % a.finale)
		line(466,254,end[1],28,true)
		button(776,"Войти в башню",go.bind(TOWER))
		button(h-295,"Пройти заново",replay,RUST)
		return
	if n==20:
		hero("Имя города",13,"Выберите, каким станет город")
		line(439,134,"Тайная развязка откроется после шести книг с секретом и трёх прогулок Рыжика." if a.secret<6 or a.level<3 else "Олень и Рыжик нашли последнее слово.",24)
		for i in (4 if a.secret==6 and a.level==3 else 3):
			button(598+102*i,D.ENDINGS[i][0],d.finish.bind(i))
		return
	var q:Array=D.PUZZLES[n]
	var c:int=q[0]
	hero(D.CHAPTERS[c][0],13,"Глава %d из 15   ·   Загадка %d из 20" % [c+1,n+1])
	ui.picture(place(8+c/3),Rect2(x-127,40,254,254))
	line(427,55,D.VOICES[c/3],25,true,ui.TEAL)
	line(478,125,note if note else D.CHAPTERS[c][1],24)
	line(607,142,q[1],25,true)
	for j in 3:
		var k:=(j+n+c+1)%3
		button(h-507+j*101,q[k+2],answer.bind(k))

func choose_ending(i:int) -> void:
	index=i

const QUIZ=[
	["Подберите рифму. Ветер с моря дул в окно, за окном уже…","темно","вечер","гудки",0],
	["Без голоса расскажу историю, без крыльев унесу за моря. Кто я?","Стол","Книга","Свеча",1],
	["Продолжите без запинки. На дворе трава, на траве…","двор","слова","дрова",2]
]
const WELCOME=[
	"Поэт из порта читает о чайке, которая научилась у моряков свистеть.",
	"Сказочница зовёт под шатёр. В её новой сказке Рыжик ищет пропавшую луну.",
	"Летописец разворачивает свиток с именами первых библиотекарей."
]

func square() -> void:
	hero(EXHIBITS[a.exhibit],[1,8,15][a.exhibit],"На площади   ·   "+CONTESTS[a.contest])
	ornament(a.fest,Rect2(x-300,93,168,182))
	line(440,138,note if note else WELCOME[a.author],25)
	var q:Array=QUIZ[a.contest]
	line(582,134,q[0],26,true)
	for j in 3: button(h-519+j*101,q[j+1],compete.bind(j))

func compete(j:int) -> void:
	if j==QUIZ[a.contest][4]: celebrate()
	else: note="Из толпы одобрительно хлопают. Попробуйте ещё раз!"

func celebrate() -> void:
	d.festival()
	go(PHOTO)

func save_photo() -> void:
	exporting=true
	await RenderingServer.frame_post_draw
	if opened and screen==PHOTO:
		note=Keepsake.image_to_gallery(ui.get_viewport().get_texture().get_image())
		exporting=false
		ui.render()

func fair() -> void:
	var photo:=screen==PHOTO
	var style:int=a.photo_style if photo else a.fest
	hero("Книжный фестиваль",14,"Праздничная площадь")
	ornament(style,Rect2(x-300,93,168,182))
	if photo:
		var group:=D.members(a.photo)
		for j in group.size():
			portrait(group[j],Rect2(x-294+j%4*149,461+j/4*151,138,138),true)
		line(779,101,AUTHORS[a.photo_author]+"   ·   "+EXHIBITS[a.photo_exhibit]+"\nКонкурс · "+CONTESTS[a.photo_contest],26,true)
		line(889,72,note if note and not exporting else s.world.library,23)
		if not exporting: button(h-290,"Сохранить фото",save_photo)
		return
	line(432,80,"На фото будут все, кому вы помогли · %d/8" % D.members(d.helped()).size(),24)
	button(525,"Площадь · "+D.DECO[style],d.cycle.bind("fest"))
	button(624,"Автор · "+AUTHORS[a.author],d.cycle.bind("author"))
	button(723,"Выставка · "+EXHIBITS[a.exhibit],d.cycle.bind("exhibit"))
	button(822,"Конкурс · "+CONTESTS[a.contest],d.cycle.bind("contest"))
	if a.photo: button(h-300,"Последнее фото",go.bind(PHOTO),ui.VIOLET,0,22)
	button(h-300,"Открыть праздник" if d.helped() else "К гостю",go.bind(SQUARE) if d.helped() else go.bind(GUEST),RUST,1 if a.photo else -1,22)

func confirm_copy(suffix:String) -> void:
	target=suffix

func restore_copy() -> void:
	note=ui.profiles.rewind(ui,target)
	target=""

func copies() -> void:
	hero("Размер и копии",15,"Профиль %d" % (ui.profiles.active+1))
	if target:
		line(475,250,"Вернуться к этой копии? Текущая игра сохранится в ячейке «До возврата».",28,true)
		button(808,"Восстановить",restore_copy,RUST)
		return
	button(444,"Интерфейс · "+("компактный" if a.compact else "крупный"),d.cycle.bind("compact"))
	line(544,120,note if note else "Копии за три последних игровых дня. Выберите день, чтобы вернуться.",24)
	var rows:=[]
	for suffix in ui.profiles.HISTORY:
		var prior=ui.Story.new()
		if prior.restore(ui.save_path+suffix):
			rows.append([prior.calendar_day if suffix!=".undo" else -1,suffix,prior.calendar_day])
	rows.sort()
	rows.reverse()
	for j in rows.size():
		var entry:Array=rows[j]
		button(675+99*j,("До возврата · " if entry[0]<0 else "")+"День %d" % entry[2],confirm_copy.bind(entry[1]),ui.VIOLET)
	if not rows: line(715,155,"Первая копия появится после смены.",25,true)
