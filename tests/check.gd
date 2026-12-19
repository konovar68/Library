extends SceneTree

const Story = preload("res://story.gd")
const Mystery = Story.Mystery
const Home = Story.Apartment
const City = Story.City
const Awards = Story.Achievements
const Catalog = preload("res://catalog.gd")
const Stage = Story.Stage
const Night = Story.Night
const Rooms = Story.Rooms
const Restoration = Story.Restoration
const Garden = Story.Garden
const Cafe = Story.Cafe
const Friends = Story.Friends
const Letters = Story.Letters
const Readings = Story.Readings
const Seasons = Story.Seasons
const Town = Night.Town
const Weather = Story.Weather
const WeatherEffect = preload("res://weather_effect.gd")
const Ginger = preload("res://ginger.gd")
const Schedule = Story.Schedule
var save_path := "user://test-shift-%d.cfg" % OS.get_process_id()
var game
var shots := "res://build/"
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		push_error(message)
		failures += 1

func capture(id: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		if game.story.stage == Stage.THANKS and game.story.day == 1:
			await create_timer(0.9).timeout
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(shots + id + ".png") == OK, "screenshot")
	if game.bulletin.opened or game.guide.mode != game.guide.Mode.CLOSED or game.campaign.opened or game.apartment.opened or game.walk.opened or game.honors.opened or game.expansion.opened or game.mail.opened or game.exhibition.opened or game.readings.opened:
		var labels: Array = game.page.find_children("*", "Label", true, false)
		for i in labels.size():
			var rect: Rect2 = labels[i].get_global_rect()
			if game.apartment.opened and labels[i].text in Home.PARTS:
				check(labels[i].get_line_count() == 1, "single line category " + labels[i].text)
			for j in i:
				check(not rect.intersects(labels[j].get_global_rect()), id + " overlapping text " + labels[i].text)
	if game.page.has_node("Speech"):
		var speech = game.page.get_node("Speech")
		check(speech.position.y + speech.size.y <= game.page.get_node("Instruction").position.y - 12, id + " overflows")
	for button in game.page.find_children("*", "Button", true, false):
		check(Rect2(Vector2.ZERO, game.size).encloses(button.get_global_rect()), "outside viewport")

func check_hall(day: int) -> void:
	var decor := {}
	for image in game.page.find_children("*", "TextureRect", true, false):
		for number in range(2, day + 1):
			if image.texture == Catalog.DECOR[game.story.item_index(number)].image:
				decor[number] = image.get_global_rect()
				if number < 7:
					check(image.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED, "keep decor proportions")
	check(decor.size() == day - 1, "all purchased items visible")
	if day >= 5:
		check(not decor[4].intersects(decor[5]), "pendant below garland")
	if day == 7:
		var layers := 0
		for layer in game.page.find_children("*", "Polygon2D", true, false):
			if layer.texture == game.SHIFT:
				layers += 1
				check(layer.polygon.size() == layer.uv.size(), "matched room cutout")
				check(not Geometry2D.triangulate_polygon(layer.polygon).is_empty(), "valid foreground outline")
		check(layers == (2 if game.story.item_index(1) == 0 else 1), "cat and furniture above rug")
	if day >= 3 and decor.has(3):
		for button in game.page.find_children("*", "Button", true, false):
			if button.accessibility_name == "К окну":
				check(not decor[3].intersects(button.get_global_rect()), "wall decor clear of weather")
		if decor.has(6):
			check(not decor[3].intersects(decor[6]), "wall decor clear of candles and kettle")

func check_full_halls() -> void:
	var initial: int = game.story.choices
	for choices in [0, 127]:
		game.story.choices = choices
		game.render()
		await capture("LampHall" if choices == 0 else "ChairHall")
		check_hall(7)
	game.story.choices = initial
	game.render()

func press(value: String) -> void:
	for button in game.page.find_children("*", "Button", true, false):
		if button.accessibility_name == value:
			for down in [true, false]:
				var event := InputEventMouseButton.new()
				event.position = button.get_global_rect().get_center()
				event.button_index = MOUSE_BUTTON_LEFT
				event.pressed = down
				root.push_input(event, true)
			return
	check(false, "Missing " + value)

func launch() -> void:
	if game:
		game.free()
	game = load("res://main.tscn").instantiate()
	game.save_path = save_path
	game.atlas.go(game.atlas.Page.CLOSED)
	root.add_child(game)

func reload_game() -> void:
	var before = game.story.snapshot()
	launch()
	check(game.story.snapshot() == before, "restoring " + str(before))

func check_legacy() -> void:
	for stage in [Stage.REQUEST, Stage.THANKS, Stage.SHOP, Stage.HALL, Stage.MORNING, Stage.MEMORY]:
		var data := {"version": 1, "visitor": 2, "stage": stage, "line": 2,
			"selected": 1 if stage == Stage.REQUEST else -1,
			"last_try": 0 if stage == Stage.REQUEST else 2, "decor": 1 if stage >= Stage.SHOP else -1}
		var file := ConfigFile.new()
		file.set_value("game", "shift", data)
		file.save(save_path)
		var previous := Story.new()
		check(previous.restore(save_path), "load 0.2.0")
		check(previous.stage == stage and previous.selected == data.selected and previous.visitor == 2, "old visit")
		check(previous.choices == int(stage >= Stage.HALL), "old chair")
		if stage == Stage.MEMORY:
			previous.advance()
			check(previous.day == 2 and previous.stars == 0, "continue after old ending")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

func check_schedule() -> void:
	var first_days := {}
	for attempt in 100:
		var order := Schedule.generate()
		check(Schedule.valid(order), "valid week")
		first_days[str(order.slice(0, 3))] = true
		var previous := {}
		for day in 7:
			var visitors := []
			for pos in 3:
				var id := order[day * 3 + pos]
				var name: String = Schedule.person(id).name
				check(id > previous.get(name, -1), "chronology")
				check(name not in visitors, "no repeat within a day")
				visitors.append(name)
				previous[name] = id
			if day == 0:
				check("Соня" in visitors, "gift prerequisite")
	check(first_days.size() > 6, "different groups, not just reordering day one")
	var broken := Schedule.generate()
	broken[0] = broken[1]
	check(not Schedule.valid(broken), "invalid schedule")
	for day in range(1, 8):
		var data := Story.new().snapshot()
		data.erase("order")
		data.erase("weather")
		data.version = 2
		data.day = day
		data.visitor = 1
		data.selected = 2
		var file := ConfigFile.new()
		file.set_value("game", "shift", data)
		file.save(save_path)
		var loaded := Story.new()
		check(loaded.restore(save_path), "load 0.3.0")
		check(loaded.selected == 2 and loaded.visitor == 1, "preserve old selection")
		for i in 3:
			check(loaded.visit(i) == Schedule.person((day - 1) * 3 + i), "preserve shift")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

func check_reset() -> void:
	var data = game.story.snapshot()
	check(Schedule.valid(data.order), "new schedule")
	data.weather.erase("forecast")
	data.erase("order")
	var expected := Story.new().snapshot()
	expected.erase("order")
	expected.weather.erase("forecast")
	check(data == expected, "initial state")

func check_friend_progress(legacy := false) -> void:
	var s := Story.new()
	var counts := [0, 0, 0, 0, 0, 0, 0, 0, 0]
	for i in counts.size():
		check(Friends.person(i).portrait == Friends.PORTRAITS[i], "friend reference")
	for week in range(1, 5):
		for day in range(1, 8):
			for i in 3:
				var index := Friends.PORTRAITS.find(s.reader.portrait)
				var option: int = s.reader.options.find(s.reader.answer)
				s.choose((option + 1) % 3)
				s.give()
				for j in counts.size():
					check(s.visits(j) == counts[j], "wrong book doesn't change trust")
				s.choose(option)
				s.give()
				s.give()
				if index != -1:
					counts[index] += 1
				if legacy and day == 3 and i == 1:
					check_07_save(s, counts)
				for j in counts.size():
					check(s.visits(j) == counts[j], "single recommendation per visit")
				s.advance()
				s.skip_search()
			s.preview(0)
			s.buy()
			s.advance()
			if week == 1 and day == 1:
				s.advance()
		for j in counts.size():
			check(s.visits(j) == counts[j], "weekly trust")
			if j < 6:
				check(Friends.level(s.visits(j)) == (2 if week == 1 else 3), "level at week end")
			else:
				check(counts[j] == (0 if legacy else [0, 1, 3, 5][week - 1]), "new friend progress")
		if week < 4:
			if legacy:
				s.debut = week + 2
			s.next_week()
	if legacy:
		check_07_save(s, counts)
	var fresh := Story.new()
	fresh.hang(1)
	check(fresh.framed == -1, "cannot display locked gift")
	var bad := fresh.snapshot()
	bad.framed = 1
	check(not fresh.valid(bad), "reject unearned gift")

func check_07_save(s, counts: Array) -> void:
	var old: Dictionary = s.snapshot()
	old.version = 6
	old.erase("debut")
	old.erase("framed")
	var file := ConfigFile.new()
	file.set_value("game", "shift", old)
	file.save(save_path)
	var restored := Story.new()
	check(restored.restore(save_path) and restored.snapshot() == s.snapshot(), "0.7.0 save")
	for j in counts.size():
		check(restored.visits(j) == counts[j], "recover old trust")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

func check_friend_list() -> void:
	var before = game.story.snapshot()
	press("Меню")
	press("Места и друзья")
	press("Друзья")
	await capture("NoFriends")
	press("Соня")
	press("Подарок")
	await capture("Locked")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.friends.opened and game.friends.index == -1, "back to friends")
	press("К меню")
	press("Продолжить")
	check(game.story.snapshot() == before, "browsing never advances game")

func check_letters() -> void:
	press("Меню")
	press("Места и друзья")
	press("Друзья")
	await capture("Friends")
	for i in 6:
		press(Friends.person(i).name)
		check(game.friends.chapter == 1, "story unlocked in week one")
		await capture("Story%d" % i)
		press("Знакомство")
		await capture("Letter%d" % i)
		press("К друзьям")
	press("К меню")
	press("Продолжить")

func check_gallery() -> void:
	press("Меню")
	press("Места и друзья")
	press("Друзья")
	await capture("AllFriends")
	for i in 6:
		press(Friends.person(i).name)
		check(game.friends.chapter == 2, "gift unlocked")
		await capture("Painting%d" % i)
		press("Повесить в зале")
		check(game.story.framed == i and game.story.valid(game.story.snapshot()), "hang picture")
		if i == 0:
			press("Снять картину")
			check(game.story.framed == -1, "remove picture")
			press("Повесить в зале")
		press("К друзьям")
	press("К меню")
	press("Продолжить")
	reload_game()
	check(game.story.framed == 5, "framed gift persists")
	press("Меню")
	press("Места и друзья")
	press("Читальный зал")
	await capture("PaintingCollection")
	press("К меню")
	press("Продолжить")
	press("В зал")
	check(game.page.has_node("FriendGift"), "picture in hall")
	await capture("DecoratedHall")
	press("На вечер")

func check_paths() -> void:
	for mask in 128:
		var s := Story.new()
		for day in range(1, 8):
			for i in 3:
				s.choose(s.reader.options.find(s.reader.answer))
				s.give()
				s.advance()
				s.skip_search()
			s.preview((mask >> (day - 1)) & 1)
			s.buy()
			s.advance()
			if day == 1:
				s.advance()
		check(s.stage == Stage.FINAL and s.choices == mask and s.valid(s.snapshot()), "decor path %d" % mask)

func check_town() -> void:
	var painted := {}
	var regular_requests := {}
	for wave in range(1, 6):
		for repeat in 40:
			var order := Night.generate(wave)
			check(Night.valid(order, wave), "new neighborhood schedule")
			var daily := [0, 0, 0, 0, 0, 0, 0]
			for pos in order.size():
				var person := Night.person(order[pos], wave + 1, pos, wave)
				if person.portrait < Town.FIRST:
					if wave in [2, 3] and order[pos] < Night.FIRST_GUEST:
						regular_requests[person.request] = person.portrait
					continue
				daily[floori(pos / 3.0)] += 1
				check(person.options.count(person.answer) == 1 and person.options.size() == 3, "unique recommendation")
				for id in person.options:
					check(Catalog.BOOKS.has(id) and person.options.count(id) == 1, "available options")
				if Catalog.BOOKS[person.answer].has("painting"):
					painted[person.answer] = true
			check(daily == ([1, 1, 1, 0, 0, 0, 0] if wave == 1 else [1, 1, 1, 1, 1, 1, 0]), "regular introductions")
	check(painted.size() == 9, "all new books requested")
	for entry in Night.NEIGHBORS:
		check(regular_requests.get(entry[1].request) == entry[0], "regular readers keep their requests")
	var swapped := Night.generate(2)
	var early := swapped.find(0)
	var late := swapped.find(9)
	swapped[early] = 9
	swapped[late] = 0
	check(not Night.valid(swapped, 2), "requests out of sequence")
	# Старое сохранение с уже выбранной книгой и картиной в зале.
	var s := Story.new()
	s.week = 8
	s.debut = 9
	s.order = Night.generate()
	s.day = 3
	s.framed = 4
	s.choose(1)
	var old := s.snapshot()
	old.version = 8
	old.erase("debut")
	var cfg := ConfigFile.new()
	cfg.set_value("game", "shift", old)
	cfg.save(save_path)
	var restored := Story.new()
	check(restored.restore(save_path) and s.snapshot() == restored.snapshot(), "0.9.2 migration")
	for pos in 21:
		check(Night.person(restored.order[pos], restored.week, pos, restored.wave) == Night.person(s.order[pos], 8, pos), "old requests unchanged")
	check(restored.visits(6) == 0, "no retroactive hearts")
	var invalid := restored.snapshot()
	invalid.debut = 10
	check(not restored.valid(invalid), "invalid start week")
	restored.choose(1)
	while restored.stage != Stage.FINAL:
		finish_day(restored)
		restored.advance()
	restored.next_week()
	check(restored.wave == 1 and restored.framed == 4, "upgrade keeps gifts")
	check(restored.visit(0).portrait >= Town.FIRST or restored.visit(1).portrait >= Town.FIRST or restored.visit(2).portrait >= Town.FIRST, "new reader after upgrade")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

func check_later_schedules() -> void:
	for i in 100:
		var order := Night.generate()
		check(Night.valid(order), "valid guest order")
		for week in [2, 3]:
			for pos in order.size():
				var person := Night.person(order[pos], week, pos)
				check(person.options.count(person.answer) == 1 and person.options.size() == 3, "guest answer")
				check(person.options.has(person.surprise) and person.surprise != person.answer, "guest reaction")
				for book in person.options:
					check(Catalog.BOOKS.has(book), "existing guest book")
				check(not person.replies[person.options.find(person.answer)].ends_with(person.hint), "positive reply")

func check_forecast() -> void:
	var w := Weather.new()
	for i in 100:
		var last: int = w.forecast[-1]
		w.new_week()
		check(w.forecast[0] != last, "new weather at week boundary")
		for day in range(1, 8):
			check(Weather.valid(w.snapshot(), day), "weather schedule")
			var task := w.task(day, i + 1)
			check(task.options.count(task.answer) == 1, "unique weather answer")
			for id in task.options:
				check(id in Catalog.BOOKS, "weather book")
		for sky in 3:
			check(w.forecast.slice(0, 3).count(sky) == 1 and w.forecast.slice(3, 6).count(sky) == 1, "all guests")
	for key in ["forecast", "helped", "retry", "view", "selected", "portraits"]:
		var bad := w.snapshot()
		bad[key] = 9
		check(not Weather.valid(bad, 2), "invalid weather field")
	var s := Story.new()
	s.stage = Stage.FINAL
	s.debut = 3
	s.next_week()
	s.bookmarks = 4
	s.album = 9
	s.choose(1)
	var old := s.snapshot()
	old.erase("weather")
	old.version = 5
	old.erase("debut")
	old.erase("framed")
	var file := ConfigFile.new()
	file.set_value("game", "shift", old)
	file.save(save_path)
	var restored := Story.new()
	check(restored.restore(save_path), "load 0.6.0")
	var now := restored.snapshot()
	now.erase("weather")
	old.version = 31
	old.debut = 3
	now.erase("framed")
	check(now == old, "0.6.0 save unchanged")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

func check_window(day: int) -> void:
	var sky: int = game.story.sky
	var weather = game.story.weather
	var task: Dictionary = weather.task(day, 1)
	check(not weather.helped and not weather.retry and weather.view == Weather.View.CLOSED, "fresh encounter")
	press(game.story.book(0).title)
	var shift = game.story.snapshot()
	shift.erase("weather")
	press("К окну")
	check(game.story.weather.view == Weather.View.WINDOW, "window opens")
	check(game.sound.outside.playing and game.sound.outside.stream.loop and game.sound.active_sky == sky, "weather audio")
	await capture("Window%d" % sky)
	if day == 1:
		var effect = game.page.get_children().filter(func(node): return node is WeatherEffect and not node.icon)
		check(effect.size() == 1, "window animation")
		if effect.size() == 1:
			var before: float = effect[0].clock
			await process_frame
			await process_frame
			check(effect[0].clock > before, "animation runs")
		game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		check(game.story.weather.view == Weather.View.CLOSED, "android back closes window")
		press("К окну")
	press("Встретить гостя · " + Weather.GUESTS[sky])
	await capture("Visitor%d" % day)
	press(Catalog.BOOKS[task.answer].title)
	reload_game()
	check(game.story.weather.selected == task.options.find(task.answer), "restore window choice")
	if day == 1:
		game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		check(game.story.weather.selected == -1 and game.story.selected == 0, "back from window book")
		game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		press("Встретить гостя · " + Weather.GUESTS[sky])
	else:
		press("Назад")
	for id in task.options:
		if id != task.answer:
			press(Catalog.BOOKS[id].title)
			await capture("WindowBook" + id)
			press("Выдать книгу")
			check(game.story.weather.retry and not game.story.weather.helped, "failed weather request")
	await capture("WeatherHint%d" % day)
	reload_game()
	check(game.story.weather.retry, "weather retry saved")
	press(Catalog.BOOKS[task.answer].title)
	press("Выдать книгу")
	reload_game()
	check(game.story.weather.helped and (game.story.weather.portraits & (1 << sky)) != 0, "portrait")
	await capture("Happy%d" % day)
	press("К окну")
	if day == 3:
		check(game.story.weather.portraits == 7, "collected every portrait")
		await capture("AllWeather")
	press("Книга выдана · " + Weather.GUESTS[sky])
	game.story.weather.choose(0)
	check(game.story.weather.selected == -1, "no repeat")
	press("К окну")
	press("В библиотеку")
	var after = game.story.snapshot()
	after.erase("weather")
	check(shift == after and game.story.weather.view == Weather.View.CLOSED, "underlying selection preserved")
	press("Назад")

func check_cat_save() -> void:
	var s := Story.new()
	s.stage = Stage.FINAL
	s.debut = 3
	s.next_week()
	s.album = 5
	s.track = 1
	s.choices = 73
	var data := s.snapshot()
	data.version = 4
	data.erase("debut")
	data.erase("bookmarks")
	data.erase("hiding_place")
	data.erase("weather")
	var cfg := ConfigFile.new()
	cfg.set_value("game", "shift", data)
	cfg.save(save_path)
	var restored := Story.new()
	check(restored.restore(save_path), "0.5.0 night save")
	var previous := s.snapshot()
	previous.weather = restored.weather.snapshot()
	check(restored.snapshot() == previous, "0.5.0 game preserved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	for key in ["bookmarks", "hiding_place"]:
		data = s.snapshot()
		data[key] = 9
		check(not restored.valid(data), "invalid " + key)
	for place in 3:
		s.hiding_place = place
		check(not s.valid(s.snapshot()), "no pause before first reader")
		s.choose(1)
		s.ask()
		check(s.selected == -1 and s.line == Story.Line.REQUEST, "search blocks reader")
		check(not s.search((place + 1) % 3), "wrong shelf")
		check(s.search(place) and not s.search(place), "only one reward")

func check_search(day: int) -> void:
	var place: int = game.story.hiding_place
	var before: int = game.story.bookmarks
	var stars: int = game.story.stars
	check(game.arrival.is_stopped() and before == day - 1, "one untimed search per day")
	reload_game()
	await capture("Search%d" % place)
	press(Ginger.PLACES[(place + 1) % 3])
	check(game.story.bookmarks == before and game.story.hiding_place == place, "retry")
	await capture("Clue%d" % place)
	press("Меню")
	press("Коллекции")
	press("Тайник Рыжика · %d/7" % before)
	press("Погладить Рыжика")
	check(game.habit == 0 and game.sound.purr.playing, "purr")
	await capture("Stash%d" % before)
	press("К меню")
	press("Продолжить")
	press(Ginger.PLACES[place])
	check(game.story.bookmarks == day and game.story.stars == stars and game.found == day - 1, "found")
	await capture("Bookmark%d" % day)
	if day == 7:
		press("Открыть подарок")
		await capture("GiftCat")
		check(game.found == 7, "bonus")
	press("К читателю")
	reload_game()
	check(game.story.bookmarks == day and game.story.hiding_place == -1, "found persists")
	if day == 7:
		press("Меню")
		press("Коллекции")
		press("Тайник Рыжика · 7/7")
		await capture("Stash7")
		for entry in Ginger.FINDS:
			press(entry[0])
			check(game.bookmark_index == Ginger.FINDS.find(entry), "album details")
			press("К закладкам")
		press("К меню")
		press("Продолжить")

func check_nights() -> void:
	var old = game.story.snapshot()
	for key in ["week", "track", "album", "bookmarks", "hiding_place", "weather"]:
		old.erase(key)
	old.version = 3
	var file := ConfigFile.new()
	file.set_value("game", "shift", old)
	file.save(save_path)
	launch()
	check(game.story.week == 1 and game.story.stage == Stage.FINAL and game.story.order == old.order, "legacy concert")
	await capture("Newcomers")
	var labels := game.page.find_children("*", "Label", true, false) as Array
	check(labels.any(func(label): return "Асю, Марка и Зою" in label.text), "upcoming readers announced")
	press("Меню")
	press("Коллекции")
	press("Альбом гостей · 0/7")
	await capture("EmptyAlbum")
	press("К меню")
	press("Настройки")
	press("Мелодия · Тихий дождь")
	reload_game()
	check(game.story.track == 1 and game.sound.music.playing, "alternate track persists")
	press("Меню")
	press("Настройки")
	press("Мелодия · Между полок")
	reload_game()
	check(game.story.track == 2 and game.sound.music.playing and game.sound.music.stream.loop, "night waltz saved")
	press("Меню")
	press("Настройки")
	await capture("WaltzMenu")
	press("Мелодия · Звёздный вальс")
	press("Продолжить")
	for week in [2, 3, 4]:
		var choices = game.story.choices
		press("Начать неделю %d" % week)
		reload_game()
		check(game.story.week == week and game.story.choices == choices, "room kept")
		var seen := []
		for day in range(1, 8):
			var night_count := 0
			for i in 3:
				var person = game.story.reader
				var guest: int = game.story.guest_id
				var magic := guest >= 0
				var newcomer: bool = person.portrait >= Town.FIRST
				if newcomer:
					check(not magic, "new readers are not ghosts")
					var name: String = person.name
					await capture("Town%d" % week + name)
					press("Дружба · " + name)
					check(game.friends.index >= 6, "new friend shortcut")
					press("К стойке")
				if magic:
					night_count += 1
					seen.append(guest)
				var id := "W%dD%dV%d" % [week, day, i]
				if week <= 3:
					await capture("Request" + id)
				press(person.question)
				if magic and week <= 3:
					await capture("Guest%d_%d" % [week, guest])
				for book in person.options:
					if book != person.answer:
						var album = game.story.album
						press(Catalog.BOOKS[book].title)
						if newcomer:
							await capture("Cover" + book)
						press("Выдать книгу")
						if newcomer:
							await capture("Mood%d" % game.story.mood + person.name)
						check(game.story.album == album and game.story.stage == Stage.REQUEST, "no early reward")
						if magic and week == 2:
							await capture("Sad%d" % guest)
				press(Catalog.BOOKS[person.answer].title)
				if newcomer:
					reload_game()
					await capture("Cover" + person.answer)
				press("Выдать книгу")
				check(game.story.stage == Stage.THANKS and game.story.stars == i + 1, "late award")
				if magic:
					check(game.story.has_portrait(guest) and game.story.has_secret(guest) == (week >= 3), "album milestone")
					reload_game()
					if week <= 3:
						await capture("Gift" + id)
				press("Итоги смены" if i == 2 else "Следующий читатель")
				if i < 2:
					if game.story.hiding_place >= 0 and week >= 3:
						check(game.story.bookmarks == day - 1, "skipped searches return")
						press(Ginger.PLACES[game.story.hiding_place])
						if day == 7:
							press("Открыть подарок")
						press("К читателю")
					else:
						press("Пропустить паузу")
			check(night_count == 1, "one magical visitor per day")
			var side: int = (day + week) % 2
			var item: String = Catalog.DECOR[2 * (day - 1) + side].name
			press(item)
			var keep: bool = ((game.story.choices >> (day - 1)) & 1) == side
			press(("Оставить · " if keep else "Заменить · ") + item)
			reload_game()
			check(game.story.item_index(day) == (day - 1) * 2 + side, "room change")
			press("На ночную встречу" if day == 7 else "На следующее утро")
		check(game.story.bookmarks == (0 if week == 2 else 7), "skip, recover and retain")
		check(game.story.stage == Stage.FINAL and game.story.portrait_count() == 7, "night finale")
		if week == 2:
			await check_gallery()
		else:
			check(game.story.framed == 5, "gift stays across weeks")
		if week == 4:
			press("Меню")
			press("Места и друзья")
			press("Друзья")
			await capture("NineFriends")
			for i in range(6, 9):
				press(Friends.person(i).name)
				check(game.friends.chapter == 2, "fifth recommendation unlocks gift")
				await capture("NewGift%d" % i)
				press("Повесить в зале")
				check(game.story.framed == i and game.story.valid(game.story.snapshot()), "new painting in hall")
				press("История")
				await capture("NewStory%d" % i)
				press("К друзьям")
			press("К меню")
			press("Продолжить")
			reload_game()
			check(game.story.framed == 8, "new painting persists")
		await capture("NightFinal%d" % week)
		press("Меню")
		press("Коллекции")
		press("Альбом гостей · 7/7")
		check(game.story.can_read() == (week >= 3), "unlocked after seven secrets")
		await capture("Album%d" % week)
		for index in 7:
			check(seen.count(index) == 1, "every spirit visits")
			press(Night.GUESTS[index].name)
			check(game.album_index == index, "album page")
			if week <= 3:
				await capture("Secret%d_%d" % [week, index])
			press("К портретам")
		press("К меню")
		press("Продолжить")

func finish_day(s) -> void:
	for i in 3:
		s.choose(s.reader.options.find(s.reader.answer))
		s.give()
		s.advance()
		s.skip_search()
	s.preview(s.day % 2)
	s.buy()

func check_expansion() -> void:
	var s := Story.new()
	for i in Rooms.NAMES.size():
		check(not s.rooms.purchase(i, s.shifts), "not enough stars")
		check(not s.rooms.solve(i, 0, 0), "locked room")
	check(s.savings == 0, "new bank")
	press("Меню")
	press("Места и друзья")
	press("Расширение")
	await capture("EmptyPlan")
	press("Тайный архив")
	await capture("Unaffordable")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.expansion.index == -1, "leave preview")
	press("К меню")
	press("Продолжить")
	check(game.story.shifts == 0, "browsing keeps day")
	finish_day(s)
	check(s.savings == 2 and s.stars == 0, "daily bonus")
	s.save(save_path)
	launch()
	await capture("FirstBonus")
	press("Расширение")
	press("Детский уголок")
	await capture("FirstOffer")
	press("Открыть за 2 звезды")
	check(game.story.savings == 0, "spend exact amount")
	var rooms = game.story.rooms
	check(not rooms.purchase(0, 1) and not rooms.purchase(3, 1), "no second charge or debt")
	press("Рыжий лисёнок")
	check(game.story.savings == 1 and not rooms.available(0), "first page")
	reload_game()
	check(not game.story.rooms.available(0), "same day after reload")
	press("На следующее утро")
	check(game.story.rooms.available(0) and game.story.savings == 1, "day two morning")
	press("Меню")
	press("Места и друзья")
	press("Расширение")
	press("Детский уголок")
	press("Серп со звёздами")
	press("К помещениям")
	press("К меню")
	press("Продолжить")
	press("К стойке")
	check(not game.story.rooms.available(0), "no extra reset at counter")

	# Старое сохранение с двумя полными неделями и открытой на стойке книгой.
	s.advance()
	s.advance()
	s.debut = 4
	while s.week < 3:
		finish_day(s)
		s.advance()
		if s.stage == Stage.FINAL:
			s.next_week()
	s.choose(1)
	var old := s.snapshot()
	old.version = 7
	old.erase("debut")
	old.erase("rooms")
	var cfg := ConfigFile.new()
	cfg.set_value("game", "shift", old)
	cfg.save(save_path)
	launch()
	check(game.story.snapshot() == s.snapshot() and game.story.savings == 28, "0.8.0 upgrade")
	for day in 3:
		var funds: int = game.story.savings
		press("Меню")
		press("Места и друзья")
		press("Расширение")
		await capture("Plan%d" % day)
		for index in 4:
			press(Rooms.NAMES[index])
			if day == 0:
				await capture("Offer%d" % index)
				var price: int = Rooms.PRICES[index]
				press("Открыть за %d %s" % [price, "звезды" if price < 5 else "звёзд"])
				funds -= price
				check(game.story.savings == funds, "room cost")
			var entry: Array = Rooms.TASKS[index][day]
			var key := "%d_%d" % [index, day]
			await capture("Quest" + key)
			press(entry[2][1 - entry[3]])
			check(game.story.savings == funds and game.story.rooms.available(index), "retry is free")
			await capture("HintRoom" + key)
			press(entry[2][entry[3]])
			funds += 1
			check(game.story.savings == funds and not game.story.rooms.available(index), "page star")
			check(not game.story.rooms.solve(index, day, entry[3]), "no repeated reward")
			await capture("Page" + key)
			press("К помещениям")
		press("К меню")
		press("Продолжить")
		reload_game()
		check(game.story.savings == funds and game.story.stars == 0, "money saved separately")
		if day == 0:
			check(game.story.selected == 1, "keep reader selection")
			press("Назад")
		if day < 2:
			finish_day(game.story)
			game.story.advance()
			game.persist()
			reload_game()
	check(game.story.savings == 28 + 4 + 12 - 21, "bank reconciliation")
	press("Меню")
	press("Места и друзья")
	press("Расширение")
	await capture("CompletePlan")
	press("Тайный архив")
	press("Страница 1")
	await capture("Reread")
	check(not game.expansion.rewarded and game.story.savings == 23, "journal replay is free")
	var bad = game.story.snapshot()
	bad.rooms.progress[1] = 4
	check(not game.story.valid(bad), "bad page count")
	bad = game.story.snapshot()
	bad.rooms.today = 16
	check(not game.story.valid(bad), "bad daily flags")
	var fresh := Story.new()
	fresh.save(save_path)
	launch()
	check_reset()

func check_mail() -> void:
	var fresh := Story.new()
	fresh.write_letter(0, 0)
	check(fresh.letters == 0, "locked mail")
	for mask in [1, -1, 4096]:
		var broken := fresh.snapshot()
		broken.letters = mask
		check(not fresh.valid(broken), "invalid letter bits")
	fresh.save(save_path)
	launch()
	press("Меню")
	press("Коллекции")
	await capture("LettersMenu")
	press("Письма на полях")
	await capture("EmptyLetters")
	press("К меню")
	press("Продолжить")
	# Реальная выдача за стойкой, обе недели, в том числе три ночных автора.
	var s = game.story
	for week in [1, 2]:
		for day in 7:
			for visit in 3:
				var pos: int = day * 3 + visit
				var index := Letters.event(week, s.order[pos])
				var correct: int = s.reader.options.find(s.reader.answer)
				s.choose((correct + 1) % 3)
				s.give()
				if index >= 0:
					check(s.letter_progress(index) < 2, "wrong choice keeps letter sealed")
				s.choose(correct)
				s.give()
				if index >= 0:
					var item: Dictionary = Letters.MAIL[index]
					check(s.reader.answer == item.book, "book matches reader")
					var reply: bool = s.letter_progress(index) == 2
					check(s.reader.name == Letters.author(item, reply).name, "letter author")
					game.render()
					if index == 0:
						await capture("MailButton%d" % int(reply))
					press("Ответ" if reply else "Письмо")
					check(game.mail.index == index and game.mail.direct, "desk shortcut")
					if not reply:
						await capture("Note%d" % index)
						press(item.choices[0])
						await capture("Sent%d" % index)
						s.write_letter(index, 1)
						check(Letters.choice(s.letters, index) == 0, "one choice only")
					else:
						await capture("Card%d" % index)
					press("К стойке")
					check(s.stage == Stage.THANKS and s.stars == visit + 1 and not game.mail.opened, "mail keeps award")
				s.advance()
				s.skip_search()
			s.preview(0)
			s.buy()
			s.advance()
			if week == 1 and day == 0:
				s.advance()
		check(s.postcard_count() == week * 3, "postcards at week end")
		if week == 1:
			game.render()
			press("Меню")
			press("Коллекции")
			press("Письма на полях")
			await capture("HalfLetters")
			press("К меню")
			press("Продолжить")
			s.next_week()
	s.next_week()
	s.choose(1)
	s.save(save_path)
	launch()
	check(game.story.snapshot() == s.snapshot() and game.story.postcard_count() == 6, "letters saved")
	# Игрок обновился со старой версии, оставив открытой книгу.
	var old: Dictionary = game.story.snapshot()
	old.version = 9
	old.erase("letters")
	var cfg := ConfigFile.new()
	cfg.set_value("game", "shift", old)
	cfg.save(save_path)
	launch()
	check(game.story.selected == 1 and game.story.letters == 0, "0.10.0 migration")
	await capture("LettersBadge")
	press("Письма на полях")
	press(Letters.title(0))
	press("К письмам")
	press("К стойке")
	check(game.story.selected == 1 and not game.mail.opened, "desk mail keeps book")
	press("Меню")
	press("Коллекции")
	press("Письма на полях")
	await capture("RecoveredLetters")
	for i in Letters.MAIL.size():
		var item: Dictionary = Letters.MAIL[i]
		press(Letters.title(i))
		press(item.choices[1])
		check(game.story.postcard_count() == i + 1, "late answer unlocks postcard")
		await capture("AltCard%d" % i)
		game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		check(game.mail.opened and game.mail.index == -1, "Android back to letters")
	await capture("AllLetters")
	press("К меню")
	press("Продолжить")
	reload_game()
	check(game.story.selected == 1 and game.story.postcard_count() == 6, "selection and replies persist")
	for i in Letters.MAIL.size():
		check(Letters.choice(game.story.letters, i) == 1, "stored alternate reply")
	var broken: Dictionary = game.story.snapshot()
	broken.letters |= 3
	check(not game.story.valid(broken), "reject conflicting answers")
	game.restart()
	check_reset()
	fresh.save(save_path)

func check_seasons() -> void:
	var fresh := Story.new()
	for i in 12:
		check(Seasons.current(i + 1) == i % 4, "seasonal calendar")
	for id in 4:
		for stage in Seasons.PUZZLES[id]:
			var seen := []
			for book in stage[2]:
				check(Catalog.BOOKS.has(book) and book not in seen, "distinct exhibition books")
				seen.append(book)
		for order in Seasons.ORDERS.size():
			var state := Seasons.new()
			state.layout[id] = order
			check(state.solve(id, 4) == (order == 0), "only one correct arrangement")
	var broken := fresh.snapshot()
	broken.seasons.progress[1] = 1
	check(not fresh.valid(broken), "early summer")
	broken = fresh.snapshot()
	broken.seasons.hanging = 0
	check(not fresh.valid(broken), "unearned wreath")
	broken = fresh.snapshot()
	broken.seasons.layout[0] = 6
	check(not fresh.valid(broken), "unknown arrangement")
	fresh.seasons.swap_books(2, 0, 1, 1)
	fresh.seasons.toggle(2)
	check(fresh.seasons.snapshot() == Seasons.new().snapshot(), "future seasons locked")
	fresh.choose(1)
	fresh.save(save_path)
	launch()
	press("Календарь")
	press("Зима")
	await capture("LockedWinter")
	press("В игру")
	check(game.story.selected == 1, "calendar preserves choice")
	for id in 4:
		check(game.story.season == id, "season follows story")
		press("Меню")
		press("Коллекции")
		await capture("SeasonMenu%d" % id)
		press("Выставки")
		for step in Seasons.ROUNDS:
			var state = game.story.seasons
			check(state.progress[id] == step and state.layout[id] != 0, "new puzzle")
			await capture("Season%d_%d" % [id, step])
			press("Проверить")
			check(state.progress[id] == step and not game.exhibition.feedback.is_empty(), "wrong order gives hint")
			press(Catalog.BOOKS[state.book(id, 0)].title)
			check(game.exhibition.selected == 0, "select book")
			game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			check(game.exhibition.selected == -1 and game.exhibition.opened, "cancel swap")
			for slot in 2:
				var pos: int = Seasons.ORDERS[state.layout[id]].find(slot)
				if pos == slot:
					continue
				press(Catalog.BOOKS[state.book(id, slot)].title)
				press(Catalog.BOOKS[state.book(id, pos)].title)
			check(state.layout[id] == 0, "arranged books")
			if not id and not step:
				reload_game()
				press("Календарь")
				state = game.story.seasons
				check(state.layout[id] == 0, "arrangement persisted")
			press("Проверить")
			check(state.progress[id] == step + 1, "shelf finished")
		await capture("Charm%d" % id)
		check(game.story.seasons.hanging == id and not game.story.seasons.solve(id, 4), "one charm per exhibition")
		press("Снять украшение")
		check(game.story.seasons.hanging == -1, "remove charm")
		press("Повесить в зале")
		game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		if game.atlas.mode==game.atlas.Page.MENU:
			press("Продолжить")
		reload_game()
		var s = game.story
		check(s.seasons.hanging == id and s.savings == id * 14, "ornament saved, stars separate")
		s.selected = -1
		for day in 7:
			finish_day(s)
			if day < 6:
				s.advance()
				if s.stage == Stage.MORNING:
					s.advance()
		s.choices = 127 if id % 2 else 0
		s.decor = id % 2
		game.render()
		await capture("SeasonHall%d" % id)
		var ornament = game.page.get_node("SeasonCharm")
		for button in game.page.find_children("*", "Button", true, false):
			check(not button.get_global_rect().intersects(ornament.get_global_rect()), "seasonal charm clear of controls")
		s.advance()
		s.next_week()
		s.save(save_path)
		reload_game()
	check(game.story.season == 0 and game.story.seasons.hanging == 3, "new year retains decorations")
	press("Календарь")
	press("Осень")
	press("Повесить в зале")
	press("В игру")
	reload_game()
	check(game.story.seasons.hanging == 2, "previous seasons available")
	var old: Dictionary = game.story.snapshot()
	old.version = 10
	old.erase("seasons")
	old.letters = 1
	old.selected = 2
	var cfg := ConfigFile.new()
	cfg.set_value("game", "shift", old)
	cfg.save(save_path)
	launch()
	check(game.story.week == 5 and game.story.letters == 1 and game.story.selected == 2, "0.11.0 letters and choice")
	check(game.story.seasons.snapshot() == Seasons.new().snapshot(), "fresh shelves on migration")
	press("Календарь")
	press("Зима")
	check(game.exhibition.index == 3 and game.story.seasons.progress[3] == 0, "catch up on missed events")
	Story.new().save(save_path)

func check_readings() -> void:
	var s := Story.new()
	check(not s.can_read() and not s.record_reading(0, 0), "locked at start")
	s.week = 4
	s.order = Night.generate(s.wave)
	s.album = Story.FULL_ALBUM - 128
	check(not s.can_read() and not s.record_reading(1, 0), "missing one secret")
	s.album = Story.FULL_ALBUM
	s.letters = 2
	s.seasons.hanging = 0
	s.seasons.progress[0] = 3
	s.seasons.layout[0] = 0
	s.choose(1)
	var old := s.snapshot()
	old.version = 11
	old.erase("readings")
	var cfg := ConfigFile.new()
	cfg.set_value("game", "shift", old)
	cfg.save(save_path)
	launch()
	check(game.story.snapshot() == s.snapshot() and game.story.can_read(), "0.12.0 keeps progress and unlocks readings")
	for value in [-1, 1 << 42]:
		var broken := s.snapshot()
		broken.readings = value
		check(not s.valid(broken), "invalid stories")
	check(not s.record_reading(-1, 0) and not s.record_reading(21, 0) and not s.record_reading(1, 2), "invalid choice")
	var incomplete := s.snapshot()
	incomplete.readings = 1
	incomplete.album -= 128
	check(not s.valid(incomplete), "no endings before secrets")
	press("Меню")
	press("Коллекции")
	press("Альбом гостей · 7/7")
	press("Ночные чтения · 0/21")
	await capture("Invitations")
	press("Лунная книга")
	await capture("ClosedBook")
	press("К гостям")
	press("Лунолис")
	press("Лунолис")
	check(game.readings.first == -1, "same guest cancels")
	press("Лунолис")
	press("Складик")
	press("Сменить гостя")
	check(game.readings.first == 0 and game.readings.second == -1, "replace only second")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.readings.first == -1, "back cancels first")
	var ids := {}
	for i in 7:
		check(Readings.pair(i, i) == -1, "two different guests")
		for j in range(i + 1, 7):
			var id := Readings.pair(i, j)
			check(id >= 0 and Readings.pair(j, i) == id and not ids.has(id), "unique pair")
			ids[id] = true
	check(ids.size() == 21 and Readings.TALES.size() == ids.size(), "all 21 stories")
	for ending in 2:
		for id in Readings.TALES.size():
			var tale: Array = Readings.TALES[id]
			press(Night.GUESTS[tale[ending]].name)
			if id == 10:
				await capture("PickGuest%d" % ending)
			press(Night.GUESTS[tale[1 - ending]].name)
			check(game.readings.chapter == id, "selected pair")
			await capture("Chapter%d_%d" % [id, ending])
			press(tale[4 + ending][0])
			check(game.readings.ending == ending, "choice shown")
			check(Readings.endings(game.story.readings) == ending * 21 + id + 1, "one ending")
			await capture("Outcome%d_%d" % [id, ending])
			if id == 0:
				press("Перечитать")
				press(tale[4 + ending][0])
				check(Readings.endings(game.story.readings) == ending * 21 + 1, "no duplicates")
			press("К гостям")
		press("Лунная книга")
		if ending == 1:
			check(game.readings.epilogue == 1, "first epilogue remains available")
			press("Дальше")
			check(game.readings.epilogue == 2, "bonus page unlocked")
			game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			check(game.readings.epilogue == 1, "back to first epilogue")
			press("Дальше")
		await capture("Epilogue%d" % ending)
		press("К гостям")
		if ending == 0:
			reload_game()
			check(Readings.count(game.story.readings) == 21, "all encounters saved")
			press("Меню")
			press("Коллекции")
			press("Альбом гостей · 7/7")
			press("Ночные чтения · 21/21")
	await capture("CompletedReadings")
	press("К альбому")
	press("К меню")
	press("Продолжить")
	reload_game()
	s.readings = (1 << 42) - 1
	check(game.story.snapshot() == s.snapshot(), "all 42 endings preserved without advancing queue")
	for i in 7:
		check(Readings.count(s.readings, i) == 6, "six partners per guest")
	game.restart()
	check_reset()
	Story.new().save(save_path)

func check_cafe() -> void:
	var s := Story.new()
	check(not s.serve(0, 1, 2), "locked cafe")
	for day in 3:
		finish_day(s)
		s.advance()
		if day == 0:
			s.advance()
	check(s.shifts == 3 and not s.serve(0, 1, 2), "cafe requires room")
	var bad := s.snapshot()
	bad.recipes = 1
	check(not s.valid(bad), "closed cafe cannot have recipes")
	s.save(save_path)
	launch()
	press("Меню")
	press("Места и друзья")
	press("Расширение")
	press("Кофейня")
	press("Открыть за 6 звёзд")
	press("Книжное кафе")
	check(game.story.visits(game.cafe.guest) > 0, "met at counter")
	await capture("CafeWelcome")
	press("Рецепты · 0/9")
	press("Зоя")
	check(game.cafe.book and not game.cafe.note.is_empty(), "stranger locked")
	await capture("CafeEarly")
	press("Соня")
	press("Малина")
	press("Какао")
	game.story.effects = 0
	press("Подать")
	check(not game.sound.bell.playing, "bell respects settings")
	check(game.story.recipes == 1 and game.story.rooms.available(2), "independent of daily tasks")
	check(game.story.savings == 0 and not game.story.serve(8, 2, 0), "unmet reader")
	bad = game.story.snapshot()
	bad.recipes |= 1 << 8
	check(not game.story.valid(bad), "unmet reader in save")
	reload_game()
	check(game.story.recipes == 1, "first recipe persists")
	# Игрок обновился после ночных чтений, в середине заказа за стойкой.
	s.week = 4
	s.order = Night.generate(s.wave)
	s.album = Story.FULL_ALBUM
	s.readings = (1 << 42) - 1
	s.rooms.progress[2] = 3
	s.choose(1)
	var old := s.snapshot()
	old.version = 12
	old.erase("recipes")
	var cfg := ConfigFile.new()
	cfg.set_value("game", "shift", old)
	cfg.save(save_path)
	launch()
	check(game.story.snapshot() == s.snapshot(), "0.13.0 keeps open book, rooms and endings")
	for mask in [-1, 512]:
		bad = s.snapshot()
		bad.recipes = mask
		check(not s.valid(bad), "invalid recipe bits")
	check(not s.serve(-1, 0, 0) and not s.serve(9, 0, 0) and not s.serve(0, 0, 5), "invalid order")
	var dishes := {}
	for i in Cafe.ORDERS.size():
		var id: int = Cafe.ORDERS[i][0]
		dishes[id] = true
		for option in 9:
			if id != option:
				check(not s.serve(i, floori(option / 3.0), option % 3) and s.recipes == 0, "wrong combination")
	check(dishes.size() == 9, "one favorite per reader")
	press("Меню")
	press("Места и друзья")
	press("Расширение")
	press("Кофейня")
	await capture("CafeDoor")
	press("Книжное кафе")
	press("Рецепты · 0/9")
	await capture("CafeGuests")
	press("Соня")
	press("Кекс")
	press("Мята")
	press("Подать")
	check(not game.cafe.hint.is_empty() and not game.cafe.served, "wrong order")
	press("Какао")
	press("Подать")
	await capture("CafeHint")
	check(game.story.recipes == 0 and game.cafe.base == 1, "keep selection")
	press("Рецепты · 0/9")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.cafe.base == 1 and game.cafe.extra == 0 and not game.cafe.book, "return to tray")
	for n in 9:
		var i: int = game.cafe.guest
		var id: int = Cafe.ORDERS[i][0]
		check((game.story.recipes & (1 << i)) == 0, "prefer undiscovered recipes")
		press(Cafe.BASES[floori(id / 3.0)])
		press(Cafe.EXTRAS[id % 3])
		await capture("CafeOrder%d" % i)
		press("Подать")
		check(game.cafe.served and game.cafe.fresh and Cafe.count(game.story.recipes) == n + 1, "served")
		check(game.sound.bell.playing, "bell after serving")
		await capture("CafeServed%d" % i)
		if n < 8:
			press("Следующий гость")
	s.recipes = Cafe.COMPLETE
	check(game.story.snapshot() == s.snapshot(), "queue and stars unchanged")
	reload_game()
	press("Меню")
	press("Места и друзья")
	press("Расширение")
	press("Кофейня")
	press("Книжное кафе")
	press("Рецепты · 9/9")
	await capture("CafeChef")
	press("Погладить Рыжика")
	await capture("CafePurr")
	s.pet()
	check(not game.cafe.note.is_empty(), "chef reward")
	for i in 9:
		press(Friends.person(i).name)
		check(game.cafe.page == i, "open recipe")
		await capture("CafeRecipe%d" % i)
		press("К рецептам")
	press("Соня")
	press("Пригласить снова")
	press("Какао")
	press("Малина")
	press("Подать")
	check(game.cafe.served and not game.cafe.fresh and game.story.snapshot() == s.snapshot(), "replay")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not game.cafe.opened and game.expansion.index == 2, "return to diary")
	press("К помещениям")
	press("К меню")
	press("Продолжить")
	check(game.story.selected == 1, "resume counter")
	game.restart()
	check_reset()
	Story.new().save(save_path)

func enter_yard() -> void:
	press("Меню")
	press("Места и друзья")
	press("Расширение")
	press("Во дворик")

func check_garden() -> void:
	var s := Story.new()
	var g = s.garden
	g.install(1, 0)
	check(g.bench == -1 and not g.feed(3, 0) and not g.read(0, 0, 0), "locked garden")
	for field in ["beds", "bench", "visitor", "birds", "pages"]:
		var corrupt := s.snapshot()
		corrupt.garden.erase(field)
		check(not s.valid(corrupt), "missing garden field")
	for pair in [["beds", PackedInt32Array([0, 0, 2])], ["beds", PackedInt32Array([0])], ["bench", 1],
			["bench", 2], ["birds", 4], ["birds", 8], ["visitor", 2], ["pages", 1], ["pages", 64]]:
		var bad := s.snapshot()
		bad.garden[pair[0]] = pair[1]
		check(not s.valid(bad), "bad garden value " + str(pair))
	s.save(save_path)
	launch()
	enter_yard()
	await capture("YardStart")
	press("Летние чтения")
	press(Garden.TALES[0][0])
	check(game.yard.index == -1, "readings locked")
	press("Во дворик")
	press("Скамейки")
	press("С пледом")
	check(game.story.garden.bench == -1, "visitors unlock blanket")
	press("Дубовая")
	press("Во дворик")
	press("Цветы")
	for i in 3:
		press(Garden.FLOWERS[i])
		check(game.story.garden.beds[i] == -1, "planted")
		press("Росток " + Garden.FLOWERS[i])
		press(Garden.FLOWERS[i])
		check(game.story.garden.beds[i] == 1, "watering twice does not skip a shift")
	await capture("Watered")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.yard.section == -1, "back to garden")
	press("К птицам")
	for i in 3:
		press(Garden.BIRDS[i])
		for j in 3:
			if j != Garden.FAVORITES[i]:
				press(Garden.FOOD[j])
				check(not game.yard.fed and game.story.garden.visitor != i, "wrong food")
		await capture("ClueBird%d" % i)
		press(Garden.FOOD[Garden.FAVORITES[i]])
		check(game.story.garden.visitor == i and game.sound.song.playing, "feed and sing")
		await capture("FedBird%d" % i)
		press("Послушать")
		press("К кормушке")
	press("Во дворик")
	press("Сменить скамейку")
	press("С пледом")
	press("Изумрудная")
	check(game.story.garden.bench == 2, "flower bench still locked")
	reload_game()
	check(game.story.garden.blossoms(0) == 0 and game.story.garden.birds == 7, "garden saved")
	finish_day(game.story)
	check(game.story.garden.blossoms(game.story.shifts) == 3, "one full shift to bloom")
	game.persist()
	reload_game()
	press("Расширение")
	press("Во дворик")
	await capture("YardSpring")
	press("Скамейки")
	press("Изумрудная")
	await capture("YardBenches")
	check(game.story.garden.bench == 1, "emerald unlocked")
	press("Во дворик")
	press("К цветам 0")
	await capture("YardFlowers")
	press("Во дворик")
	press("Летние чтения")
	await capture("YardBooks")
	for i in 3:
		var tale: Array = Garden.TALES[i]
		press(tale[0])
		check(game.yard.summer() and game.story.season == 0, "summer only in story")
		for choice in 2:
			await capture("GardenStory%d_%d" % [i, choice])
			press(tale[2 + choice][0])
			check(game.yard.ending == choice and Garden.count(game.story.garden.pages) == i * 2 + choice + 1, "ending")
			await capture("GardenEnd%d_%d" % [i, choice])
			press("Перечитать")
		press(tale[2][0])
		press("К историям")
	check(game.story.garden.pages == 63 and game.story.savings == 2, "all stories and no charges")
	reload_game()
	var complete: Dictionary = game.story.garden.snapshot()
	var late := Story.new()
	late.garden.restore(complete)
	for week in [2, 3, 4]:
		late.week = week
		late.order = Night.generate(late.wave)
		late.save(save_path)
		launch()
		enter_yard()
		await capture("YardWeek%d" % week)
		check(game.story.garden.snapshot() == complete, "garden keeps blooming")
	late.album = Story.FULL_ALBUM
	late.readings = (1 << 42) - 1
	late.rooms.progress[2] = 3
	late.recipes = Cafe.COMPLETE
	late.choose(1)
	late.garden = Garden.new()
	var old := late.snapshot()
	old.version = 13
	old.erase("garden")
	var cfg := ConfigFile.new()
	cfg.set_value("game", "shift", old)
	cfg.save(save_path)
	launch()
	check(game.story.snapshot() == late.snapshot(), "0.14.0 keeps all recipes and endings")
	press("Меню")
	press("Настройки")
	press("Звуки · вкл")
	press("К меню")
	press("Места и друзья")
	press("Расширение")
	press("Во дворик")
	press("Кормушка")
	press("Воробей")
	press("Просо")
	check(not game.sound.song.playing, "garden respects mute")
	for step in 3:
		game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not game.yard.opened and game.expansion.opened, "back to plan")
	press("К меню")
	press("Настройки")
	press("Звуки · выкл")
	press("Продолжить")
	check(game.story.selected == 1, "garden preserves book")
	game.restart()
	check_reset()
	Story.new().save(save_path)

func wipe(start: int, end: int) -> void:
	var dust = game.page.get_node_or_null("Dust")
	check(dust != null, "brush available")
	if not dust:
		return
	var origin: Vector2 = dust.get_global_rect().position
	var from: Vector2 = origin + dust.center(start)
	var to: Vector2 = origin + dust.center(end)
	var down := InputEventMouseButton.new()
	down.position = from
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	root.push_input(down, true)
	if from != to:
		var motion := InputEventMouseMotion.new()
		motion.position = to
		motion.relative = to - from
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(motion, true)
	var up := InputEventMouseButton.new()
	up.position = to
	up.button_index = MOUSE_BUTTON_LEFT
	root.push_input(up, true)

func enter_workshop() -> void:
	press("Меню")
	press("Места и друзья")
	press("Расширение")
	press("Мастерская · %d/3" % game.story.restoration.finished())

func check_workshop() -> void:
	var s := Story.new()
	s.week = 4
	s.order = Night.generate(s.wave)
	s.album = Story.FULL_ALBUM
	s.readings = (1 << 42) - 1
	s.rooms.progress[2] = 3
	s.recipes = Cafe.COMPLETE
	s.garden.beds = PackedInt32Array([1, 2, 1])
	s.garden.birds = 7
	s.garden.visitor = 2
	s.garden.bench = 2
	s.garden.pages = 63
	s.choose(1)
	var old := s.snapshot()
	old.version = 14
	old.erase("restoration")
	var cfg := ConfigFile.new()
	cfg.set_value("game", "shift", old)
	cfg.save(save_path)
	launch()
	check(game.story.snapshot() == s.snapshot(), "0.15.0 keeps courtyard, cafe, readings and book")
	var empty := Restoration.new()
	var pristine := empty.snapshot()
	empty.swap(0, 0, 1)
	empty.brush(-1, 0)
	empty.brush(0, 6)
	check(not empty.stitch(0, 0) and empty.snapshot() == pristine, "no skipping steps")
	for key in ["pieces", "sewn", "cleaned"]:
		var bad := empty.snapshot()
		bad.erase(key)
		check(not Restoration.valid(bad), "missing workshop state")
	for broken in [-1, 64, 128]:
		var data := empty.snapshot()
		data.cleaned[0] = broken
		check(not Restoration.valid(data), "bad dust mask")
	var corrupt := empty.snapshot()
	corrupt.pieces[0][0] = corrupt.pieces[0][1]
	check(not Restoration.valid(corrupt) and empty.snapshot() == pristine, "snapshot independent")
	corrupt = empty.snapshot()
	corrupt.sewn[1] = 1
	check(not Restoration.valid(corrupt), "no stitch before puzzle")
	press("Меню")
	press("Места и друзья")
	press("Расширение")
	await capture("WorkshopDoor")
	press("Мастерская · 0/3")
	await capture("Workshop")
	for id in 3:
		var title: String = Restoration.TITLES[id]
		press("Обложка " + title)
		await capture("Dust%d" % id)
		wipe(0, 2)
		check(game.story.restoration.cleaned[id] == 7, "one swipe removes three spots")
		reload_game()
		enter_workshop()
		press(title)
		await capture("DustHalf%d" % id)
		wipe(3, 3)
		wipe(5, 4)
		check(game.story.restoration.step(id) == Restoration.Step.PUZZLE, "clean by tapping and swiping")
		press("Образец")
		press("Фрагмент 1")
		await capture("Puzzle%d" % id)
		game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		check(game.workshop.selected == -1 and game.workshop.guide, "back cancels selection")
		press("Скрыть образец")
		for pos in Restoration.START[id].size():
			var tiles: PackedInt32Array = game.story.restoration.pieces[id]
			if tiles[pos] != pos:
				var other := tiles.find(pos)
				press("Фрагмент %d" % (pos + 1))
				press("Фрагмент %d" % (other + 1))
				check(game.story.restoration.pieces[id][pos] == pos, "piece placed")
			if pos == 0:
				reload_game()
				enter_workshop()
				press(title)
		check(game.story.restoration.step(id) == Restoration.Step.SEW, "completed puzzle")
		game.story.effects = 0
		game.sound.update(game.story)
		game.workshop.sew(game, Restoration.PATHS[id][0])
		check(not game.sound.thread.playing, "silent stitch")
		game.story.effects = 1
		game.story.restoration.sewn[id] = 0
		press("Стежок 5")
		check(game.workshop.missed and game.story.restoration.sewn[id] == 0, "safe stitch retry")
		await capture("ThreadHint%d" % id)
		for n in 10:
			press("Стежок %d" % (n + 1))
			check(game.story.restoration.sewn[id] == n + 1, "sewn in sequence")
			var pitch := pow(2.0, game.sound.MELODIES[id][n] / 12.0)
			check(game.sound.thread.playing and is_equal_approx(game.sound.thread.pitch_scale, pitch), "stitch melody")
			if n == 5:
				reload_game()
				enter_workshop()
				press(title)
				await capture("Thread%d" % id)
		await capture("Secret%d" % id)
		check(game.story.restoration.finished() == id + 1, "one more book restored")
		var saved: Dictionary = game.story.snapshot()
		press("Повторить на копии")
		wipe(0, 2)
		check(game.story.snapshot() == saved and game.workshop.practice.cleaned[id] == 7, "practice independent")
		press("К книгам")
		press(title)
		check(game.workshop.practice == null and game.story.snapshot() == saved, "note still available")
		game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await capture("Restored")
	press("Тайна трёх записок")
	await capture("LastNote")
	press("К книгам")
	press("К помещениям")
	press("К меню")
	press("Продолжить")
	reload_game()
	check(game.story.restoration.finished() == 3, "all restored")
	var now: Dictionary = game.story.snapshot()
	now.restoration = pristine
	check(now == s.snapshot(), "same selected book and collections")
	game.restart()
	check_reset()
	Story.new().save(save_path)

func next_day(s) -> void:
	s.advance()
	if s.stage == Stage.MORNING:
		s.advance()
	if s.stage == Stage.FINAL:
		s.next_week()

func pass_shift(s: Story) -> void:
	for i in 3:
		var correct:int=s.reader.options.find(s.reader.answer)
		if s.selected!=correct: s.choose(correct)
		s.give()
		s.advance()
		s.skip_search()
	s.preview(0)
	s.buy()
	next_day(s)

func check_life() -> void:
	var s := Story.new()
	var old := s.snapshot()
	old.erase("life")
	old.version = 21
	var file := ConfigFile.new()
	file.set_value("game","shift",old)
	file.save(save_path)
	launch()
	check(game.story.snapshot() == s.snapshot(), "upgrade from 0.22")
	for field in s.life.snapshot():
		var corrupt := s.snapshot()
		corrupt.life[field] = null
		check(not s.valid(corrupt), "invalid life " + field)
	for day in 7:
		s.life.decide(s,1)
		s.life.decide(s,0)
		check(s.life.decision == 1 and Story.Life.bits(s.life.seen) == day+1, "unique event and one decision")
		pass_shift(s)
	check(s.valid(s.snapshot()), "event week saved")
	press("Меню")
	press("Места и друзья")
	await capture("Menu30")
	press("Афиша")
	await capture("Bulletin")
	press("Репутация")
	await capture("Newspaper")
	press("К афише")
	press("Сегодня")
	const n = Story.Life.News
	var event := Story.Life.event_id(game.story)
	await capture("Today")
	press(n.EVENTS[event][3])
	await capture("Decided")
	press("К афише")
	press("Судьбы")
	await capture("Neighbors")
	for i in 6:
		var task: Array = n.LIVES[i]
		press(task[0])
		press(Catalog.BOOKS[task[2][(task[3]+1)%3]].title)
		check(game.story.life.people[i] == -1, "wrong choice")
		press(Catalog.BOOKS[task[2][task[3]]].title)
		check(game.story.life.people[i] == 0, "delivered")
		press("Назад")
	press("К афише")
	press("Питомцы")
	await capture("PetCare")
	press("Снежок")
	await capture("LockedPet")
	press("Рыжик")
	for i in 3:
		press(Story.Life.PETS[i])
		for word in [["Паштет","Клубок","Подушка"],["Корм","Мышка","Корзинка"],["Сено","Мячик","Домик"]][i]:
			press(word)
			press(word + " ✓")
		await capture("Happy%d" % i)
	check(game.story.life.hearts == 9, "no double care")
	press("К афише")
	press("Поставки")
	await capture("Delivery")
	press("Дуб")
	press("Ель")
	await capture("RareFind")
	press("Назад")
	press("К афише")
	press("Моя книга")
	press("Написать книгу")
	var edit = game.page.get_node("BookTitle")
	edit.text = "Ключ от звёздной башни"
	edit.text_changed.emit(edit.text)
	press("Жанр · Сказка")
	press("Обложка · 1/3")
	press("Финал · Чудо")
	await capture("Writer")
	press("Издать книгу")
	await capture("Published")
	press("Назад")
	press("К афише")
	reload_game()
	check(game.story.life.books[0].title == "Ключ от звёздной башни", "title persisted")
	press("Меню")
	press("Места и друзья")
	press("Афиша")
	press("Порталы")
	press(n.WORLDS[0][0])
	await capture("LockedGate")
	press("К библиобусу")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await capture("Bus")
	for i in 3:
		press(n.STOPS[i])
		for j in 3:
			var task: Array = n.ROUTES[i][j]
			if j == 0: await capture("Stop%d" % i)
			press(Catalog.BOOKS[task[1][task[2]]].title)
		press("Войти в портал")
		await capture("Portal%d" % i)
		for j in 2:
			press(n.WORLDS[i][j+2])
			await capture("Relic%d%d" % [i,j])
			press("Назад")
		press("Назад")
		press("К афише")
		press("Библиобус")
	check(game.story.life.magic == 63, "six relics")
	press("К афише")
	press("Этажи")
	press("Балкон")
	await capture("NoMoney")
	press("Назад")
	press("К афише")
	press("Праздники")
	press("Зима")
	await capture("LaterFest")
	for day in 22:
		if day % 7 == 0:
			var i := day / 7
			press(Seasons.NAMES[i])
			var fest: Array = n.FESTS[i]
			await capture("Festival%d" % i)
			press(Catalog.BOOKS[fest[2][fest[3]]].title)
			press("Украсить стойку")
		pass_shift(game.story)
		game.persist()
		reload_game()
		press("Меню")
		press("Места и друзья")
		press("Афиша")
		if day < 5:
			press("Поставки")
			var parcel: Array = n.PARCELS[day+1]
			press(parcel[2][parcel[3]])
			press("Назад")
			press("К афише")
		press("Праздники")
	press("К афише")
	check(game.story.life.festivals == 15 and game.story.life.deliveries == 6, "all holidays, parcels")
	press("Судьбы")
	for i in 6:
		press(n.LIVES[i][0])
		if i == 0: await capture("Invitation")
		press("Пойти в гости")
		if i == 0: await capture("VisitSonya")
		press("Назад")
	press("К афише")
	press("Моя книга")
	press("Ключ от звёздной башни")
	await capture("Review")
	press("Назад")
	press("К афише")
	press("Этажи")
	await capture("Floors")
	var funds: int = game.story.savings
	for i in 5:
		press(Story.Life.FLOORS[i])
		if i > 0: press("Открыть помещение")
		for j in [2,0,1,3,4,5]:
			press(Story.Life.ITEMS[j])
			var surface: Control = game.page.get_node("FloorSpace")
			var at := Vector2([0.24,0.52,0.5,0.77,0.38,0.62][j],[0.83,0.9,0.97,0.81,0.76,0.74][j])
			for down in [true,false]:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = down
				e.position = surface.get_global_rect().size * at
				root.push_input(e,true)
			check(game.page.has_node("Placed%d"%j),"placed by touch")
		await capture("Loft%d" % i)
		press("Убрать предмет")
		press("Назад")
	check(game.story.savings == funds-22,"exact floor cost")
	reload_game()
	press("Меню")
	press("Места и друзья")
	press("Домой")
	press("Почитать")
	press("‹")
	await capture("HomeAuthor")
	press("В квартиру")
	press("К меню")
	press("Продолжить")
	await capture("Counter30")
	Story.new().save(save_path)

func check_more_stories() -> void:
	var s := Story.new()
	s.choose(1)
	s.mystery.endings = 7
	s.mystery.chapter = 5
	s.mystery.phase = Mystery.Phase.LOCK
	s.mystery.decisions = 5
	s.mystery.matched = 1
	var old := s.snapshot()
	old.version = 20
	for field in ["music_level", "effects_level", "afterword"]:
		old.erase(field)
	var cfg := ConfigFile.new()
	cfg.set_value("game", "shift", old)
	cfg.save(save_path)
	launch()
	check(game.story.snapshot() == s.snapshot(), "upgrade from 0.21.0 with clues and endings")
	for key in ["effects_level", "music_level"]:
		for value in [0, 6, null]:
			var bad := s.snapshot()
			bad[key] = value
			check(not s.valid(bad), "bad volume")
	var locked := Story.Afterword.new()
	locked.display(0, 0)
	locked.move(1, 0, 0)
	check(locked.snapshot() == s.afterword.snapshot(), "no access to locked reward or puzzle")
	for board in [PackedInt32Array([0]), PackedInt32Array([-1, 0, 0]), PackedInt32Array([0, 64, 0]), null]:
		var data := s.snapshot()
		data.afterword.boards = board
		check(not s.valid(data), "bad afterword board")
	check(not Story.Afterword.valid({"painting": 0, "boards": locked.boards}, 6), "locked painting")
	press("Меню")
	press("Обучение")
	await capture("GuideStart")
	press("Что ты будешь печь?")
	await capture("GuidePick")
	press(Catalog.BOOKS.garden.title)
	press("Выдать книгу")
	check(game.guide.retry, "tutorial feedback")
	await capture("GuideRetry")
	for i in [1, 2]:
		var book: Dictionary = Catalog.BOOKS[game.guide.BOOKS[i]]
		press(book.title)
		await capture("GuideSummary%d" % i)
		game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		check(game.guide.step == game.guide.Step.SELECT, "back to practice")
	press(Catalog.BOOKS.fox.title)
	press("Выдать книгу")
	await capture("GuideSuccess")
	press("Что дальше?")
	await capture("GuideNext")
	press("Повторить урок")
	press("К меню")
	check(s.snapshot() == game.story.snapshot(), "practice leaves current shift intact")
	press("Настройки")
	press("Громкость")
	press("Музыка 40")
	press("Звуки 60")
	await capture("Levels")
	var music_db: float = game.sound.music.volume_db
	var pages_db: float = game.sound.pages.volume_db
	check(is_equal_approx(music_db, -10 + linear_to_db(0.4)), "music volume")
	check(is_equal_approx(pages_db, -9 + linear_to_db(0.6)), "effects volume")
	press("Музыка 0")
	press("Звуки 0")
	await capture("LevelsOff")
	reload_game()
	check(not game.sound.music.playing and not game.story.effects, "mute saved")
	press("Меню")
	press("Настройки")
	press("Музыка · выкл")
	press("Звуки · выкл")
	check(game.sound.music.volume_db == music_db and game.sound.pages.volume_db == pages_db, "restore last volume")
	press("К меню")
	press("Кампании")
	press(Mystery.TITLE)
	press("Продолжить историю")
	press("Дневник улик")
	await capture("ClueJournal")
	check(game.story.mystery.clue_count() == 5 and game.story.mystery.journal_entry(5).is_empty(), "no spoilers")
	for i in 3:
		check(Mystery.OPTIONS[i][[1, 0, 1][i]] in game.story.mystery.journal_entry(i + 2), "journal route")
	press("Закрыть дневник")
	check(game.story.mystery.snapshot() == s.mystery.snapshot(), "journal leaves puzzle intact")
	press("К обложке")
	press("Финалы · 3/3")
	for id in 3:
		press(Mystery.END_NAMES[id])
		press("Повесить дома")
		check(game.story.afterword.painting == id, "display unlocked painting")
		press("Послесловие")
		await capture("Sequel%d" % id)
		press("Помочь Рыжику")
		press("Подсказка")
		await capture("SequelHint%d" % id)
		press("Задание")
		var item: String = game.campaign.sequel.NAMES[id] + " "
		press(item + "3")
		press("Сбросить")
		check(game.story.afterword.boards[id] == 0, "reset only this board")
		var keys: Array = [[2, 4, 6], [1, 6], [1, 1, 2]][id]
		press(item + str(keys[0]))
		await capture("Puzzle%d" % id)
		reload_game()
		press("Меню")
		press("Кампании")
		press(Mystery.TITLE)
		press("Финалы · 3/3")
		press(Mystery.END_NAMES[id])
		press("Послесловие")
		press("Продолжить")
		for next in keys.slice(1):
			press(item + str(next))
		check(game.story.afterword.solved(id) and game.story.afterword.count() == id + 1, "solve and retain others")
		await capture("SequelResult%d" % id)
		press("К развязке")
		press("К финалам")
	await capture("ArchiveComplete")
	press("В звёздную башню")
	await capture("SecretTower")
	press("Назад")
	press("К обложке")
	press("К меню")
	press("Места и друзья")
	press("Домой")
	await capture("StoryPainting")
	check(game.page.has_node("StoryPainting"), "painting above bed")
	press("К меню")
	press("Кампании")
	press(Mystery.TITLE)
	press("Финалы · 3/3")
	press(Mystery.END_NAMES[2])
	press("Снять картину")
	press("К финалам")
	press("К обложке")
	press("Продолжить историю")
	press("КОР")
	press("КА")
	press(game.campaign.NEXT[5])
	press("К обложке")
	press("Пройти ещё раз")
	press("Дневник улик")
	await capture("JournalClear")
	check(game.story.mystery.clue_count() == 0 and game.story.afterword.count() == 3, "new journal keeps rewards")
	press("Закрыть дневник")
	press("К обложке")
	press("К меню")
	press("Места и друзья")
	press("Домой")
	check(not game.page.has_node("StoryPainting"), "painting removed")
	Story.new().save(save_path)

func check_campaign() -> void:
	var s := Story.new()
	s.staff.hire(0, s)
	s.staff.assign(0, 0, s)
	s.choose(1)
	s.city.progress[2] = 3
	var old := s.snapshot()
	old.version = 19
	old.erase("mystery")
	var cfg := ConfigFile.new()
	cfg.set_value("game", "shift", old)
	cfg.save(save_path)
	launch()
	check(game.story.snapshot() == s.snapshot(), "upgrade from 0.20.0")
	for field in s.mystery.snapshot():
		for wrong in [-1, 999, null]:
			var bad := s.snapshot()
			bad.mystery[field] = wrong
			check(not s.valid(bad), "bad campaign " + field)
	for route in 8:
		var run := Mystery.new()
		for chapter in 6:
			check(run.chapter == chapter and run.phase == Mystery.Phase.STORY, "chapter order")
			if chapter >= 3:
				var outcome: int = (route >> (chapter - 3)) & 1
				var echoes := [["Огонёк", "На карте"], ["Цветы", "Лепестки"], ["Читатели", "Птицы"]]
				check(run.story_text().begins_with(echoes[chapter - 3][outcome]), "previous choice affects next chapter")
			run.advance()
			for key in Mystery.CODES[chapter]:
				var before := run.snapshot()
				check(not run.press_key(-1) and not run.press_key(99), "invalid key rejected")
				check(before == run.snapshot(), "no progress on error")
				check(run.press_key(key) and Mystery.valid(run.snapshot()), "valid puzzle progress")
			if chapter in [2, 3, 4]:
				run.choose(-1)
				check(run.phase == Mystery.Phase.CHOICE, "ignore invalid branch")
				run.choose((route >> (chapter - 2)) & 1)
			check(run.phase == Mystery.Phase.RESULT and Mystery.valid(run.snapshot()), "decision saved")
			run.advance()
		var end := 0 if route == 0 else (2 if route == 7 else 1)
		check(run.phase == Mystery.Phase.FINISHED and run.has_ending(end) and run.ending_count() == 1, "correct ending")
		check(run.decisions == route and Mystery.valid(run.snapshot()), "complete route")
		var bad := run.snapshot()
		bad.endings = 0
		check(not Mystery.valid(bad), "missing ending")
		run.replay()
		check(run.chapter == 0 and run.decisions == 0 and run.has_ending(end), "replay preserves endings")
	press("Меню")
	press("Кампании")
	await capture("MysteryMenu")
	press(Mystery.TITLE)
	await capture("MysteryCover")
	press("Финалы · 0/3")
	await capture("MysteryLocked")
	press("К обложке")
	for route in [0, 5, 7]:
		press("Начать историю" if route == 0 else "Пройти ещё раз")
		for chapter in 6:
			var id := "Case%d_%d" % [route, chapter]
			if route == 0 or chapter > 2:
				await capture(id + "Intro")
			press(game.campaign.ACTIONS[chapter])
			if route == 0:
				if chapter == 2:
					press("Повторить сигнал")
					await create_timer(0.52).timeout
					check(game.sound.thread.playing, "puzzle signal")
				await capture(id + "Lock")
			for n in Mystery.CODES[chapter].size():
				var key: int = Mystery.CODES[chapter][n]
				if route == 0 and n == 1:
					var before: Dictionary = game.story.snapshot()
					press(Mystery.KEYS[chapter][(key + 1) % Mystery.KEYS[chapter].size()])
					check(game.campaign.hint and before == game.story.snapshot(), "hint without loss")
					await capture(id + "Hint")
					reload_game()
					press("Меню")
					press("Кампании")
					press(Mystery.TITLE)
					press("Продолжить историю")
					check(game.story.mystery.matched == n, "saved puzzle prefix")
				press(Mystery.KEYS[chapter][key])
			if chapter in [2, 3, 4]:
				if route == 0:
					await capture(id + "Choice")
				var pick := (int(route) >> (chapter - 2)) & 1
				press(Mystery.OPTIONS[chapter - 2][pick])
			check(game.story.mystery.phase == Mystery.Phase.RESULT, "story follows correct answers")
			if route == 0 or chapter in [2, 3, 4]:
				await capture(id + "Result")
			press(game.campaign.NEXT[chapter])
		check(game.story.mystery.has_ending(Mystery.ending(route)), "unlocked via UI")
		await capture("Final%d" % route)
		game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		check(game.campaign.opened, "back to cover")
	reload_game()
	press("Меню")
	press("Кампании")
	press(Mystery.TITLE)
	await capture("MysteryDone")
	press("Финалы · 3/3")
	await capture("MysteryFinals")
	var all: Dictionary = game.story.snapshot()
	for i in 3:
		press(Mystery.END_NAMES[i])
		await capture("Memory%d" % i)
		press("К финалам")
	check(all == game.story.snapshot(), "archive doesn't alter story")
	press("К обложке")
	press("К меню")
	press("Продолжить")
	all.mystery = Mystery.new().snapshot()
	check(all == s.snapshot(), "retains reader, funds, home and collections")
	game.restart()
	check_reset()
	Story.new().save(save_path)

func check_apartment() -> void:
	var s := Story.new()
	s.staff.hire(0, s)
	s.staff.assign(0, 0, s)
	s.choose(1)
	s.city.progress[2] = 3
	var old := s.snapshot()
	old.version = 18
	old.erase("home")
	var cfg := ConfigFile.new()
	cfg.set_value("game", "shift", old)
	cfg.save(save_path)
	launch()
	check(game.story.snapshot() == s.snapshot(), "upgrade from 0.19.0")
	press("Меню")
	press("Места и друзья")
	await capture("ApartmentMenu")
	press("Домой")
	await capture("HomeFirst")
	press("Погладить Рыжика")
	check(game.sound.purr.playing, "purr at home")
	await capture("HomePet")
	s.pet()
	press("Кровать")
	press("Полночь")
	await capture("HomeLocked")
	check(game.story.snapshot() == s.snapshot(), "free preview without money")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.apartment.opened and game.apartment.preview < 0, "back cancels preview")
	press("Почитать")
	press("‹")
	check(game.apartment.page == 3, "one city book")
	await capture("HomeTownBook")
	press("›")
	check(game.apartment.page == 0, "book wrap")
	await capture("HomeRead")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	press("Продолжить")
	check(game.story.snapshot() == s.snapshot(), "return to reader, assignment and city unchanged")
	s = Story.new()
	check(not s.home.install(0, 1, s.savings), "no overdraft")
	for bad in [-1, 3, 10]:
		check(not s.home.install(0, bad, 20), "bad variant")
	for bad in [-1, 5, 6]:
		check(not s.home.install(bad, 0, 20), "bad category")
	var broken := s.snapshot()
	broken.home.equipped[2] = 1
	check(not s.valid(broken), "equipped but not owned")
	broken.home.purchases = 1 << 4
	check(not s.valid(broken), "purchases exceed budget")
	for invalid in [null, {}, 4, {"purchases": 0, "equipped": PackedInt32Array([1])}]:
		broken.home = invalid
		check(not s.valid(broken), "corrupt apartment")
	finish_day(s)
	s.save(save_path)
	launch()
	press("Меню")
	press("Места и друзья")
	press("Домой")
	press("Рыжик")
	press("Корзинка")
	await capture("HomeOffer")
	press("Отмена")
	check(game.story.savings == 2, "cancel purchase")
	press("Корзинка")
	press("Купить за 2 звезды")
	check(game.story.savings == 0 and game.story.home.equipped[4] == 1, "spend exact amount")
	reload_game()
	press("Расширение")
	press("Детский уголок")
	check(not game.story.rooms.purchase(0, game.story.shifts, game.story.extra_funds), "cannot double spend")
	press("К помещениям")
	press("В зал")
	check(game.story.savings == 0, "empty bank after browsing")
	s = Story.new()
	for day in 21:
		finish_day(s)
		next_day(s)
	s.city.progress.fill(6)
	s.save(save_path)
	launch()
	press("Меню")
	press("Места и друзья")
	press("Домой")
	var budget := s.savings
	for id in [1, 2]:
		for part in Home.PARTS.size():
			press(Home.PARTS[part])
			press(Home.ITEMS[part][id])
			await capture("HomeTry%d_%d" % [part, id])
			check(game.story.savings == budget and game.apartment.preview == id, "preview before purchase")
			var cost: int = Home.PRICES[part][id]
			press("Купить за %d %s" % [cost, "звезды" if cost < 5 else "звёзд"])
			budget -= cost
			check(game.story.home.equipped[part] == id and game.story.savings == budget, "decor applied")
			check(not game.story.home.install(part, id, budget), "no repeat charge")
		await capture("HomeTheme%d" % id)
		reload_game()
		press("Меню")
		press("Места и друзья")
		press("Домой")
	check(game.story.savings == 5, "all decor purchased")
	press("Почитать")
	for i in 12:
		check(game.apartment.page == i, "all stories available")
		await capture("AtHome%d" % i)
		press("›")
	press("В квартиру")
	for part in Home.PARTS.size():
		press(Home.PARTS[part])
		for id in [0, 1, 2]:
			press(Home.ITEMS[part][id])
			press("Применить")
			check(game.story.savings == budget and game.story.home.equipped[part] == id, "reuse without charge")
	press("К меню")
	press("Расширение")
	press("Зимний сад")
	press("Открыть за 4 звезды")
	check(game.story.savings == 1, "shared balance")
	reload_game()
	check(game.story.home.purchases == 1023, "all items restored after expansion")
	for mask in 1024:
		var home := Home.new()
		var total := 0
		for i in 10:
			if mask & (1 << i):
				var part := floori(i / 2.0)
				total += Home.PRICES[part][1 + i % 2]
				home.install(part, 1 + i % 2, 42 - Home.cost(home.purchases))
		check(home.purchases == mask and Home.cost(mask) == total and Home.valid(home.snapshot()), "apartment combinations")
	for n in 243:
		var state := n
		for part in 5:
			game.story.home.equipped[part] = state % 3
			state = floori(state / 3.0)
		check(game.story.valid(game.story.snapshot()) and game.story.savings == 1, "all layouts valid")
	game.restart()
	check_reset()
	Story.new().save(save_path)

func check_city() -> void:
	var s := Story.new()
	s.staff.hire(0, s)
	s.staff.assign(0, 0, s)
	s.choose(1)
	var old := s.snapshot()
	old.version = 17
	old.erase("city")
	var cfg := ConfigFile.new()
	cfg.set_value("game", "shift", old)
	cfg.save(save_path)
	launch()
	check(game.story.snapshot() == s.snapshot(), "upgrade from 0.18.0")
	for invalid in [null, 1, [1, 2, 0], PackedInt32Array([0, 0]), PackedInt32Array([-1, 0, 0]), PackedInt32Array([0, 0, 7])]:
		var broken := s.snapshot()
		broken.city = invalid
		check(not s.valid(broken), "invalid city progress")
	check(not s.city.search(-1, 0) and not s.city.search(3, 0) and not s.city.search(0, -1), "bounds on trail")
	press("Меню")
	press("Места и друзья")
	await capture("CityMenu")
	press("В город")
	await capture("CityMap")
	press("Редкие книги · 0/9")
	await capture("CityEmpty")
	press("Парк у реки · поиск 2")
	await capture("City3Step0")
	press("Скрипка")
	check(game.walk.hint and game.story.city.progress[1] == 0, "cannot skip first step")
	await capture("City3Hint0")
	press("Конверт")
	check(game.sound.purr.playing, "purr on trail")
	check(game.story.city.progress[1] == 1, "start from locked shelf")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await capture("CityResume")
	reload_game()
	press("Меню")
	press("Места и друзья")
	press("В город")
	for place in [0, 2, 1]:
		press(City.PLACES[place])
		for offset in 3:
			var id: int = place * 3 + offset
			var entry: Array = City.BOOKS[id]
			var city: City = game.story.city
			check(city.current(place) == id and not city.owns(id), "next book")
			for step in 2:
				if city.progress[place] % 2 != step:
					continue
				var target := city.answer(place)
				check(entry[4].count(target) == 1 and entry[1] != id, "reachable item")
				await capture("City%dStep%d" % [id, step])
				var before: Dictionary = game.story.snapshot()
				for wrong in entry[4]:
					if wrong != id and wrong != entry[1]:
						press(City.ITEMS[wrong])
						check(game.walk.hint and before == game.story.snapshot(), "wrong item gives free hint")
				await capture("City%dHint%d" % [id, step])
				press(City.ITEMS[target])
				check(not game.walk.hint, "clear hint")
				if step == 0:
					check(not city.owns(id), "one more step")
					if id == 0:
						reload_game()
						press("Меню")
						press("Места и друзья")
						press("В город")
						press(City.PLACES[place])
						city = game.story.city
			check(city.owns(id) and game.walk.book == id, "rare book")
			check(game.sound.bell.playing, "bell on discovery")
			await capture("RareBook%d" % id)
			if offset < 2:
				press("Искать ещё")
			else:
				check(not city.search(place, id), "no duplicate after completion")
				press("На полку")
				await capture("CityShelf%d" % place)
				press("К городу")
		await capture("CityProgress%d" % place)
	check(game.story.city.count() == 9, "complete collection")
	reload_game()
	press("Меню")
	press("Места и друзья")
	press("В город")
	press("Книжная лавка")
	press("Последняя история")
	await capture("CityFinal")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	press("К городу")
	press("Редкие книги · 9/9")
	for id in 9:
		press(City.BOOKS[id][0])
		check(game.walk.book == id and game.walk.from_shelf, "reopen book")
		press("На полку")
	press("К городу")
	press("К меню")
	press("Продолжить")
	s.city.progress.fill(6)
	check(game.story.snapshot() == s.snapshot(), "open reader, staff and wallet unchanged")
	game.restart()
	check_reset()
	Story.new().save(save_path)

func check_staff() -> void:
	var s := Story.new()
	var old := s.snapshot()
	old.version = 16
	old.erase("staff")
	var cfg := ConfigFile.new()
	cfg.set_value("game", "shift", old)
	cfg.save(save_path)
	launch()
	check(game.story.snapshot() == s.snapshot(), "upgrade from 0.17.0")
	press("Меню")
	press("Места и друзья")
	press("Расширение")
	await capture("TeamDoor")
	press("Помощники")
	await capture("MeetGardener")
	press("Агата")
	await capture("BinderLocked")
	press("Ника")
	await capture("CafeLocked")
	press("Федя")
	press("Нанять бесплатно")
	await capture("GardenTask")
	press("Уход за двориком")
	await capture("GardenAssigned")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.expansion.opened and not game.team.opened, "leave staff panel")
	press("Помощники")
	press("Отменить поручение")
	check(game.story.staff.assigned == -1, "cancel before closing")
	press("Букеты · +1 в копилку")
	reload_game()
	check(game.story.staff.assigned == 0 and game.story.shifts == 0, "job survives restart")
	finish_day(game.story)
	game.persist()
	game.render()
	await capture("FirstPay")
	check(game.story.savings == 3 and game.story.staff.jobs[0] == 1, "pay after buying")
	game.story.buy()
	reload_game()
	check(game.story.savings == 3 and game.story.staff.assigned == -1, "single payment")
	press("Расширение")
	press("Помощники")
	press("Уход за двориком")
	press("Агата")
	await capture("MeetBinder")
	press("Нанять бесплатно")
	await capture("SwitchStaff")
	press("Помощь с книгой")
	check(game.story.staff.assigned == 1, "replace pending job")
	press("К помещениям")
	await capture("TeamBusy")
	reload_game()
	next_day(game.story)
	finish_day(game.story)
	check(game.story.restoration.step(0) == Restoration.Step.PUZZLE and game.story.garden.beds[0] == 0, "only new helper worked")
	game.story.staff.assign(0, -1, game.story)
	next_day(game.story)
	finish_day(game.story)
	game.persist()
	game.render()
	await capture("TeamRank")
	check(game.story.savings == 8 and game.story.staff.jobs[0] == 2, "rank up on second job")
	press("Расширение")
	press("Зимний сад")
	press("Открыть за 4 звезды")
	press("К помещениям")
	press("Детский уголок")
	press("Открыть за 2 звезды")
	press("К помещениям")
	press("Помощники")
	press("Букеты · +2 в копилку")
	reload_game()
	next_day(game.story)
	finish_day(game.story)
	game.persist()
	game.render()
	check(game.story.savings == 6, "earn enough for cafe")
	press("Расширение")
	press("Кофейня")
	press("Открыть за 6 звёзд")
	press("К помещениям")
	press("Помощники")
	press("Ника")
	await capture("MeetBarista")
	press("Нанять бесплатно")
	await capture("CafeTask")
	press("Заказ в кафе")
	var guest: int = game.story.staff.target
	reload_game()
	check(game.story.savings == 0, "bonus stars spent on rooms")
	next_day(game.story)
	finish_day(game.story)
	check(guest >= 0 and game.story.recipes == (1 << guest), "one valid order served")
	game.persist()
	reload_game()
	game.restart()
	check_reset()

	s = Story.new()
	var staff := s.staff
	staff.hire(1, s)
	staff.hire(2, s)
	staff.assign(1, 0, s)
	check(staff.assigned == -1 and staff.jobs[1] == -1 and staff.jobs[2] == -1, "prerequisites")
	staff.hire(0, s)
	for task in 6:
		check(staff.next_task(0, s) == task, "bed or bird")
		staff.assign(0, task, s)
		finish_day(s)
		check(s.valid(s.snapshot()) and staff.result == task, "garden job valid")
		next_day(s)
	check(s.garden.blossoms(s.shifts) == 3 and s.garden.birds == 7, "garden complete")
	check(staff.next_task(0, s) == -2 and Story.Staff.skill(staff.jobs[0]) == 3, "max skill")
	s.save(save_path)
	launch()
	press("Меню")
	press("Места и друзья")
	press("Расширение")
	press("Помощники")
	await capture("MasterGardener")
	staff.assign(0, -1, s)
	finish_day(s)
	check(staff.earnings == 3, "master produces three stars")
	next_day(s)
	staff.hire(1, s)
	for task in 9:
		check(staff.next_task(1, s) == task, "next step in sequence")
		staff.assign(1, task, s)
		finish_day(s)
		check(s.valid(s.snapshot()) and staff.result == task, "restoration step valid")
		next_day(s)
	check(s.restoration.finished() == 3, "restore three books")
	check(s.rooms.purchase(Cafe.ROOM, s.shifts), "open cafe")
	staff.hire(2, s)
	var target := staff.next_task(2, s)
	staff.assign(2, target, s)
	var dish: int = Cafe.ORDERS[target][0]
	s.serve(target, floori(dish / 3.0), dish % 3)
	finish_day(s)
	check(staff.earnings == 4 and Cafe.count(s.recipes) == 1, "manual work triggers sale instead")
	next_day(s)
	for j in 8:
		staff.assign(2, staff.next_task(2, s), s)
		finish_day(s)
		check(s.valid(s.snapshot()), "cafe job valid")
		next_day(s)
	check(s.recipes == Cafe.COMPLETE, "all recipes across weeks")
	for field in ["jobs", "assigned", "target", "earnings", "last", "result"]:
		var bad := s.snapshot()
		bad.staff[field] = 100000
		check(not s.valid(bad), "bad staff " + field)
	Story.new().save(save_path)

func check_honors() -> void:
	var s := Story.new()
	check(s.achievements().xp == 0 and s.achievements().level == 1, "initial rank")
	for i in range(1, Awards.LEVELS.size()):
		var target: int = Awards.LEVELS[i]
		check(Awards.level_for(target - 1) == i and Awards.level_for(target) == i + 1, "level boundary")
	for i in [-2, 0, 5, 6]:
		s.display_reward(i)
		check(s.statuette == -1, "cannot equip locked statuette")
		var bad := s.snapshot()
		bad.statuette = i
		check(not s.valid(bad), "bad saved statuette")
	s.save(save_path)
	launch()
	press("Меню")
	press("Коллекции")
	await capture("AwardsMenu")
	press("Достижения")
	await capture("NewAwards")
	press("Из рук в руки")
	await capture("FirstGoal")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	press("Витрина")
	press("Король Рыжик")
	await capture("LockedPrize")
	check(game.honors.preview == 5 and not game.story.achievements().unlocked(5), "preview only")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	press("К меню")
	press("Продолжить")
	var answer: int = s.reader.options.find(s.reader.answer)
	press(s.book((answer + 1) % 3).title)
	press("Выдать книгу")
	check(game.story.achievements().xp == 0, "no points for retry")
	press(s.book(answer).title)
	press("Выдать книгу")
	check(game.story.achievements().xp == 10 and game.story.achievements().level == 2, "first level")
	check(game.page.has_node("MedalNotice"), "in-game reward feedback")
	await capture("FirstMedal")
	reload_game()
	press("Меню")
	press("Коллекции")
	press("Достижения")
	press("Витрина")
	await capture("FirstPrize")
	press("На стойку")
	check(game.story.statuette == 0 and game.story.achievements().xp == 10, "first reward only")
	reload_game()
	check(game.page.has_node("CounterPrize"), "prize persisted")
	await capture("Quill")
	# Старое сохранение с полными коллекциями. Новые медали выдаются за уже сделанное.
	s.week = 10
	s.order = Night.generate(s.wave)
	s.album = Story.FULL_ALBUM
	s.readings = (1 << 42) - 1
	s.letters = 1365
	s.bookmarks = 7
	s.weather.portraits = 7
	s.recipes = Cafe.COMPLETE
	s.rooms.progress.fill(3)
	s.seasons.progress.fill(3)
	s.seasons.layout.fill(0)
	s.garden.beds.fill(1)
	s.garden.birds = 7
	s.garden.visitor = 2
	s.garden.bench = 2
	s.garden.pages = 63
	for id in 3:
		for spot in 6:
			s.restoration.brush(id, spot)
		var tiles: PackedInt32Array = s.restoration.pieces[id]
		for pos in tiles.size():
			s.restoration.swap(id, pos, tiles.find(pos))
		for hole in Restoration.PATHS[id]:
			s.restoration.stitch(id, hole)
	s.choose(1)
	var old := s.snapshot()
	check(s.valid(old), "valid complete save")
	old.version = 15
	old.erase("statuette")
	var cfg := ConfigFile.new()
	cfg.set_value("game", "shift", old)
	cfg.save(save_path)
	launch()
	var all: Awards = game.story.achievements()
	check(game.story.snapshot() == s.snapshot() and all.xp == 900 and all.medals == 45 and all.level == 7, "0.16.0 full credit")
	check(not game.page.has_node("MedalNotice"), "no duplicate after migration")
	press("Меню")
	press("Коллекции")
	await capture("LegendMenu")
	press("Достижения")
	press("Назад по разделам")
	check(game.honors.group == 4, "page wrap")
	press("Дальше по разделам")
	for group in 5:
		await capture("Ranks%d" % group)
		for offset in 3:
			var id := group * 3 + offset
			press(Awards.GOALS[id][0])
			check(game.honors.goal == id and all.tiers[id] == 3, "gold detail")
			await capture("Medals%d" % id)
			press("К достижениям")
		press("Дальше по разделам")
	check(game.honors.group == 0, "cycle groups")
	press("Витрина")
	for i in 6:
		press(Awards.REWARDS[i])
		press("На стойку")
		await capture("Showcase%d" % i)
		press("К достижениям")
		press("К меню")
		press("Продолжить")
		check(game.story.statuette == i and game.story.achievements().xp == 900, "equip without XP")
		var prize: Rect2 = game.page.get_node("CounterPrize").get_global_rect()
		for button in game.page.find_children("*", "Button", true, false):
			check(not button.get_global_rect().intersects(prize), "clear of controls")
		await capture("Counter%d" % i)
		reload_game()
		check(game.story.statuette == i and game.story.selected == 1, "reward and open book persisted")
		press("Меню")
		press("Коллекции")
		press("Достижения")
		press("Витрина")
		check(game.honors.preview == i, "show equipped reward on return")
		press("Убрать со стойки")
		check(game.story.snapshot() == s.snapshot(), "same collections after removing prize")
	game.restart()
	check_reset()
	Story.new().save(save_path)

func run() -> void:
	shots += "%dx%d/" % [root.size.x, root.size.y]
	if DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots))
	check_later_schedules()
	check_legacy()
	check_schedule()
	check_paths()
	check_cat_save()
	check_forecast()
	check_friend_progress()
	check_friend_progress(true)
	check_town()
	await check_life()
	await check_more_stories()
	await check_campaign()
	await check_apartment()
	await check_city()
	await check_staff()
	await check_honors()
	await check_workshop()
	await check_garden()
	await check_cafe()
	await check_readings()
	await check_seasons()
	await check_mail()
	launch()
	await check_expansion()
	await check_friend_list()
	reload_game()
	check(game.sound.music.playing and game.sound.music.stream.loop, "loop music")
	press("Меню")
	press("Настройки")
	press("Музыка · вкл")
	press("Звуки · вкл")
	reload_game()
	check(not game.sound.music.playing and not game.story.effects, "saved sound settings")
	press("К окну")
	check(not game.sound.outside.playing, "muted window")
	press("В библиотеку")
	press("Меню")
	press("Настройки")
	press("Музыка · выкл")
	press("К меню")
	press("Коллекции")
	press("Тайник Рыжика · 0/7")
	press("Погладить Рыжика")
	check(not game.sound.purr.playing, "muted cat")
	press("К меню")
	press("Настройки")
	press("Звуки · выкл")
	press("Продолжить")
	check(game.sound.music.playing and game.sound.pages.playing, "sound preview")
	for day in range(1, 8):
		check(game.story.day == day, "next day")
		await check_window(day)
		for i in 3:
			var person: Dictionary = game.story.visit(i)
			check(game.story.visitor == i and game.story.stars == i, "next reader")
			check(person.options.count(person.answer) == 1, "unique answer")
			check(person.surprise in person.options and person.surprise != person.answer, "reaction mapping")
			var id := "%d_%d" % [day, i]
			await capture("Visit" + id)
			press(person.question)
			check(game.story.speech == person.hint, "hint")
			await capture("Hint" + id)
			press("Вспомнить просьбу")
			check(game.story.speech == person.request, "recall")
			for index in range(person.options.size()):
				if person.options[index] == person.answer:
					continue
				var title: String = game.story.book(index).title
				press(title)
				check(game.story.selected == index and game.story.mood == Story.Mood.HAPPY, "selection")
				await capture("Book" + id + str(index))
				press("Назад")
				check(game.story.selected == -1, "back")
				press(title)
				press("Выдать книгу")
				check(game.story.speech == person.replies[index], "feedback")
				check(game.story.stars == i, "no penalty")
				var expected := Story.Mood.SURPRISED if person.options[index] == person.surprise else Story.Mood.DISAPPOINTED
				check(game.story.mood == expected, "wrong book emotion")
				if day == 1:
					reload_game()
					check(game.story.mood == expected, "restored emotion")
				await capture("Retry%d_%d" % [person.portrait, expected])
			press(Catalog.BOOKS[person.answer].title)
			reload_game()
			await capture("Choice" + id)
			press("Выдать книгу")
			check(game.story.mood == Story.Mood.HAPPY, "happy again")
			check(game.story.stage == Stage.THANKS and game.story.stars == i + 1, "award")
			game.story.give()
			game.story.choose(0)
			game.story.buy()
			check(game.story.stars == i + 1 and game.story.selected == -1, "no double award or early purchase")
			reload_game()
			await capture("Thanks" + id)
			if day == 1 and i == 0:
				var prev = game.story.snapshot()
				press("Дружба · " + person.name)
				check(game.friends.chapter == 0, "first heart unlock")
				await capture("FirstFriend")
				press("К стойке")
				check(not game.friends.opened and game.story.snapshot() == prev, "return to reader")
			press("Итоги смены" if i == 2 else "Следующий читатель")
			if game.story.hiding_place >= 0:
				await check_search(day)
			elif i < 2:
				check(not game.arrival.is_stopped() and game.arrival.wait_time >= 1.6 and game.arrival.wait_time <= 3.8, "arrival delay")
				if day == 1:
					await capture("Pause")
					await game.arrival.timeout
					await process_frame
				else:
					press("Пропустить паузу")
				check(game.arrival.is_stopped() and game.page.has_node("Speech"), "arrival")
			else:
				check(game.arrival.is_stopped(), "no wait for shop")
			reload_game()
		game.story.buy()
		check(game.story.stage == Stage.SHOP and game.story.stars == 3, "no payment before choice")
		var fixture = game.story
		for i in [1 - day % 2, day % 2]:
			check(fixture.save(save_path) == OK, "shop fixture")
			launch()
			var item: String = Catalog.DECOR[2 * (day - 1) + i].name
			press(item)
			check(game.story.decor == i and game.story.stars == 3, "preview")
			reload_game()
			await capture("Shop%d_%d" % [day, i])
			press("Купить · " + item)
			game.story.preview(1 - i)
			game.story.buy()
			check(game.story.stage == Stage.HALL and game.story.decor == i and game.story.stars == 0, "only one purchase")
			reload_game()
			await capture("Hall%d_%d" % [day, i])
			check_hall(day)
		if day == 7:
			await check_full_halls()
		press("На вечер чтений" if day == 7 else "На следующее утро")
		reload_game()
		if day == 1:
			await capture("Morning")
			press("В зал")
			reload_game()
			press("К Соне")
			press("К стойке")
		press("Меню")
		press("Места и друзья")
		await capture("Menu%d" % day)
		press("Продолжить")
	check(game.story.stage == Stage.FINAL, "concert")
	await capture("Concert")
	await check_letters()
	await check_nights()
	press("В зал")
	reload_game()
	await capture("Gallery")
	press("Заново")
	press("Отмена")
	check(game.story.stage == Stage.GALLERY, "cancel")
	press("На вечер")
	press("Заново")
	press("Заново")
	reload_game()
	check_reset()
	var invalid = game.story.snapshot()
	invalid.visitor = 10
	var bad_file := ConfigFile.new()
	bad_file.set_value("game", "shift", invalid)
	bad_file.save(save_path)
	launch()
	check_reset()
	check(not game.save_warning.is_empty(), "invalid save")
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	await create_timer(0.35).timeout
	print("Checks: ", checks, ", failures: ", failures)
	quit(int(failures > 0))
