extends "res://tests/check.gd"

const Transfer=preload("res://keepsake.gd")
const Cloud=preload("res://cloud_copy.gd")

func inspect_page() -> void:
	for b in game.page.find_children("*","Button",true,false):
		check(Rect2(Vector2.ZERO,game.size).encloses(b.get_global_rect()),"inside "+b.accessibility_name)
	for l in game.page.find_children("*","Label",true,false):
		check(l.get_line_count()<=l.get_visible_line_count(),"visible "+l.text)
		check(l.position.y+l.size.y<=game.size.y,"within page "+l.text)

func run() -> void:
	var old:=Story.new()
	old.choose(0)
	old.festival.f.free=1
	old.harbor.f.free=1
	var snap:=old.snapshot()
	snap.version=31
	snap.erase("harbor")
	var cfg:=ConfigFile.new()
	cfg.set_value("game","shift",snap)
	cfg.save(save_path)
	launch()
	var y=game.haven
	var s=game.story
	var v:Story.Harbor=s.harbor
	var a:=v.f
	check(s.snapshot()==old.snapshot(),"1.0.0 migration")
	check(y.V.BOOKS.size()==50 and y.W.LOCKS.size()==60 and y.W.PAGES.size()==20,"all books and seals")
	game.atlas.go(game.atlas.Page.TITLE)
	game.render()
	press("Карта библиотеки")
	check(y.opened and y.screen==y.PORT,"map")
	inspect_page()
	for item in y.ROUTES110:
		press(item[0])
		check(y.screen==item[2],"open "+item[0])
		inspect_page()
		press("Назад")
		check(y.screen==y.PORT,"back "+item[0])
		await process_frame
	press("Мои залы")
	press("Вещи  +")
	press("Аквариум")
	press("Поставить в зал")
	check(a.objects.size()==1 and a.objects[0][1]==7,"aquarium")
	if not a.objects.is_empty():
		var p:Vector2=y.nodes[0].get_rect().get_center()
		var old_x:int=a.objects[0][2]
		var down:=InputEventMouseButton.new()
		down.position=p
		down.button_index=1
		down.pressed=true
		root.push_input(down,true)
		var drag:=InputEventMouseMotion.new()
		drag.position=p+Vector2(70,50)
		root.push_input(drag,true)
		down.position=drag.position
		down.pressed=false
		root.push_input(down,true)
		check(a.objects[0][2]>old_x,"drag and release")
		press("Масштаб вещи")
		check(a.objects[0][4]==1,"scale")
		press("Пройтись")
		press("Фотография")
		inspect_page()
	y.show(y.QUIET)
	game.render()
	press("Спрятать всё")
	check(y.screen==y.DOZE and game.calm.active,"rest without buttons")
	game.calm.timer(15)
	game.calm.deadline=Time.get_ticks_msec()-1
	game.calm._process(0)
	check(game.calm.expired and not game.calm.players[0].playing,"sleep timer")
	press("Показать кнопки")
	press("Назад")
	check(not game.calm.active,"stop mixer")
	for i in 35:
		check(y.companion_id(i,0)==i,"speaker portrait")
		a.guest=i
		a.group=i%4
		y.show(y.LOBBY if i<15 else y.MOON)
		game.render()
		inspect_page()
		y.give(1+i%3)
		game.render()
		inspect_page()
		check(Story.Harbor.valid(a),"guest data")
		await process_frame
	a.free=0
	s.festival.f.free=0
	v.decorate(0)
	check(a.dust_spent==1,"moon shop")
	for i in 50:
		check(v.unlocked(i),"unlocked")
		y.show(y.PAGE110,i)
		game.render()
		y.turn(1)
		game.render()
		y.turn(2,2 if y.V.BOOKS[i].size()>4 else 0)
		game.render()
		inspect_page()
		await process_frame
	for i in 6:
		y.show(y.PETS,i)
		game.render()
		y.care(true)
		y.care(false)
		y.favor()
		check(a.favors[i],"pet favor")
		a.pet[i]=20
		v.plant(i,1)
	v.grow(4)
	for i in 10:
		y.show(y.TREE,i)
		game.render()
		y.job_pick(1)
		y.grow_family()
		y.grow_family()
		y.show(y.ADDRESS,i)
		game.render()
		y.task(1)
		game.render()
		inspect_page()
		y.show(y.TREE,i)
		game.render()
		inspect_page()
	for i in 100:
		var id:=v.put(i,300,450)
		a.objects.remove_at(id)
	for i in 10: a.letters|=1<<i
	y.show(y.WISH)
	for i in 60:
		game.render()
		inspect_page()
		if i%3==2:
			y.result=0
			game.render()
		y.answer(1)
		check(a.chapter==i,"wrong seal")
		y.answer(0)
		check(a.chapter==i+1,"right seal")
		await process_frame
	check(v.secret() and v.medals()==100,"secret and medals")
	for i in 9:
		v.finish(i)
		game.render()
		inspect_page()
	check(a.ends==511,"all endings")
	y.replay()
	check(a.chapter==53 and a.ending==0 and a.ends==511,"replaying")
	var code:=Transfer.encode(s)
	var copy=Transfer.decode(code)
	check(copy and copy.snapshot()==s.snapshot(),"restore 1.10.0")
	var invalid:=v.snapshot()
	invalid.objects.append(PackedInt32Array([0,105,1,1,0]))
	check(not Story.Harbor.valid(invalid),"invalid decor")
	check(Cloud.valid_url("https://example.org/copy.sav") and not Cloud.valid_url("http://example.org/copy.sav"),"https only")
	y.show(y.STORAGE)
	game.render()
	y.cloud.done(0,200,['ETag: "abc"'],code.to_utf8_buffer(),y,false)
	check(y.cloud.remote!=null and y.cloud.tag=='"abc"',"remote inspection")
	y.cloud.done(0,412,[],PackedByteArray(),y,true)
	check(not y.cloud.checked,"recheck on conflict")
	y.cloud.done(0,200,[],"unknown".to_utf8_buffer(),y,false)
	check(not y.cloud.checked,"do not overwrite invalid file")
	y.back()
	game.persist()
	reload_game()
	game.free()
	await create_timer(0.35).timeout
	print("Checks: ",checks,", failures: ",failures)
	quit(int(failures>0))
