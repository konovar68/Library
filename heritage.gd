extends RefCounted

const E=preload("res://era.gd")
const L=E.L
const T=E.T
const S=preload("res://stage60.gd")
const K=preload("res://keepsake.gd")
const GREEN:=Color("#1c5149")
const PLUM:=Color("#49304b")
const RED:=Color("#8c3d2c")
const GOLD:=Color("#ffdb91")
enum { HOME, CITY, BOOKS, BONDS, CAT, WORLDS, ROOM, DAYS, STORY, YEARS, LIFE, GOALS, FRIENDS }
const NAMES:=["Наследие","Город","Формуляры","Знакомства","Рыжик","Миры","Интерьер","Праздники","Последняя страница","Поколения","Моя жизнь","Достижения","Зверинец"]
const TILES:=[15,5,7,14,6,0,6,12,7,15,8,1,2]
const KEY:=["Кресла","Столы","Шкафы","Лампы","Растения","Антиквариат","Диваны","Игрушки","Стулья","Музыка","Диковинки","Светильники","Стеллажи"]
const GIFTS:=[34,50,42,30,56,31,44]
const NOTES:=["Тут я впервые засмеялась вслух.","Читал на веранде, пока не взошла луна.","Бабушка знала другой конец этой сказки.","У этой главы ритм вальса.","Вот бы увидеть эту улицу через объектив!","Возьму с собой в поход.","Оставлю тут лепесток на память.","Я слышу в этих строках колокол.","Вернусь весной, когда расцветёт сад."]
var opened:=false
var screen:=HOME
var index:=-1
var tab:=0
var note:=""
var ui
var s
var e:E
var cx:float
var y:float
var top:float
var external:=false
var cat:=21
var origin:=21
var phase:=0
var group:=0
var chosen:=0
var rot:=0
var cell:=0
var memo:=0
var pick:=0
var sheet:=0
var start_drag:=Vector2.ZERO
var swiping:=false
var exporting:=false

static func art(id:int) -> AtlasTexture:
	return S.Rooms.tile(load("res://assets/land60.png"),Vector2(id%4,id/4),Vector2(4,4))

func open(book:=-1) -> void:
	opened=true
	external=book>=0
	sheet=0
	memo=0
	go(BOOKS if external else HOME)
	if external: select(book)

func go(id:int) -> void:
	screen=id
	select(-1)
	phase=0

func select(id:int) -> void:
	index=id
	tab=0
	note=""
	pick=0

func back() -> void:
	if screen==ROOM and phase: phase=0
	elif screen==BOOKS and tab==1: tab=0
	elif external or screen==HOME: opened=false
	elif index>=0: select(-1)
	elif screen==CITY and phase: phase=0
	else: go(HOME)
	note=""
	swiping=false

func change(i:int) -> void:
	phase=i
	note=""

func line(offset:int,h:int,msg:String,bold:=false,sz:=26) -> void:
	ui.atlas.line(ui,y+offset,h,msg,sz,bold)

func row(offset:int,label:String,action:Callable,c:=GREEN) -> void:
	ui.atlas.row(ui,y+offset,label,action,c)

func pair(offset:int,i:int,label:String,action:Callable) -> void:
	ui.atlas.pair(ui,y+offset,i,label,action,i==1)

func jump(delta:int,n:int) -> void:
	note=""
	if screen==LIFE: memo=posmod(memo+delta,n)
	elif screen==GOALS: group=posmod(group+delta,n)
	elif screen==BOOKS and index<0: sheet=posmod(sheet+delta,n)
	else: tab=posmod(tab+delta,n)
	if s.effects: ui.sound.pages.play()

func arrows(n:int,pos:int,off:=189) -> void:
	ui.atlas.button(ui,Rect2(cx-295,y+off,130,89),"‹",jump.bind(-1,n),GREEN,33)
	line(off,89,"%d / %d" % [pos+1,n],true)
	ui.atlas.button(ui,Rect2(cx+165,y+off,130,89),"›",jump.bind(1,n),GREEN,33)

func heading() -> String:
	if screen==CITY and index>=0: return T.PLACES[index][0] if index<5 else T.HOMES[index-5][0]
	if screen==BOOKS and index>=0: return E.title(index)
	if screen==WORLDS and index>=0: return T.WORLDS[index][0]
	if screen==BONDS and index>=0: return T.PAIRS[index][0]
	if screen==LIFE: return "Книга моей жизни"
	if screen==CAT: return "Ночная прогулка"
	if screen==DAYS: return "Городской календарь"
	return NAMES[screen]

func scene() -> Texture2D:
	match screen:
		CITY:
			if index>=5: return ui.illustration(L.Readers[index-5])
			if index>=0: return ui.atlas.tile([1,4,0,3,5][index])
		BOOKS: return ui.atlas.tile(10)
		BONDS:
			if index>=0 and (index!=4 or e.relations[4]<4): return ui.annals.art([12,14,15,3,8][index])
		WORLDS,FRIENDS:
			if index>=0: return art(index)
		DAYS: return art([9,10,11,12,13,8,14][E.party(s) if index<0 else index])
		STORY: return art([7,6,0,5,4,15][mini(e.chapter/4,5)])
		YEARS:
			if e.pass_year(s)<3: return ui.annals.art(12)
		LIFE: return memories()[memo][0]
		ROOM: return ui.annals.art([3,5,1,4][e.style[0]])
	return art(TILES[screen])

func draw(game,a:float,b:float) -> void:
	ui=game
	s=ui.story
	e=s.era
	cx=ui.size.x/2
	y=(a+b)/2-19
	top=a
	var frame:=Rect2(0,0,ui.size.x,a+1)
	var image=ui.picture(scene(),frame)
	var animate:bool=s.world.quality and s.legacy.options[1]
	if screen in [CITY,WORLDS] and animate:
		image.pivot_offset=frame.size/2
		image.create_tween().tween_property(image,"scale",Vector2.ONE*1.07,5.0).set_trans(Tween.TRANS_SINE)
	if screen==CITY and index<0:
		ui.page.add_child(S.new(S.Kind.TOWN,frame,s))
		if s.legacy.options[3]: ui.page.add_child(S.new(S.Kind.WIND,frame,s))
		for i in 5:
			var p:=Vector2((0.16+0.34*(i%3)+0.13*(i/3))*frame.size.x,(0.28+0.34*(i/3))*a)
			var r:=Rect2(p-Vector2(48,46),Vector2(96,92))
			ui.box(ui.page,r,GREEN if e.visits&(1<<i) else PLUM,44,GOLD,4)
			ui.caption(ui.page,r,str(i+1),32,ui.PAPER,true)
			ui.touch(ui.page,r,"Адрес "+str(i+1),select.bind(i))
	if screen==BONDS and index>=0 and e.relations[index]>0:
		if index<4 or e.relations[index]<4:
			var pair_ids:Array=[[0,1],[2,7],[18,19],[6,20],[-1,-2]][index]
			for i in 2:
				var r:=Rect2(cx-185+i*200,a-214,170,158)
				ui.box(ui.page,r,PLUM,10,GOLD,4)
				ui.picture(ui.illustration(pair_ids[i]) if index<4 else ui.annals.art(8+i),r.grow(-6))
	if screen in [WORLDS,DAYS,STORY,YEARS] and animate: ui.page.add_child(S.new(S.Kind.MAGIC,frame,s))
	if screen==WORLDS and index>=0 and e.quests[index]==3 and e.trail[index]<3:
		var trail:Array=T.TRAIL[index]
		for j in 3:
			var r:=Rect2((0.2+0.30*j)*frame.size.x-67,a*(0.30+0.31*(j%2))-54,134,108)
			var done:bool=trail[2].find(j)<e.trail[index]
			ui.atlas.button(ui,r,trail[1][j],trace.bind(j),GREEN if done else PLUM,24)
	elif screen in [WORLDS,FRIENDS] and index>=0 and e.quests[index]==3:
		ui.ornament(S.sprite(index+8),Rect2(cx-123,a-285,246,246))
	if screen==CAT:
		var cat_scene:=S.new(S.Kind.CAT,Rect2(0,0,ui.size.x,a-40),s)
		cat_scene.start=origin
		cat_scene.target=cat
		ui.page.add_child(cat_scene)
		origin=cat
		for i in 28:
			var g:=cat_scene.size/Vector2(7,4)
			ui.touch(ui.page,Rect2(g*Vector2(i%7,i/7),g).grow(-1),"Полка "+str(i+1),move.bind(i))
	if screen==ROOM: floor_view()
	if screen==DAYS and index>=0: ui.ornament(S.item(GIFTS[index]),Rect2(cx-85,a-213,170,170))
	if screen==HOME:
		var r:=Rect2(cx-247,a-155,494,86)
		ui.box(ui.page,r,Color("#381d2bef"),35,GOLD)
		ui.caption(ui.page,r,"Год %d  ·  Ур. %d  ·  %d/175" % [e.pass_year(s),e.level(s),e.medals(s)],25,ui.PAPER,true)
	ui.box(ui.page,Rect2(cx-334,a,668,b-a-38),ui.PAPER,32,GOLD,7)
	var tag:=Rect2(cx-307,a-37,614,74)
	ui.box(ui.page,tag,PLUM,37,GOLD,5)
	ui.caption(ui.page,tag,heading(),26 if heading().length()<27 else 21,ui.PAPER,true)
	match screen:
		HOME: hub()
		CITY: city()
		BOOKS: books()
		BONDS: bonds()
		CAT: adventure()
		WORLDS,FRIENDS: worlds()
		ROOM: room()
		DAYS: calendar()
		STORY: story()
		YEARS: years()
		LIFE: life()
		GOALS: goals()
	if not exporting: ui.action_button(cx-282,b,564,"Назад",back,true)

func hub() -> void:
	for i in 12:
		var r:=Rect2(cx-300+203*(i%3),y-268+140*(i/3),194,132)
		var k:=i+1
		var text:String=NAMES[k]
		if k==STORY: text="Кампания"
		ui.box(ui.page,r,[GREEN,PLUM,RED][(i+i/3)%3],15,GOLD,4)
		var box:=Rect2(r.position+Vector2(5,5),Vector2(184,75))
		if k==FRIENDS: ui.ornament(S.sprite(12),box)
		elif k==CAT: ui.ornament(S.sprite(13),box)
		elif k==ROOM: ui.ornament(S.item(2),box)
		else: ui.picture(art(TILES[k]),box)
		ui.caption(ui.page,Rect2(r.position+Vector2(0,80),Vector2(194,50)),text,21,ui.PAPER,true)
		ui.touch(ui.page,r,text,go.bind(k))

func city() -> void:
	if index<0:
		if phase==0:
			line(-274,68,"Улицы · %d/5    Дома · %d/9" % [e.places,L.Life.bits(e.houses)],true)
			for i in 5:
				ui.atlas.button(ui,Rect2(cx-294,y-196+82*i,588,78),"%d   %s" % [i+1,T.PLACES[i][0]],select.bind(i),GREEN if e.visits&(1<<i) else PLUM)
			ui.atlas.button(ui,Rect2(cx-294,y+216,588,77),"В гости",change.bind(1),RED)
		else:
			line(-256,130,"Зайдите к соседям после первой смены. В день рождения подарок принесёт ещё два тома.")
			if s.shifts>0:
				for i in 9:
					var b:bool=L.Life.day(s)%28==i*3
					ui.atlas.button(ui,Rect2(cx-297+199*(i%3),y-90+115*(i/3),192,102),L.NAMES[i]+(" ★" if b else ""),select.bind(i+5),RED if b else GREEN)
			else: line(-78,225,"Завершите смену, чтобы отправиться в гости.",true)
	elif index<5:
		var place:Array=T.PLACES[index]
		if e.visits&(1<<index): line(-142,297,place[3],true)
		else:
			line(-199,249,place[1])
			row(105,place[2],e.visit.bind(index,s))
	else:
		var i:=index-5
		var b:bool=L.Life.day(s)%28==i*3
		line(-268,88,L.NAMES[i]+" · День рождения %d" % (1+i*3),true)
		line(-165,197,T.HOMES[i][1])
		if not e.houses&(1<<i): row(57,"Зайти на чай",e.visit.bind(index,s))
		elif not e.gifts&(1<<i) and s.legacy.coins: row(57,T.HOMES[i][2]+" · 1 монета",present.bind(i,b))
		else: line(60,85,"Спасибо за подарок!" if e.gifts&(1<<i) else "Вернитесь с монетой",true)
		line(168,111,"Сегодня праздник! Подарок принесёт четыре тома." if b else "День %d из 28" % (1+L.Life.day(s)%28),true,23)

func present(i:int,b:bool) -> void:
	if b and not e.gifts&(1<<i) and s.legacy.coins: s.world.earn(2)
	e.gift(i,s)

func books() -> void:
	if index<0:
		var ids:Array=e.loans.keys()
		ids.sort_custom(func(a,b): return e.loans[a][-1]>e.loans[b][-1])
		line(-270,90,"Записей · %d  /  Книг · %d" % [e.notes,ids.size()],true)
		if ids.is_empty():
			line(-139,310,"Выдайте первую книгу за стойкой или откройте том в каталоге и нажмите «Формуляр».")
			return
		var n:=ceili(ids.size()/4.0)
		sheet%=n
		for i in mini(4,ids.size()-sheet*4):
			var id:int=ids[sheet*4+i]
			row(-175+91*i,E.title(id),select.bind(id),GREEN if id<350 else PLUM)
		arrows(n,sheet,204)
		return
	if tab==1:
		line(-254,118,"Кому доставить книгу? Один адрес на том в день.",true)
		for i in 9:
			ui.atlas.button(ui,Rect2(cx-297+(i%3)*199,y-115+(i/3)*125,193,111),L.NAMES[i],deliver.bind(L.Readers[i]))
		return
	var a:PackedInt64Array=e.loans.get(index,PackedInt64Array())
	var wear:=e.wear(index)
	var cover:="Золотой" if e.repairs.has(index) else ("Бархат" if index%7==0 else "Лён")
	line(-272,84,"%s · Выдачи %d · Износ %d" % [cover,a.size(),wear],true,24)
	if a.size():
		var pos:=posmod(a.size()-1-pick,a.size())
		var date:=a[pos]>>5
		var who:=a[pos]&31
		var z:=L.Readers.find(who)
		var message:String=NOTES[z] if z>=0 else "Читаю в лунном свете. Буквы серебрятся!"
		if who==1:
			for j in pos:
				if (a[j]&31)==0:
					message="Это же рисунок Сони! Я узнал наш маяк."
					break
		var extra:String={1:"Письмо",3:"Фотография",6:"Закладка"}.get(pos,"На полях")
		line(-193,84,E.name_of(who)+" · "+("День "+str(date) if date else "До обновления"),true)
		line(-99,146,extra+" · «"+message+"»",false,24)
		pair(67,0,"‹ Раньше",turn_loan.bind(1,a.size()))
		pair(67,1,"Позже ›",turn_loan.bind(-1,a.size()))
	else: line(-130,215,"Пока в этом формуляре нет записей.")
	if wear>=3 and s.legacy.coins>=2: row(185,"Новый переплёт · 2",e.bind_book.bind(index,s),RED)
	elif index<350 and (a.is_empty() or (a[-1]>>5)<=L.Life.day(s)): row(185,"Выдать на дом",set.bind("tab",1))
	else: line(178,106,"Новая доставка завтра" if index<350 else "Выдаётся за стойкой",true)

func deliver(id:int) -> void:
	e.lend(index,id,s)
	pick=0
	tab=0

func turn_loan(delta:int,n:int) -> void:
	pick=posmod(pick+delta,n)

func challenge(q:Array,fn:Callable) -> void:
	line(-119,170,q[0])
	for j in 2: pair(81,j,q[1+j],fn.bind(j))
	line(184,103,note,true,23)

func bonds() -> void:
	if index<0:
		line(-273,76,"Каждую пару можно встретить раз в день.",true,23)
		for i in 5: row(-186+i*96,T.PAIRS[i][0]+" · %d/4" % e.relations[i],select.bind(i),PLUM if i%2 else GREEN)
		return
	var a:Array=T.PAIRS[index]
	var n:=e.relations[index]
	line(-256,90,a[1]+" · %d/4" % n,true)
	if n==4: line(-117,239,a[6])
	elif e.met[index]==L.Life.day(s): line(-105,243,"Спасибо за совет! Завтра встретимся здесь снова.",true)
	else: challenge(a[2+n],together)

func together(i:int) -> void:
	if not e.meet(index,i,s): note="Они задумались. Посоветуйте другой путь."

func move(i:int) -> void:
	note=""
	if absi(cat%7-i%7)>1 or absi(cat/7-i/7)>1:
		note="Слишком далеко. Прыгните на соседнюю полку."
		return
	cat=i
	var k:=S.CACHES.find(cat)
	if k>=0 and not e.secrets&(1<<k):
		e.unlock(k,s)
		note="Нашёл тайник! +1 монета и книга"
		if s.effects: ui.sound.bell.play()
	elif s.effects: ui.sound.plank.play()

func adventure() -> void:
	var total:=L.Life.bits(e.secrets)
	line(-271,77,"Тайники · %d/12" % total,true)
	line(-193,161,note if note else "Касайтесь соседних полок, чтобы прыгать. Золотые огни прячут находки. Голубые кольца соединяет тайный ход.",false,24)
	if cat in [3,24]: row(-19,"Пройти по тоннелю",set.bind("cat",27-cat))
	else: line(-23,96,"Костюмы с 3, 6 и 9 находок",true,23)
	for i in 4:
		var r:=Rect2(cx-298+i*151,y+91,144,177)
		ui.box(ui.page,r,GREEN if e.costume==i else PLUM,17,GOLD)
		ui.ornament(S.sprite(i+12) if i else ui.annals.art(36),Rect2(r.position+Vector2(7,3),Vector2(130,123)))
		var label:String=["Рыжик","Маг","Пират","Король"][i] if total>=3*i else "%d/ %d" % [total,i*3]
		ui.caption(ui.page,Rect2(r.position+Vector2(0,125),Vector2(144,48)),label,21,ui.PAPER,true)
		if total>=3*i: ui.touch(ui.page,r,label,e.set.bind("costume",i))

func worlds() -> void:
	if index<0:
		line(-272,79,"Найдите друзей в книжных мирах" if screen==FRIENDS else "За три испытания — друг и декор",true,24)
		for i in 5:
			var title:String=T.WORLDS[i][1 if screen==FRIENDS else 0]
			row(-183+i*96,title+" · %d/3" % e.quests[i],select.bind(i),PLUM if i%2 else GREEN)
		return
	var a:Array=T.WORLDS[index]
	var n:=e.quests[index]
	line(-272,107,a[1]+" · %d/3" % n,true)
	if n<3: challenge(a[2+n],world_answer)
	elif screen==WORLDS and e.trail[index]<3:
		line(-148,207,T.TRAIL[index][0])
		line(68,92,"Выберите на картине · %d/3" % e.trail[index],true)
		line(168,108,note,true,22)
	else:
		line(-155,150,"Ваше украшение в зале — «%s».\nДружба · %d ♥" % [a[5],e.pets[index]])
		if e.play[index]!=L.Life.day(s): row(53,["Искать следы","Катать яблоко","Бросить мяч","Петь вместе","Учить буквы"][index],e.play_with.bind(index,s))
		else: line(43,134,["Искра привела вас к поляне.","Штурман поймал яблоко!","Брызг вернул мяч.","Капель запомнила мелодию.","Грифель написал ваше имя."][index],true)
		line(184,111,T.TRAIL[index][3] if e.trail[index]==3 else "Дополнительное задание в разделе «Миры»",false,22)

func trace(j:int) -> void:
	note="Получилось!" if e.trace(index,j,s) else "Проверьте порядок."
	if s.effects: ui.sound.pluck(index%3,2*e.trail[index])

func world_answer(i:int) -> void:
	if e.explore(index,i,s): note="Вы на верном пути!"
	else: note="Попробуйте ещё раз."

func floor_view() -> void:
	var r:=Rect2(16,87,cx*2-32,top-128)
	ui.box(ui.page,Rect2(0,0,cx*2,top),[Color("#ffb36618"),Color("#ffeabe36"),Color("#4f3d87a0"),Color("#ed884964")][e.style[3]])
	for j in 3:
		var frame:=Rect2(cx*(0.23+0.65*j),6,cx*0.25,79)
		ui.box(ui.page,frame,Color("#4f2e21"),6,GOLD,4)
		ui.picture(art([5,0,3,12][e.style[2]]),frame.grow(-6))
		ui.box(ui.page,Rect2(frame.get_center().x-2,10,5,70),Color("#572f22"))
		ui.box(ui.page,Rect2(frame.position.x+4,40,frame.size.x-8,5),Color("#572f22"))
	var stage:=S.new(S.Kind.ROOM,r,s,-2 if phase==3 else chosen)
	stage.target=cell
	ui.page.add_child(stage)
	if phase==0:
		for i in 24:
			var size:=r.size/Vector2(6,4)
			ui.touch(ui.page,Rect2(r.position+Vector2(i%6,i/6)*size,size).grow(-1),"Клетка "+str(i+1),place.bind(i))

func place(i:int) -> void:
	cell=i
	e.put(cell,chosen,rot)
	note=""
	if s.effects: ui.sound.plank.play()

func rotate() -> void:
	rot=(rot+1)%4
	if e.furniture[cell]>=0: e.put(cell,e.furniture[cell]/4,rot)

func choose_piece(i:int) -> void:
	var k:=[35,41,40,32,63].find(i)
	if i in range(80,86) and not s.festival.f.free and s.festival.f.worlds[i-80]<3:
		note="Пройдите книжный мир № "+str(i-79)
		return
	if k>=0 and e.quests[k]<3 and not s.festival.f.free:
		note="Откройте мир «"+T.WORLDS[k][0]+"»"
		return
	k=GIFTS.find(i)
	if k>=0 and not s.festival.f.free and not e.feasts&(1<<k):
		note="Награда · "+T.PARTIES[k][0]
		return
	chosen=i
	rot=0
	note="Коснитесь клетки в зале"

func decor(i:int) -> void:
	e.style[i]=(e.style[i]+1)%4

func plan(i:int,save:bool) -> void:
	if save: e.store_plan(i)
	elif e.plans.has(i): e.load_plan(i)
	else:
		note="В этом слоте ещё нет обстановки."
		return
	note="Вариант %d %s" % [i+1,"сохранён" if save else "загружен"]

func room() -> void:
	if phase==1:
		line(-267,116,"Обстановка · 4 варианта каждого элемента",true)
		for i in 4:
			row(-139+i*102,["Обои","Пол","Окна","Свет"][i]+" · "+str(e.style[i]+1),decor.bind(i),PLUM if i%2 else GREEN)
	elif phase==2:
		line(-251,114,"Слоты обстановки",true)
		for i in 3:
			pair(-124+i*102,0,"Сохранить "+str(i+1),plan.bind(i,true))
			pair(-124+i*102,1,"Открыть "+str(i+1),plan.bind(i,false))
		line(187,103,note,true,22)
	elif phase==3:
		line(-222,156,"Библиотека открыта",true,30)
		line(-58,222,"Посетители сами выбирают места. Добавьте кресла или диваны, чтобы пригласить до трёх читателей.")
	else:
		group%=KEY.size()
		for i in 2: ui.atlas.button(ui,Rect2(cx-300+476*i,y-274,124,80),["‹","›"][i],set.bind("group",posmod(group+2*i-1,KEY.size())))
		line(-270,74,KEY[group],true,23)
		for j in 8:
			var id:=group*8+j
			var r:=Rect2(cx-299+151*(j%4),y-183+103*(j/4),145,99)
			ui.box(ui.page,r,GREEN if id==chosen else Color("#ead1a2"),15,RED if id==chosen else GOLD)
			ui.ornament(S.item(id),r.grow(-3))
			ui.touch(ui.page,r,"Предмет "+str(id+1),choose_piece.bind(id))
		line(25,65,note if note else "Выберите предмет, затем клетку в зале",true,21)
		var actions:=[rotate,set.bind("chosen",-1),change.bind(1),change.bind(2),change.bind(3),place.bind(cell)]
		for i in 6:
			ui.atlas.button(ui,Rect2(cx-298+i%3*200,y+100+i/3*95,195,86),["Поворот","Ластик","Отделка","Варианты","Общий вид","Поставить"][i],actions[i],RED if i==1 and chosen==-1 else (GREEN if i<3 else PLUM),22)

func calendar() -> void:
	var today:=E.party(s)
	var day:=L.Life.day(s)%28
	if index<0:
		line(-273,81,"Год %d · День %d/28" % [e.pass_year(s),day+1],true)
		for i in 7:
			var msg:="%d–%d   %s" % [i*4+1,i*4+4,T.PARTIES[i][0]]
			ui.atlas.button(ui,Rect2(cx-291,y-195+i*71,582,68),msg,select.bind(i),RED if today==i else (GREEN if e.feasts&(1<<i) else PLUM),23)
		return
	var a:Array=T.PARTIES[index]
	line(-251,86,a[0],true)
	if index==today and e.last_party!=L.Life.day(s): challenge(a.slice(1,5),celebrate)
	else:
		line(-112,178,("Открыто украшение · "+a[5]) if e.feasts&(1<<index) else "Праздник начнётся в день "+str(4*index+1))
		line(95,105,"Новый праздник каждые четыре дня.",true,23)

func celebrate(i:int) -> void:
	if i==T.PARTIES[index][4]:
		e.celebrate(index,s)
		if s.effects: ui.sound.bell.play()
	else: note="Попробуйте по-другому."

func story() -> void:
	if e.chapter==20:
		var ending:Array=T.END[e.written-1]
		line(-252,90,ending[0],true,29)
		line(-147,222,ending[1])
		line(89,80,"Финалы · %d/7" % L.Life.bits(e.ends),true)
		row(188,"Начать снова",e.replay)
		return
	var a:Array=T.CHAPTERS[e.chapter]
	line(-269,79,"%d/20 · %s" % [e.chapter+1,a[0]],true)
	if e.step==0:
		line(-181,242,a[1])
		for j in 2: pair(82,j,a[2+j],solve.bind(j))
		line(185,110,note if note else "Следы прежних расследований · %d/3" % e.prior(s),true,23)
	else:
		var msg:="Рыжик касается лапой чистого листа. Пора выбрать, что останется в книге."
		if e.chapter>0: msg="На полях остались слова «"+T.CHAPTERS[e.chapter-1][5+((e.votes>>(e.chapter-1))&1)]+"». Теперь ход за вами."
		line(-168,193,msg)
		for j in 2: row(54+113*j,a[5+j],decision.bind(j),GREEN if j==0 else PLUM)

func solve(i:int) -> void:
	if i==T.CHAPTERS[e.chapter][4]:
		e.step=1
		note=""
	else: note="Буквы расплылись. Перечитайте подсказку."

func decision(i:int) -> void:
	e.decide(i,s)
	if s.effects: ui.sound.pages.play()

func years() -> void:
	var year:=e.pass_year(s)
	line(-263,84,"Год %d · Наставничество %d/4" % [year,e.mentor],true,24)
	if index==0:
		if e.mentor==4:
			line(-147,281,"Поля приняла ключи. Теперь она закрывает смену вместе с вами. Каждый вечер библиотека получает ещё две монеты.")
		elif year<2: line(-128,254,"Поля придёт учиться после первой годовщины. Осталось смен · "+str(28-s.shifts))
		else:
			var tests:=[["На корешке трещина. Что взять?","Ткань","Мел",0],["Книга промокла. Куда её положить?","В печь","Под пресс",1],["Чем отмечают срок выдачи?","Штампом","Ножницами",0],["Готовы вручить Поле ключи?","Передать","Позже",0]]
			challenge(tests[e.mentor],teach)
			if not note: line(187,93,"Нужно 2 монеты · Есть %d" % s.legacy.coins,true,22)
	elif index==1:
		if e.dedication>=0:
			line(-148,281,"«Посвящается человеку, который однажды помог мне выбрать мою первую книгу».\nСоня, автор романа «До новой встречи».")
		elif year>=3 and s.legacy.dreams[0]<=-2:
			line(-146,168,"Взрослая Соня пришла на вашу встречу с первым романом в руках.")
			row(90,"Принять роман",e.dedicate.bind(s))
		else: line(-165,317,"Помогите Соне закончить сказку в «Летописи» и загляните сюда на третьем году работы.")
	else:
		line(-168,177,["Соня пишет свою первую сказку. Мира печёт хлеб для соседей.","Соня учится в литературной мастерской. Мира открыла школу пекарей. Поля хочет стать вашим учеником.","Соня стала писательницей. В библиотеку ходит Филипп, сын Глеба. Поля уже помогает малышам."][mini(year-1,2)],false,24)
		row(23,"Ученик · Поля",select.bind(0))
		row(126,"Соня · Через годы",select.bind(1),PLUM)
		if year>=3 and s.world.volumes>0: ui.atlas.button(ui,Rect2(cx-291,y+225,582,72),"Выдать книгу Филиппу",next_family,GREEN,22)

func next_family() -> void:
	if s.world.volumes>0: e.lend(0,22,s)
	go(BOOKS)
	select(0)

func teach(i:int) -> void:
	if i!=[0,1,0,0][e.mentor]: note="Поля пока ждёт вашего решения."
	elif s.legacy.coins<2: note="Загляните в бюджет за монетами."
	else:
		e.train(s)
		note=""

func goals() -> void:
	group%=15
	var v:int=e.stats(s)[group]
	var text:=PackedStringArray()
	for n in E.GOALS[group]: text.append(("✓" if v>=n else "")+str(n))
	line(-260,80,"Уровень %d/100 · %d/175" % [e.level(s),e.medals(s)],true)
	line(-166,109,E.BADGES[group]+" · "+str(v),true,30)
	line(-55,110,"   ".join(text),true)
	line(65,118,"Ещё 100 целей доступны в «Летописи». Каждые три смены дают знак, два знака дают уровень.",false,22)
	arrows(15,group)

func memories() -> Array:
	var result:=[[art(5),s.world.library,"Год %d. За %d смен мы собрали %d томов и получили %d наград." % [e.pass_year(s),s.shifts,s.world.volumes,e.medals(s)]]]
	for i in 9:
		if s.legacy.first[i]<0: continue
		var text:="День %d. %s и книга «%s»." % [s.legacy.dates[i],L.NAMES[i],E.title(E.SIZE+s.legacy.first[i])]
		if s.legacy.dreams[i]<=-2: text+=" "+ui.annals.A.DREAMS[i][1-s.legacy.dreams[i]]
		result.append([ui.illustration(L.Readers[i]),L.NAMES[i],text])
	for i in 5:
		if e.relations[i]==4: result.append([art(14 if i==4 else 5),T.PAIRS[i][0],T.PAIRS[i][6]])
		if e.quests[i]==3: result.append([art(i),T.WORLDS[i][0],"С нами домой вернулся новый друг. "+T.WORLDS[i][1]+" · "+str(e.pets[i])+" ♥"])
	for i in 7:
		if e.ends&(1<<i): result.append([art(7),T.END[i][0],T.END[i][1]])
	for i in 7:
		if e.feasts&(1<<i):
			result.append([art([9,10,11,12,13,8,14][i]),T.PARTIES[i][0],"С праздника мы принесли в библиотеку украшение «%s»." % T.PARTIES[i][5]])
	if e.graduated>=0: result.append([art(6),"Ключи от зала","Смена %d. Поля стала библиотекарем. «Спасибо за терпение. В первый день я боялась даже открыть дверь»." % e.graduated])
	if e.dedication>=0: result.append([art(15),"Роман Сони","Смена %d. «Посвящается человеку, который однажды помог мне выбрать мою первую книгу»." % e.dedication])
	return result

func life() -> void:
	var all:=memories()
	var a:Array=all[memo]
	line(-265,82,a[1],true,26)
	line(-175,230,a[2],false,24)
	if exporting:
		line(93,92,"Между полок · %d/%d" % [memo+1,all.size()],true,23)
		return
	row(61,"Посмотреть страницу" if ui.browser else "Сохранить книгу",save_all)
	line(150,53,note,true,20)
	arrows(all.size(),memo,205)

func save_all() -> void:
	if exporting or DisplayServer.get_name()=="headless": return
	exporting=true
	var start:=memo
	var total:=memories().size()
	var count:=0
	for i in ([start] if ui.browser else range(total)):
		memo=i
		ui.render()
		await RenderingServer.frame_post_draw
		if not is_instance_valid(ui) or not opened or screen!=LIFE: break
		var img:Image=ui.get_viewport().get_texture().get_image()
		if not img or img.is_empty(): break
		var result:=K.image_to_gallery(img.get_region(Rect2i(0,0,img.get_width(),roundi(img.get_height()*(y+221)/ui.size.y))))
		if result.begins_with("Не удалось"): break
		count+=1
	exporting=false
	memo=start
	note="" if ui.browser else "Сохранено страниц PNG · %d/%d" % [count,total]
	if is_instance_valid(ui): ui.render()
