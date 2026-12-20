extends "res://tests/skyline.gd"
var u:Dictionary
var journal
func stroke(start:Vector2,offset:Vector2) -> void:
	var mouse:=InputEventMouseButton.new()
	mouse.position=start
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.pressed=true
	game._input(mouse)
	var move:=InputEventMouseMotion.new()
	move.position=start+offset
	move.relative=offset
	move.button_mask=MOUSE_BUTTON_MASK_LEFT
	game._input(move)
	mouse.position=move.position
	mouse.pressed=false
	game._input(mouse)

func run() -> void:
	var old:=Story.new()
	old.choose(0)
	old.harbor.put(3,217,367)
	var snapshot:=old.snapshot()
	snapshot.harbor.seen.resize(100)
	snapshot.version=33
	snapshot.erase("hearthbook")
	var cfg:=ConfigFile.new()
	cfg.set_value("game","shift",snapshot)
	cfg.save(save_path)
	launch()
	y=game.haven
	u=game.story.hearthbook.f
	journal=game.story.hearthbook
	check(old.snapshot()==game.story.snapshot(),"profile 1.20")
	game.atlas.go(game.atlas.Page.TITLE)
	game.render()
	press("Наш дом")
	check(y.opened and y.screen==y.HOME130,"new hub")
	for item in y.ROUTES130.slice(0,12):
		press(item[0])
		inspect()
		check(y.screen==item[2],"open "+item[0])
		press("Назад")
		check(y.screen==y.HOME130,"back "+item[0])
		await process_frame
	for i in 6:
		go120(y.CARE130)
		var prev=journal.snapshot()
		press(y.P.FOR_YOU[i][0])
		inspect()
		check(y.screen==y.GIFT130,"care")
		prev.comfort=1
		check(prev==journal.snapshot(),"private choice")
		press("Остаться у окна")
		check(y.screen==y.STAY,"window")
		press("Назад")
		press("Назад")
		check(y.pause_choice==-1,"forget choice")
	go120(y.TALE130)
	for i in 100:
		var j:=i/5
		if i%5==0:
			inspect()
			press(y.P.CAST[j][7+3*(j%2)])
			check(u.paths[j]==j%2+1,"selected")
		var q:Array=y.puzzle(i)
		check(q.size()==4 and q[1]!=q[2] and q[1]!=q[3] and q[2]!=q[3],"choices "+str(i))
		inspect()
		press(q[2])
		check(u.page==i,"retry")
		press(q[1])
		check(u.page==i+1,"solve "+str(i))
		await process_frame
	check(u.opened.count(1)==40,"all books")
	journal.end_book(12)
	check(not u.ending,"secret gated")
	go120(y.DREAM130)
	y.see_dream(1)
	for i in 13:
		journal.end_book(i)
		go120(y.TALE130)
		check(u.ending==i+1,"ending")
		go120(y.END130,i)
	for i in 40:
		go120(y.SHELF130,i)
		y.mark130()
	for i in 20:
		go120(y.FRIENDS130,i)
		y.lend130(i,1-i%2)
		go120(y.RECORD130,i)
		check(game.calm.active and game.calm.players[0].stream.resource_path.ends_with("vinyl%d_130.ogg" % i),"vinyl")
		await process_frame
	go120(y.MIX130)
	y.mix130(false)
	y.level130(0)
	y.toggle_rain()
	y.mix130(true)
	check(u.levels[0]==3 and u.rain==0,"mix")
	go120(y.LISTEN130)
	y.push(y.SHELF130)
	game.render()
	check(game.calm.active and game.calm.players[0].stream.resource_path.ends_with("vinyl19_130.ogg"),"music while reading")
	for i in 10:
		go120(y.PORTAL130,i)
		for j in 3:
			y.travel_step(0)
			game.render()
			inspect()
	check(u.world.count(3)==10,"worlds")
	for i in 3:
		go120(y.KIDS130,i)
		y.first_book([0,7,12][i],1)
		y.grow130()
		go120(y.STORY130,i)
		go120(y.DREAM130,i)
	for i in 12:
		go120(y.DRAW130)
		y.cue=i
		y.save_art()
		go120(y.ART130,i)
	for i in 4:
		go120(y.SEASON130,i)
		for j in 4:
			y.react130()
			game.render()
			inspect()
	for i in 100:
		go120(y.PAST130,i)
		u.event=i
		y.day_choice(1)
		await process_frame
	check(u.incidents.count(1)==100,"incidents")
	go120(y.ROOM130)
	for i in 4:
		y.paint130(i)
		go120(y.PLAN130,i)
	for i in 4:
		y.a.chosen=100+25*i
		go120(y.ITEMS,0)
		y.put_item(y.a.chosen)
		check(y.a.seen[y.a.chosen]==1,"new furniture tracked")
		await process_frame
	go120(y.CAT130)
	var cat=y.room_cat
	stroke(cat.position+cat.pos-Vector2(0,55),Vector2(-45,0))
	check(u.cat==1 and u.finds==1 and not cat.held,"petting gesture")
	go120(y.WING)
	var object=y.a.objects[-1]
	var previous:int=object[2]
	stroke(y.nodes[y.a.objects.size()-1].get_rect().get_center(),Vector2(65,0))
	check(object[2]!=previous and y.drag==-1 and u.cat==1,"drag only furniture")
	journal.save_layout(1,y.a,1)
	y.a.objects.clear()
	journal.restore_layout(1,y.a)
	check(y.a.objects.size()==5 and u.plans[0].objects==snapshot.harbor.objects,"layouts")
	go120(y.PLAN130,1)
	for i in 35:
		journal.remember(i,i%2,1)
		go120(y.RETURN130,i)
	for i in y.album_entries().size():
		go120(y.PHOTO130,i)
		await process_frame
	check(journal.valid(u),"save valid")
	var bad=journal.snapshot()
	bad.plans[1].objects[0][1]=200
	check(not journal.valid(bad),"bad plan")
	check(game.story.selected==0,"keep book")
	var copied=Transfer.decode(Transfer.encode(game.story))
	check(copied and copied.snapshot()==game.story.snapshot(),"transfer 1.30")
	game.persist()
	reload_game()
	game.free()
	await create_timer(0.35).timeout
	print("Checks: ",checks,", failures: ",failures)
	quit(int(failures>0))
