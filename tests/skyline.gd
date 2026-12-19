extends "res://tests/check.gd"

const Transfer=preload("res://keepsake.gd")
const EveningState=Story.Skyline
var y
var z:Dictionary
var m:EveningState

func inspect() -> void:
	var all:Array=game.page.find_children("*","Button",true,false)
	for i in all.size():
		var b=all[i]
		var r:Rect2=b.get_global_rect()
		check(Rect2(Vector2.ZERO,game.size).encloses(r),"inside "+b.accessibility_name)
		for j in i:
			check(not r.intersects(all[j].get_global_rect()),"overlap %s/%s" % [b.accessibility_name,all[j].accessibility_name])
	for l in game.page.find_children("*","Label",true,false):
		check(l.get_line_count()<=l.get_visible_line_count(),"visible "+l.text)
		check(l.position.y+l.size.y<=game.size.y,"within page "+l.text)

func go120(id:int,i:=-1) -> void:
	y.show(id,i)
	game.render()
	inspect()

func run() -> void:
	var old:=Story.new()
	old.choose(0)
	old.harbor.visit(18,1)
	var snap:=old.snapshot()
	snap.version=32
	snap.erase("skyline")
	var cfg:=ConfigFile.new()
	cfg.set_value("game","shift",snap)
	cfg.save(save_path)
	launch()
	y=game.haven
	m=game.story.skyline
	z=m.f
	check(game.story.snapshot()==old.snapshot(),"1.10.0 migration")
	check(y.S.SEALS.size()==75 and y.S.TALE.size()==25 and y.S.BOOKS.size()==30 and y.S.PEOPLE.size()==15,"campaign content")
	game.atlas.go(game.atlas.Page.TITLE)
	game.render()
	press("Мой вечер")
	check(y.screen==y.EVENING and y.opened,"home tab")
	inspect()
	for item in y.ROUTES120.slice(0,12):
		press(item[0])
		check(y.screen==item[2],"open "+item[0])
		inspect()
		press("Назад")
		check(y.screen==y.EVENING,"back "+item[0])
		await process_frame
	var before:=Transfer.encode(game.story)
	for i in 5:
		go120(y.FEEL)
		press(y.MOOD120[i])
		check(game.calm.active and y.screen==y.STAY and y.mood==i,"mood")
		if i==4:
			for player in game.calm.players: check(not player.playing,"silence")
		check(Transfer.encode(game.story)==before,"private mood")
		press("Спрятать всё")
		check(game.page.find_children("*","Label",true,false).is_empty(),"no controls")
		if i%2:
			y.back()
			game.render()
		else: press("Показать кнопки")
		check(not y.folded and y.mood==i,"keep mood after unfolding")
		press("Назад")
		check(y.mood==-1 and not game.calm.active,"return")
	for i in 8:
		z.weather=i
		go120(y.LOOK)
		y.later()
		go120(y.TRAVEL,i)
		y.arrive120(i%2)
		game.render()
		inspect()
		go120(y.TRIP120,i)
		go120(y.HOLIDAYS,i)
		y.celebrate120(i%2)
		game.render()
		inspect()
		go120(y.LETTERBOX,i)
		for k in 3:
			m.send(i,k%2)
			game.render()
			inspect()
		check(z.cards[i]==7,"collect stamps")
		await process_frame
	for i in 5:
		go120(y.ATTIC,i)
		y.move120(1)
	for i in 7:
		go120(y.ANIMALS,i)
		y.play120()
		game.render()
		inspect()
	for i in 35:
		go120(y.CHAT,i)
		y.response120(0)
		y.response120(1)
		check(z.token[i] and z.reply[i]==2,"gifts")
		m.introduce(i,(i+1)%35)
		check(z.pal[(i+1)%35]==i+1,"reader ties")
		go120(y.SERVE,i)
		z.plate=y.dish_for(i)+1
		game.render()
		y.serve_book(true)
		check(z.orders[i]==1 and not z.plate,"order "+str(i))
		await process_frame
	for i in 40:
		go120(y.BAKERY,i)
		go120(y.RECIPE,i)
		y.choose_ingredient(false)
		check(y.progress==0,"retry")
		y.choose_ingredient(true)
		game.render()
		inspect()
		y.choose_ingredient(true)
		game.render()
		inspect()
		if i==0:
			press("Рисовать на пенке")
			inspect()
			var drag:=InputEventMouseMotion.new()
			drag.button_mask=MOUSE_BUTTON_MASK_LEFT
			for dx in [-40,0,40]:
				drag.position=y.scene120.position+Vector2(166+dx,166)
				y.input(drag)
		y.finish_dish()
		game.render()
		inspect()
		check(y.latte_ink.size()==(3 if i==0 else 0),"drawing follows the cup")
		check(z.dishes[i]==1,"dish "+str(i))
		await process_frame
	go120(y.STUDIO)
	y.edit120(-1)
	game.render()
	y.writing.text="Книга без названия"
	press("Готово")
	press("Писать по главам")
	for i in 6:
		if i: y.add120()
		y.editor_part=i
		y.accept120("Кот ".repeat(75))
		game.render()
		inspect()
	y.back()
	game.render()
	press("Издать в городе")
	check(z.shelf.size()==1,"publish")
	var encoded:=EveningState.code(z.shelf[0])
	check(not m.receive(encoded+"!") and m.receive(encoded) and z.shelf[1]==z.shelf[0],"exchange")
	press("Встреча с читателем")
	press("Подписать «Книга без названия»")
	check(z.autograph[0],"autograph")
	go120(y.STARLIGHT)
	for i in 75:
		game.render()
		inspect()
		if i%3==2:
			y.result=i%2
			game.render()
			inspect()
		y.answer120(2)
		check(z.seals==i,"wrong seal")
		y.answer120(0)
		check(z.seals==i+1,"right seal")
		await process_frame
	check(z.books.count(1)==30 and z.stars.count(0)==0,"all books")
	m.finish(9)
	check(z.final==0,"secret is gated")
	for i in 30:
		go120(y.TALE120,i)
		y.remember120()
	go120(y.SKY)
	press("За последней страницей")
	inspect()
	press("Финал Рыжика")
	inspect()
	check(y.screen==y.OUTCOME and z.final==10,"secret ending from atlas")
	for i in 10:
		m.finish(i)
		go120(y.OUTCOME)
	check(z.ends==1023,"all endings")
	var copied=Transfer.decode(Transfer.encode(game.story))
	check(copied and copied.snapshot()==game.story.snapshot(),"transfer 1.20")
	var bad=m.snapshot()
	bad.shelf[0].art[2]=16
	check(not EveningState.valid(bad),"bad art id")
	check(game.story.selected==0,"keep selection")
	game.persist()
	reload_game()
	game.free()
	await create_timer(0.35).timeout
	print("Checks: ",checks,", failures: ",failures)
	quit(int(failures>0))
