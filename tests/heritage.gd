extends "res://tests/jubilee.gd"

const E=Story.Era
const T=E.T
const H=preload("res://heritage.gd")

func mechanics() -> void:
	var s:=Story.new()
	var e:=s.era
	var veteran:=Story.new()
	veteran.mystery.endings=1
	veteran.world.endings=1
	veteran.legacy.ends=1
	var paths:={}
	for j in 21:
		veteran.era.votes=(1<<j)-1
		paths[veteran.era.ending(veteran)]=true
	check(paths.size()==7,"veteran routes")
	var endings:=PackedInt32Array([0,0,0,0,0,0,0])
	for mask in 1048576:
		e.votes=mask
		endings[e.ending(s)]+=1
	e.votes=0
	check(not 0 in endings,"all seven outcomes")
	print("Ending distribution ",endings)
	for k in E.FIELDS:
		var bad:=s.snapshot()
		bad.era[k]=null
		check(not s.valid(bad),"reject "+k)
	for i in 7:
		for j in 20:
			e.step=1
			e.decide(int(j<i*3),s)
		check(e.written==i+1,"ending")
		e.replay()
	check(e.ends==127,"all ends recorded")
	for i in 64:
		e.put(i%24,i,i%4)
		check(s.valid(s.snapshot()),"furniture")
	for j in 3:
		e.store_plan(j)
		var prev:=e.snapshot()
		e.put(0,0,0)
		e.load_plan(j)
		check(prev==e.snapshot(),"room plan round trip")
	for j in 4:
		for i in 5: check(e.meet(i,T.PAIRS[i][2+j][3],s),"bond")
		pass_shift(s)
	for i in 350:
		e.lend(i,0,s)
		check(not e.lend(i,1,s),"one delivery per title each day")
	for j in 3:
		pass_shift(s)
		e.lend(0,1,s)
	e.bind_book(0,s)
	check(e.wear(0)==0 and e.loans[0].size()==4,"repair keeps loans")
	for i in 400: pass_shift(s)
	check(e.level(s)==100 and s.world.volumes==350,"long game")
	var copy=K.decode(K.encode(s))
	check(copy and copy.snapshot()==s.snapshot(),"restore 350 records")
	check(s.valid(s.snapshot()),"valid long game")

func run() -> void:
	shots+="%dx%d/" % [root.size.x,root.size.y]
	if DisplayServer.get_name()!="headless": DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots))
	mechanics()
	launch()
	var s:Story=game.story
	var e:=s.era
	pass_shift(s)
	game.persist()
	game.render()
	press("Меню")
	await snap("NewMenu")
	press("Кампании")
	press("Наследие")
	await snap("Hub")
	press("Город")
	await snap("Town")
	for i in 5:
		press("Адрес "+str(i+1))
		press(T.PLACES[i][2])
		press("Назад")
	press("В гости")
	press("Лев")
	press("Зайти на чай")
	press("Саженец · 1 монета")
	press("Назад")
	press("Назад")
	press("Назад")
	press("Знакомства")
	press("Лина и Глеб · 0/4")
	for i in 4:
		var a:Array=T.PAIRS[4][i+2]
		press(a[1+a[3]])
		pass_shift(s)
		game.render()
	await snap("Marriage")
	press("Назад")
	press("Назад")
	press("Рыжик")
	for pos in [22,23,24]: press("Полка "+str(pos+1))
	press("Пройти по тоннелю")
	for pos in [4,5,6,13,12,11]: press("Полка "+str(pos+1))
	press("Маг")
	await snap("Night")
	check(e.costume==1 and e.secrets!=0,"night path")
	press("Назад")
	press("Миры")
	for j in 5:
		var a:Array=T.WORLDS[j]
		press(a[0]+" · 0/3")
		for i in 3:
			var q:Array=a[2+i]
			press(q[1+(1-q[3])])
			check(e.quests[j]==i,"wrong answer")
			press(q[1+q[3]])
		if j==1: await snap("Bridge")
		for part in T.TRAIL[j][2]:
			press(T.TRAIL[j][1][part])
		check(e.trail[j]==3,"scene restored")
		await snap("World"+str(j))
		press("Назад")
	press("Назад")
	press("Зверинец")
	press("Грифон Грифель · 3/3")
	press("Учить буквы")
	press("Назад")
	press("Назад")
	press("Интерьер")
	for i in 4:
		press("Предмет "+str(1+i))
		press("Клетка "+str(i*2+1))
	press("›")
	press("Предмет 10")
	press("Клетка 12")
	press("Поворот")
	for turn in 3: press("Поворот")
	for i in 3: press("›")
	press("Предмет 33")
	press("Клетка 15")
	await snap("Design")
	press("Варианты")
	press("Сохранить 1")
	press("Назад")
	press("Отделка")
	press("Свет · 1")
	press("Назад")
	press("Общий вид")
	if DisplayServer.get_name()!="headless": await create_timer(2.8).timeout
	await snap("Library")
	press("Назад")
	press("Назад")
	press("Праздники")
	for i in 7:
		var j:=E.party(s)
		var a:Array=T.PARTIES[j]
		press("%d–%d   %s" % [j*4+1,j*4+4,a[0]])
		press(a[2+a[4]])
		if i==1: await snap("Festival")
		press("Назад")
		for z in 4: pass_shift(s)
		game.render()
	check(e.feasts==127,"all seven parties")
	press("Назад")
	press("Кампания")
	for i in 20:
		var a:Array=T.CHAPTERS[i]
		if i==0: await snap("Mystery")
		press(a[2+a[4]])
		press(a[5+i%2])
	await snap("Ending")
	press("Назад")
	press("Поколения")
	press("Ученик · Поля")
	for label in ["Ткань","Под пресс","Штампом","Передать"]: press(label)
	check(e.graduated>=0,"graduation")
	press("Назад")
	s.legacy.recommend(0,1,s)
	for j in 28: pass_shift(s)
	s.legacy.complete(0,s)
	game.render()
	press("Соня · Через годы")
	press("Принять роман")
	await snap("Novelist")
	press("Назад")
	press("Назад")
	press("Достижения")
	press("›")
	await snap("Goals60")
	press("Назад")
	press("Моя жизнь")
	press("‹")
	await snap("Memoir")
	if DisplayServer.get_name()!="headless":
		press("Сохранить книгу")
		for frame in 200:
			await process_frame
			if not game.heritage.exporting: break
		check(game.heritage.note.contains("PNG"),"export memoir")
	press("Назад")
	press("Назад")
	press("Главное")
	press("Открытия")
	press("Каталог")
	press("Синяя соль")
	for delta in [-240,240]:
		for down in [true,false]:
			var event:=InputEventMouseButton.new()
			event.position=Vector2(350 if down else 350+delta,144)
			event.button_index=MOUSE_BUTTON_LEFT
			event.pressed=down
			root.push_input(event,true)
		check(game.atlas.index==(1 if delta<0 else 0),"swipe")
	press("Формуляр")
	press("Выдать на дом")
	press("Соня")
	pass_shift(s)
	game.render()
	press("Выдать на дом")
	press("Лев")
	await snap("Loan")
	check(e.loans[0].size()==2,"loans")
	reload_game()
	game.free()
	await create_timer(0.5).timeout
	print("Checks: ",checks,", failures: ",failures)
	quit(int(failures>0))
