extends "res://sky_base.gd"

func apartment120() -> void:
	if index<0: index=z.room
	var room_name:String=ROOMS120[index]
	var outfit:String=["Льняная рубашка","Тёплый свитер","Полосатая пижама","Домашний халат"][z.outfit]
	hero(room_name,32+index,"Дом над библиотекой  ·  "+outfit)
	if z.company: inset(guest_tex(z.company-1),x+215,186,149)
	if index==0 and z.sleep: ui.ornament(paw(5),Rect2(x-222,128,201,156))
	if index==4 and z.souvenir: tint_node([0,M.JOURNEYS[z.souvenir-1][8]],Rect2(x-270,121,135,150))
	var intro:String=["За окном уже светятся фонари. Перед сном Рыжик выбирает книгу лапой.","На плите греется чайник. Приготовим что-нибудь?","Вода шумит в трубах. В зеркале постепенно исчезает комната.","Отсюда видны река, старый мост и трамвайная остановка.","Здесь можно писать по вечерам. На столе хватает места и для сувениров."][index]
	if z.company: intro=who(z.company-1)+" в гостях. "+intro
	line(440,155,note if note else intro,26,true)
	match index:
		0:
			button(604,"Почитать на ночь",push.bind(READING))
			button(701,"Рыжик рядом  ✓" if z.sleep else "Уложить Рыжика",rotate.bind("sleep",2))
		1:
			button(604,"Сделать завтрак",eat.bind(1))
			button(701,"Приготовить ужин",eat.bind(2))
		2:
			button(604,"Тёплая ванна",bathe)
			button(701,"Переодеться  ·  "+outfit,rotate.bind("outfit",4),ui.VIOLET)
		3:
			button(604,"Смотреть в окно",push.bind(LOOK))
			button(701,"Отдохнуть",push.bind(FEEL))
		4:
			button(604,"Писать книгу",push.bind(STUDIO))
			button(701,"Показать сувенир",push.bind(SOUVENIRS,0))
	button(808,"Позвать друга" if not z.company else "Проводить",visit120,ui.VIOLET,0,22)
	button(808,"Переодеться",rotate.bind("outfit",4),ui.VIOLET,1,23)
	button(912,"Кафе у окна",push.bind(BAKERY),RUST,0)
	button(912,"К питомцам",push.bind(ANIMALS),RUST,1)
	button(h-247,"‹ "+ROOMS120[posmod(index-1,5)],move120.bind(-1),ui.TEAL,0,22)
	button(h-247,ROOMS120[(index+1)%5]+" ›",move120.bind(1),ui.TEAL,1,22)

func move120(k:int) -> void:
	z.room=posmod(index+k,5)
	switch_to(ATTIC,z.room)
	if s.effects: ui.sound.steps.play()

func eat(k:int) -> void:
	z.meal=k
	note=("Готовы тосты с мёдом и какао." if k==1 else "Из духовки пахнет пирогом с грибами.")+(" Стол накрыт на двоих." if z.company else " Рыжик греется на подоконнике.")
	if s.effects: ui.sound.pour.play()

func bathe() -> void:
	z.wash=1
	z.outfit=3
	note="В ванной пахнет лавандой. Свежий халат согрелся на батарее."
	if s.effects: ui.sound.pour.play()

func visit120() -> void:
	if z.company:
		z.company=0
		note="У двери слышно тихое «Спасибо за вечер!»"
	else: push(COMPANY,0)

func person_day(i:int) -> Array:
	if i<15: return M.DAYS120[i]
	return [H.MOONLIGHT[i-15][1],M.NIGHT120[i-15][0],M.NIGHT120[i-15][1]]

func chat120() -> void:
	index=maxi(index,0)
	var i:=index
	var info:=person_day(i)
	var friend:int=z.pal[i]-1
	var person:String=who(i)
	var memories:String="Любимое место · "+SPOTS[z.spot[i]]
	hero(person,[6,32,11,35,37][z.spot[i]],memories)
	inset(guest_tex(i),x if friend<0 else x-115,164,218)
	animate(ui.page.get_child(-1),0)
	if friend>=0: inset(guest_tex(friend),x+121,167,196)
	if screen in [MEET,COMPANY]:
		line(460,171,info[0],28,true)
		if screen==COMPANY: button(716,"Пригласить домой",take_home)
		elif i!=partner: button(716,"Познакомить  ·  "+who(partner),meet120)
		else: line(711,89,"Выберите другого читателя",26)
	elif result==1:
		line(450,224,info[1],28,true)
		button(713,"Расскажите ещё",response120.bind(0))
		button(818,"Посидим вместе",response120.bind(1),ui.VIOLET)
	else:
		var old:String=info[0]
		if a.choices[i] in [1,2]:
			var title:String=H.PEOPLE[i][a.choices[i]+1] if i<15 else V.BOOKS[10+2*(i-15)+a.choices[i]-1][0]
			old="Спасибо за «%s». " % title+old
		if z.reply[i]: old+=[" Помню, вы хотели узнать продолжение."," В прошлый раз мы так уютно молчали."][z.reply[i]-1]
		line(438,159,note if note else old,24,true)
		button(618,"Как прошёл день?",set.bind("result",1))
		button(716,"Познакомить",choose_pal,ui.VIOLET,0,22)
		button(716,"Заказать в кафе",push.bind(SERVE,i),ui.VIOLET,1,22)
		if friend>=0: button(815,"Беседа  ·  "+who(friend),pair_chat,RUST)
		else: button(815,"Пойти в гости",take_home)
		if z.token[i]: line(912,77,"Подарок  ·  "+info[2],24,true,RUST)
	arrows(35)

func response120(j:int) -> void:
	var gift:int=z.token[index]
	model.talk_to(index,j)
	result=-1
	note="Знаете, я всё утро жду нашей встречи. Завтра принесу ещё одну историю." if not j else "Хорошо. Нам с вами даже молчать интересно."
	if z.token[index] and not gift: note+=" Кстати, это вам!"

func take_home() -> void:
	z.company=index+1
	if screen==COMPANY: back()
	else: push(ATTIC,3)
	note=who(z.company-1)+" здесь. Поставим чайник?"

func choose_pal() -> void:
	partner=index
	push(MEET,(index+1)%35)

func meet120() -> void:
	model.introduce(partner,index)
	back()
	pair_chat()

func pair_chat() -> void:
	var other:int=z.pal[index]-1
	speaking=(speaking+1)%3
	note=[who(other)+" делится любимой книгой. В ответ звучит тихое «Я тоже люблю эту главу».","«Сначала надо прочесть финал!» — «Как можно? Тогда пропадёт вся загадка!» Рыжик садится на последнюю страницу.",who(index)+" и "+who(other)+" теперь встречаются каждую неделю. Сегодня они принесли вторую чашку и вам."][speaking]

func pets120() -> void:
	if index<0: index=z.favorite
	var i:=index
	var playrect:=Rect2(x-minf(ui.size.x/2,485),24,minf(ui.size.x,970),h-670)
	ui.picture(place(32+z.room),playrect)
	var b:=scene(playrect,false)
	b.bed=z.bed[i]
	b.toy=z.toybox[i]
	b.cloak=z.toy
	b.change=z.play[i]*7%32
	b.companions=[pet_tex(i if i<6 else 0),pet_tex((i+1)%6 if i<6 else 2)]
	ui.touch(ui.page,playrect,"Поиграть вместе",play120)
	var y:=h-642
	line(y,62,petname(i)+"  ·  "+ROOMS120[z.room],33,true,ui.HONEY)
	line(y+64,93,note if note else M.QUIRKS[i],25,false,ui.PAPER)
	button(y+163,"Игрушка · "+["Нет","Мяч","Перо","Бант"][b.toy],shift_item.bind("toybox",i,4),ui.TEAL,0,21)
	button(y+163,"Лежанка · "+str(b.bed),shift_item.bind("bed",i,4),ui.TEAL,1,22)
	button(y+260,"Ошейник · "+("вкл" if z.toy else "выкл"),rotate.bind("toy",2),ui.VIOLET,0,22)
	button(y+260,"В другую комнату",rotate.bind("room",5),ui.VIOLET,1,21)
	arrows(7)

func play120() -> void:
	z.favorite=index
	z.play[index]=mini(99,z.play[index]+1)
	if index<6: a.pet[index]=mini(20,a.pet[index]+1)
	note=["Рыжик смахнул закладку. Вся компания отправилась её искать.","Клубок под шкафом! Понадобилась целая спасательная команда.","Нашлась коробка. Кажется, теперь это новый дом.","Друзья засыпают бок о бок."][randi_range(0,3)]
	if s.effects: ui.sound.pet()

func menu120() -> void:
	if index<0: index=(s.season%4)*10
	var season:int=index/10
	var count:int=40-z.dishes.count(0)
	hero(M.DISHES[index],38 if index<5 else 37,"Кафе у окна  ·  Рецепты %d / 40" % count)
	line(440,75,["Весна","Лето","Осень","Зима"][season]+"  ·  %d / 10" % (index%10+1),28,true)
	line(522,92,M.BASES[index/5]+"  +  "+M.FLAVORS[index%5],26)
	button(635,"Готовить",push.bind(RECIPE,index))
	button(733,"Следующий сезон",cycle.bind(10,40),ui.VIOLET,0,21)
	button(733,"Столик · %d" % (z.cloth+1),rotate.bind("cloth",5),ui.VIOLET,1,23)
	button(831,"Принять заказ",push.bind(SERVE,s.calendar_day%35),RUST)
	if z.plate: line(927,64,"Готово  ·  "+M.DISHES[z.plate-1],24,true)
	arrows(40)

func recipe120() -> void:
	var pastry:=index>=25
	hero(M.DISHES[index],37,"Шаг %d из 3" % mini(progress+1,3))
	if progress<2:
		var target_id:=index/5 if progress==0 else index%5
		var products:Array=M.BASES if progress==0 else M.FLAVORS
		line(456,114,("Выберите основу" if progress==0 else "Добавьте вкус")+"  ·  "+products[target_id],28,true)
		for j in 3:
			var id:=posmod(target_id+j-((index+progress+1)%3),products.size())
			button(591+98*j,products[id],choose_ingredient.bind(id==target_id))
		line(907,92,note,24,true,RUST)
	elif progress==2:
		line(458,152,"Начинка готова. Сформируйте тесто и поставьте противень в духовку." if pastry else "Аромат уже чувствуется у входа. Осталось разлить по чашкам.",26,true)
		button(662,"Испечь" if pastry else "Подать напиток",finish_dish)
		if index<5: button(769,"Рисовать на пенке",push.bind(FOAM,index),ui.VIOLET)
	else:
		line(464,138,"Заказ готов!" if pastry else "Чашка на подносе.",30,true)
		table_item()
		if trail and trail[-1][0]==SERVE: button(882,"Вернуться к гостю",back)
		elif order_for_dish(index)>=0: button(882,"Найти гостя",push.bind(SERVE,order_for_dish(index)))
		else: button(882,"Оставить на витрине",back)

func choose_ingredient(ok:bool) -> void:
	if ok:
		progress+=1
		note=""
		if s.effects: ui.sound.pour.play()
	else: note="Посмотрим ещё раз в рецепт."

var latte_ink:=PackedVector2Array()

func finish_dish() -> void:
	latte_ink=PackedVector2Array()
	if screen==FOAM:
		latte_ink=scene120.ink.duplicate()
		back()
	z.dishes[index]=mini(99,z.dishes[index]+1)
	z.plate=index+1
	progress=3
	if s.effects: ui.sound.bell.play()

func latte120() -> void:
	hero("Латте-арт",38,"Рисуйте пальцем на пенке")
	var b:=View120.new()
	b.sketch=true
	b.position=Vector2(x-166,460)
	b.size=Vector2(332,332)
	ui.page.add_child(b)
	scene120=b
	button(837,"Стереть",clear_art,ui.VIOLET,0)
	button(837,"Подать",finish_dish,ui.TEAL,1)

func clear_art() -> void:
	scene120.ink.clear()
	scene120.queue_redraw()

func input(event:InputEvent) -> void:
	if screen!=FOAM:
		super.input(event)
		return
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT and is_instance_valid(scene120):
		var pt:Vector2=event.position-scene120.position
		if pt.distance_to(scene120.size/2)<126 and scene120.ink.size()<1500:
			scene120.ink.append(pt)
			scene120.queue_redraw()

func dish_for(i:int) -> int:
	return (i*7+s.calendar_day+z.orders[i])%40

func order_for_dish(id:int) -> int:
	for i in 35:
		if dish_for(i)==id: return i
	return -1

func table_item() -> void:
	var c:Color=[Color("94493b"),Color("364d57"),Color("3e6240"),Color("76455c"),Color("8b6a36")][z.cloth]
	ui.box(ui.page,Rect2(x-252,625,504,225),c,43,ui.HONEY,4)
	if not latte_ink.is_empty():
		var cup:=View120.new()
		cup.sketch=true
		cup.ink=latte_ink
		cup.size=Vector2(332,332)
		cup.scale=Vector2.ONE*0.44
		cup.position=Vector2(x-73,636)
		ui.page.add_child(cup)
	else: ui.picture(place(38 if z.plate<=5 else 37),Rect2(x-85,646,170,134))
	line(782,63,M.DISHES[z.plate-1],25,true,ui.PAPER)

func serve120() -> void:
	index=maxi(index,0)
	var id:=dish_for(index)
	var b:int=posmod(index*3+id,10)
	hero(who(index),37,"Заказ · "+M.DISHES[id])
	inset(guest_tex(index),x,161,205)
	if result==1:
		line(462,243,note,28,true)
	else:
		line(438,157,"Хочу «%s». И книгу, пожалуйста. Мне сегодня хочется %s." % [M.DISHES[id],["поспать","загадок","стихов","к морю","волшебства","отдохнуть","расследований","поэзии","дневников","в лес"][b]],25,true)
		if z.plate!=id+1: button(664,"Приготовить заказ",push.bind(RECIPE,id))
		else:
			for j in 2:
				var k:=b if j==index%2 else (b+3)%10
				button(631+j*99,V.BOOKS[k][0],serve_book.bind(k==b))
			line(852,99,note,24,true,RUST)
	arrows(35)

func serve_book(ok:bool) -> void:
	if not ok:
		note="А можно другую книгу? Заказ подождёт."
		return
	z.orders[index]=mini(99,z.orders[index]+1)
	z.plate=0
	model.talk_to(index,1)
	a.seat=index+1
	result=1
	note="Именно то, что нужно. " + who(index)+" открывает книгу и устраивается поудобнее."
