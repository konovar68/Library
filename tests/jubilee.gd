extends "res://tests/check.gd"

const Journal = preload("res://annals.gd")
const L=Story.Legacy
const A=Journal.A
const K=Journal.K
const F=preload("res://folio.gd")
const P=Journal.Screen

func snap(id:String) -> void:
	if DisplayServer.get_name()!="headless": await create_timer(0.26).timeout
	await capture("Jubilee"+id)
	var controls:Array=game.page.find_children("*","Button",true,false)
	for i in controls.size():
		var rect:Rect2=controls[i].get_global_rect()
		for j in i:
			check(not rect.intersects(controls[j].get_global_rect()),"overlap "+id+" · "+controls[i].accessibility_name)
	for label in game.page.find_children("*","Label",true,false):
		check(label.get_global_rect().end.y<=game.size.y,"text outside "+id)

func rules() -> void:
	var titles:={}
	for j in 350:
		var b:Array=F.SHELF[j]
		titles[b[0]]=true
		check(b[1] and b[2] and F.SERIES[j/10].size()==2,"book")
	check(titles.size()==350,"350 unique titles")
	var s:=Story.new()
	var l:=s.legacy
	for key in L.FIELDS:
		var bad:=s.snapshot()
		bad.legacy[key]=null
		check(not s.valid(bad),"invalid "+key)
	var ends:=[0,0,0,0,0]
	for mask in 32768:
		for i in 15:
			l.step=2
			l.choose((mask>>i)&1,s)
		ends[l.ending()]+=1
		check(l.votes==mask and l.chapter==15,"route")
		l.replay()
	check(l.ends==31 and not 0 in ends,"all endings")
	print("Finals ",ends)
	for i in 80:
		var event_id:=l.event(s)
		l.decide(i%2,s)
		check(l.count==i+1 and l.seen_event(event_id),"no repeats")
		var before:=l.snapshot()
		l.decide(1-i%2,s)
		check(l.snapshot()==before,"no double reward")
		pass_shift(s)
	for i in 6: l.skill(i,s)
	l.decide(0,s)
	var coins:=l.coins
	var volumes:=s.world.volumes
	l.rewind(s)
	l.decide(1,s)
	check(l.coins==coins and s.world.volumes==volumes and l.choice==1,"replay")
	l.weekly(s)
	l.claim(s)
	var cash:=l.coins
	l.weekly(s)
	l.claim(s)
	check(cash==l.coins,"weekly once")
	l.grow(s)
	s.world.tend(0,s.shifts)
	s.world.tend(0,s.shifts)
	l.grow(s)
	check(s.world.basket==1 and l.fast==1,"forest power")
	var before:=s.savings
	pass_shift(s)
	check(s.savings==before+3,"gold in savings")
	for i in 5:
		for a in 3: l.tend(i,a,s)
		var prev:=l.bond[i]
		l.tend(i,1,s)
		check(l.bond[i]==prev,"care limit")
	check(l.pairs==31,"all friendships")
	for i in 7: l.build(i)
	l.ceremony(s)
	check(l.anniversary==1,"anniversary")
	for i in 300: pass_shift(s)
	check(l.level(s)==50,"endless levels")
	l.ceremony(s)
	check(l.award==1 and l.displayed==3,"ceremony")
	check(s.valid(s.snapshot()),"late save")
	var code:=K.encode(s)
	var copy=K.decode(code)
	check(copy!=null and copy.snapshot()==s.snapshot(),"cross device")
	check(K.decode(code.left(-2))==null and K.decode("S50.10000000.x.y")==null,"reject truncated code")
	print("Code length ",code.length())

func run() -> void:
	shots+="%dx%d/" % [root.size.x,root.size.y]
	if DisplayServer.get_name()!="headless": DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots))
	rules()
	var t:=Story.new()
	var old:=t.snapshot()
	old.version=23
	old.erase("legacy")
	var file:=ConfigFile.new()
	file.set_value("game","shift",old)
	file.save(save_path)
	launch()
	check(game.story.snapshot()==t.snapshot(),"upgrade 0.40")
	var s:Story=game.story
	var l:=s.legacy
	for j in 16: pass_shift(s)
	game.persist()
	game.render()
	press("Меню")
	await snap("Menu")
	press("Кампании")
	press("Летопись")
	await snap("Home")
	press("Мечты")
	await snap("Dreams")
	for i in 9:
		press(L.NAMES[i])
		if i==0: await snap("Sonya")
		press(A.DREAMS[i][1+i%2])
		press("Назад")
	press("Назад")
	reload_game()
	s=game.story
	l=s.legacy
	pass_shift(s)
	while s.reader.portrait==0: pass_shift(s)
	game.render()
	press("Меню")
	press("Кампании")
	press("Летопись")
	press("Мечты")
	for i in 9:
		press(L.NAMES[i])
		press("Узнать, как всё прошло")
		if i==0:
			await snap("Author")
			press("Сказка Сони")
			press("Выдать · "+s.reader.name)
			pass_shift(s)
			game.render()
			press("Прочесть отзыв")
			await snap("Reply")
			press("Передать Соне")
		press("Назад")
	check(l.finished()==9 and l.photos[7]>0,"memory")
	press("Назад")
	press("Питомцы")
	await snap("Pets")
	press("Архивариус · 0 ♥")
	press("Сытость\n1/5")
	press("Лежанка · 3")
	await snap("Owl")
	if DisplayServer.get_name()!="headless":
		press("Фото")
		await create_timer(0.65).timeout
		check(game.annals.note.contains("PNG"),"pet saved")
	press("Назад")
	press("Назад")
	press("Корпус")
	for i in 7:
		press("Зал %d" % (i+1))
		press("Построить")
		press("Помочь в зале")
		press("Назад")
	await snap("Building")
	press("Назад")
	press("Случай")
	press(A.EVENTS[l.event(s)][1]+" · 3 монеты")
	await snap("Event")
	press("Назад")
	press("Магия")
	for i in 6:
		press(L.SKILLS[i]+" · 3/3")
		press("Восстановить заклинание")
		if i==5: press("Остров без часов")
		press("Назад")
	await snap("Magic")
	press("Назад")
	press("Новые гости")
	for i in 4:
		var a:Array=A.GUESTS[i]
		press(a[0])
		press(Catalog.BOOKS[a[2][(a[3]+1)%3]].title)
		if i==3: await snap("Doe")
		press(Catalog.BOOKS[a[2][a[3]]].title)
		press("Назад")
	check(l.guests==15,"guests")
	press("Назад")
	press("Бюджет")
	press("Получить бюджет · +8")
	await snap("Money")
	press("Сотрудники")
	press("Федя · Нанять")
	press("Федя · Обучение 0/3")
	press("Назад")
	press("Оснащение")
	press("Кресла · 6 монет")
	press("Назад")
	press("Назад")
	press("Тайна")
	for j in 15:
		if j in [0,7,10]: await snap("Clue%d"%j)
		press("Найти улику")
		var a:Array=A.CLUES[j]
		press(a[3+(a[6]+1)%3])
		check(l.step==1,"wrong clue")
		press(a[3+a[6]])
		press(a[7+j%2])
	await snap("Final")
	press("Назад")
	press("Альбом")
	press("›")
	press("Из рук в руки")
	await snap("Memory")
	if DisplayServer.get_name()!="headless":
		press("Сохранить PNG")
		await create_timer(0.55).timeout
		check(game.annals.note.contains("PNG"),"photo saved")
	press("Назад")
	press("Назад")
	press("Награды")
	press("Медали · 45")
	press("Дальше ›")
	press("Назад")
	press("Цели · 55")
	await snap("Goals")
	press("Назад")
	press("Редкие украшения")
	press("Корабль · 5")
	press("Назад")
	press("Назад")
	press("Параметры")
	press("Текст · обычный")
	await snap("Settings")
	press("Перенос сохранения")
	await snap("Transfer")
	if DisplayServer.get_name()!="headless":
		press("Экспорт в буфер")
		press("Импорт из буфера")
		check(game.annals.incoming!=null,"clipboard import")
		press("Назад")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.annals.screen==P.SETTINGS,"Android back")
	var candidate=K.decode(K.encode(game.story))
	candidate.world.library="У фонаря"
	check(K.install(game,candidate),"replace active profile")
	var previous:=Story.new()
	check(previous.restore(game.save_path+".before-import") and previous.world.library!=candidate.world.library,"save before import")
	reload_game()
	check(game.story.legacy.sonya_text().contains("весь город"),"second chapter restored")
	game.apartment.show()
	game.apartment.turn(-1,game)
	game.render()
	await snap("Shelf")
	game.apartment.opened=false
	game.render()
	press("Меню")
	press("Главное")
	press("Открытия")
	game.story.world.volumes=350
	press("Каталог")
	press("‹")
	press("До новой встречи")
	press("Читать отрывок")
	await snap("Last")
	game.free()
	await create_timer(0.45).timeout
	print("Checks: ",checks,", failures: ",failures)
	quit(int(failures>0))
