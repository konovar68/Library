extends RefCounted

# Keep the callbacks alive for the lifetime of the game.
var api
var pause_callback
var code_callback
var recipient: Callable

func attach(ui) -> void:
	api = JavaScriptBridge.get_interface("Library")
	pause_callback = JavaScriptBridge.create_callback(_pause.bind(ui))
	code_callback = JavaScriptBridge.create_callback(_receive.bind(ui))
	api.connectGame(pause_callback, code_callback)

func _pause(args: Array, ui) -> void:
	ui.get_tree().paused = args[0]
	AudioServer.set_bus_mute(0, args[0])

func ask(label: String, callback: Callable) -> void:
	recipient = callback
	api.codes(label, "")

func _receive(args: Array, ui) -> void:
	if not recipient.is_valid(): return
	var target := recipient
	recipient = Callable()
	target.call(str(args[0]).strip_edges())
	ui.persist()
	ui.render()

func update(ui) -> void:
	var s = ui.story
	var atlas = ui.atlas
	var playing: bool = atlas.mode not in [atlas.Page.TITLE, atlas.Page.MENU, atlas.Page.PROFILE, atlas.Page.SLOTS, atlas.Page.OPTIONS] and not ui.settings
	var topic := "У стойки"
	var tip := "Выберите обложку, чтобы заглянуть в книгу. Перед выдачей можно сменить выбор."
	if ui.district.opened:
		playing=true
		topic="Город читателей"
		tip="Смените книгу в витрине, чтобы пригласить другого читателя. У каждого пять историй."
	elif ui.hearth.opened or ui.heritage.opened or ui.annals.opened:
		playing = not (ui.annals.opened and ui.annals.screen in [ui.annals.Screen.SETTINGS, ui.annals.Screen.TRANSFER])
		topic = "Из дневника"
		tip = "Загляните в каталог. В каждом томе можно оставить записку для следующего читателя."
	elif atlas.mode == atlas.Page.LIVE and atlas.hall_state.mail.screen!=atlas.Hall.Post.Mail.Screen.CLOSED:
		topic = "Почта у окна"
		tip = "Прочитайте письмо и выберите портрет адресата. Все ответы сохраняются в альбоме."
	elif atlas.mode == atlas.Page.LIVE:
		topic = "Живой зал"
		tip = "Коснитесь читателя, чтобы узнать о книге. Нажмите на воробья у окна, чтобы получить письмо."
	elif atlas.mode == atlas.Page.REST and atlas.index >= 0:
		topic = "Сказки Рыжика"
		tip = "Звёздочкой отмечен прочитанный вариант. Откройте обе развязки одной сказки, чтобы получить жетон."
	elif atlas.mode == atlas.Page.REST:
		topic = "У камина"
		tip = "Спрячьте кнопки, чтобы отдохнуть с Рыжиком. Коснитесь экрана, чтобы вернуть управление."
	elif atlas.mode == atlas.Page.MENU:
		topic = "Меню"
		if atlas.nav.overlay==atlas.nav.TASKS:
			topic = "Задания"
			tip = "Коснитесь незавершённого дела. Рыжик покажет, с чего начать."
		elif s.simple_menu:
			tip = "В «Библиотеке» каждый день появляется новый раздел. Все возможности доступны через полное меню."
		else:
			tip = "Откройте «Помощь», чтобы посмотреть справочник или включить простое меню."
	elif not playing:
		topic = "Между полок"
		tip = "За смену приходят три читателя. Подберите каждому книгу, и вечером сможете украсить зал."
	elif s.stage == s.Stage.THANKS:
		topic = "Книга выдана"
		tip = "При следующей встрече читатель вспомнит вашу рекомендацию."
	elif s.stage != s.Stage.REQUEST:
		topic = "После смены"
		tip = "Загляните в «Мой день». В оранжерее вас ждут цветы, а в издательстве можно выпустить свою книгу."
	elif s.selected >= 0:
		topic = "Просьба читателя"
		tip = s.reader.request
	elif s.line == s.Line.FEEDBACK:
		topic = "Ещё одна попытка"
		tip = "Вернитесь к просьбе или задайте вопрос. За ошибку звёзды не снимаются."
	if ui.year.opened or ui.haven.opened:
		topic="Между полок"
		tip="Выберите историю или вернитесь к стойке."
	api.update(playing, ui.localize(s.Seasons.NAMES[s.season]), s.week, s.day, s.issued, s.world.volumes, ui.localize(topic), ui.localize(tip))
