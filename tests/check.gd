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
		if game.story.stage == Stage.THANKS:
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

func run() -> void:
	launch()
	await capture("Library")
	for i in Catalog.READERS.size():
		var person: Dictionary = Catalog.READERS[i]
		check(game.story.visitor == i and game.story.stars == i, "next reader")
		check(person.options.count(person.answer) == 1, "unique answer")
		press(person.question)
		check(game.story.speech == person.hint, "hint")
		await capture("Hint%d" % i)
		press("Вспомнить просьбу")
		check(game.story.speech == person.request, "recall")
		for index in range(person.options.size()):
			if person.options[index] == person.answer:
				continue
			var title: String = game.story.book(index).title
			press(title)
			check(game.story.selected == index, "selection")
			await capture("Book%d_%d" % [i, index])
			press("Назад")
			check(game.story.selected == -1, "back")
			press(title)
			press("Выдать книгу")
			check(game.story.speech == person.replies[index], "feedback")
			check(game.story.stars == i, "no penalty")
			await capture("Retry%d_%d" % [i, index])
		press(Catalog.BOOKS[person.answer].title)
		reload_game()
		await capture("Choice%d" % i)
		press("Выдать книгу")
		check(game.story.stage == Stage.THANKS and game.story.stars == i + 1, "award")
		game.story.give()
		game.story.choose(0)
		game.story.buy()
		check(game.story.stars == i + 1 and game.story.selected == -1, "no double award or early purchase")
		reload_game()
		await capture("Thanks%d" % i)
		press("Итоги смены" if i == 2 else "Следующий читатель")
		reload_game()
		await capture("Next%d" % i)

	check(game.story.stage == Stage.SHOP and game.story.stars == 3, "end of shift")
	game.story.buy()
	check(game.story.stage == Stage.SHOP, "no purchase before preview")
	var before_purchase = game.story
	for i in [1, 0]:
		check(before_purchase.save(save_path) == OK, "restore shop fixture")
		launch()
		var item: String = Catalog.DECOR[i].name
		press(Catalog.DECOR[1 - i].name)
		press(item)
		check(game.story.decor == i and game.story.stars == 3, "free preview")
		reload_game()
		await capture("Shop%d" % i)
		press("Купить " + item.to_lower())
		check(game.story.stage == Stage.HALL and game.story.stars == 0, "paid")
		game.story.preview(1 - i)
		game.story.buy()
		check(game.story.decor == i and game.story.stars == 0, "only one purchase")
		reload_game()
		await capture("Hall%d" % i)
		press("На следующее утро")
		reload_game()
		check(game.story.stage == Stage.MORNING and game.story.decor == i, "gift")
		await capture("Morning")
		press("В зал")
		reload_game()
		await capture("Souvenir%d" % i)
		press("Заново")
		await capture("Confirm")
		press("Отмена")
		check(game.story.stage == Stage.MEMORY, "cancel")
		press("К Соне")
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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("Checks: ", checks, ", failures: ", failures)
	quit(int(failures > 0))
