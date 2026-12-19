extends "res://year_base.gd"

func draw(game) -> void:
	ui=game
	s=ui.story
	d=s.district
	v=s.festival
	a=v.f
	x=ui.size.x/2
	h=ui.size.y
	motion=not a.still and s.legacy.options[1] and s.world.quality and not s.world.battery
	ui.picture(preload("res://assets/live_hall.png"),Rect2(Vector2.ZERO,ui.size))
	ui.box(ui.page,Rect2(Vector2.ZERO,ui.size),Color("#231729cc"))
	if not exporting and not (screen==PARTY and a.ending): button(h-138,"Назад",back,ui.VIOLET)
	match screen:
		LIB,CITY,STORIES,ME: front()
		RETURNS: remember()
		FAMILY: family_book()
		ROOMS: wings()
		DESIGN: design_room()
		BOOK: collection()
		REVIEW: trace()
		PAWS: shelves()
		HOUSE: kitten_home()
		WORLDS: travel()
		CAMPAIGN: keeper()
		END: conclusion()
		AUTHOR: write_tale()
		INPUT: input_page()
		READ: meet_hero()
		ALBUM: bookshelf()
		PARTY: feast()
		MEMORY: memories()
		RESET: start_again()
		PHOTO100: studio()
		OPTIONS: access_options()

	if not exporting: fit_height()

# Use extra height for the scene, without changing the tap targets at the foot.
func fit_height() -> void:
	if screen<=ME or screen==PHOTO100 or (screen==PARTY and a.ending): return
	var extra_y:=maxf(0,h-1280)
	if screen==PAWS and a.level<20:
		for node in ui.page.get_children():
			if node is Control and node.position.y>=220 and node.position.y<h-290:
				node.position.y+=extra_y*0.52
		return
	if not is_instance_valid(banner) or banner.get_parent()!=ui.page: return
	var rise:=minf(extra_y*0.72,370)
	banner.size.y+=rise
	for node in ui.page.get_children():
		if not node is Control or node==banner or node.position.y<10 or node.position.y>=h-290: continue
		if node.position.y==418: node.size.y-=rise
		node.position.y+=rise*(0.5 if node.position.y<297 else 1.0)

func shelves() -> void:
	var level:int=a.level
	if level==20:
		hero("Хозяин полок",11,"20 из 20")
		line(463,184,"Каждый книжный дух вернулся домой. В домике Рыжика теперь есть все игрушки и ошейники.")
		button(713,"Домик Рыжика",push.bind(HOUSE))
		return
	line(29,63,"Прыжки Рыжика  ·  %d / 20" % (level+1),32,true,ui.PAPER)
	line(94,103,"Коснитесь соседней полки или прыгните через одну по прямой. Соберите ключ, мышь и духа. Затем к двери!",24,false,ui.PAPER)
	var grid:=v.board(level)
	var names:={".":"","#":"Книги","A":"Ход","B":"Ход","*":"Ключ","M":"Мышь","F":"Дух","D":"Дверь"}
	for j in 25:
		var r:=Rect2(x-318+j%5*128,223+j/5*128,122,122)
		var token:String=grid[j]
		var bit:=["*","M","F"].find(token)
		if bit>=0 and a.marks&(1<<bit): token="."
		var ok:=v.can_jump(j)
		ui.box(ui.page,r,Color("#30625a") if ok else Color("#422937"),16,ui.HONEY if ok else Color("#805344"),4)
		if j==a.cat: ui.ornament(cat_pose(8),r.grow(-4))
		elif token=="#": ui.ornament(StageArt.item(96+j%8),r.grow(-4))
		elif token!=".":
			var icon:=Rect2(r.position+Vector2(27,8),Vector2(68,68))
			if token=="F": ui.picture(cast(0),icon)
			else: ui.page.add_child(preload("res://shelf_icon.gd").new(token,icon))
			ui.caption(ui.page,Rect2(r.position.x,r.position.y+75,122,42),names[token],22,ui.PAPER,true)
		if ok: ui.touch(ui.page,r,"Прыжок "+str(j),move_cat.bind(j))
	var missing:=PackedStringArray()
	for i in 3:
		if not a.marks&(1<<i): missing.append(["ключ","мышь","дух"][i])
	line(878,68,"Ищем · "+", ".join(missing) if missing.size() else "Дверь открыта!",26,true,ui.HONEY)
	line(946,75,note if note else ("Ход переносит на другую полку." if level>=4 else "Подсвечены доступные полки."),22,false,ui.PAPER)
	button(h-249,"Домик Рыжика",push.bind(HOUSE))

func move_cat(p:int) -> void:
	note=v.jump(p)
	if s.effects: ui.sound.pet()

func kitten_home() -> void:
	index=maxi(index,0)
	hero("Домик Рыжика",11,"Комнаты пройдены  ·  %d / 20" % a.level)
	var count:=mini(6,1+int(a.level)/4)
	line(443,68,["Потягивается","Умывается","Ловит солнечного зайчика","Спит на книге"][index],28,true)
	ui.ornament(StageArt.item(64+a.house),Rect2(x-159,508,318,247))
	var kitten=ui.picture(cat_pose(index*4),Rect2(x-121,506,242,212))
	kitten.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if motion:
		var loop=kitten.create_tween().set_loops()
		for j in [1,2,3,2,1,0]:
			loop.tween_interval(0.39 if j else 1.8)
			loop.tween_callback(kitten.set.bind("texture",cat_pose(index*4+j)))
	var colors:=[Color("#1a6752"),Color("#994036"),Color("#446592"),Color("#76486d"),Color("#ae762c"),Color("#234050")]
	ui.box(ui.page,Rect2(x-274,600,115,38),colors[a.collar],15,ui.HONEY,3)
	ui.box(ui.page,Rect2(x-233,621,35,35),ui.HONEY,18)
	ui.box(ui.page,Rect2(x-221,633,11,13),DARK,5)
	ui.ornament(StageArt.item(56+a.toy),Rect2(x+156,557,120,125))
	button(771,"Ошейник · %d/%d" % [a.collar+1,count],wear.bind("collar",count),colors[a.collar],0,22)
	button(771,"Игрушка · %d/%d" % [a.toy+1,count],wear.bind("toy",count),ui.TEAL,1,22)
	button(872,"Кресло",wear.bind("house",mini(5,count)),ui.VIOLET,0)
	button(872,"Другая поза",cycle.bind(1,4),ui.VIOLET,1)
	line(962,57,"Новые вещи каждые четыре комнаты" if a.level<20 else "Коллекция собрана",22,true)
	button(h-269,"Прыжки Рыжика",push.bind(PAWS))

func wear(key:String,n:int) -> void:
	a[key]=(a[key]+1)%n
	if s.effects and screen==HOUSE: ui.sound.pet()

func travel() -> void:
	index=maxi(0,index)
	var w:Array=T.WORLDS[index]
	var j:int=a.worlds[index]
	hero(w[0],5+index,"%s  ·  %s  ·  %d/3" % [w[1],w[2],j])
	inset(cast(10+index),x-194,173,201)
	if j==3:
		ui.ornament(StageArt.item(80+index),Rect2(x-141,444,282,260))
		line(711,130,"История спасена! Ваш подарок в разделе «Диковинки».",26,true)
		button(854,"Расставить мебель",decorate_reward)
	else: question(w[j+3],index*5+j,0)
	arrows(6)

func decorate_reward() -> void:
	decorate()
	ui.heritage.group=10
	ui.heritage.chosen=80+index

func question(q:Array,id:int,offset:int) -> void:
	line(446+offset,136,q[0],26,true)
	var turn_id:=(id*7+id/3+1)%3
	for i in 3:
		var choice:=(i+turn_id)%3
		button(592+offset+i*95,q[choice+1],answer_lock.bind(choice),ui.VIOLET if i==1 else ui.TEAL)
	line(879+offset,87,note,23,true,RUST)

func answer_lock(choice:int) -> void:
	if choice:
		note="Пока не получилось. Попробуем ещё?"
		return
	if screen==CAMPAIGN: a.chapter+=1
	else: a.worlds[index]+=1
	note=""
	if s.effects: ui.sound.pages.play()

func keeper() -> void:
	if a.chapter==35:
		conclusion()
		return
	var key:=K.leaf(a.chapter)
	var leaf:Array=K.LEAVES[key.x]
	var who:=key.x/3
	hero(leaf[0],12 if who==0 else (14 if who<5 else 13),"Глава %d / 30  ·  %s  ·  %d / 35" % [key.x+1,K.GUIDE[who],a.chapter+1])
	inset(cast(who),x-206,162,210)
	if not a.chapter:
		ui.box(ui.page,Rect2(x-65,202,372,70),DARK,16)
		ui.caption(ui.page,Rect2(x-60,202,362,70),s.world.library if s.world.library else "Между полок",25,ui.HONEY,true)
	line(427,149,leaf[1],25)
	question(leaf[key.y],a.chapter,130)
	if v.past(s) and not note:
		var echoes:=["Старый ключ","Карта миров","Запись летописца","Домашнее письмо","Наследие","Чернильная башня"]
		var flags:=[s.mystery.endings,s.world.endings,s.era.ends,s.hearth.ends,s.legacy.ends,d.state.endings]
		for j in 6:
			var k:=(j+who)%6
			if flags[k]:
				line(1010,76,echoes[k]+" · "+["первая","вторая","третья"][(3-(a.chapter*7+int(a.chapter)/3+1)%3)%3]+" строка",22,true,RUST)
				break

func conclusion() -> void:
	if not a.ending:
		hero("Хранитель последней библиотеки",13,"Последняя страница  ·  Выберите судьбу зала")
		for j in 6:
			button(455+j/2*98,("✓ " if a.ends&(1<<j) else "")+K.FINALS[j][0],v.finish.bind(j,s),ui.TEAL if j%2==0 else ui.VIOLET,j%2,22)
		if v.secret(s): button(771,K.FINALS[6][0],v.finish.bind(6,s),RUST)
		else:
			line(762,211,"Седьмая тропа\nМиры %d/6  ·  Рыжик %d/20\nНовые встречи %d/8\nФинал прошлой кампании %d/1" % [a.worlds.count(3),a.level,mini(8,v.visits()),mini(1,v.past(s))],25,true)
		line(977,82,"После финала можно продолжать играть.",23)
		return
	var end:Array=K.FINALS[a.ending-1]
	hero(end[0],15,"Хранитель последней библиотеки")
	line(470,245,end[1],29,true)
	button(756,"Праздник тысячи историй",push.bind(PARTY))
	button(860,"Открыть другой финал",another_end,ui.VIOLET)

func another_end() -> void:
	a.ending=0

const FIELDS=["Герой","Характер","Обложка","Сюжет","Финал","Название"]
const PARTS=[["Кот","Ворон","Лисёнок"],["храбрый","любопытный","застенчивый"],["Полночь","Сад","Золото"],["Тайная дверь","Письмо","Пропала луна"],["Домой","К звёздам","В гости"],["Ключ от лета","Последний снег","Вечер чудес"]]
func title_of(id:int,label:String) -> String:
	return label if label else PARTS[5][id/243]

func write_tale() -> void:
	hero(title_of(a.draft,a.title),[13,3,0][v.field(2)],"Моя сказка  ·  Коснитесь строки для выбора")
	inset(extra(8+v.field(2)),x+224,157,191)
	for j in 6:
		button(442+j/2*93,FIELDS[j]+"\n"+PARTS[j][v.field(j)],change_part.bind(j),ui.VIOLET if j%2 else ui.TEAL,j%2,22)
	button(731,"Своё название",edit_text.bind(0),RUST,0,23)
	button(731,"Ввести код",edit_text.bind(1),RUST,1,23)
	button(827,"Издать сказку",publish_tale)
	button(922,"Мои книги",push.bind(ALBUM,0),ui.VIOLET,0)
	button(922,"Поделиться",share_book,ui.VIOLET,1)
	line(1014,77,note if note else "На полке · %d / 24" % a.books.size(),22)

func change_part(j:int) -> void:
	v.change(j)
	if j==5: a.title=""
	note=""

func publish_tale() -> void:
	if a.books.size()>=24:
		note="Полка заполнена. Код всё ещё можно передать."
		return
	v.publish()
	push(READ)

func share_book() -> void:
	if ui.browser: ui.browser.api.codes(ui.localize("Код сказки"),v.code())
	else:
		DisplayServer.clipboard_set(v.code())
		note="Код скопирован"

func edit_text(kind:int) -> void:
	if ui.browser: ui.browser.ask(ui.localize(["Название сказки","Код сказки"][kind]),accept_text.bind(kind))
	else: push(INPUT,kind)

func accept_text(value:String,kind:int) -> void:
	if not kind:
		a.title=value.strip_edges().replace("\n"," ").left(32)
		note="Название сохранено"
	else: note="Сказка открыта" if v.import_book(value) else "Проверьте код сказки"

func input_page() -> void:
	hero("Моя сказка",2,"Код сказки" if index else "Название сказки")
	field_box=LineEdit.new()
	field_box.max_length=256 if index else 32
	field_box.text="" if index else a.title
	field_box.add_theme_font_size_override("font_size",26)
	ui.page.add_child(field_box)
	field_box.position=Vector2(x-295,471)
	field_box.size=Vector2(590,86)
	button(581,"Готово",apply_field,ui.TEAL,0)
	button(581,"Вставить",paste,ui.VIOLET,1)

func paste() -> void:
	field_box.text=DisplayServer.clipboard_get().left(field_box.max_length)

func apply_field() -> void:
	var kind:=index
	back()
	accept_text(field_box.text,kind)

func bookshelf() -> void:
	if a.books.is_empty():
		hero("Мои книги",2,"На этой полке будут ваши сказки")
		button(657,"Написать сказку",back)
		return
	var id:int=a.books[index]
	hero(title_of(id,a.titles[index]),[13,3,0][id/9%3],"Книга %d / %d" % [index+1,a.books.size()])
	line(446,252,story_text(id))
	button(737,"Продолжение",sequel.bind(id,a.titles[index]))
	button(838,"Пригласить героя",invite_hero.bind(id),ui.VIOLET)
	arrows(a.books.size())

func invite_hero(id:int) -> void:
	a.visitor=id+1
	push(READ)

func sequel(id:int,label:String) -> void:
	a.title=title_of(id,label).left(27)+" · II"
	a.draft=id
	v.change(3)
	switch_to(AUTHOR)

func story_text(id:int) -> String:
	return PARTS[0][id%3]+" "+PARTS[1][id/3%3]+[". Однажды за шкафом он заметил дверь. На ней висела табличка «Вход для потерявшихся». Он повернул ключ.",". В его почтовом ящике лежало письмо. «Жду тебя там, где кончается город». Он отправился в путь.",". Вечером луна не взошла. Он искал её всю ночь и наконец вытащил из пруда."][id/27%3]+[" Утром он вернулся домой. На крыльце уже ждали друзья."," Над головой загорелась дорожка. Он осторожно ступил на первую звезду."," А потом он пришёл к нам в библиотеку и попросил почитать вслух."][id/81%3]

func meet_hero() -> void:
	var id:int=maxi(0,a.visitor-1)
	hero(PARTS[0][id%3],2,"Из вашей сказки  ·  У стойки")
	if id%3: inset(cast(2 if id%3==1 else 8),x,161,231)
	else: ui.ornament(cat_pose(0),Rect2(x-135,42,270,244))
	line(441,291,story_text(id),26)
	line(743,142,["Антон просит продолжение. А что стало с друзьями?","Лиза рисует на полях звёздную тропу.","Маргарита предлагает прочитать сказку со сцены."][id/81%3],25,true,RUST)
	button(909,"Угостить героя чаем",send_home)

func send_home() -> void:
	a.visitor=0
	back()

func feast() -> void:
	if not a.ending:
		hero("Праздник тысячи историй",15,"Приглашение от Рыжика")
		line(464,218,"Чтобы собрать друзей под звёздным куполом, завершите историю «Хранитель последней библиотеки». Решено загадок · %d / 35" % a.chapter)
		button(738,"К последней библиотеке",push.bind(CAMPAIGN))
		if a.album.size(): button(849,"Книга памяти",push.bind(MEMORY))
		return
	ui.picture(load("res://assets/ball100.png"),Rect2(Vector2.ZERO,ui.size))
	ui.box(ui.page,Rect2(x-334,46,668,147),Color("#301b28ee"),28,ui.HONEY,4)
	line(59,67,"Праздник тысячи историй",34,true,ui.PAPER)
	line(123,57,s.world.library if s.world.library else "Между полок",28,true,ui.HONEY)
	ui.box(ui.page,Rect2(x-334,h-642,668,620),Color("#301b28ee"),30,ui.HONEY,4)
	var guests:=d.helped()
	var ids:=[]
	for i in 8:
		if guests&(1<<i): ids.append(i)
	for k in ids.size():
		var w:=mini(110,560/maxi(1,ids.size()))
		var i:int=ids[k]
		var r:=Rect2(x+(k-ids.size()/2.0)*w,h-610,w-4,w-4)
		ui.picture(art(ui,i),r)
		ui.touch(ui.page,r,D.NAMES[i],set.bind("index",i))
	var text:="Рыжик принёс вам ключ. Теперь вы — Хранитель библиотеки. Спасибо, что у каждой истории нашёлся слушатель."
	if index>=0: text=D.NAMES[index]+"  ·  "+d.recall(index,d.visits(index)-1)
	elif ids.size(): text+=" Коснитесь портрета."
	line(h-492,147,text,25,true,ui.PAPER)
	button(h-329,"Открыть книгу памяти" if a.party else "Зажечь тысячу огней",light_party)
	if a.party: button(h-232,"Начать новую историю",push.bind(RESET),RUST)
	else: button(h-232,"Ещё один вечер",back,ui.VIOLET)
	button(h-135,"Продолжить игру",leave_party,ui.VIOLET)

func leave_party() -> void:
	opened=false
	trail.clear()

func light_party() -> void:
	v.party(s)
	if s.effects: ui.sound.bell.play()
	push(MEMORY)

const MAIL=["С палубы видно ваше окно. Значит, мы дома.","Я перестала бояться чистого холста. Спасибо за первый мазок.","Самое важное письмо я принёс лично.","На нашей карте у библиотеки теперь есть своя звезда.","Сохраните эту розу. Ей не страшна зима.","Первый ряд я всегда оставляю для вас.","Теперь мой огонь греет, а не обжигает.","Сегодня вам приснится город, где все дочитали свои книги."]
func memories() -> void:
	var record:PackedInt32Array=a.album
	var ids:=[-1]
	if record.size():
		for j in 8:
			if record[0]&(1<<j): ids.append(j)
		for j in a.shelf.size(): ids.append(8+j)
	index=maxi(index,0)
	var i:int=ids[index]
	hero("Книга памяти",15,"Хранитель библиотеки" if record.size() else "Личная летопись")
	if i<0:
		line(443,152,"Смены · %d   Выдано книг · %d\nНовые встречи · %d   Сказки · %d\nКнижные миры · %d / 6" % [a.totals[0]+s.shifts,a.totals[1]+s.issued,a.totals[2]+v.visits(),a.totals[3]+a.books.size(),a.worlds.count(3)],25,true)
		if record.size():
			line(617,180,"В тот вечер  ·  %s\nПосле %d смен с вами собрались друзья. В книге осталось писем · %d, сказок · %d." % [K.FINALS[record[5]-1][0],record[3],ids.size()-1-a.shelf.size(),a.shelf.size()],25)
			line(806,124,"Подарки · %d / 8   Финалы · %d / 7" % [bits(a.mementos),bits(a.legacy)],25,true)
		else:
			line(650,150,"Зажгите огни на празднике, чтобы собрать письма читателей.")
			button(830,"К празднику",push.bind(PARTY))
	elif i<8:
		inset(art(ui,i),x,161,231)
		line(485,77,D.NAMES[i],31,true)
		line(583,220,MAIL[i],29)
		if a.mementos&(1<<i):
			inset(art(ui,8+i),x+220,184,158)
			button(840,R.GIFTS[i],display_old.bind(i))
	else:
		var id:int=a.shelf[i-8]
		line(486,105,title_of(id,a.old_titles[i-8]),31,true)
		line(602,313,story_text(id))
	if ids.size()>1: arrows(ids.size())

func bits(value:int) -> int:
	var total:=0
	while value>0:
		total+=value&1
		value>>=1
	return total

func display_old(i:int) -> void:
	a.gift=0 if a.gift==i+1 else i+1

func start_again() -> void:
	hero("Новая история",14,"Начать с первой смены")
	line(445,345,"Сюжет, смены, заказы и обстановка начнутся заново. Письма последнего праздника, ваши сказки, подарки, финалы и общая статистика останутся в книге памяти. Текущий профиль заменит копию «До возврата».")
	button(811,"Сохранить копию и начать",new_life,RUST)
	line(925,129,note,22,true)

func new_life() -> void:
	if not a.party or ui.profiles.protected_file: return
	if s.save(ui.save_path+".undo")!=OK:
		note="Не удалось создать копию. Игра продолжится."
		return
	ui.profiles.mirror(ui,ui.save_path+".undo")
	v.party(s)
	ui.restart()
	ui.story.festival.inherit(v)
	ui.story.festival.f.totals=a.totals.duplicate()
	for i in 4: ui.story.festival.f.totals[i]+=[s.shifts,s.issued,v.visits(),a.books.size()][i]
	ui.arrival.stop()
	ui.found=-1
	ui.district.opened=false
	leave_party()
	ui.atlas.go(ui.atlas.Page.CLOSED)
	ui.persist()

func studio() -> void:
	var r:=Rect2(x-330,48,660,648)
	var colors:=[Color("#f5d399"),Color("#7fa99c"),Color("#81483f"),Color("#e9e4dc")]
	ui.box(ui.page,r.grow(10),colors[a.frame],12)
	ui.picture(place([0,3,13,15,1,5][a.wall]),r)
	if a.model:
		var i:int=a.model-1
		inset([face(i),face(i,true),art(ui,i)][a.pose],x,353,372)
	else: ui.ornament(cat_pose(4*a.pose),Rect2(x-209,248,418,358))
	ui.box(ui.page,r,[Color.TRANSPARENT,Color("#fa872531"),Color("#23388152"),Color("#9a548d37")][a.light])
	ui.box(ui.page,Rect2(x-323,606,646,80),Color("#301b28cc"))
	line(612,68,s.world.library if s.world.library else "Между полок",30,true,ui.PAPER)
	if exporting: return
	for j in 6:
		button(731+95*(j/2),["Место","Герой","Поза","Рамка","Свет","Сохранить фото"][j],wear.bind(["wall","model","pose","frame","light"][j],[6,9,3,4,4][j]) if j<5 else take_photo,ui.VIOLET if j%2==0 else ui.TEAL,j%2,23)
	line(1023,76,note,22,true)

func take_photo() -> void:
	exporting=true
	await RenderingServer.frame_post_draw
	var frame:Image=ui.get_viewport().get_texture().get_image()
	var scale:float=frame.get_width()/ui.size.x
	note=Keepsake.image_to_gallery(frame.get_region(Rect2i(roundi((x-340)*scale),roundi(38*scale),roundi(680*scale),roundi(668*scale))))
	exporting=false
	ui.render()

func access_options() -> void:
	hero("Чтение и язык",2,"Удобный режим")
	button(466,"Русский" if a.language else "English · beta",ui.switch_language)
	button(573,"Текст · "+["мельче","обычный","крупнее"][s.legacy.options[0]],font_size,ui.VIOLET)
	button(680,"Контраст · "+("вкл" if a.contrast else "выкл"),toggle.bind("contrast"))
	button(787,"Движение · "+("выкл" if a.still else "вкл"),still,ui.VIOLET)
	button(894,"Отдых у камина",jump_link.bind(-1))
	line(991,84,"Английский перевод предварительный.",21)

func font_size() -> void:
	s.legacy.options[0]=(s.legacy.options[0]+1)%3

func still() -> void:
	a.still^=1
	for j in range(1,5):
		if a.still:
			a.animation[j-1]=s.legacy.options[j]
			s.legacy.options[j]=0
		else: s.legacy.options[j]=a.animation[j-1]
