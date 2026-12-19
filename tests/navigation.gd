extends "res://tests/check.gd"

func run() -> void:
	launch()
	var nav = game.atlas.nav
	game.story.choose(0)
	game.story.legacy.options[0]=2
	game.render()
	press("Меню")
	press("Поиск по игре")
	var count := 0
	var seen := {}
	for entry in nav.directory(game):
		var title:String = entry[0]
		nav.query = title
		game.render()
		var buttons:Array = game.page.find_children("*","Button",true,false).filter(
			func(b): return b.accessibility_name==title)
		# В «Летописи» и на «Афише» есть одноимённые разделы.
		var n:int = seen.get(title,0)
		seen[title] = n+1
		check(buttons.size()>n,"find "+title)
		if buttons.size()<=n: continue
		buttons[n].pressed.emit()
		if not title.begins_with("Музыка ·") and not title.begins_with("Звуки ·") and not title.begins_with("Мелодия ·"):
			check(not game.page.has_node("SectionSearch"),"open "+title)
		for i in 5:
			if game.page.has_node("SectionSearch"): break
			game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		check(game.page.has_node("SectionSearch") and nav.query==title,"return from "+title)
		check(game.story.selected==0,"keep book after "+title)
		count+=1
		await process_frame
	print("Routes: ",count)
	press("К меню")
	for tab in nav.TABS+["Настройки"]:
		press(tab)
		for label in game.page.find_children("*","Label",true,false):
			check(label.get_line_count()==1,"fits: "+label.text)
	press("Продолжить")
	check(game.atlas.mode==game.atlas.Page.CLOSED and game.story.selected==0,"resume with book")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.story.selected==-1,"unselect before leaving")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.atlas.mode==game.atlas.Page.MENU and nav.tab==nav.HOME,"system back opens main menu")
	press("Настройки")
	press("К заставке")
	check(game.atlas.mode==game.atlas.Page.TITLE,"return to title")
	game.free()
	await create_timer(0.3).timeout
	print("Checks: ",checks,", failures: ",failures)
	quit(int(failures>0))
