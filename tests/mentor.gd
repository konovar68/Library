extends "res://tests/check.gd"

const Transfer = preload("res://keepsake.gd")
const Page = preload("res://atlas_panel.gd").Page

func has_button(label:String) -> bool:
	for b in game.page.find_children("*","Button",true,false):
		if b.accessibility_name==label: return true
	return false

func back() -> void:
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)

func fits() -> void:
	for b in game.page.find_children("*","Button",true,false):
		check(Rect2(Vector2.ZERO,game.size).encloses(b.get_global_rect()),"button inside: "+b.accessibility_name)
	for label in game.page.find_children("*","Label",true,false):
		check(label.get_line_count()<=label.get_visible_line_count(),"visible: "+label.text)

func migration() -> void:
	var s:=Story.new()
	pass_shift(s)
	s.choose(1)
	var old := s.snapshot()
	old.version=28
	for key in ["lesson","simple_menu","idle_tips","pet_day"]: old.erase(key)
	var file := ConfigFile.new()
	file.set_value("game","shift",old)
	file.save(save_path)
	var restored := Story.new()
	check(restored.restore(save_path),"0.74 save")
	s.lesson=s.Lesson.DONE
	check(restored.snapshot()==s.snapshot(),"old profile retains all progress and full menu")
	for key in ["lesson","simple_menu","idle_tips","pet_day"]:
		var broken := restored.snapshot()
		broken[key]=99
		check(not restored.valid(broken),"reject invalid "+key)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

func run() -> void:
	migration()
	launch()
	var nav = game.atlas.nav
	var m = nav.mentor
	game.story.legacy.options[0]=2
	game.atlas.go(Page.TITLE)
	game.render()
	fits()
	press("Начать с Рыжиком")
	check(game.story.simple_menu and game.page.has_node("MentorTip"),"start guided shift")
	press(game.story.reader.question)
	check(game.story.line==Story.Line.HINT,"ask first")
	var wrong:int=(game.story.reader.options.find(game.story.reader.answer)+1)%3
	press(game.story.book(wrong).title)
	press("Выдать книгу")
	check(game.story.issued==0 and game.story.line==Story.Line.FEEDBACK,"safe retry")
	press("Меню")
	fits()
	check(has_button("Моя смена") and has_button("Полное меню"),"simple menu")
	press("Задания")
	fits()
	press("Погладить Рыжика")
	press("Погладить Рыжика")
	press("К меню")
	check(nav.overlay==nav.TASKS and m.progress(game.story)[2],"task from hideout")
	press("Свернуть")
	reload_game()
	nav = game.atlas.nav
	m = nav.mentor
	check(game.story.simple_menu and game.page.has_node("MentorTip"),"resume guided lesson")
	var s:Story=game.story
	for i in 3:
		if s.hiding_place>=0 or not game.arrival.is_stopped(): press("Пропустить паузу")
		press(s.book(s.reader.options.find(s.reader.answer)).title)
		press("Выдать книгу")
		check(s.issued==i+1 and s.stars==i+1,"star for book")
		press("Следующий читатель" if i<2 else "Итоги смены")
	check(s.stage==Stage.SHOP and game.page.has_node("MentorTip"),"shop guidance")
	press(Catalog.DECOR[0].name)
	press("Купить · "+Catalog.DECOR[0].name)
	check(s.lesson==s.Lesson.DONE and m.progress(s).count(true)==4,"finish lesson and daily goals")
	press("На следующее утро")
	press("К стойке")
	check(m.progress(s).count(true)==0 and s.day==2,"reset daily tasks")
	game.page.get_node("IdleTip").timeout.emit()
	check(game.page.has_node("MentorTip"),"idle advice")
	press("Скрыть подсказку")
	await process_frame
	check(not game.page.has_node("MentorTip"),"dismiss tip")
	press("Меню")
	press("Помощь")
	fits()
	press("Подсказки · вкл")
	press("Справочник")
	fits()
	for i in m.ARTICLES.size():
		var entry:Array=m.ARTICLES[i]
		press(entry[0])
		fits()
		press(entry[2])
		if i==0:
			check(game.page.has_node("MentorTip"),"manual hints still work")
			press("Меню")
			press("Помощь")
			press("Справочник")
		else:
			if i==5: back()
			back()
			check(nav.overlay==nav.ARTICLE and game.atlas.mode==Page.MENU,"return to help "+entry[0])
			back()
	back()
	press("Полное меню")
	press("Продолжить")
	check(not s.simple_menu and not game.page.has_node("IdleTip"),"full mode without nudges")
	press("Меню")
	press("Помощь")
	press("Смена с Рыжиком")
	check(game.page.has_node("MentorTip"),"repeat lesson")
	press("Меню")
	press("Помощь")
	press("Завершить урок")
	press("Простое меню")
	for d in range(2,9):
		press("Библиотека")
		fits()
		var rows:Array=m.path_rows(game)
		for j in rows.size():
			check(has_button(rows[j][0])==(j<d),"day %d, %s" % [d,rows[j][0]])
		back()
		if d<8:
			pass_shift(s)
			game.render()
	check(Transfer.decode(Transfer.encode(s)).snapshot()==s.snapshot(),"settings and tasks transfer")
	game.free()
	await create_timer(0.35).timeout
	print("Checks: ",checks,", failures: ",failures)
	quit(int(failures>0))
