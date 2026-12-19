extends "res://tests/check.gd"
const Panel40 = preload("res://atlas_panel.gd")
const Text = Panel40.Text
const Books = Panel40.Library
const P = Panel40.Page
const Fireside = Panel40.Fireside

func snap(id:String) -> void:
	if DisplayServer.get_name()!="headless": await create_timer(0.31).timeout
	await capture("Atlas"+id)

func rules() -> void:
	var routes := [0,0,0]
	for mask in 1024:
		var w := Story.World.new()
		for j in 10:
			w.riddle=2
			w.resolve((mask>>j)&1)
		routes[w.ending()]+=1
		check(w.choices==mask and w.endings==1<<w.ending(),"route "+str(mask))
		w.replay()
		check(w.chapter==0 and w.choices==0 and w.endings!=0,"replay keeps reward")
	check(routes==[176,672,176],"all finale paths")
	var s:=Story.new()
	var id:int=s.reader.portrait
	for j in 3:
		s.world.lend(s.reader,false)
		s.world.lend(s.reader,true)
		var before:=s.world.tokens
		s.world.take_back(id)
		s.world.take_back(id)
		check(s.world.tokens==before+int(j==1)*2 and s.world.mistakes & (1<<id)!=0,"one gift and remembered advice")
	s.world.solve_place(3)
	s.world.buy(3)
	var bag:=s.world.snapshot()
	s.world.buy(3)
	check(s.world.snapshot()==bag,"no duplicate purchase")
	for i in 6:
		s.world.tend(i,0)
		s.world.tend(i,0)
		s.world.tend(i,0)
	check(s.world.watered==15 and s.world.basket==0,"rare seeds and shift gate")
	for i in 5:
		for j in 3:
			s.world.sizes[6*i]=j
			s.world.plan(s.life,i,j,true)
	for i in 5:
		for j in 3:
			s.world.plan(s.life,i,j,false)
			check(s.world.sizes[6*i]==j,"independent room plans")

func hall_rules() -> void:
	const Visit = Panel40.Hall.Visit
	for motion in [true,false]:
		var v := Visit.new()
		v.rng.seed = 72
		var seen := {}
		var old := ["",""]
		var approaches := 0
		for j in 5400:
			var before := v.phase
			v.step(0.05,motion)
			if v.visit>=0 and v.cat_wait>0: approaches+=1
			if before==v.phase: continue
			if v.phase==Visit.Phase.MEET:
				for i in 2:
					check(v.books[i]!=old[i] and v.title(i)!="", "new book from catalogue")
				old = v.books.duplicate()
			if v.phase==Visit.Phase.TALK:
				seen[v.books[v.starter]] = true
				check(v.speaker==v.starter and v.line()!="", "question")
			if v.phase==Visit.Phase.AISLE:
				check(absf(v.pos[0].x-v.pos[1].x)>160, "room between speakers")
			if v.phase==Visit.Phase.RETURN:
				check(v.pos[0].x!=v.pos[1].x and v.pos[0].y==916, "separate chairs")
		check(seen.size()>=4 and approaches>0, "varied visits and cat")
		v.call_cat()
		for j in 65: v.step(0.05,motion)
		check(v.called and v.cat==Vector2(360,987), "summon cat")

const Mail = preload("res://window_mail.gd")

func mail_rules() -> void:
	var model := Mail.new()
	var story := Story.new()
	var initial := story.world.tokens
	var positions := {}
	for week in [1,2]:
		if week==2:
			story.stage=Story.Stage.FINAL
			story.next_week()
		var end := Mail.count(week)
		for j in range(0 if week==1 else Mail.REGULARS,end):
			model.open(story)
			var answer := model.current
			var options := model.options.duplicate()
			check(answer in options and answer<end and model.options.size()==3,"mail options")
			positions[options.find(answer)] = true
			var before := story.snapshot()
			for i in options:
				check(i<end and Mail.reader(i) and Mail.face(i)>=0,"mail reader")
				if i!=answer: model.choose(story,i)
			check(before==story.snapshot(),"no penalty")
			model.back()
			model.open(story)
			check(model.current==answer and model.options==options,"same unanswered letter")
			model.choose(story,answer)
			model.choose(story,answer)
			check(story.world.tokens==initial+j+1 and Mail.total(story.world.mail)==j+1,"one stamp per letter")
			model.album()
			model.reread(answer)
			model.back()
			check(model.screen==Mail.Screen.ALBUM,"album history")
			model.back()
			check(model.screen==Mail.Screen.RESPONSE,"back to response")
		model.open(story)
		check(model.screen==Mail.Screen.ALBUM and model.current==-1,"complete album")
		model.back()
		check(model.screen==Mail.Screen.CLOSED,"close album")
	check(positions.size()==3,"answer placement")
	var bad := Story.new().snapshot()
	bad.world.mail=1<<Mail.REGULARS
	check(not story.valid(bad),"no first week guest delivery")
	bad.world.mail=1<<Mail.LETTERS.size()
	check(not story.valid(bad),"invalid postmark")

func check_mail_layout(post) -> void:
	var size_pref = game.story.legacy.options[0]
	var active = post.current
	var prev = post.screen
	for size in [0,1,2]:
		game.story.legacy.options[0]=size
		for i in Mail.LETTERS.size():
			post.screen=Mail.Screen.RESPONSE
			post.current=i
			game.render()
			for label in game.page.find_children("*","Label",true,false):
				if label.text in [Mail.LETTERS[i][1],Mail.LETTERS[i][2]]:
					check(label.get_minimum_size().y<=143 if label.text==Mail.LETTERS[i][1] else label.get_minimum_size().y<=130, "mail fits "+str(i))
	post.current=active
	post.screen=prev
	game.story.legacy.options[0]=size_pref
	game.render()

func run() -> void:
	mail_rules()
	hall_rules()
	rules()
	shots+="%dx%d/" % [root.size.x,root.size.y]
	if DisplayServer.get_name()!="headless": DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots))
	var t:=Story.new()
	var old:=t.snapshot()
	old.version=22
	old.erase("world")
	var cfg:=ConfigFile.new()
	cfg.set_value("game","shift",old)
	cfg.save(save_path)
	launch()
	check(game.story.snapshot()==t.snapshot(),"0.30 migration")
	var previous:=t.snapshot()
	previous.version=26
	previous.world.erase("rest_sound")
	previous.world.erase("tales")
	previous.world.fire=0
	cfg.set_value("game","shift",previous)
	cfg.save(save_path)
	var upgraded:=Story.new()
	check(upgraded.restore(save_path) and upgraded.world.fire==0 and upgraded.world.tales==0 and upgraded.world.rest_sound==0,"0.70.2 fireside migration")
	var old_mail := t.snapshot()
	old_mail.version = 27
	old_mail.world.erase("mail")
	cfg.set_value("game","shift",old_mail)
	cfg.save(save_path)
	check(upgraded.restore(save_path) and upgraded.snapshot()==t.snapshot(),"0.72.0 mail migration")
	for key in ["tales","rest_sound"]:
		var bad:=t.snapshot()
		bad.world[key]=1 << (Fireside.TALES.size()*2) if key=="tales" else Fireside.SOUNDS.size()
		check(not t.valid(bad),"invalid "+key)
	for key in t.world.snapshot():
		var corrupt:=t.snapshot()
		corrupt.world[key]=null
		check(not t.valid(corrupt),"reject corrupted "+key)
	var grades:=[0,0,0,0,0]
	var titles:={}
	for j in 100:
		var b:Array=Books.SHELF[j]
		titles[b[0]]=true
		check(b.size()==3 and b[1] and b[2],"volume content")
		grades[Books.grade(j)]+=1
	check(grades==[50,25,15,7,3] and titles.size()==100,"collection")
	game.atlas.go(P.TITLE)
	game.render()
	await snap("Title")
	press("Живой зал")
	var live = game.page.get_node("LiveHall")
	for j in 57: live._process(0.1)
	check(live.visit.speaker>=0, "meeting by window")
	press("Соня")
	check(live.heading.text.contains(live.visit.title(0)), "inspect real selection")
	press("Позвать Рыжика")
	check(live.visit.called, "cat call")
	press("Погладить Рыжика")
	check(live.selected==2, "pet cat")
	var post = live.visit.mail
	var position = live.visit.pos.duplicate()
	press("Почта у окна")
	await snap("Mail")
	check_mail_layout(post)
	var wrong = post.options[0] if post.options[0]!=post.current else post.options[1]
	press(Mail.reader(wrong))
	check(post.missed==wrong and game.story.world.mail==0,"retry letter")
	press(Mail.reader(post.current))
	check(post.screen==Mail.Screen.RESPONSE,"delivered")
	var saved_mail := Story.new()
	check(saved_mail.restore(save_path) and saved_mail.world.mail==1<<post.current,"mail autosaved")
	press("Все ответы")
	press(Mail.reader(post.current))
	check(post.screen==Mail.Screen.REREAD,"read reply")
	press("Назад")
	press("Назад")
	press("Следующее")
	check(post.screen==Mail.Screen.LETTER,"next letter")
	press("Назад")
	check(game.page.get_node("LiveHall").visit.pos==position,"same hall after post")
	press("Назад")
	check(game.atlas.mode==P.TITLE and game.atlas.hall_state==null, "back to title")
	press("Мой профиль")
	var input:LineEdit=game.page.get_node("LibraryName")
	input.text="Дом лунного света"
	input.text_changed.emit(input.text)
	press("Библиотекарь · 1/6")
	await snap("Profile")
	press("Графика и музыка")
	press("Музыка по сезонам · выкл")
	press("Экономия заряда · выкл")
	press("Графика · высокая")
	check(Engine.max_fps==30 and game.sound.music.stream==game.sound.SEASONAL[0],"preferences")
	press("Экономия заряда · вкл")
	press("Графика · простая")
	press("Назад")
	press("Профили и копии")
	press("Сделать копию")
	press("2  ·  Новая библиотека")
	check(game.story.world.avatar==0 and game.profiles.active==1,"independent profile")
	press("Мой профиль")
	press("Профили и копии")
	press("1  ·  "+game.profiles.label(0))
	check(game.story.world.library=="Дом лунного света","name survives")
	press("Мой профиль")
	press("Библиотекарь · 2/6")
	press("Профили и копии")
	press("Восстановить")
	press("Восстановить копию")
	check(game.story.world.avatar==1,"backup")
	await snap("Slots")
	press("Назад")
	press("Назад")
	press("Играть без обучения")
	check(game.story.lesson==Story.Lesson.DONE and not game.story.simple_menu,"skip guided shift")
	var s:Story=game.story
	var d=s.world
	for j in 2: pass_shift(s)
	game.persist()
	game.render()
	press("Возврат")
	await snap("Return")
	press("Принять книгу")
	check(d.loans[s.reader.portrait]==-1,"book returned")
	press("К стойке")
	press("Меню")
	await snap("Menu")
	var shift := s.snapshot()
	press("Места и друзья")
	press("Поиск по игре")
	press("Дальше")
	press("Раньше")
	var field = game.page.get_node("SectionSearch")
	for q in ["тест123", "  РЫЖИК  ", "кафе", "друзья"]:
		field.text = q
		field.text_changed.emit(q)
		check(game.page.get_node("SectionSearch")==field, "same input while typing")
	press("Друзья")
	press("К меню")
	check(game.page.get_node("SectionSearch").text=="друзья","preserve query")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	press("Расширение")
	press("К меню")
	press("Настройки")
	press("Графика и музыка")
	press("Назад")
	press("К меню")
	press("Главное")
	press("Живой зал")
	press("Назад")
	check(game.atlas.mode==P.MENU and s.snapshot()==shift, "return to same shift")
	press("У камина")
	var flames = preload("res://firelight.gdshader")
	var room = game.page.get_node("Fireside")
	check(room.texture.get_height() >= 1280 and room.material.shader == flames, "portrait fireplace with fire")
	press("Камин · вкл")
	check(not d.fire and not game.sound.fire.playing, "extinguish and silence")
	check(game.page.get_node("Fireside").material.shader != flames, "remove fire shader")
	var stored := Story.new()
	check(stored.restore(game.save_path) and not stored.world.fire, "remember extinguished fire")
	d.battery = 1
	press("Камин · выкл")
	var light = game.page.get_node("Fireside").material
	check(light.shader == flames and not light.get_shader_parameter("animate"), "static fire in battery mode")
	d.battery = 0
	press("Спрятать кнопки")
	check(game.page.get_node("Fireside").material.shader == flames, "fire remains without controls")
	check(game.sound.fire.playing,"ambience")
	await snap("Rest")
	press("Показать кнопки")
	for i in Fireside.SOUNDS.size():
		press("Звук · "+Fireside.SOUNDS[i])
		check(game.sound.active_sky==[0,1,2,-1,s.sky][i] and game.sound.fire.playing,"rest sound "+str(i))
	press("Звук · по погоде")
	var start_tokens:int=d.tokens
	press("Сказки Рыжика")
	press("←")
	check(game.atlas.index==Fireside.TALES.size()-1,"previous wraps")
	press("→")
	for i in Fireside.TALES.size():
		var tale:Array=Fireside.TALES[i]
		for choice in 2:
			check(game.page.get_node("TaleText").text==tale[1],"intro")
			check(game.page.get_node("TaleText").get_minimum_size().y<=245,"intro fits "+str(i))
			press(tale[choice+2])
			check(game.page.get_node("TaleText").text==tale[choice+4],"read ending")
			check(game.page.get_node("TaleText").get_minimum_size().y<=245,"ending fits "+str(i))
			check(d.tokens==start_tokens+i+choice,"reward once")
			press("Другой выбор")
		press(tale[2]+" · прочитано")
		check(d.tokens==start_tokens+i+1,"no token for replay")
		press("К камину")
		press("Сказки Рыжика")
		check(game.atlas.index==(i+1)%Fireside.TALES.size(),"first unfinished")
	check(stored.restore(game.save_path) and stored.world.rest_sound==1 and stored.world.tales==4095,"saved weather and all endings")
	var transfer=preload("res://keepsake.gd")
	check(transfer.decode(transfer.encode(stored)).world.tales==4095,"transfer collection")
	check(transfer.decode(transfer.encode(saved_mail)).world.mail==saved_mail.world.mail,"transfer postmarks")
	press("К камину")
	press("Назад")
	check(not game.sound.fire.playing,"fire stops")
	press("Кампании")
	press("Полночь")
	for run_id in 3:
		for j in 10:
			var a:Array=Text.TALE[j]
			if run_id==0: await snap("Tale%d"%j)
			press("Разгадать")
			press(a[3+(a[6]+1)%3])
			check(d.riddle==1,"wrong answer")
			press(a[3+a[6]])
			if run_id==0 and j==4:
				reload_game()
				s=game.story
				d=s.world
				press("Меню")
				press("Кампании")
				press("Полночь")
			press(a[7+int(j<run_id*5)])
			check(s.valid(s.snapshot()),"chapter saves")
		check(d.ending()==run_id,"route")
		await snap("Ending%d"%run_id)
		if run_id<2: press("Пройти заново")
	check(d.endings==7,"all endings")
	press("Назад")
	press("Главное")
	press("Открытия")
	await snap("News")
	press("Карта города")
	await snap("Map")
	for j in 6:
		press(str(j+1))
		var a:Array=Text.STREETS[j]
		if j==0 or j==5: await snap("Shop%d"%j)
		press(a[3+a[6]])
		press("Купить за 3 жетона")
		press("Назад")
	check(d.streets==63 and d.purchases==63,"all streets")
	press("Назад")
	press("Рыжик")
	press("Поискать")
	press("Поискать")
	press("Ошейник · Лесной")
	press("Игрушка · Клубок")
	press("Поиграть")
	check(d.lost==1 and d.collar==1 and d.toy==1,"cat")
	await snap("Cat")
	press("Назад")
	press("Сад")
	for j in 6:
		press(Text.FLOWERS[j]+"\nсемена")
		press("Посадить")
		press("Полить")
		press("Назад")
	pass_shift(s)
	game.render()
	for j in 6:
		press(Text.FLOWERS[j]+"\nсрезать")
		if j==5: await snap("Bloom")
		press("Срезать")
		press("Назад")
	press("Собрать букет для стойки")
	check(d.vase==63,"bouquet")
	press("Назад")
	press("Вечера")
	for j in 6:
		var a:Array=Text.PARTIES[j]
		press(a[0])
		press(a[2+a[4]])
		if j==2: await snap("Party")
		press("Назад")
		pass_shift(s)
		game.render()
	check(d.parties==63,"events")
	while d.volumes<100: pass_shift(s)
	game.persist()
	press("Назад")
	press("Каталог")
	for j in 9: press("›")
	await snap("Shelf")
	press(Books.SHELF[99][0])
	press("Читать отрывок")
	await snap("Volume")
	press("Назад")
	press("Назад")
	press("Дизайнер")
	press("Второй этаж")
	press("Размер · 100%")
	press("Интерьер")
	press("Весь зал\nИсходный")
	press("Сохранить")
	press("Весь зал\nВикторианский")
	await snap("Designer")
	press("Применить")
	check(d.design[0]==1 and d.sizes[0]==2,"plan restored")
	press("Назад")
	await snap("Loft")
	reload_game()
	await snap("Counter")
	var saved=game.story.snapshot()
	game.persist()
	var broken:=ConfigFile.new()
	broken.set_value("game","shift",{})
	broken.save(save_path)
	launch()
	check(game.story.snapshot()==saved,"automatic backup")
	game.free()
	await create_timer(0.4).timeout
	print("Checks: ",checks,", failures: ",failures)
	quit(int(failures>0))
