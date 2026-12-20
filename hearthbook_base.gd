extends "res://sky_view.gd"
const P=preload("res://lost_pages.gd")
const CatWalk=preload("res://ginger_walk.gd")
enum { HOME130=400,CARE130,GIFT130,TALE130,FRIENDS130,SHELF130,CAT130,DREAM130,PORTAL130,KIDS130,STORY130,DRAW130,EVENT130,RECORD130,MIX130,LISTEN130,PHOTO130,CARD130,ROOM130,PLAN130,END130,FINAL130,SET130,RETURN130,ART130,PAST130,SEASON130 }
const ROUTES130=[
 ["А вам какую книгу?","Передать смену друзьям",CARE130],
 ["Место, где тебя ждут","История библиотекаря",TALE130],
 ["Книги меняют судьбы","Выборы читателей",FRIENDS130],
 ["Книги за стойкой","Сорок новых миниатюр",SHELF130],
 ["Жизнь Рыжика","Кот, находки и сны",CAT130],
 ["Книжные порталы","Десять приключений",PORTAL130],
 ["Детский отдел","Сказки и рисунки",KIDS130],
 ["События дня","Сто маленьких историй",EVENT130],
 ["Виниловые пластинки","Музыка для чтения",RECORD130],
 ["Альбом воспоминаний","Снимки и открытки",PHOTO130],
 ["Дом моей мечты","Обои, пол и мебель",ROOM130],
 ["Встреча у двери","Времена года и эмоции",SEASON130],
 ["Наш дом","Новые занятия",HOME130],
 ["Читать под музыку","Создать свой микс",MIX130],
 ["Оформление и жесты","Размер текста и управление одной рукой",SET130],
 ["Макеты залов","Три варианта и фото до ремонта",PLAN130],
 ["Судьбы знакомых","Кого изменила книга",RETURN130],
 ["Детская мастерская","Книжки с картинками",DRAW130],
 ["Стена рисунков","Галерея детского зала",ART130],
 ["Финалы библиотекаря","Письмо от Рыжика",END130]]
var u:Dictionary
var journal
var room_cat:Control
var pause_choice:=-1
var current_actor:=0
var cue:=0
var choice_page:=0

func music() -> int:
	if screen<HOME130: return super.music()
	if screen==PORTAL130: return 42+maxi(0,index)
	if screen in [RECORD130,MIX130,LISTEN130]: return 42+ui.story.hearthbook.f.record if ui else 42
	return 52+posmod(screen-HOME130,10)

func switch_to(id:int,who:=-1) -> void:
	super.switch_to(id,who)
	cue=0
	choice_page=0
	room_cat=null
	if id==CARE130: pause_choice=-1

func back() -> void:
	if screen==GIFT130: pause_choice=-1
	super.back()

func cut130(key:String,i:int,cols:int,rows:int) -> AtlasTexture:
	if not sheets.has(key): sheets[key]=load("res://assets/"+key+"130.png")
	var pic:=StageArt.Rooms.tile(sheets[key],Vector2(i%cols,i/cols),Vector2(cols,rows))
	pic.region=pic.region.grow(-2)
	return pic

func actor(i:int) -> AtlasTexture:
	return cut130("faces",i,4,5)

func place(i:int) -> AtlasTexture:
	if i>=140: return cut130("season",i-140,4,4)
	if i>=120: return actor(i-120)
	if i>=100: return cut130("worlds",i-100,3,4)
	return super.place(i)

func base130(game) -> void:
	ui=game
	s=game.story
	d=s.district
	a=s.harbor.f
	model=s.skyline
	z=model.f
	journal=s.hearthbook
	u=journal.f
	x=ui.size.x/2
	h=ui.size.y
	motion=not s.festival.f.still and s.legacy.options[1] and s.world.quality and not s.world.battery and not u.slow
	banner=null
	cloud.clear()
	index=maxi(index,0)
	ui.picture(preload("res://assets/live_hall.png"),Rect2(Vector2.ZERO,ui.size))
	ui.box(ui.page,Rect2(Vector2.ZERO,ui.size),[Color("#211726df"),Color("#0c1e39dd"),Color("#172919df")][z.theme])

func finish130() -> void:
	if exporting or folded: return
	if is_instance_valid(banner):
		var rise:=minf(maxf(0,h-1280)*0.84,420)
		banner.size.y+=rise
		for node in ui.page.get_children():
			if not node is Control or node==banner or node.position.y<10: continue
			if node.position.y>=h-290 and screen in [FRIENDS130,SHELF130,PORTAL130,KIDS130,PHOTO130,PLAN130,RETURN130,ART130,END130,RECORD130,PAST130]: continue
			if node.position.y==418: node.size.y-=rise
			node.position.y+=rise*(0.5 if node.position.y<297 else 1.0)
	if u.left:
		button(h-138,"Назад",back,ui.VIOLET,0)
		button(h-138,"Наш дом" if screen!=HOME130 else "Избранное",push.bind(HOME130) if screen!=HOME130 else quick.bind(true),ui.TEAL,1,22)
	else: button(h-138,"Назад",back,ui.VIOLET)

func quick(pins:bool) -> void:
	opened=false
	trail.clear()
	sheets.clear()
	ui.atlas.open_menu()
	ui.atlas.nav.choose(ui.atlas.nav.PINS if pins else ui.atlas.nav.SEARCH)

func home130() -> void:
	line(14,72,"Наш дом",42,true,ui.PAPER)
	var width:=minf(940,ui.size.x-42)
	var art:=[111,109,120,105,107,103,110,100,104,121,108,140+s.season*4]
	var words:=["А вам какую книгу?","Место, где тебя ждут","Судьбы читателей","Новые книги","Жизнь Рыжика","Книжные порталы","Детский отдел","События дня","Проигрыватель","Фотоальбом","Мой интерьер","Встреча у двери"]
	var dy:float=(h-449)/6.0
	for i in 12:
		var r:=Rect2(x-width/2+(i%2)*width/2+4,91+(i/2)*dy,width/2-8,dy-9)
		ui.box(ui.page,r,Color("#174646") if i%4 in [0,3] else Color("#452738"),14,ui.HONEY,3)
		ui.picture(place(art[i]),Rect2(r.position+Vector2(7,6),r.size-Vector2(14,58)))
		ui.caption(ui.page,Rect2(r.position.x,r.end.y-51,r.size.x,50),words[i],21,ui.PAPER,true)
		ui.touch(ui.page,r,ROUTES130[i][0],push.bind(ROUTES130[i][2]))
	button(h-349,"Поиск по игре",quick.bind(false),ui.TEAL,0,22)
	button(h-349,"Избранное",quick.bind(true),ui.TEAL,1)
	button(h-252,"Настройки",push.bind(SET130),ui.VIOLET,0)
	button(h-252,"Мой вечер",push.bind(EVENING),ui.VIOLET,1)

func options130() -> void:
	hero("Как вам удобнее?",111,"Настройки этого профиля")
	button(450,"Текст · "+["мелкий","обычный","крупный"][s.legacy.options[0]],font130)
	for i in 3:
		var key:String=["left","vibration","slow"][i]
		button(548+i*97,["Назад под левой рукой","Вибрация при поглаживании","Для слабого телефона"][i]+" · "+("вкл" if u[key] else "выкл"),toggle130.bind(key),ui.VIOLET)
	button(842,"Палитра и экономия заряда",push.bind(SETUP120))
	button(941,"Выбрать избранное",quick.bind(false))

func font130() -> void:
	s.legacy.options[0]=(s.legacy.options[0]+1)%3

func toggle130(key:String) -> void:
	u[key]^=1

func care130() -> void:
	if screen==CARE130:
		hero("А вам какую книгу?",111,"Сегодня за стойкой ваши друзья")
		line(434,116,"«Вы столько раз помогали мне. А чего сейчас хочется вам?»",27,true)
		for j in 6:
			button(559+j*94,P.FOR_YOU[j][0],choose130.bind(j),ui.TEAL if j%2==0 else ui.VIOLET)
		return
	var i:=clampi(pause_choice,0,5)
	var gift:Array=P.FOR_YOU[i]
	hero(gift[1],111,who(current_actor)+" выбирает книгу для вас")
	inset(guest_tex(current_actor),x-203,165,184)
	line(459,154,gift[3],28,true,RUST)
	line(630,263,gift[2],28)
	ui.ornament(paw(5),Rect2(x-114,891,228,121))
	button(1020,"Остаться у окна",sit130)

func choose130(i:int) -> void:
	pause_choice=i
	current_actor=clampi(a.last-1,0,34)
	u.comfort=1
	push(GIFT130)

func sit130() -> void:
	var kind:int=[3,1,0,2,0,4][maxi(0,pause_choice)]
	relax(kind)

func guest130(i:int) -> void:
	inset(actor(i),x+206,163,192)
	if motion:
		var pic:TextureRect=ui.page.get_child(-1)
		var pulse:=pic.create_tween().set_loops()
		pulse.tween_property(pic,"rotation",0.021,1.9)
		pulse.tween_property(pic,"rotation",-0.018,2.1)

func destiny130() -> void:
	if screen==RETURN130:
		hero(who(index),111,"Знакомые читатели · %d / 35" % (index+1))
		inset(guest_tex(index),x,166,210)
		if u.loans[index]:
			line(450,93,"Первая встреча в альбоме · день %d" % u.dates[index],24,true)
			var path:int=u.loans[index]-1
			var response:String=H.PEOPLE[index][4+path] if index<15 else V.BOOKS[10+2*(index-15)+path][1]
			line(550,268,response,26)
		else: line(452,346,"Пригласите читателя и предложите книгу. При следующей встрече здесь появится воспоминание.",27)
		button(862,"Встретиться",meet130)
		arrows(35)
		return
	var t:Array=P.CAST[index]
	var k:int=u.paths[index]
	hero(t[0],110 if index in [0,7,12] else 111,"Судьбы · %d / 20" % (index+1))
	guest130(index)
	if not k or result==2:
		line(439,188,t[2],24)
		for j in 2: button(648+j*96,t[7+3*j],lend130.bind(index,j))
	else:
		line(435,67,"День %d · «%s»" % [u.met[index],t[4+3*k]],23,true,RUST)
		line(513,153,t[6+3*k],28,true)
		button(679,"Открыть книгу",push.bind(SHELF130,2*index+k-1))
		button(775,"Другая судьба",set.bind("result",2),ui.VIOLET)
	button(881,"Знакомые читатели",push.bind(RETURN130))
	arrows(20)

func meet130() -> void:
	a.guest=index
	push(LOBBY if index<15 else MOON)

func lend130(i:int,k:int) -> void:
	journal.pick(i,k,s.calendar_day)
	result=-1
	if s.effects: ui.sound.pages.play()

func shelf130() -> void:
	var t:Array=P.CAST[index/2]
	var k:=7+3*(index%2)
	hero(t[k],111,"Книга %d / 40   ·   %s" % [index+1,t[0]])
	guest130(index/2)
	if u.opened[index]:
		line(448,264,t[k+1],28,true)
		line(733,127,t[k+2],25,false,RUST)
		button(885,"Прочитано" if u.read[index] else "Оставить закладку",mark130)
	else:
		line(470,214,"Предложите эту книгу читателю или соберите его три главы в истории библиотекаря.",27,true)
		button(749,"К читателю",push.bind(FRIENDS130,index/2))
	arrows(40)

func mark130() -> void:
	u.read[index]=1
