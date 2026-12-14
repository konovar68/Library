extends SceneTree

const Story = preload("res://story.gd")
const Catalog = preload("res://catalog.gd")
const Stage = Story.Stage
var save_path := "user://test-shift-%d.cfg" % OS.get_process_id()
var game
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
		check(root.get_texture().get_image().save_png("res://build/%s.png" % id) == OK, "screenshot")
	if game.page.has_node("Speech"):
		var speech = game.page.get_node("Speech")
		check(speech.position.y + speech.size.y <= game.page.get_node("Instruction").position.y - 12, id + " overflows")
	for button in game.page.find_children("*", "Button", true, false):
		check(Rect2(Vector2.ZERO, game.size).encloses(button.get_global_rect()), "outside viewport")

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

func check_paths() -> void:
	for mask in 128:
		var s := Story.new()
		for day in range(1, 8):
			for i in 3:
				s.choose(s.reader.options.find(s.reader.answer))
				s.give()
				s.advance()
			s.preview((mask >> (day - 1)) & 1)
			s.buy()
			s.advance()
			if day == 1:
				s.advance()
		check(s.stage == Stage.FINAL and s.choices == mask and s.valid(s.snapshot()), "decor path %d" % mask)

func run() -> void:
	check_legacy()
	check_paths()
	launch()
	check(game.sound.music.playing and game.sound.music.stream.loop, "loop music")
	press("Меню")
	press("Музыка · вкл")
	press("Страницы · вкл")
	reload_game()
	check(not game.sound.music.playing and not game.story.effects, "saved sound settings")
	press("Меню")
	press("Музыка · выкл")
	press("Страницы · выкл")
	press("Продолжить")
	check(game.sound.music.playing and game.sound.pages.playing, "sound preview")
	for day in range(1, 8):
		check(game.story.day == day, "next day")
		for i in 3:
			var person := Catalog.visit(day, i)
			check(game.story.visitor == i and game.story.stars == i, "next reader")
			check(person.options.count(person.answer) == 1, "unique answer")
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
				check(game.story.selected == index, "selection")
				await capture("Book" + id + str(index))
				press("Назад")
				check(game.story.selected == -1, "back")
				press(title)
				press("Выдать книгу")
				check(game.story.speech == person.replies[index], "feedback")
				check(game.story.stars == i, "no penalty")
				await capture("Retry" + id + str(index))
			press(Catalog.BOOKS[person.answer].title)
			reload_game()
			await capture("Choice" + id)
			press("Выдать книгу")
			check(game.story.stage == Stage.THANKS and game.story.stars == i + 1, "award")
			game.story.give()
			game.story.choose(0)
			game.story.buy()
			check(game.story.stars == i + 1 and game.story.selected == -1, "no double award or early purchase")
			reload_game()
			await capture("Thanks" + id)
			press("Итоги смены" if i == 2 else "Следующий читатель")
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
		press("На вечер чтений" if day == 7 else "На следующее утро")
		reload_game()
		if day == 1:
			await capture("Morning")
			press("В зал")
			reload_game()
			press("К Соне")
			press("К стойке")
		press("Меню")
		await capture("Menu%d" % day)
		press("Продолжить")
	check(game.story.stage == Stage.FINAL, "concert")
	await capture("Concert")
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
	check(game.story.snapshot() == Story.new().snapshot(), "restart")
	var invalid = game.story.snapshot()
	invalid.visitor = 10
	var bad_file := ConfigFile.new()
	bad_file.set_value("game", "shift", invalid)
	bad_file.save(save_path)
	launch()
	check(game.story.snapshot() == Story.new().snapshot() and not game.save_warning.is_empty(), "invalid save")
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	await create_timer(0.35).timeout
	print("Checks: ", checks, ", failures: ", failures)
	quit(int(failures > 0))
