extends "res://district_view.gd"

const F=preload("res://festival.gd")
const R=F.R
const K=preload("res://last_keeper.gd")
const T=preload("res://stacks.gd")
const StageArt=preload("res://stage60.gd")
enum { LIB=100,CITY,STORIES,ME,RETURNS,ROOMS,BOOK,FAMILY,PAWS,HOUSE,WORLDS,AUTHOR,READ,CAMPAIGN,END,PARTY,MEMORY,RESET,PHOTO100,OPTIONS,DESIGN,INPUT,ALBUM,REVIEW }
const ROUTES=[
 ["Новые встречи","Продолжения и подарки",RETURNS],
 ["Пять залов","От галереи до сада на крыше",ROOMS],
 ["Редкий фонд","Заказы, находки и отзывы",BOOK],
 ["Семейный альбом","Три истории любви",FAMILY],
 ["Прыжки Рыжика","Тайники и спасение друзей",PAWS],
 ["Шесть миров","Двери в книгах",WORLDS],
 ["Моя сказка","Издать книгу или ввести код",AUTHOR],
 ["Последний хранитель","Главная история",CAMPAIGN],
 ["Тысяча историй","Праздник и книга памяти",PARTY],
 ["Фотостудия","Портреты друзей",PHOTO100],
 ["Домик Рыжика","Игрушки и ошейники",HOUSE],
 ["Свободная обстановка","Мебель и планы",DESIGN],
 ["Чтение и язык","Текст, контраст и движение",OPTIONS],
 ["Книга памяти","Воспоминания и письма",MEMORY]]
const THEMES100=[1,0,9,13,11,8,12,13,15,3,11,0,2,15]
const MENU=[
 [1,2,11,-1,-2,9],
 [0,3,-3,-4,-5,-6],
 [7,5,4,6,8,10],
 [12,13,9,-7,-8,-9]]
const LINKS=[["У камина","Отдохнуть без заданий"],["Живой зал","Посидеть у окна"],["Гость витрины","Познакомиться с читателями"],["Прогулка","Куда заглянуть сегодня"],["Книжный клуб","Вечер с друзьями"],["Город читателей","Газета и фестиваль"],["Размер и копии","Профиль и сохранения"],["Настройки","Музыка и звуки"],["Мой день","Планы на сегодня"]]
var trail:Array=[]
var keeps:Texture2D
var cast_sheet:Texture2D
var kittens:Texture2D
var v:F
var field_box:LineEdit
var banner:TextureRect

func art(game,i:int) -> AtlasTexture:
	if not keeps: keeps=load("res://assets/returns.png")
	return game.atlas.Rooms.tile(keeps,Vector2(i%4,i/4),Vector2(4,4))

func place(i:int) -> AtlasTexture:
	if not places: places=load("res://assets/atlas100.png")
	return StageArt.Rooms.tile(places,Vector2(i%4,i/4),Vector2(4,4))

func cast(i:int) -> AtlasTexture:
	if not cast_sheet: cast_sheet=load("res://assets/cast100.png")
	return ui.atlas.Rooms.tile(cast_sheet,Vector2(i%4,i/4),Vector2(4,4))

func cat_pose(i:int) -> AtlasTexture:
	if not kittens: kittens=load("res://assets/ginger100.png")
	return ui.atlas.Rooms.tile(kittens,Vector2(i%4,i/4),Vector2(4,4))

func inset(tex:Texture2D,rx:float,ry:float,w:=178) -> void:
	var r:=Rect2(rx-w/2.0,ry-w/2.0,w,w)
	ui.box(ui.page,r.grow(5),ui.HONEY,6)
	var image=ui.picture(tex,r)
	if motion and screen!=PHOTO100:
		image.pivot_offset=r.size*0.5
		image.create_tween().tween_property(image,"scale",Vector2.ONE,0.28).from(Vector2(0.94,0.94))

func show(id:int,who:=-1) -> void:
	trail.clear()
	opened=true
	switch_to(id,who)

func push(id:int,who:=-1) -> void:
	trail.append([screen,index])
	switch_to(id,who)

func switch_to(id:int,who:=-1) -> void:
	go(id)
	index=who

func back() -> void:
	if exporting: return
	if trail.is_empty():
		opened=false
		kittens=null
		cast_sheet=null
		places=null
		keeps=null
	else:
		var old:Array=trail.pop_back()
		switch_to(old[0],old[1])

func cycle(delta:int,n:int) -> void:
	switch_to(screen,posmod(index+delta,n))

func arrows(n:int) -> void:
	button(h-282,"‹ Назад",cycle.bind(-1,n),ui.TEAL,0)
	button(h-282,"Далее ›",cycle.bind(1,n),ui.TEAL,1)

func music() -> int:
	if screen==WORLDS: return 12+maxi(0,index)
	if screen==ROOMS and index==1 and result>=0: return 12+[0,2,5][result]
	if screen in [PARTY,MEMORY]: return 11
	if screen in [CAMPAIGN,END]: return 10
	if screen in [HOUSE,PAWS]: return 7
	if screen in [CITY,FAMILY]: return 9
	return -1

func jump_link(i:int) -> void:
	if i>=0:
		push(ROUTES[i][2])
		return
	opened=false
	match i:
		-1: ui.atlas.go(ui.atlas.Page.REST)
		-2: ui.atlas.go(ui.atlas.Page.LIVE)
		-3: ui.district.open(GUEST)
		-4: ui.district.open(WALK)
		-5: ui.district.open(CLUB)
		-6: ui.district.open()
		-7: ui.district.open(COPIES)
		-8: ui.atlas.open_options()
		-9: ui.hearth.open()

func front() -> void:
	var i:=screen-LIB
	var names:=["Библиотека","Город","Истории","Профиль"]
	var hint:=-1
	for j in MENU[i]:
		if j>=0 and j<10 and (hint<0 or a.hints[j]<a.hints[hint]): hint=j
	var suggestion:String="Совет Рыжика · "+ROUTES[hint][0] if hint>=0 else "Ваши книги, письма и настройки"
	hero(names[i],[0,3,13,2][i],suggestion)
	var dy:float=(h-631)/6
	for j in 6:
		var r_id:int=MENU[i][j]
		var item:Array=ROUTES[r_id] if r_id>=0 else LINKS[-r_id-1]
		var r:=Rect2(x-314,438+j*dy,628,dy-9)
		ui.box(ui.page,r,Color("#1c514d") if j%2==0 else Color("#4b304a"),22,ui.HONEY if r_id==hint and hint>=0 else Color("#d0aa72"),4)
		var art_id:int=THEMES100[r_id] if r_id>=0 else [1,0,3,4,2,15,2,1,3][-r_id-1]
		ui.picture(place(art_id),Rect2(x-297,r.get_center().y-37,88,74))
		ui.caption(ui.page,Rect2(x-201,r.get_center().y-43,485,47),item[0]+"  ›",28,ui.PAPER,true)
		ui.caption(ui.page,Rect2(x-201,r.get_center().y+4,485,37),item[1],22,ui.HONEY)
		ui.touch(ui.page,r,item[0],jump_link.bind(r_id))

func remember() -> void:
	if index<0: index=maxi(0,v.next(s))
	var n:=F.count(a.paths[index])
	var outside:bool=bool(a.outside&(1<<index))
	hero(D.NAMES[index],index%5,"%s  ·  %d / 10" % [D.PLACES[index] if outside else "У стойки",n])
	inset(art(ui,index) if n>=4 else face(index,n>0),x,166,235)
	if n: inset(art(ui,8+index),x+218,218,122)
	if outside and motion: ui.page.add_child(ui.Motion.new(ui.Motion.Kind.LIGHT,Rect2(x-335,44,670,244),s.visitor,s.visitor))
	if d.visits(index)<5:
		line(488,220,"Сначала подберите пять книг у витрины. Сейчас прочитано %d из 5. Нужная тема — «%s»." % [d.visits(index),D.THEMES[index]])
		button(743,"К витрине",window_for)
	else:
		var j:=n%5
		var b:String=D.TALES[index][j][1+((d.state.paths[index]>>(4-j))&1)]
		line(432,106,"«%s»  ·  %s" % [b,d.recall(index,j)],23,true)
		if n: line(540,74,"В прошлый раз · "+R.SCENES[index][n-1][1+(a.paths[index]&1)],22,false,RUST)
		if v.awaiting(s,index):
			var scene:Array=R.SCENES[index][n]
			line(617,141,scene[0])
			for k in 2: button(770+94*k,scene[k+1],v.reply.bind(s,index,k),ui.TEAL if not k else ui.VIOLET)
		else:
			line(634,118,"Спасибо, что были рядом все эти годы!" if n==10 else "Новая встреча в день %d. Сегодня день %d." % [a.dates[index],s.calendar_day])
			if n:
				line(757,78,"Подарок · "+R.GIFTS[index],25,true)
				button(844,"Убрать подарок" if a.gift==index+1 else "Поставить у стойки",choose_gift)
	arrows(8)

func window_for() -> void:
	d.state.theme=index
	opened=false
	ui.district.open(WINDOW)

func choose_gift() -> void:
	a.gift=0 if a.gift==index+1 else index+1

func family_book() -> void:
	index=maxi(index,0)
	var pair:Array=T.PAIRS[index]
	var n:=F.count(a.families[index])
	hero(pair[0],[1,0,3][index],"Семейный альбом  ·  %d / 6" % n)
	for i in 2: inset(art(ui,[4,1,3][index] if not i else [5,0,2][index]),x-125+i*250,167,220)
	if n: line(449,110,"В альбоме · "+pair[2][n-1][1+(a.families[index]&1)],26,true)
	if n==6:
		line(561,116,"Семейный формуляр  ·  "+pair[1],29,true)
		for j in 6: line(679+j*44,43,str(j+1)+"  ·  "+pair[2][j][1+((a.families[index]>>(5-j))&1)],22)
	elif a.reunion[index]>s.calendar_day:
		line(589,202,pair[2][n-1][0])
		line(812,102,"Следующая страница в день %d" % a.reunion[index],24,true)
	else:
		var page:Array=pair[2][n]
		line(562,185,page[0])
		for i in 2: button(764+96*i,page[i+1],v.respond.bind(s,index,i),ui.TEAL if not i else ui.VIOLET)
	arrows(3)

func hero(title:String,art_id:int,sub:String) -> void:
	var first:int=ui.page.get_child_count()
	super.hero(title,art_id,sub)
	banner=ui.page.get_child(first)

func wings() -> void:
	index=maxi(index,0)
	var room:Array=T.WINGS[index]
	hero(room[0],index,"Зал %d из 5   ·   %s" % [index+1,room[1]])
	if not a.room&(1<<index):
		line(478,198,"Для открытия нужно смен · %d\nЗавершено · %d" % [index+1,s.shifts],29,true)
		if a.free or s.shifts>index: button(726,"Открыть зал",v.open_room.bind(index,s))
		else: button(726,"Свободная обстановка",push.bind(DESIGN))
	else:
		var tone:Color=[Color.WHITE,Color("ffd9ac"),Color("c9e8ff"),Color("e9bcef")][a.wallpaper[index]]
		banner.modulate=tone
		var event:int=a.room_events[index]-1
		line(448,155,room[3][event] if event>=0 else "Выберите, с чего начать вечер.",26,true)
		for k in 3: button(614+93*k,room[2][k],host.bind(k),ui.VIOLET if event==k else ui.TEAL)
		ui.atlas.button(ui,Rect2(x-300,898,600,69),"Сменить освещение",light_room,RUST,23)
	arrows(5)

func light_room() -> void:
	a.wallpaper[index]=(a.wallpaper[index]+1)%4

func host(k:int) -> void:
	a.room_events[index]=k+1
	result=k
	if s.effects: ui.sound.bell.play()

func design_room() -> void:
	hero("Обстановка",0,"104 предмета  ·  3 варианта зала")
	line(460,192,"В свободном режиме можно сразу открыть пять залов и поставить любые предметы. Расстановка сохранится, даже если выключить этот режим.")
	button(682,"Свободный режим · "+("вкл" if a.free else "выкл"),toggle.bind("free"))
	button(784,"Расставить мебель",decorate,ui.VIOLET)
	button(886,"Зайти в залы",push.bind(ROOMS))

func decorate() -> void:
	opened=false
	ui.heritage.open()
	ui.heritage.go(ui.heritage.ROOM)
	ui.heritage.group=8

func toggle(key:String) -> void:
	a[key]^=1
	if key=="free": s.harbor.f.free=a.free

func collection() -> void:
	index=maxi(index,0)
	var entry:Array=T.RARE[index]
	var n:int=a.loans[index]
	var mask:=1<<index
	hero(entry[0],2,"Редкий фонд  ·  %d / 6" % (index+1))
	inset(extra(8+index),x,166,232)
	if not a.orders[index]:
		line(490,198,"У букиниста остался один экземпляр. После заказа книгу доставят на следующий игровой день.")
		button(721,"Заказать книгу",v.order.bind(index,s))
	elif a.orders[index]>s.calendar_day:
		line(512,184,"Посылка прибудет в день %d. Сегодня день %d." % [a.orders[index],s.calendar_day])
	else:
		line(430,216,entry[1],25)
		var queue:=PackedStringArray()
		for i in range(n,3): queue.append(D.NAMES[(index+i)%6])
		if n:
			line(650,79,"«%s»  ·  %s" % [entry[2],D.NAMES[index]] if a.due[index]<=s.calendar_day or n>1 else "Ждём отзыв читателя",22,true)
			if a.found&mask: button(746,("Возвращено · " if a.lost&mask else "Чья находка?  ·  ")+entry[3],push.bind(REVIEW,index),RUST)
			else: line(747,83,"На полях пока ничего нет.",22)
		else: line(689,114,"Очередь · "+", ".join(queue),25,true)
		if n==3: line(843,100,"Автограф автора  ·  "+entry[0],26,true)
		elif a.due[index]>s.calendar_day: line(841,108,"Возврат в день %d  ·  Ждут %s" % [a.due[index],", ".join(queue)],24,true)
		else: button(852,"Выдать · "+queue[0],v.lend.bind(index,s))
	arrows(6)

func trace() -> void:
	var entry:Array=T.RARE[index]
	hero(entry[3],4,"Вложение из книги «%s»" % entry[0])
	inset(art(ui,8+index),x,165,216)
	if a.lost&(1<<index):
		line(497,203,"Вещь вернулась к владельцу. %s оставляет вам записку. «Спасибо! Столько лет прошло. А я всё помню тот день»." % entry[4])
	else:
		line(462,183,"След ведёт сюда · "+D.PLACES[index]+"\nКто владелец?",29,true)
		for j in 3:
			var id:int=posmod(index+j-(index*5+1)%3,6)
			button(658+96*j,D.NAMES[id],give_back.bind(id))
		line(966,79,note,24,true,RUST)

func give_back(id:int) -> void:
	if id==index and a.found&(1<<index): a.lost|=1<<index
	else: note="Это не моё. Спросите у друзей!"
