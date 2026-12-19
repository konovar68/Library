extends "res://sky_letters.gd"

func draw(game) -> void:
	ui=game
	s=game.story
	d=s.district
	a=s.harbor.f
	model=s.skyline
	z=model.f
	if screen<EVENING:
		super.draw(game)
		return
	x=ui.size.x/2
	h=ui.size.y
	motion=not s.festival.f.still and s.legacy.options[1] and s.world.quality and not s.world.battery
	cloud.clear()
	banner=null
	if screen not in [LOOK,STAY]:
		ui.picture(preload("res://assets/live_hall.png"),Rect2(Vector2.ZERO,ui.size))
		ui.box(ui.page,Rect2(Vector2.ZERO,ui.size),[Color("#211726df"),Color("#0c1e39dd"),Color("#172919df")][z.theme])
	match screen:
		EVENING: map120()
		FEEL: feeling()
		LOOK,STAY: window120()
		ATTIC: apartment120()
		CHAT,COMPANY,MEET: chat120()
		ANIMALS: pets120()
		BAKERY: menu120()
		RECIPE: recipe120()
		SERVE: serve120()
		FOAM: latte120()
		STUDIO: studio120()
		DRAFT: chapter120()
		EDIT120: text120()
		LIBRARY120: bookshelf120()
		SIGN120: sign120()
		POSTCARD: read_chapter()
		HOLIDAYS: holiday120()
		TRAVEL,SOUVENIRS: travel120()
		TRIP120: trip_book()
		LETTERBOX: post120()
		STARLIGHT: starlight()
		SKY: skies()
		TALE120: magic_volume()
		STAR_GOAL: goal()
		OUTCOME: outcomes()
		GALLERY120: gallery120()
		SETUP120: settings120()
	if folded: return
	if is_instance_valid(banner):
		var rise:=minf(maxf(0,h-1280)*0.82,418)
		banner.size.y+=rise
		for node in ui.page.get_children():
			if not node is Control or node==banner or node.position.y<10: continue
			if node.position.y>=h-290 and screen in [ATTIC,COMPANY,MEET,CHAT,BAKERY,SERVE,LIBRARY120,POSTCARD,HOLIDAYS,TRAVEL,SOUVENIRS,LETTERBOX,TALE120,GALLERY120]: continue
			if node.position.y==418: node.size.y-=rise
			if screen==POSTCARD and node.position.y==465: node.size.y-=rise
			node.position.y+=rise*(0.5 if node.position.y<297 else 1.0)
	button(h-138,"Назад",back,ui.VIOLET)

func starlight() -> void:
	var n:int=z.seals
	if n==75:
		if z.final: outcomes()
		else: goal()
		return
	var i:=n/3
	var k:=n%3
	var chapter:=2*i+int(k==2)+1
	var t:Array=S.TALE[i]
	var clue:Array=S.SEALS[n]
	hero(t[3 if k==2 else 0],41+i%8,"Глава %d / 50   ·   Загадка %d / 75" % [chapter,n+1])
	inset(place(57+t[1]),x+205,170,187)
	ui.touch(ui.page,Rect2(x-335,40,663,239),"Звёздный атлас",push.bind(SKY))
	line(430,48,S.PEOPLE[t[1]]+"   ·   Звёзды %d / 25" % i,24,true,RUST)
	var pre:String=""
	if i and k==0: pre=S.TALE[i-1][4+z.stars[i-1]]+"  ·  "
	line(480,167,pre+t[4 if k==2 else 2],25)
	if k==2 and result<0:
		line(654,82,"Как сохраним воспоминание?",25,true)
		for j in 2: button(748+100*j,t[5+j],set.bind("result",j),ui.TEAL if j==0 else ui.VIOLET)
		button(949,"Звёздный атлас",push.bind(SKY),RUST)
	else:
		line(648,125,clue[0],24,true)
		for j in 3:
			var id:=(j+((n+7)*19+i*2+5)%11)%3
			button(776+j*94,clue[id+1],answer120.bind(id))
		line(1053,49,note,22,true,RUST)

func answer120(id:int) -> void:
	if id:
		note="Попробуем ещё раз. Звёзды подождут."
		return
	if z.seals%3==2 and result<0: return
	model.solve(true,maxi(0,result))
	result=-1
	note=""
	if s.effects: ui.sound.bell.play()

func skies() -> void:
	var stars:int=z.seals/3
	var r:=Rect2(x-328,42,656,h-727)
	ui.box(ui.page,r,Color("#1a1b37"),26,ui.HONEY,3)
	var b:=View120.new()
	b.night_sky=true
	b.stars=stars
	b.live=motion
	b.size=r.size
	b.position=r.position
	ui.page.add_child(b)
	line(50,76,"Звёздный атлас",35,true,ui.PAPER)
	var y:=h-676
	line(y,74,"Звёзды %d / 25   ·   Книги %d / 30" % [stars,z.books.count(1)],26,true,ui.HONEY)
	button(y+98,"Когда погаснут звёзды",push.bind(STARLIGHT))
	button(y+196,"Волшебные книги",push.bind(TALE120,z.volume),ui.VIOLET)
	button(y+294,"Финалы  ·  %d / 10" % s.harbor.bits(z.ends),push.bind(GALLERY120,0))
	if z.secret: button(y+392,"История Рыжика",push.bind(STAR_GOAL),RUST)
	elif stars==25 and z.seen.count(1)>=5: button(y+392,"За последней страницей",secret120,RUST)
	else: line(y+394,115,"Верните все звёзды и прочитайте пять волшебных книг, чтобы узнать историю Рыжика.",25,false,ui.PAPER)

func secret120() -> void:
	z.secret=1
	push(STAR_GOAL)

func magic_volume() -> void:
	index=maxi(index,0)
	var book:Array=S.BOOKS[index]
	hero(book[0],41+index%8,"Волшебные книги  ·  %d / 30" % (index+1))
	if z.books[index]:
		inset(place(57+S.TALE[index%25][1]),x,170,214)
		line(456,325,book[1],28,true)
		button(834,"Прочитано  ✓" if z.seen[index] else "Сохранить в памяти",remember120)
	else:
		line(462,261,"Эту книгу хранит звезда № %d. Решите её три загадки в истории «Когда погаснут звёзды»." % (index%25+1),26,true)
		button(780,"К истории",push.bind(STARLIGHT))
	arrows(30)

func remember120() -> void:
	z.volume=index
	z.seen[index]=1

func goal() -> void:
	if screen==STAR_GOAL:
		hero("Первая страница Рыжика",72,"Секрет звёздного атласа")
		line(446,416,"Юна росла при маяке. Пока мама была на вахте, она рисовала на полях котёнка. Однажды шторм смыл буквы. Котёнок соскочил с листа, собрал в корзинку пустые страницы и отправился за концом рассказа. На пороге нашей библиотеки он оставил первую букву нового слова. Это была буква «Д». Дом.",26,true)
		button(902,"Финал Рыжика",ginger_end)
		return
	if result<0:
		hero("Последняя страница",71,"Все 25 звёзд вернулись")
		var n:int=z.stars.count(1)
		line(447,164,"В памяти осталось %d решений в пользу первого пути и %d в пользу второго. Кому доверим небо?" % [n,25-n],26,true)
		for i in 3: button(626+i*96,["Горожанам","Путешественникам","Мечтателям"][i],set.bind("result",i))
		button(926,"Заглянуть в атлас",push.bind(SKY),ui.VIOLET)
	else:
		hero("Как запомним эту ночь?",72,"Выбор последней страницы")
		line(450,164,["В городе зажглись все окна.","На вокзале подали поезд.","В обсерватории зашуршали страницы."][result],27,true)
		for j in 3: button(642+98*j,S.ENDINGS[result*3+j][0],model.finish.bind(result*3+j))
		button(940,"Другой путь",set.bind("result",-1),ui.VIOLET)

func ginger_end() -> void:
	model.finish(9)
	if z.final==10: switch_to(OUTCOME)

func outcomes() -> void:
	var f:Array=S.ENDINGS[z.final-1]
	hero(f[0],72 if z.final==10 else 41+z.final%8,"Когда погаснут звёзды  ·  Финал %d / 10" % z.final)
	line(450,267,f[1],29,true)
	button(748,"Звёздный атлас",push.bind(SKY))
	button(849,"Все финалы",push.bind(GALLERY120,z.final-1),ui.VIOLET)
	button(950,"Другой финал",reset_end,RUST)

func reset_end() -> void:
	z.final=0
	switch_to(STARLIGHT)

func gallery120() -> void:
	var open:bool=bool(z.ends&(1<<index))
	hero(S.ENDINGS[index][0] if open else "Ещё одна история",index+41,"Финалы · %d / 10" % (index+1))
	line(475,293,S.ENDINGS[index][1] if open else ("В атласе откройте историю Рыжика." if index==9 else "На последней странице выберите «%s», затем «%s»." % [["Горожанам","Путешественникам","Мечтателям"][index/3],S.ENDINGS[index][0]]),27,true)
	arrows(10)
