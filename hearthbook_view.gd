extends "res://hearthbook_life.gd"

const SETS=["Усадьба","Викторианский зал","Заколдованный лес","Обсерватория"]
const GOODS=[
 "Качалка","Буфет","Кушетка","Бюро","Колыбель","Мольберт","Швейная машина","Сундук","Лоскутный плед","Стол у окна","Домик книг","Горка","Пианино","Печь","Стойка для цветов","Сервиз","Старые тома","Пионы","Скворечник","Папоротник","Подсолнух","Мягкий пуф","Корзина Рыжика","Фонарь","Пугало",
 "Диван","Трон","Рояль","Часы с боем","Балдахин","Кабинетный стол","Мраморный камин","Бар","Вешалка","Коляска","Граммофон","Телескоп","Арфа","Зеркало","Доспехи","Часы с маятником","Букет роз","Канделябр","Парусник","Глобус","Ковёр","Багаж","Чайный столик","Пуф","Чемоданы",
 "Мухомор","Книжное дерево","Гнездо","Стол сказочника","Диван из листьев","Кристалл","Лесная дверь","Фонтан","Шкаф феи","Котелок","Ночник","Бабочка","Фонарик","Террариум","Поилка","Глициния","Бонсай","Колокольчики","Нарциссы","Грибы","Клевер","Сова","Дрова","Олень","Колодец",
 "Месяц","Облако","Звёздный шкаф","Лунная кровать","Крылатый стол","Планетарий","Камин из кварца","Зелья","Ширма","Полуночный диван","Звезда","Планеты","Камера","Люстра","Витраж","Сфера","Атласы","Сокровища","Песочные часы","Галактика","Небесный ковёр","Бархатный пуф","Скрипка","Кафедра","Мозаика"]
const FINISHES=[["Обои","Зелёные","Вишня","Лазурь"],["Пол","Орех","Венге","Дуб"],["Окно","Лес","Облака","Снег"],["Свет","Солнце","Вечер","Сирень"]]

func draw(game) -> void:
	journal=game.story.hearthbook
	u=journal.f
	if screen<HOME130:
		super.draw(game)
		return
	base130(game)
	if screen in [ROOM130,PLAN130]: before_room()
	match screen:
		HOME130: home130()
		SET130: options130()
		CARE130,GIFT130: care130()
		TALE130: tale130()
		FRIENDS130,RETURN130: destiny130()
		SHELF130: shelf130()
		CAT130: cat130()
		DREAM130: dream130()
		PORTAL130: portal130()
		KIDS130: children130()
		STORY130: story130()
		ART130,DRAW130: art130()
		EVENT130,PAST130: event130()
		RECORD130,LISTEN130,MIX130: records130()
		PHOTO130,CARD130: photo130()
		ROOM130,PLAN130: room130()
		END130: ends130()
		SEASON130: seasonal130()
	finish130()

func switch_to(id:int,who:=-1) -> void:
	if screen==STORY130 and DisplayServer.tts_is_speaking(): DisplayServer.tts_stop()
	if id==RECORD130 and u:
		if who<0: who=u.record
		else: u.record=who
	if id==SEASON130 and who<0 and s: who=s.season
	super.switch_to(id,who)

func album_entries() -> Array:
	var entries:=[]
	for i in u.cards.size():
		if u.cards[i]: entries.append(i)
	entries.sort_custom(func(i,j):return u.cards[i]>u.cards[j])
	return entries

func photo130() -> void:
	var items:=album_entries()
	if not items:
		hero("Первый снимок",111,"Альбом воспоминаний")
		line(453,203,"Выдайте книгу или закончите путешествие. В альбоме останется открытка с датой этого дня.",28,true)
		button(710,"К читателям",push.bind(FRIENDS130))
		button(818,"Зал до ремонта",push.bind(PLAN130))
		return
	index=mini(index,items.size()-1)
	var id:int=items[index]
	var i:int=u.poses[id]
	var t:Array=P.CAST[i%20]
	var msg:String=t[6+3*maxi(1,u.saved[id])]
	var title:String=t[0]
	var pic:Texture2D=actor(i%20)
	if id>=50:
		var old:int=i
		title=who(old)
		pic=guest_tex(old)
		msg="Спасибо за тот день. Здесь нашлось место и для меня."
	elif id>=40:
		title=P.PORTALS[id-40][0]
		msg=P.PORTALS[id-40][7]
	var r:=Rect2(x-332,37,664,h-390 if exporting else h-589)
	ui.box(ui.page,r,Color("fff0ca"),13,ui.HONEY,7)
	var photo:=r.grow(-21)
	photo.size.y-=302
	ui.picture(place(100+id-40 if id in range(40,50) else 111),photo)
	inset(pic,x-166,photo.get_center().y,202)
	ui.ornament(paw(7),Rect2(x+35,photo.end.y-218,215,205))
	line(photo.end.y+8,78,title,30,true,RUST)
	line(photo.end.y+89,138,"«"+msg+"»",25,true)
	line(photo.end.y+228,72,"День %d   ·   Снимок %d / %d" % [u.cards[id],index+1,items.size()],23,false,RUST)
	if exporting: return
	line(h-554,67,note,23,false,ui.PAPER)
	button(h-481,"Сохранить PNG",take_picture,ui.TEAL,0,22)
	button(h-481,"До и после",push.bind(PLAN130),ui.VIOLET,1)
	button(h-380,"Снимок с другом",together130.bind(i if id>=50 else maxi(0,a.last-1)))
	arrows(items.size())

func together130(i:int) -> void:
	a.seat=i+1
	push(SCENE)

func tint_node(o,rect:Rect2) -> TextureRect:
	if o[1]<100: return super.tint_node(o,rect)
	var id:int=o[1]-100
	var tex:=cut130("deco%d_" % (id/25),id%25,5,5)
	var img:TextureRect=ui.picture(tex,rect)
	img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return img

func finish_name(id:int) -> String:
	return super.finish_name(id) if id<100 else SETS[id/25-4]

func name130(id:int) -> String:
	return FURNITURE[id%25] if id<100 else GOODS[id-100]

func backdrop130(r:Rect2,paint:PackedInt32Array) -> void:
	var wall:=preload("res://room_finish.gd").new()
	wall.position=r.position
	wall.size=r.size
	wall.finish=paint.slice(a.room*4,a.room*4+4)
	ui.page.add_child(wall)
	var view:int=wall.finish[2]
	if view:
		var win:=Rect2(r.position+r.size*Vector2(0.33,0.07),r.size*Vector2(0.34,0.37))
		ui.box(ui.page,win.grow(6),Color("593021"),6,ui.HONEY)
		ui.picture(place([0,100,103,106][view]),win)
		ui.box(ui.page,Rect2(win.get_center().x-3,win.position.y,6,win.size.y),Color("633b20"))
		ui.box(ui.page,Rect2(win.position.x,win.get_center().y,win.size.x,5),Color("633b20"))
	if u.wall_art and a.room==0:
		inset(place(100+u.art[u.wall_art-1]),r.position.x+105,r.position.y+100,122)

func room130() -> void:
	if screen==PLAN130:
		var plan:Dictionary=u.plans[index]
		if not plan:
			hero("Макет %d" % index,111,"Свободное место")
			line(455,194,"Здесь можно сохранить обстановку сразу трёх комнат.",27,true)
		else:
			var name:String="До ремонта" if index==0 else "Макет %d" % index
			line(31,83,name+"   ·   День %d" % plan.day,29,true,ui.PAPER)
			for k in 2:
				var book:Dictionary=plan if k==0 else a
				var r:=Rect2(x-335+338*k,134,332,449)
				ui.picture(tile110("rooms",(a.room+1)*5+book.looks[a.room],5,4),r)
				backdrop130(r,plan.paint if k==0 else u.paint)
				for o in book.objects:
					if o[0]==a.room:
						var dim:float=[79,102,128,56][o[4]]*[0.78,0.9,1.0][book.scale[a.room]]
						var pt:=r.position+r.size*Vector2(o[2],o[3])/1000
						tint_node(o,Rect2(pt-Vector2.ONE*dim/2,Vector2.ONE*dim))
				ui.caption(ui.page,Rect2(r.position.x,587,332,59),name if k==0 else "Сейчас",24,ui.PAPER,true)
			button(666,"Вернуть все три зала" if result!=1 else "Подтвердить замену",load_plan,RUST)
		if index>0: button(770,"Запомнить обстановку" if plan.is_empty() or result==2 else "Заменить макет",save_plan)
		line(877,107,note,23,true,ui.PAPER if plan else RUST)
		arrows(4)
		return
	var room:=Rect2(x-329,33,658,h-785)
	ui.picture(room_style(),room)
	backdrop130(room,u.paint)
	for o in a.objects:
		if o[0]!=a.room: continue
		var dim:float=[158,204,256,112][o[4]]*[0.78,0.9,1.0][a.scale[a.room]]
		var pt:=room.position+room.size*Vector2(o[2],o[3])/1000
		tint_node(o,Rect2(pt-Vector2.ONE*dim/2,Vector2.ONE*dim))
	var y:=h-727
	button(y,WINGS[a.room]+" ›",next_room,ui.TEAL,0)
	button(y,"Макеты",push.bind(PLAN130),ui.VIOLET,1)
	for i in 4:
		var style:int=u.paint[4*a.room+i]
		button(y+100+i/2*96,FINISHES[i][0]+(" · "+FINISHES[i][style] if style else " ›"),paint130.bind(i),ui.TEAL,i%2,21)
	button(y+398,"Новая мебель",new_catalog,ui.VIOLET,0,22)
	button(y+398,"Расставить",push.bind(WING),ui.VIOLET,1)
	button(y+495,"Фотография",push.bind(SCENE))

func new_catalog() -> void:
	a.chosen=100
	push(WING)
	push(ITEMS,0)

func before_room() -> void:
	if not u.plans[0]: journal.save_layout(0,a,s.calendar_day)

func paint130(i:int) -> void:
	before_room()
	var j:int=4*a.room+i
	u.paint[j]=(u.paint[j]+1)%4

func load_plan() -> void:
	if result!=1:
		result=1
		note="Текущая расстановка будет заменена."
		return
	journal.restore_layout(index,a)
	note="Залы восстановлены."
	result=-1

func save_plan() -> void:
	if u.plans[index] and result!=2:
		result=2
		note="Нажмите ещё раз, чтобы заменить макет."
		return
	journal.save_layout(index,a,s.calendar_day)
	result=-1
	note="Макет сохранён."
