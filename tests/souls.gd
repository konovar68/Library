extends "res://tests/jubilee.gd"

const D=Story.Hearth
const Z=D.Text

func routes() -> void:
	var s:=Story.new()
	var h:=s.hearth
	for key in D.KEYS:
		var bad:=s.snapshot()
		bad.hearth[key]=null
		check(not s.valid(bad),"invalid "+key)
	var seen:={}
	h.settings[5]=1
	h.draft="Рукопись"
	check(not h.publish(s),"Sonya not an author yet")
	h.settings[5]=0
	check(not h.plant(1,7,s) and not h.plant(2,3,s),"locked plants")
	check(not h.reserve(s,0,"missing"),"wrong reservation")
	check(not h.tie(s),"no flowers")
	for n in 26:
		for j in 25:
			check(not h.restore_word((Z.CHAPTERS[j][3]+1)%3),"wrong word")
			for i in 3: check(h.restore_word(Z.CHAPTERS[j][3+i]),"restore")
			h.choose(int(j<n),s)
		seen[h.ending()]=true
		check(h.chapter==25 and s.valid(s.snapshot()),"ending "+str(n))
		h.replay()
	check(h.ends==255 and seen.size()==8 and s.legacy.coins>=96,"eight endings")
	for b in 350:
		var code:=D.letter(b,b%6,(b+2)%6)
		check(h.accept(code) and not h.accept(code),"letter "+str(b))
	for invalid in ["",D.letter(350,0,0),D.letter(1,6,0),D.letter(1,1,6),"L70-100-23-zzzzzz"]:
		check(not h.accept(invalid),"invalid code")
	check(K.decode(K.encode(s)).snapshot()==s.snapshot(),"all notes and endings")

func check_illustrations() -> void:
	var art = game.Breeze
	for id in [0, 4, 6]:
		check(art.tile("scenes", id).get_width() >= 720, "large scene " + str(id))
	check(art.tile("souls", 0).get_width() >= 720, "large campaign book")
	var welcome = preload("res://assets/welcome.png")
	check(welcome.get_width() >= 720 and welcome.get_height() >= 1280, "portrait title")
	var region := Rect2(0, 0, 720, 1280)
	var options = game.story.world
	var saved := int(options.battery)
	options.battery = 0
	check(game.picture(welcome, region).material != null, "detailed art")
	options.battery = 1
	check(game.picture(welcome, region).material == null, "battery saver skips shader")
	options.battery = saved
	game.render()

func run() -> void:
	shots+="%dx%d/" % [root.size.x,root.size.y]
	if DisplayServer.get_name()!="headless": DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots))
	routes()
	Story.new().save(save_path)
	launch()
	check_illustrations()
	var s:Story=game.story
	var h:=s.hearth
	await snap("Counter70")
	press("Мой день")
	await snap("Day70")
	press("Распорядок")
	press("Проснуться")
	press("Покормить Рыжика")
	press("Приготовить завтрак")
	press("Гардероб")
	press("Облик · 1/4")
	press("Очки")
	press("Заколка")
	await snap("Keeper70")
	press("Мой день")
	press("Очередь")
	await snap("Queue70")
	press(s.reader.name+" · У стойки")
	press(Catalog.BOOKS[s.reader.answer].title.replace("\n"," "))
	press("Забрать для выдачи")
	await snap("Ticket70")
	press("Поговорить")
	await snap("Chat70")
	press("Познакомить · "+s.visit(1).name)
	press("Мой день")
	press("Стойка")
	press("Билет")
	check(h.desk==2 and h.answers[s.reader.portrait]==2,"hold and conversation")
	reload_game()
	s=game.story
	h=s.hearth
	press("Мой день")
	press("Стойка")
	press("Поставить штамп")
	await snap("Stamp70")
	press("Передать книгу")
	check(s.stage==Stage.THANKS and h.stamps==1,"issue")
	press("Находка")
	await snap("Find70")
	for i in 2:
		s.advance()
		s.skip_search()
		game.hearth.open(game.hearth.DESK)
		game.render()
		press("Сканировать")
		if not i: await snap("Shelf70")
		press(Catalog.BOOKS[s.reader.answer].title)
		press("Печать")
		press("Передать книгу")
	check(h.stamps==3,"three stamps")
	s.advance()
	game.render()
	press("Вечер")
	press("В кафе")
	await snap("Cafe70")
	press("Вернуться")
	press("Завершить отдых")
	s.preview(0)
	s.buy()
	next_day(s)
	for i in 8: pass_shift(s)
	game.persist()
	game.render()
	check(h.finds==127,"all finds")
	s.legacy.recommend(0,0,s)
	press("Мой день")
	press("Распорядок")
	press("Взять выходной")
	check(h.weekend==1,"day off")
	press("В парк")
	await snap("Park70")
	press("Вернуться")
	press("Почитать")
	press("Вернуться")
	press("Завершить отдых")
	press("Мой день")
	press("После заката")
	for i in 5:
		var q:Array=Z.NIGHTS[i]
		press(q[0])
		press(q[2+i%2])
		if i==1: await snap("Night70")
		press("Назад")
	check(h.night==31,"five nights")
	press("Мой день")
	press("Находки")
	for i in 7:
		press(Z.FINDS[i][0])
		press("За зеркалом" if i==6 else Z.FINDS[i][2])
		press("Назад")
	check(h.clues==127,"all clues")
	press("Мой день")
	press("Кампания")
	for i in 25:
		var q:Array=Z.CHAPTERS[i]
		if i in [0,14,24]: await snap("Chapter70-"+str(i))
		for j in 3: press(q[8][q[3+j]])
		press(q[6+i%2])
		if failures>20: break
	await snap("Ending70")
	check(h.chapter==25 and h.ends,"campaign")
	press("Финалы · 1/8")
	await snap("Finals70")
	press(Z.FINALS[h.ending()][0])
	press("К финалам")
	press("Назад")
	press("Открыть книгу заново")
	press("Мой день")
	press("Издательство")
	press("Создать издание")
	h.draft="Путешествие за туманом"
	game.render()
	await snap("Publish70")
	press("В печать · 2 м.")
	press("Мой день")
	press("Оранжерея")
	for i in 3:
		press(["Ромашки","Розы","Лаванда"][i])
		press("Участок "+str(i+1))
	press("Пруд")
	press("Участок 6")
	press("Уход")
	for i in 3: press("Участок "+str(i+1))
	pass_shift(s)
	s.legacy.complete(0,s)
	game.render()
	await snap("Garden70")
	for i in 3: press("Участок "+str(i+1))
	press("Букет")
	check(h.bouquets==1,"bouquet")
	press("Мой день")
	press("Издательство")
	press("Путешествие за туманом")
	press("Получить отзыв и выручку")
	check(h.editions.size()==1 and h.editions[0][3]==1,"review")
	press("Назад")
	press("Создать издание")
	press("Автор · Я")
	press("Рисунок · 1")
	press("Тираж · 5")
	h.draft="Огни"
	game.render()
	press("В печать · 4 м.")
	press("Открыть книгу")
	check(h.editions.size()==2 and h.editions[1][1][5]==1,"Sonya author")
	press("Мой день")
	press("Записки")
	press("Обмен")
	if DisplayServer.get_name()!="headless":
		press("Скопировать код")
		press("Принять из буфера")
		check(h.received.has(0),"paste")
	else:
		h.accept(D.letter(0,0,0))
		game.persist()
	await snap("Note70")
	press("Мой день")
	press("Фото")
	for i in 6: press("Следующая ›")
	await snap("GardenPhoto70")
	press("Следующая ›")
	press("Добавить себя")
	press("Скрыть меню")
	await snap("Postcard70")
	press("Вернуть интерфейс")
	if DisplayServer.get_name()!="headless":
		press("Снимок PNG")
		await create_timer(0.65).timeout
		check(game.hearth.note.begins_with("PNG"),"photo saved")
	check(s.valid(s.snapshot()) and K.decode(K.encode(s)).snapshot()==s.snapshot(),"S70")
	reload_game()
	game.free()
	await create_timer(0.45).timeout
	print("Checks: ",checks,", failures: ",failures)
	quit(int(failures>0))
