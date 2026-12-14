extends SceneTree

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
		if game.story.completed:
			await create_timer(0.9).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/%s.png" % id)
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

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	var story = game.story
	await capture("Library")
	press(story.QUESTION)
	check(story.speech == story.HINT, "hint")
	await capture("Hint")
	for index in [0, 2, 1]:
		press(story.BOOKS[index].title)
		check(story.selected == index, "selection")
		await capture("Book%d" % index)
		press("Назад")
		check(story.selected == -1, "back")
		press(story.BOOKS[index].title)
		press("Выдать книгу")
		check(story.speech == story.BOOKS[index].reply, "feedback")
		check(story.completed == (index == 1), "reward")
		await capture("Feedback%d" % index)
	story.give()
	story.choose(0)
	check(story.completed and story.selected == -1, "locked after success")
	press("Сыграть ещё раз")
	check(not game.story.completed and not game.story.asked, "replay")
	press(story.BOOKS[1].title)
	press("Выдать книгу")
	check(game.story.completed, "without hint")
	print("Checks: ", checks, ", failures: ", failures)
	quit(int(failures > 0))
