extends "res://tests/check.gd"

const Transfer=preload("res://keepsake.gd")
const D=Story.District

func fits() -> void:
	for b in game.page.find_children("*","Button",true,false):
		check(Rect2(Vector2.ZERO,game.size).encloses(b.get_global_rect()),"inside "+b.accessibility_name)
	for label in game.page.find_children("*","Label",true,false):
		check(label.get_line_count()<=label.get_visible_line_count(),"visible "+label.text)

func run() -> void:
	var old:=Story.new()
	old.choose(0)
	var snap:=old.snapshot()
	snap.version=29
	snap.erase("district")
	var cfg:=ConfigFile.new()
	cfg.set_value("game","shift",snap)
	cfg.save(save_path)
	launch()
	var v=game.district
	var s=game.story
	var d:D=s.district
	check(s.snapshot()==old.snapshot(),"0.80.0 selected book migrated")
	var a:=d.state
	s.legacy.options[0]=2
	press("Меню")
	press("Поиск по игре")
	press("Закрепить · Мой день")
	check(a.pins.size()==1,"pinned")
	press("К меню")
	press("Избранное")
	press("Мой день")
	check(game.hearth.opened,"pinned shortcut")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	press("К меню")
	press("Город читателей")
	await capture("city90")
	fits()
	press("Гость витрины")
	press("Тайны старого замка")
	check(d.visits(1)==0 and not v.note.is_empty(),"wrong choice retries")
	await capture("guest90")
	press("Первый мазок")
	check(d.recall(1,0)==D.TALES[1][0][3],"choice A")
	press("Навестить в городе")
	fits()
	press("Назад")
	press("Витрина")
	press("Тема · Искусство")
	check(d.guest(1)==2,"window targets postman")
	press("Назад")
	press("В меню")
	check(s.selected==0,"selection preserved")
	pass_shift(s)
	game.persist()
	var original:=Story.new()
	check(original.restore(save_path+".day1") and original.day==1 and original.selected==0,"first day copy")
	var day2:Dictionary=s.snapshot()
	game.profiles.rewind(game,".day1")
	check(game.story.snapshot()==original.snapshot(),"rewind")
	game.profiles.rewind(game,".undo")
	check(game.story.snapshot()==day2,"undo")
	s=game.story
	d=s.district
	a=d.state
	for i in [0,1,3,4,5]: d.invite(i)
	check(D.members(a.invites).size()==4,"maximum four")
	d.meet()
	check(a.club==3 and a.bonds[1]==3,"joint project")
	var issue:=d.issue(s.week)
	d.meet()
	check(d.issue(s.week)==issue and d.bestseller(issue[1])==D.BOOKS[0],"once per week and bestseller")
	for i in 6:
		pass_shift(s)
		game.persist()
	check(s.week==2 and not a.club and a.archive[0]==issue,"archived issue")
	check(original.restore(save_path+".day1") and original.calendar_day==7,"rotating backups")
	for i in 8:
		for n in range(d.visits(i),5):
			check(not d.recommend(i,2) and d.visits(i)==n,"wrong free")
			check(d.recommend(i,n%2),"recommend")
			check(d.recall(i,n)==D.TALES[i][n][3+n%2],"different responses")
		check(not d.recommend(i,0),"five per reader")
	check(d.helped()==255 and d.guest(2)==-1,"all guests")
	for section in v.TITLES.size():
		v.open(section)
		game.render()
		fits()
		await process_frame
	v.open(v.SECRET)
	game.render()
	for i in 6:
		press(D.RELICS[i][2+D.ANSWERS[i]])
		check(a.secret==i+1,"secret %d" % i)
	v.open(v.CAT)
	game.render()
	press("Шаг 4")
	check(a.pos==20,"cannot teleport")
	var paths:=[
		[21,22,23,22,21,20,15,10,5,0,1,2,7,12,13,14,9,4],
		[15,10,11,12,7,2,1,0,1,2,7,12,11,10,15,20,21,22,23,24,19,14,9,4],
		[21,16,11,10,5,0,1,2,3,8,13,14,13,8,3,4]]
	for i in 3:
		for cell in paths[i]: press("Шаг %d" % cell)
		check(a.level==i+1,"cat level "+str(i))
		await process_frame
	v.open(v.INK)
	game.render()
	for i in 4:
		if i: press("Пройти заново")
		for n in 20:
			var q:Array=D.PUZZLES[n]
			press(q[3])
			check(a.puzzle==n,"retry")
			press(q[2])
			check(a.puzzle==n+1,"puzzle")
			if not i: fits()
			await process_frame
		press(D.ENDINGS[i][0])
		check(a.finale==i+1,"ending")
	press("Войти в башню")
	check(a.endings==15,"all endings")
	v.open(v.FAIR)
	game.render()
	press("Открыть праздник")
	press("темно")
	check(a.photo==255 and v.screen==v.PHOTO,"group photo")
	fits()
	await capture("festival90")
	check(s.valid(s.snapshot()),"valid city state")
	var transfer=Transfer.decode(Transfer.encode(s))
	check(transfer!=null and transfer.snapshot()==s.snapshot(),"all progress transferred")
	for k in ["paths","votes","bonds","archive","photo","level","pins","puzzle","invites"]:
		var corrupt:Dictionary=s.snapshot()
		corrupt.district[k]=9999
		check(not s.valid(corrupt),"reject corrupted "+k)
	v.open(v.COPIES)
	game.render()
	press("Интерфейс · крупный")
	await process_frame
	await process_frame
	check(root.content_scale_size.x==800,"compact")
	game.free()
	await create_timer(0.35).timeout
	print("Checks: ",checks,", failures: ",failures)
	quit(int(failures>0))
