extends "res://haven.gd"
const View120=preload("res://peaceful.gd")
const S=preload("res://star_pages.gd")
const M=preload("res://evening_text.gd")
enum {EVENING=300,FEEL,STAY,LOOK,ATTIC,COMPANY,CHAT,MEET,ANIMALS,BAKERY,RECIPE,FOAM,SERVE,STUDIO,DRAFT,EDIT120,LIBRARY120,SIGN120,HOLIDAYS,TRAVEL,LETTERBOX,STARLIGHT,SKY,TALE120,OUTCOME,GALLERY120,SETUP120,POSTCARD,SOUVENIRS,BIRTHDAY,TRIP120,STAR_GOAL}
const ROUTES120=[
 ["Можно просто побыть здесь","Как ты сегодня?",FEEL],["Мир за окном","Время и погода",LOOK],
 ["Дом библиотекаря","Пять комнат",ATTIC],["Друзья за чаем","Спросить о дне",CHAT],
 ["Игры питомцев","Коробки и игрушки",ANIMALS],["Кафе у окна","Сорок рецептов",BAKERY],
 ["Писательская мастерская","Издать книгу по главам",STUDIO],["Праздники друзей","Дни рождения",HOLIDAYS],
 ["За городом","Восемь путешествий",TRAVEL],["Почта между мирами","Письма героев",LETTERBOX],
 ["Когда погаснут звёзды","История Рыжика",STARLIGHT],["Звёздный атлас","Тридцать волшебных книг",SKY],
 ["Оформление игры","Цвета и приветствия",SETUP120],["Мой вечер","Дом и друзья",EVENING]]
const MOOD120=["Всё хорошо","Немного грустно","Очень устал","Тревожно","Просто хочу тишины"]
const WARM120=[
 "Тогда давай откроем окно! Слышишь, как звенит первый трамвай?",
 "Я рядом. Подвинусь немножко, чтобы тебе хватило места на подоконнике.",
 "Тогда сегодня я за старшего. Чай уже на столе, плед на кресле. Можешь ничего не делать.",
 "Посидим вместе? Вон на другом берегу зажигают фонари. Я люблю за ними смотреть.",
 "Я побуду здесь. Если понадоблюсь, просто протяни руку."]
const SPOTS=["У окна","У камина","В беседке","На балконе","В кафе"]
const ROOMS120=["Спальня","Кухня","Ванная","Балкон","Кабинет"]
const TIME120=["Ясно","Дождь","Снег","Листопад","Лепестки","Радуга","Сияние","Звездопад"]
var z:Dictionary
var model
var mood:=-1
var start_mood:=randi_range(0,3)==0
var scene120:View120
var aside:Label
var coffee:=0
var partner:=0
var book_id:=0
var part:=0
var guest_id:=0
var progress:=0
var journey:=0
var chatter:=0
var speaking:=0
var tea_timer:Timer
var folded:=false
var visitor:TextureRect
var previous_hour:=-1.0

func music() -> int:
	if screen<EVENING: return super.music()
	if screen in [STARLIGHT,SKY,TALE120,OUTCOME,GALLERY120,STAR_GOAL]: return 31
	if screen in [HOLIDAYS,BIRTHDAY]: return 32+(maxi(index,0)%8)
	if screen in [TRAVEL,TRIP120,SOUVENIRS]: return 38
	if screen==LOOK: return 41
	return 40

func mood_mix() -> Dictionary:
	var i:=clampi(mood,0,4)
	var volume:Array=[[3,0,0,0,2,0,1,1,0],[2,2,0,0,0,1,1,1,2],[1,1,0,0,0,3,2,0,0],[2,0,0,0,1,0,2,0,0],[0,0,0,0,0,0,0,0,0]][i]
	for k in volume.size():
		if k==0 and not ui.story.music or k>0 and not ui.story.effects: volume[k]=0
		else: volume[k]=roundi(volume[k]*(ui.story.music_level if k==0 else ui.story.effects_level)/5.0)
	return {"dim":0,"song":[2,9,10,5,0][i],"volumes":volume}

func switch_to(id:int,who:=-1) -> void:
	super.switch_to(id,who)
	folded=false
	scene120=null
	if id==FEEL: start_mood=false
	if id==STAY:
		if mood<0: mood=4
		chatter=0
	if id==RECIPE: progress=0

func back() -> void:
	if screen>=EVENING and folded:
		folded=false
		return
	if screen==STAY: mood=-1
	super.back()

func tile120(key:String,i:int,cols:=4,rows:=4) -> AtlasTexture:
	if not sheets.has(key): sheets[key]=load("res://assets/"+key+"120.png")
	return StageArt.Rooms.tile(sheets[key],Vector2(i%cols,i/cols),Vector2(cols,rows))

func place(i:int) -> AtlasTexture:
	if i<32: return super.place(i)
	if i<41: return tile120("upstairs",i-32,3,3)
	if i<57: return tile120("routes",i-41)
	return tile120("constellation",i-57)

func paw(i:int) -> AtlasTexture:
	var pic:=tile120("paws",i)
	var row:int=i/4
	var col:int=i%4
	var top:int=[0,289,583,925][row]
	var bottom:int=[280,580,917,1246][row]
	var left:int=[0,320,640,950][col]
	var right:int=[316,636,944,1261][col]
	pic.region=Rect2(left,top,right-left,bottom-top)
	return pic

func who(i:int) -> String:
	return H.PEOPLE[i][0].split(",")[0] if i<15 else H.MOONLIGHT[i-15][0]

func petname(i:int) -> String:
	return "Рыжик" if i==6 else H.PALS[i][0]

func pet_tex(i:int) -> Texture2D:
	return paw(7) if i==6 else tile110("pets",i,3,3)

func map120() -> void:
	ui.caption(ui.page,Rect2(x-320,21,353,66),"Мой вечер",37,ui.PAPER,true)
	ui.atlas.button(ui,Rect2(x+34,19,277,71),"Наш дом",push.bind(400),ui.TEAL,24)
	line(91,52,"Смахните от левого края, чтобы открыть это меню",21,false,ui.HONEY)
	var width:=minf(880,ui.size.x-50)
	var dx:=width/2
	var dy:float=(h-414)/6
	var pics:=[paw(5),load("res://assets/window120.png"),place(32),guest_tex(0),paw(6),place(37),place(36),place(49),place(47),place(39),place(72),place(71)]
	for i in 12:
		var r:=Rect2(x-width/2+(i%2)*dx,151+dy*(i/2),dx-9,dy-9)
		ui.box(ui.page,r,Color("#263f42") if i%4 in [0,3] else Color("#41253a"),20,ui.HONEY,4)
		var artbox:=Rect2(r.position+Vector2(7,6),r.size-Vector2(14,64))
		var p=ui.picture(pics[i],artbox)
		if i in [0,4]: p.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var text:String=ROUTES120[i][0]
		ui.caption(ui.page,Rect2(r.position.x+3,r.end.y-57,r.size.x-6,54),["Просто побыть","За окном","Мой дом","Друзья за чаем","Игры питомцев","Кафе у окна","Мастерская","Праздники","За городом","Почта","Когда погаснут звёзды","Звёздный атлас"][i],22,ui.PAPER,true)
		ui.touch(ui.page,r,text,push.bind(ROUTES120[i][2]))
	button(h-249,"Карта библиотеки",to_map,ui.TEAL,0,22)
	button(h-249,"Оформление",push.bind(SETUP120),ui.VIOLET,1,22)

func to_map() -> void:
	if trail and trail[-1][0]==PORT: back()
	else: push(PORT)

func settings120() -> void:
	hero("Оформление игры",36,"Мой вечер")
	line(442,106,"Палитра кнопок",31,true)
	for j in 3: button(555+j*94,["Библиотека","Черничная ночь","Лесной домик"][j]+("  ✓" if z.theme==j else ""),set_one.bind("theme",j),ui.TEAL if j==z.theme else ui.VIOLET)
	button(858,"Вопрос Рыжика · "+("вкл" if z.prompt else "выкл"),rotate.bind("prompt",2))
	button(954,"Экономия заряда · "+("вкл" if s.world.battery else "выкл"),battery)

func battery() -> void:
	s.world.battery^=1

func set_one(k:String,value:int) -> void:
	z[k]=value

func rotate(k:String,count:int) -> void:
	z[k]=(z[k]+1)%count

func shift_item(key:String,i:int,count:int) -> void:
	z[key][i]=(z[key][i]+1)%count

func feeling() -> void:
	hero("Как ты сегодня?",32,"Можно просто побыть здесь")
	ui.ornament(paw(5),Rect2(x-155,35,310,264))
	for i in 5: button(445+i*99,MOOD120[i],relax.bind(i),ui.TEAL if i%2==0 else ui.VIOLET)
	line(944,135,"Ответ останется здесь до выхода из комнаты. Можно ничего не выбирать.",23)

func relax(k:int) -> void:
	mood=k
	push(STAY)

func scene(rect:Rect2,outside:=true) -> View120:
	var b:=View120.new()
	b.frames=[]
	for j in 16: b.frames.append(paw(j))
	b.outdoor=outside
	b.position=rect.position
	b.size=rect.size
	b.live=motion
	ui.page.add_child(b)
	scene120=b
	return b

func window120() -> void:
	var r:=Rect2(Vector2.ZERO,ui.size)
	var backdrop=ui.picture(load("res://assets/window120.png"),r)
	if ui.size.x/ui.size.y>0.75: backdrop.stretch_mode=TextureRect.STRETCH_SCALE
	var b:=scene(r)
	var staying:=screen==STAY
	b.hour=model.hour()
	if motion and previous_hour>=0 and not staying:
		b.hour=previous_hour
		b.create_tween().tween_property(b,"hour",model.hour(),0.85)
	previous_hour=-1.0
	b.real_clock=bool(z.clock)
	b.pattern=[5,1,7,4,0][mood] if staying else z.weather
	b.mood=mood if staying else -1
	if folded:
		ui.touch(ui.page,r,"Показать кнопки",set.bind("folded",false))
		return
	if staying:
		ui.box(ui.page,Rect2(x-315,49,630,244),Color("#211b2dde"),32,ui.HONEY,3)
		line(61,62,"Рыжик",30,true,ui.HONEY)
		line(124,155,WARM120[mood],26,false,ui.PAPER)
		if mood!=4:
			ui.box(ui.page,Rect2(x-310,h-480,620,170),Color("#241626de"),25)
			visitor=ui.picture(guest_tex(0),Rect2(x-295,h-461,132,132))
			aside=ui.caption(ui.page,Rect2(x-148,h-473,438,153),"",23,ui.PAPER)
			arrivals()
			tea_timer=Timer.new()
			ui.page.add_child(tea_timer)
			tea_timer.timeout.connect(arrivals)
			tea_timer.start(12.0)
		button(h-253,"Спрятать всё",set.bind("folded",true))
	else:
		var current_time:float=model.hour()
		button(h-452,"По телефону" if z.clock else "Время · %02d:00" % int(current_time),rotate.bind("clock",2),ui.VIOLET,0,22)
		button(h-452,"+ 1 час",later,ui.VIOLET,1)
		button(h-353,TIME120[z.weather]+"  ›",rotate.bind("weather",8))
		button(h-250,"Спрятать всё",set.bind("folded",true))

func later() -> void:
	previous_hour=model.hour()
	if previous_hour>=23: previous_hour=-1.0
	z.hour=(int(model.hour())+1)%24
	z.clock=0

func arrivals() -> void:
	if not is_instance_valid(aside) or screen!=STAY: return
	var id:int=(s.calendar_day+chatter*11)%35
	var act:Array=[
	 ["приносит ромашки и зовёт друзей к окну.","выбирает весёлый сборник и смеётся над первой страницей."],
	 ["ставит рядом чашку чая и садится читать.","оставляет открытку на стойке."],
	 ["самостоятельно берёт книгу и тихо закрывает дверь.","поправляет плед и гасит верхний свет."],
	 ["читает негромко. Лист за листом.","устраивается у окна и следит за облаками."]]
	visitor.texture=guest_tex(id)
	if motion: visitor.create_tween().tween_property(visitor,"modulate:a",1.0,0.65).from(0.0)
	aside.text=ui.localize(who(id)+" "+act[mood][chatter%2])
	chatter+=1
