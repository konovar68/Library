extends "res://tests/check.gd"

const K=preload("res://last_keeper.gd")
const F=Story.Festival
const Transfer=preload("res://keepsake.gd")

func inspect_page() -> void:
	for b in game.page.find_children("*","Button",true,false):
		check(Rect2(Vector2.ZERO,game.size).encloses(b.get_global_rect()),"inside "+b.accessibility_name)
	for l in game.page.find_children("*","Label",true,false):
		check(l.get_line_count()<=l.get_visible_line_count(),"visible "+l.text)
		check(l.position.y+l.size.y<=game.size.y,"within page "+l.text)

func run() -> void:
	var old:=Story.new()
	old.choose(0)
	var snap:=old.snapshot()
	snap.version=30
	snap.erase("festival")
	var cfg:=ConfigFile.new()
	cfg.set_value("game","shift",snap)
	cfg.save(save_path)
	launch()
	var y=game.year
	var s=game.story
	var v:F=s.festival
	var a:=v.f
	check(s.snapshot()==old.snapshot(),"0.90.0 upgrade")
	press("Меню")
	press("Раздел · Истории")
	press("Последний хранитель")
	press("Свеча")
	check(a.chapter==0 and y.note!="","retry")
	s.legacy.options[0]=2
	for n in 35:
		var pair:=K.leaf(n)
		check(pair.x in range(30),"chapter")
		inspect_page()
		press(K.LEAVES[pair.x][pair.y][1])
		check(a.chapter==n+1,"lock "+str(n))
		await process_frame
	check(K.leaf(35).x==-1,"35 locks")
	v.finish(6,s)
	check(a.ending==0,"locked secret")
	for i in 6:
		press(K.FINALS[i][0])
		check(a.ending==i+1,"ending")
		press("Открыть другой финал")
	press("Назад")
	press("Шесть миров")
	for i in 6:
		for j in 3:
			press(y.T.WORLDS[i][j+3][1])
			check(a.worlds[i]==j+1,"world goal")
		inspect_page()
		press("Далее ›")
		await process_frame
	press("Назад")
	press("Прыжки Рыжика")
	var rim:=[20,15,10,5,0,1,2,3,4,9,14,19,24,23,22,21]
	for i in 20:
		check(v.board(i).size()==25,"floor")
		for j in range(1,32):
			var p:int=rim[j%16]
			if i==0: press("Прыжок "+str(p))
			else: v.jump(p)
			if a.level!=i: break
		check(a.level==i+1,"can finish floor "+str(i))
		await process_frame
	game.render()
	press("Домик Рыжика")
	press("Другая поза")
	check(y.index==1,"animated kitten")
	y.show(y.AUTHOR)
	game.render()
	press("Издать сказку")
	check(a.books.size()==1 and a.visitor==1,"published")
	press("Угостить героя чаем")
	press("Мои книги")
	press("Продолжение")
	check(a.draft==27 and "II" in a.title,"sequel")
	var code:=v.code()
	v.change(0)
	check(not v.import_book(code+"X") and v.import_book(code) and a.draft==27,"import")
	for i in 8:
		for j in 5: s.district.recommend(i,j%2)
		for n in 10:
			a.dates[i]=0
			v.reply(s,i,n%2)
			check(F.count(a.paths[i])==n+1 and not v.awaiting(s,i),"encounter and delay")
		y.show(y.RETURNS,i)
		game.render()
		inspect_page()
		await process_frame
	check(v.visits()==80 and a.mementos==255,"80 visits")
	for i in 3:
		for j in 6:
			a.reunion[i]=0
			v.respond(s,i,j%2)
		check(F.count(a.families[i])==6,"family")
	for i in 6: v.order(i,s)
	v.lend(0,s)
	check(a.loans[0]==0,"delivery not due")
	for j in 3:
		pass_shift(s)
		for i in 6: v.lend(i,s)
	check(a.autographs==63,"all autographs")
	for k in 5:
		y.show(y.ROOMS,k)
		a.free=1
		game.render()
		press("Открыть зал")
		press(y.T.WINGS[k][2][0])
		check(a.room_events[k]==1,"room")
	for i in range(64,104):
		s.era.put(i%24,i,3)
		check(s.valid(s.snapshot()),"legal furniture")
	s.era.store_plan(2)
	y.show(y.DESIGN)
	game.render()
	press("Расставить мебель")
	press("Предмет 65")
	check(game.heritage.chosen==64,"chair")
	game.heritage.opened=false
	s.district.state.puzzle=20
	s.district.state.endings=1
	s.district.state.finale=1
	v.finish(6,s)
	check(a.ends==127,"all endings")
	y.show(y.PARTY)
	game.render()
	press("Зажечь тысячу огней")
	check(a.party==1 and a.album[0]==255,"gathering")
	check(s.valid(s.snapshot()),"full profile valid")
	var decoded=Transfer.decode(Transfer.encode(s))
	check(decoded and decoded.snapshot()==s.snapshot(),"restore finished game")
	for k in ["paths","titles","old_titles","worlds","families","orders","draft","chapter","level","ending","album","shelf","hints","totals"]:
		var corrupt:Dictionary=s.snapshot()
		corrupt.festival[k]=null
		check(not s.valid(corrupt),"reject "+k)
	for i in [y.LIB,y.CITY,y.STORIES,y.ME,y.AUTHOR,y.MEMORY,y.PHOTO100,y.OPTIONS,y.HOUSE,y.FAMILY,y.BOOK,y.REVIEW,y.ROOMS]:
		y.show(i,0)
		game.render()
		inspect_page()
		await process_frame
	y.show(y.OPTIONS)
	game.render()
	press("English · beta")
	check(game.localize("Стойка")=="Desk","English UI")
	press("Русский")
	y.show(y.RESET)
	game.render()
	press("Сохранить копию и начать")
	check(game.story.shifts==0 and game.story.festival.f.legacy==127 and game.story.festival.f.album==a.album,"new game")
	check(game.story.valid(game.story.snapshot()),"inherited profile")
	var previous:=Story.new()
	check(previous.restore(game.save_path+".undo") and previous.festival.f.ends==127,"undo")
	game.free()
	await create_timer(0.35).timeout
	print("Checks: ",checks,", failures: ",failures)
	quit(int(failures>0))
