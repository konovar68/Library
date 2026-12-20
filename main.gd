extends Control

const Motion = preload("res://living_scene.gd")
var illumination: Control
var detail_material := ShaderMaterial.new()
var profiles := preload("res://profiles.gd").new()
const Wander=preload("res://stage60.gd")
const Breeze=preload("res://breeze.gd")
var haven:=preload("res://hearthbook_view.gd").new()
var calm:=preload("res://calm.gd").new()
var year:=preload("res://year_view.gd").new()
var english:=preload("res://english.gd").new()
var district:=preload("res://district_view.gd").new()
var hearth:=preload("res://hearth_view.gd").new()
var heritage:=preload("res://heritage.gd").new()
var annals:=preload("res://annals.gd").new()
var atlas := preload("res://atlas_panel.gd").new()
var last_screen := ""
var last_book := -1
const HallFloor = preload("res://hall_floor.gd")
const Catalog = preload("res://catalog.gd")
const WEEK = preload("res://assets/week.png")
const SHIFT = preload("res://assets/shift.png")
const Story = preload("res://story.gd")
const Stage = Story.Stage
const Night = Story.Night
const Weather = Story.Weather
const WeatherEffect = preload("res://weather_effect.gd")
const View = Weather.View
const Ginger = preload("res://ginger.gd")
const Seasons = Story.Seasons
const SeasonEffect = preload("res://season_effect.gd")
var exhibition := preload("res://season_panel.gd").new()
const Friends = Story.Friends
const Town = Night.Town
var mail := preload("res://letter_panel.gd").new()
var friends := preload("res://friend_panel.gd").new()
var bulletin := preload("res://bulletin.gd").new()
var guide := preload("res://guide_panel.gd").new()
var campaign := preload("res://mystery_panel.gd").new()
var apartment := preload("res://apartment_panel.gd").new()
var walk := preload("res://city_panel.gd").new()
var team := preload("res://staff_panel.gd").new()
var honors := preload("res://achievement_panel.gd").new()
var workshop := preload("res://workshop.gd").new()
var yard := preload("res://garden_panel.gd").new()
var cafe := preload("res://cafe_panel.gd").new()
var expansion := preload("res://room_panel.gd").new()
var hideout := false
var bookmark_index := -1
var found := -1
var misses := []
var habit := -1
const VIOLET := Color("#48396a")
const NIGHT_LIBRARY := 16
const NIGHT_FINALE := 17
const SERIF = preload("res://assets/DejaVuSerif-Bold.ttf")
const INK := Color("#4b2a1e")
const PAPER := Color("#fff1d2")
const HONEY := Color("#ffd681")
const TEAL := Color("#205b52")
var story := Story.new()
var page: Control
var save_path := "user://shift.cfg"
var confirming_reset := false
var settings := false
var readings := preload("res://reading_panel.gd").new()
var album_open := false
var album_index := -1
var collection_open := false
var sound := preload("res://sound.gd").new()
var save_warning := ""
var arrival := Timer.new()
var browser

func _ready() -> void:
	detail_material.shader = preload("res://detail.gdshader")
	if OS.has_feature("web"):
		browser = preload("res://browser.gd").new()
		browser.attach(self)
	profiles.open(self)
	add_child(arrival)
	arrival.one_shot = true
	arrival.timeout.connect(func():
		if not settings and atlas.mode==atlas.Page.CLOSED: render())
	add_child(calm)
	add_child(sound)
	sound.update(story)
	resized.connect(render)
	render()
	if atlas.mode==atlas.Page.TITLE and story.legacy.options[2] and story.world.quality and not story.world.battery:
		page.add_child(Motion.new(Motion.Kind.INTRO,Rect2(Vector2.ZERO,size)))

	if browser:
		await RenderingServer.frame_post_draw
		browser.api.firstFrame()

func box(parent: Control, rect: Rect2, color: Color, radius := 0, border := Color.TRANSPARENT, shadow := 0) -> Panel:
	var panel := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	if border.a > 0:
		style.set_border_width_all(3)
		style.border_color = border
	if shadow > 0:
		style.shadow_color = Color(0.13, 0.045, 0.015, 0.45)
		style.shadow_size = shadow
		style.shadow_offset = Vector2(0, shadow)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	return panel

func localize(value:String) -> String:
	return english.translate_line(value) if story.festival.f.language else value

func switch_language() -> void:
	story.festival.f.language^=1
	persist()

func caption(parent: Control, rect: Rect2, value: String, points: int, color: Color, serif := false) -> Label:
	var label := Label.new()
	if story.festival.f.contrast: color=Color.WHITE if color.get_luminance()>0.46 else Color.BLACK
	if serif:
		label.add_theme_font_override("font", SERIF)
	if not serif and points>=22:
		points+=2*(story.legacy.options[0]-1)
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	label.position = rect.position
	label.size = rect.size
	label.text = localize(value)
	if story.legacy.options[0]==2 or story.festival.f.language:
		while points>20 and label.get_minimum_size().y>rect.size.y:
			points-=1
			label.add_theme_font_size_override("font_size",points)
		label.size=rect.size
	return label

func touch(parent: Control, rect: Rect2, title: String, action: Callable) -> void:
	var button := Button.new()
	button.flat = true
	button.accessibility_name = localize(title)
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	parent.add_child(button)
	button.position = rect.position
	button.size = rect.size
	button.pressed.connect(func():
		var before := story.snapshot()
		action.call()
		if year.opened:
			for j in 10:
				if year.screen==year.ROUTES[j][2]: story.festival.f.hints[j]=story.calendar_day
		var page_turned: bool = before.selected != story.selected or before.weather.selected != story.weather.selected
		var decorated: bool = before.seasons != story.seasons.snapshot() or before.rooms.progress != story.rooms.progress
		var reading: bool = before.garden.pages != story.garden.pages or before.readings != story.readings or before.world.tales != story.world.tales or before.world.mail != story.world.mail
		sound.update(story, reading or decorated or before.letters != story.letters or page_turned or before.effects != story.effects)
		var after := story.snapshot()
		if before != after and (atlas.mode!=atlas.Page.TITLE or haven.opened):
			persist()
		render()
		if before != after and atlas.mode==atlas.Page.CLOSED:
			honors.notify_gain(self, Story.report(before), Story.report(after))
		if before.stage == Stage.REQUEST and story.stage == Stage.THANKS and atlas.mode==atlas.Page.CLOSED and not annals.opened:
			celebrate()
			if story.legacy.options[1]: hand_over()
	)
	for state in ["hover", "pressed", "hover_pressed"]:
		var overlay := StyleBoxFlat.new()
		overlay.bg_color = Color(1, 0.9, 0.65, 0.13 if state == "hover" else 0.3)
		overlay.set_corner_radius_all(16)
		button.add_theme_stylebox_override(state, overlay)

func star(at: Vector2, radius: float) -> Polygon2D:
	var shape := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 10:
		points.append(Vector2.UP.rotated(i * PI / 5) * radius * (1 if i % 2 == 0 else 0.54))
	shape.polygon = points
	shape.position = at
	shape.color = Color("#ffc44d")
	page.add_child(shape)
	return shape

func persist() -> void:
	profiles.save(self)

func night_art(index: int, sad := false) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = preload("res://assets/guests_sad.png") if sad else preload("res://assets/guests.png")
	var tile := texture.atlas.get_size() / 3
	var origin := Vector2(index % 3, floori(index / 3.0)) * tile
	texture.region = Rect2(origin, tile).grow(-3)
	texture.filter_clip = true
	return texture

func illustration(index: int) -> Texture2D:
	if index >= Town.FIRST:
		return Town.portrait(index - Town.FIRST)
	if index >= Night.FIRST_PORTRAIT:
		return night_art(index - Night.FIRST_PORTRAIT)
	if index == 0:
		return preload("res://assets/sonya.png")
	var region := AtlasTexture.new()
	region.atlas = WEEK if index >= 5 else SHIFT
	if index >= 5:
		index -= 4
	var tile := region.atlas.get_size() / 2
	var origin := Vector2((index - 1) % 2, floori((index - 1) / 2.0)) * tile
	region.region = Rect2(origin, tile).grow(-3)
	region.filter_clip = true
	return region

func reaction(portrait: int) -> AtlasTexture:
	if portrait >= Town.FIRST:
		return Town.portrait(portrait - Town.FIRST, story.mood)
	if portrait >= Night.FIRST_PORTRAIT:
		return night_art(portrait - Night.FIRST_PORTRAIT, true)
	var texture := AtlasTexture.new()
	if story.mood == Story.Mood.SURPRISED:
		texture.atlas = preload("res://assets/surprised.png")
	else:
		texture.atlas = preload("res://assets/disappointed.png")
	# В основных иллюстрациях слоты 3 и 4 заняты интерьером.
	var slot := portrait if portrait < 3 else portrait - 2
	var tile := texture.atlas.get_size() / Vector2(2, 3)
	var origin := Vector2(slot % 2, floori(slot / 2.0)) * tile
	texture.region = Rect2(origin, tile).grow(-3)
	texture.filter_clip = true
	return texture

func picture(texture: Texture2D, rect: Rect2) -> TextureRect:
	var image := TextureRect.new()
	image.texture = texture
	var large := rect.size.x >= 580 and rect.size.y >= 300
	if large or texture is AtlasTexture or texture == preload("res://assets/sonya.png"):
		image.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if large and story.world.quality and not story.world.battery and not story.hearthbook.f.slow:
		image.material = detail_material
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.position = rect.position
	image.size = rect.size
	image.mouse_filter = MOUSE_FILTER_IGNORE
	page.add_child(image)
	return image

# Панели зала закрываются независимо. Возвращаемся на исходную вкладку
# после закрытия последней панели, сохраняя поисковую строку.
func in_library_panel() -> bool:
	return (hideout or album_open or collection_open or exhibition.opened or mail.opened
		or campaign.opened or apartment.opened or walk.opened or team.opened or honors.opened
		or workshop.opened or yard.opened or cafe.opened or expansion.opened or friends.opened
		or bulletin.opened or guide.mode != guide.Mode.CLOSED or readings.opened)

func render() -> void:
	var layout:=Vector2i(800,1422) if story.district.state.compact else Vector2i(720,1280)
	if get_window().content_scale_size!=layout:
		get_window().set_deferred("content_scale_size",layout)
	if settings and not in_library_panel():
		settings = false
		atlas.go(atlas.Page.MENU)
	if browser: browser.update(self)
	if page:
		remove_child(page)
		page.queue_free()
	page = Control.new()
	add_child(page)
	page.size = size
	var w := size.x
	var h := size.y
	var center := w / 2
	var extra := h - 1280
	var desk := 437 + extra * 0.62
	if apartment.opened:
		desk = minf(desk, w * 0.75)
	var bottom := h - 146 - extra * 0.06
	var shelf := bottom - 113 - extra * 0.03
	var top := desk + 12
	var gap := shelf - top - 298
	var card_h := gap - 76

	box(page, Rect2(0, 0, w, h), Color("#703b27"))
	Engine.max_fps = 24 if story.hearthbook.f.slow else (30 if story.world.battery else 60)
	var resting := atlas.mode==atlas.Page.REST
	sound.ambience(story,resting and not haven.opened)
	var screen := str([haven.opened,haven.screen,year.opened,year.screen,district.opened,district.screen,hearth.opened,hearth.screen,hearth.index,hearth.tab,story.hearth.chapter,heritage.opened,heritage.screen,heritage.index,heritage.memo,annals.opened,annals.screen,annals.index,annals.tab,atlas.mode,atlas.index,atlas.read,settings,bulletin.opened,bulletin.section,bulletin.index,walk.opened,apartment.opened,expansion.index,story.selected])
	if not haven.exporting and not year.exporting and not hearth.clean_view and not heritage.exporting and screen!=last_screen and last_screen and story.legacy.options[2] and story.world.quality and not story.world.battery and not story.hearthbook.f.slow:
		var tween := page.create_tween().set_parallel()
		tween.tween_property(page,"modulate:a",1.0,0.18).from(0.65)
		if last_book!=story.selected or atlas.mode==atlas.Page.BOOKS:
			page.add_child(Motion.new(Motion.Kind.PAGE,Rect2(0,top,w,bottom-top)))
	if screen!=last_screen and story.effects and (atlas.mode==atlas.Page.MAP or bulletin.opened and bulletin.section==bulletin.Page.FLOOR):
		sound.plank.play()
	last_book=story.selected
	last_screen=screen
	haven.ui=self
	haven.s=story
	haven.u=story.hearthbook.f
	sound.special(story,heritage,haven.music() if haven.opened else (year.music() if year.opened else district.music()))
	var vinyl_reading:bool=haven.screen==haven.SHELF130 and not haven.trail.is_empty() and haven.trail[-1][0]==haven.LISTEN130
	var vinyl:bool=haven.opened and (vinyl_reading or haven.screen in [haven.RECORD130,haven.MIX130,haven.LISTEN130])
	if vinyl and haven.screen==haven.RECORD130:
		if haven.index<0: haven.index=story.hearthbook.f.record
	var preset:Dictionary=haven.record_mix() if vinyl else (haven.mood_mix() if haven.opened and haven.screen==haven.STAY else {})
	calm.sync(self,vinyl or (haven.opened and haven.screen in [haven.QUIET,haven.DOZE,haven.STAY]),preset)
	if haven.opened:
		sound.listen(-1)
		haven.draw(self)
		return
	if year.opened:
		sound.listen(-1)
		year.draw(self)
		return
	if district.opened:
		sound.listen(-1)
		district.draw(self)
		return
	if hearth.opened:
		sound.listen(-1)
		hearth.draw(self,top,bottom)
		return
	if heritage.opened:
		sound.listen(-1)
		heritage.draw(self,top,bottom)
		return
	if annals.opened:
		sound.listen(-1)
		annals.draw(self,top,bottom)
		return
	if atlas.mode!=atlas.Page.CLOSED:
		sound.listen(atlas.Fireside.sky(story.world, story.sky) if resting and story.effects else -1)
		atlas.draw(self,top,bottom)
		return
	var ending := story.stage not in [Stage.REQUEST, Stage.THANKS]
	var room := story.stage in [Stage.HALL, Stage.MEMORY, Stage.GALLERY]
	var furnished := story.week > 1 or story.decor >= 0 or story.day > 1
	var scene: int = story.reader.portrait
	if story.stage == Stage.MORNING:
		scene = 0
	elif story.stage == Stage.FINAL:
		scene = NIGHT_FINALE if story.week > 1 else 8
	elif room or (story.stage == Stage.SHOP and furnished):
		scene = 3 + story.item_index(1) % 2
	if expansion.opened:
		scene = 3 + story.item_index(1) % 2
	elif friends.opened:
		scene = Friends.PORTRAITS[friends.index] if friends.index >= 0 else (3 + story.item_index(1) % 2)
	elif album_open:
		scene = NIGHT_LIBRARY if album_index < 0 else Night.FIRST_PORTRAIT + album_index
	elif settings and (story.week > 1 or story.day > 1):
		scene = 3 + story.item_index(1) % 2
	var window := story.weather.view != View.CLOSED
	var pause := not settings and not arrival.is_stopped()
	var panorama := story.weather.view == View.WINDOW
	var seasonal := exhibition.opened or pause
	var season := exhibition.index if exhibition.opened else story.season
	if yard.opened and yard.summer():
		season = 1
	sound.listen(story.sky if story.effects and window else -1)
	var art := illustration(scene)
	var inside := expansion.opened and expansion.index >= 0
	var letter_open := mail.opened and mail.index >= 0
	if seasonal:
		art = Seasons.art(season)
	elif letter_open:
		art = mail.illustration(self)
	elif inside:
		art = Story.Rooms.interior(expansion.index)
	elif panorama:
		art = Weather.art(story.sky)
	elif window:
		art = Weather.art(story.sky, 2 if story.weather.retry and story.weather.selected < 0 else 1)
	elif not settings and not friends.opened and story.mood != Story.Mood.HAPPY:
		art = reaction(scene)
	var cat_scene := hideout or (not settings and (story.hiding_place >= 0 or found >= 0))
	if cat_scene:
		art = Ginger.cat(-1 if hideout else story.hiding_place)
	var hall := not seasonal and not letter_open and not inside and not window and not cat_scene and not panorama and scene in [3, 4]
	if bulletin.opened:
		bulletin.stage(self,w,desk)
	elif guide.mode == guide.Mode.GUIDE:
		picture(campaign.illustration(0), Rect2(0, 0, w, desk + 2))
	elif campaign.opened:
		campaign.stage(self, w, desk)
	elif apartment.opened:
		apartment.stage(self, w, desk)
	elif walk.opened:
		walk.stage(self, w, desk)
	elif team.opened:
		team.stage(self, w, desk)
	elif honors.opened:
		honors.stage(self, w, desk)
	elif workshop.opened:
		workshop.stage(self, w, desk)
	elif yard.opened:
		yard.stage(self, w, desk)
	elif cafe.opened:
		cafe.stage(self, w, desk)
	elif readings.opened:
		readings.stage(self, w, desk)
	elif hall:
		var drawn := art.get_size() * maxf(w / art.get_width(), desk / art.get_height())
		# В зале с торшером Рыжик спит справа. Оставляем ему место у столика.
		var anchor := 0.63 if scene == 3 else 0.5
		var frame := Rect2((w - drawn.x) * anchor, desk - drawn.y, drawn.x, drawn.y)
		var interior := picture(art, frame)
		interior.material = Seasons.window_material(story.season, scene == 3)
		var count := Story.DAYS if story.week > 1 else (story.day if story.decor >= 0 else story.day - 1)
		if count == Story.DAYS:
			HallFloor.lay(self, Catalog.DECOR[story.item_index(7)].image, art, frame, scene == 3)
		draw_room(w, desk, count)
	else:
		var current:=picture(art, Rect2(0, 0, w, desk + 26))
		if pause and story.world.quality and story.legacy.options[1]:
			page.add_child(Wander.new(Wander.Kind.GUEST,Rect2(0,0,w,desk),story,story.visitor))
			if story.effects: sound.steps.play()
		if story.stage==Stage.REQUEST and not settings and not pause and not window and story.legacy.options[2] and story.line==Story.Line.REQUEST and story.selected<0:
			current.create_tween().tween_property(current,"modulate:a",1.0,0.36).from(0.52)
		if story.legacy.options[3] and not settings and not window and story.sky==0 and not ending and not pause and not cat_scene:
			page.add_child(Motion.new(Motion.Kind.DROPS,Rect2(w*0.30,0,w*0.4,desk*0.39)))
	if story.world.quality and not settings and not seasonal and not window and not cat_scene and not ending and not friends.opened and not mail.opened:
		if story.legacy.options[4] and story.mood==Story.Mood.HAPPY and scene in preload("res://expression.gd").EYES:
			page.add_child(preload("res://expression.gd").new(scene,art,Vector2(w,desk+26),int(story.stage==Stage.THANKS)))
		var previous: float = illumination.light if is_instance_valid(illumination) else float(story.visitor)
		illumination = Motion.new(Motion.Kind.LIGHT,Rect2(0,0,w,desk),story.visitor,previous)
		page.add_child(illumination)
	if story.legacy.options[3] and (seasonal or yard.opened):
		var frame := Rect2(0, 0, w, desk)
		if season < 2:
			page.add_child(SeasonEffect.new(season, frame))
		else:
			var kind := Weather.Condition.LEAVES if season == 2 else Weather.Condition.SNOW
			page.add_child(WeatherEffect.new(kind, Rect2(w * 0.28, 0, w * 0.42, desk * 0.64)))
	if panorama and story.sky!=Weather.Condition.LEAVES:
		ornament(atlas.prop(7),Rect2(w-223,desk-189,201,201))
	if story.legacy.options[3] and panorama:
		# Область стекла с учётом обрезки иллюстрации по высоте или ширине.
		var frame := Vector2(w, desk + 26)
		var drawn := art.get_size() * maxf(w / art.get_width(), frame.y / art.get_height())
		var glass := Rect2((frame - drawn) / 2 + drawn * Vector2(0.25, 0), drawn * Vector2(0.71, 0.855))
		page.add_child(WeatherEffect.new(story.sky, glass.intersection(Rect2(Vector2.ZERO, frame))))
	for i in ceili((h - desk) / 95):
		var y := desk + i * 95
		box(page, Rect2(0, y, w, 92), Color("#914f30") if i % 2 else Color("#84452b"))
		box(page, Rect2(0, y, w, 4), Color("#ae6339"))
		for j in 4:
			box(page, Rect2((i * 43 + j * 153) % 700, y + 15 + j * 19, 110 + j * 25, 3), Color("#1805001d"), 2)

	if not save_warning.is_empty():
		box(page, Rect2(center - 310, 120, 620, 60), INK, 18)
		caption(page, Rect2(center - 310, 120, 620, 60), save_warning, 26, PAPER)
	if window:
		draw_window(center, top, bottom, shelf, card_h)
		return
	if readings.opened:
		readings.draw(self, center, top, bottom)
		return
	if exhibition.opened:
		exhibition.draw(self, center, top, bottom)
		return
	if mail.opened:
		mail.draw(self, center, top, bottom)
		return
	if campaign.opened:
		campaign.draw(self, center, top, bottom)
		return
	if apartment.opened:
		apartment.draw(self, center, top, bottom)
		return
	if walk.opened:
		walk.draw(self, center, top, bottom)
		return
	if team.opened:
		team.draw(self, center, top, bottom)
		return
	if honors.opened:
		honors.draw(self, center, top, bottom)
		return
	if workshop.opened:
		workshop.draw(self, center, top, bottom)
		return
	if yard.opened:
		yard.draw(self, center, top, bottom)
		return
	if cafe.opened:
		cafe.draw(self, center, top, bottom)
		return
	if expansion.opened:
		expansion.draw(self, center, top, bottom)
		return
	if friends.opened:
		friends.draw(self, center, top, bottom)
		return

	if bulletin.opened:
		bulletin.draw(self,center,top,bottom)
		return
	if guide.mode != guide.Mode.CLOSED:
		guide.draw(self, center, top, bottom)
		return

	# Верхние счётчики оставляют центр свободным для выреза камеры.
	if not album_open and not cat_scene and (story.stage != Stage.FINAL or settings):
		var display_day := 2 if story.stage in [Stage.MORNING, Stage.MEMORY] else story.day
		var calendar := Rect2(20, 93, 187, 51)
		box(page, calendar, Seasons.COLORS[story.season], 21, HONEY)
		var subtitle := "%s · нед. %d ›" % [Seasons.NAMES[story.season], story.week]
		caption(page, Rect2(20, 103, 187, 37), subtitle, 20 if story.week < 100 else 17, PAPER, true)
		if not settings and not confirming_reset and not pause:
			touch(page, Rect2(18, 40, 191, 105), "Календарь", exhibition.show.bind(story.season))
		box(page, Rect2(20, 42, 187, 66), INK, 33, HONEY, 5)
		caption(page, Rect2(20, 42, 187, 70), "День %d/7" % display_day, 29, PAPER, true)
		box(page, Rect2(w - 148, 42, 122, 66), INK, 33, HONEY, 5)
		star(Vector2(w - 110, 75), 24)
		caption(page, Rect2(w - 88, 42, 48, 66), str(story.stars), 33, PAPER, true)

	if not settings:
		var menu_top := 156.0
		if cat_scene:
			menu_top = 44.0
		elif story.stage == Stage.FINAL:
			menu_top = desk - 118
		var menu := Rect2(19, menu_top, 124, 80)
		box(page, menu, INK, 36, HONEY, 4)
		caption(page, menu, "Меню", 26, PAPER, true)
		touch(page, menu.grow(5), "Меню", atlas.open_menu)
	if not settings and not cat_scene and not confirming_reset and story.stage not in [Stage.MORNING, Stage.MEMORY]:
		draw_weather_badge(w)
	if cat_scene:
		draw_cat(center, top, bottom)
		return
	if album_open:
		draw_album(center, top, bottom)
		return
	if collection_open:
		draw_reading_room(center, top, bottom)
		return
	if not arrival.is_stopped():
		draw_pause(center, top, bottom)
		return
	if ending:
		if story.stage==Stage.SHOP or story.stage==Stage.HALL:
			atlas.button(self,Rect2(155,155,161,82),"Вечер",hearth.open.bind(hearth.DAY),VIOLET,24)
		draw_ending(center, top, bottom)
		atlas.nav.mentor.coach(self,top)
		return

	honors.counter(self, w, desk)
	if story.stage==Stage.REQUEST:
		if story.statuette<0:
			var again:=story.festival.next(story)
			if story.festival.f.visitor:
				atlas.button(self,Rect2(w-202,322,183,76),"Герой книги",year.show.bind(year.READ),TEAL,22)
			elif again>=0:
				atlas.button(self,Rect2(w-202,322,183,76),"Встреча",year.show.bind(year.RETURNS,again),VIOLET,23)
		atlas.button(self,Rect2(155,155,161,82),"Мой день",hearth.open,TEAL,23)
	elif story.hearth.last_find==Story.Life.day(story) and story.hearth.active>=0:
		atlas.button(self,Rect2(155,155,161,82),"Находка",hearth.open.bind(hearth.LOST,story.hearth.active),VIOLET,23)
	if story.legacy.displayed>=0:
		ornament(annals.art(44+story.legacy.displayed),Rect2(184,desk-114,107,105))
	if story.life.garland >= 0:
		ornament(Seasons.art(story.life.garland,true),Rect2(w-258,18,94,94))
	var friend_id := Friends.PORTRAITS.find(story.reader.portrait)
	if friend_id >= 0:
		friends.badge(self, friend_id, 255)
	if story.stage == Stage.REQUEST and story.week > 1:
		mail.badge(self, w)
	atlas.nav.mentor.badge(self)
	var face:int=story.reader.portrait
	if story.stage==Stage.REQUEST and story.world.loans[face]>=0:
		var r:=Rect2(19,342,171,76)
		bulletin.button(self,r,"Возврат",atlas.go.bind(atlas.Page.RETURN),VIOLET,24)
	if story.world.vase:
		ornament(atlas.prop(14 if story.world.vase & 48 else (13 if story.world.vase & 2 else 12)),Rect2(172,244,91,93))
	var reading := story.selected >= 0
	var speaker: String = story.reader.name
	var speech: String = story.speech
	if reading:
		var book: Dictionary = story.book(story.selected)
		speaker = book.title.replace("\n", " ")
		speech = book.summary
	box(page, Rect2(center - 335, top, 670, card_h), PAPER, 32, Color("#efbb78"), 9)
	box(page, Rect2(center - 322, top + 13, 644, card_h - 26), Color.TRANSPARENT, 24, Color("#efd2a3"))
	var tag_width := maxf(174, SERIF.get_string_size(speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 80)
	box(page, Rect2(center - tag_width / 2, top - 36, tag_width, 68), VIOLET if story.guest_id >= 0 else TEAL, 32, HONEY, 4)
	caption(page, Rect2(center - tag_width / 2, top - 36, tag_width, 68), speaker, 32, PAPER, true)
	var message := caption(page, Rect2(center - 300, top + 33, 600, card_h - 58), speech, 29, INK)
	message.name = "Speech"

	var prompt := "Читатель %d из %d  ·  Выберите книгу" % [story.visitor + 1, Catalog.READERS.size()]
	if reading:
		prompt = "Выдать или выбрать другую?"
	elif story.mood != Story.Mood.HAPPY:
		prompt = "Попробуйте другую книгу"
	elif story.stage == Stage.THANKS:
		prompt = "Книга выдана  ·  +1 звезда"
		if friend_id >= 0:
			var total := story.visits(friend_id)
			var news := {1: "Знакомство", 3: "Новая история", 5: "Подарок для зала"}
			if news.has(total):
				prompt = news[total] + "  ·  Нажмите на сердце"
	if story.guest_id >= 0 and not reading:
		if story.stage == Stage.THANKS:
			prompt = {2: "В альбоме новый портрет!", 3: "В альбоме открыт секрет!"}.get(story.week, "Ночной гость  ·  +1 звезда")
		elif story.mood == Story.Mood.HAPPY:
			var source: String = Night.GUESTS[story.guest_id].source
			prompt = "Из книги «%s»" % Catalog.BOOKS[source].title.replace("\n", " ")
	var instruction := caption(page, Rect2(0, top + card_h, w, 68), prompt, 27, PAPER, true)
	instruction.name = "Instruction"
	for i in range(story.reader.options.size()):
		var chosen: bool = story.selected == i or (story.stage == Stage.THANKS and story.last_try == i)
		var x := center + (i - 1) * 224 - 100
		var pick := story.choose.bind(i) if story.stage == Stage.REQUEST else Callable()
		draw_book(story.book(i), Vector2(x, shelf - 281 - (13 if chosen else 0)), chosen, pick)
	draw_ledge(w, shelf)
	if not reading and story.stage==Stage.REQUEST and (story.shifts*3+story.visitor)%8==5:
		ornament(atlas.prop(6),Rect2(center-75,shelf-122,150,150))
	if story.stage == Stage.THANKS:
		var next := "Итоги смены" if story.issued == Catalog.READERS.size() else "Следующий читатель"
		var pos := (story.day - 1) * Story.Schedule.PER_DAY + story.visitor
		var letter := Story.Letters.event(story.week, story.order[pos])
		if letter >= 0:
			var title := "Ответ" if story.letter_progress(letter) == 2 else "Письмо"
			action_button(center - 332, bottom, 191, title, mail.show.bind(letter, true), true)
			action_button(center - 125, bottom, 457, next, finish_visit)
		else:
			action_button(center - 304, bottom, 608, next, finish_visit)
	elif reading:
		action_button(center - 320, bottom, 220, "Назад", deselect, true)
		action_button(center - 78, bottom, 398, "Выдать книгу", story.give)
	else:
		var question: String = "Вспомнить просьбу" if story.line == Story.Line.HINT else story.reader.question
		action_button(center - 318, bottom, 636, question, story.ask)
	atlas.nav.mentor.coach(self,top)

func draw_ledge(w: float, shelf: float) -> void:
	box(page, Rect2(0, shelf, w, 40), Color("#502a20"), 0, Color.TRANSPARENT, 10)
	box(page, Rect2(0, shelf, w, 28), Color("#b86534"))
	box(page, Rect2(0, shelf, w, 8), Color("#e09854"))
	box(page, Rect2(0, shelf + 19, w, 3), Color("#914b2c"))

func hand_over() -> void:
	var book:=story.book(story.last_try)
	var from:=Vector2(size.x/2+(story.last_try-1)*224-100,size.y-550)
	draw_book(book,from,true,Callable())
	var volume:=page.get_child(-1) as Control
	page.add_child(Breeze.new(Breeze.CHECKOUT,Rect2(Vector2.ZERO,size)))
	var tween:=volume.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(volume,"position",Vector2(size.x/2-39,215),0.66)
	tween.tween_property(volume,"scale",Vector2.ONE*0.41,0.66)
	tween.tween_property(volume,"modulate:a",0.0,0.25).set_delay(0.42)
	tween.chain().tween_callback(volume.queue_free)

func finish_visit() -> void:
	if story.legacy.options[2] and story.world.quality:
		var leaving:=picture(illustration(story.reader.portrait),Rect2(0,0,size.x,463+(size.y-1280)*0.62))
		leaving.reparent(self)
		leaving.z_index=3
		var tween:=leaving.create_tween().set_parallel()
		tween.tween_property(leaving,"position:x",-size.x*0.14,0.30)
		tween.tween_property(leaving,"modulate:a",0.0,0.30)
		tween.chain().tween_callback(leaving.queue_free)
	story.advance()
	misses.clear()
	if story.stage == Stage.REQUEST and story.hiding_place < 0:
		arrival.start(randf_range(1.6, 3.8))

func draw_pause(cx: float, top: float, bottom: float) -> void:
	var cy := (top + bottom) / 2
	box(page, Rect2(cx - 329, top, 658, bottom - top - 40), PAPER, 32, HONEY, 8)
	caption(page, Rect2(cx - 290, cy - 216, 580, 76), Seasons.EVENTS[story.season], 36, TEAL, true)
	caption(page, Rect2(cx - 273, cy - 126, 546, 156), Seasons.PAUSES[story.season], 29, INK)
	caption(page, Rect2(cx - 280, cy + 61, 560, 66), "Выдано книг за смену · %d из 3" % story.issued, 27, INK, true)
	box(page, Rect2(cx - 199, cy + 169, 398, 12), Color("#e6cca2"), 6)
	var bar := box(page, Rect2(cx - 199, cy + 169, 398, 12), TEAL, 6)
	bar.scale.x = 1.0 - arrival.time_left / arrival.wait_time
	bar.create_tween().tween_property(bar, "scale:x", 1.0, arrival.time_left)
	action_button(cx - 290, bottom, 580, "Пропустить паузу", arrival.stop, true)

func draw_book(book: Dictionary, pos: Vector2, chosen: bool, on_pick: Callable, factor := 1.0) -> void:
	var rect := Rect2(pos, Vector2(200, 278))
	var base := box(page, rect, Color("#422523"), 10, Color.TRANSPARENT, 8)
	base.scale = Vector2.ONE * factor
	if chosen:
		box(base, Rect2(-7, -7, 214, 295), HONEY, 14)
	box(base, Rect2(2, 8, 198, 278), Color("#f1cf94"), 8, INK)
	if book.has("painting"):
		box(base, Rect2(0, 0, 200, 278), book.cloth, 8)
		box(base, Rect2(13, 0, 4, 278), Color("#370f1560"))
		box(base, Rect2(23, 10, 168, 257), Color.TRANSPARENT, 4, HONEY)
		box(base, Rect2(56, 27, 102, 2), HONEY)
		box(base, Rect2(91, 23, 32, 10), HONEY, 5)
		box(base, Rect2(35, 109, 144, 144), HONEY, 3)
		var art := TextureRect.new()
		art.texture = Town.painting(book.painting)
		art.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.position = Vector2(38, 112)
		art.size = Vector2(138, 138)
		base.add_child(art)
	else:
		var cover := TextureRect.new()
		cover.texture = book.cover
		cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cover.size = rect.size
		base.add_child(cover)
	var title := caption(base, Rect2(20, 42, 168, 63), book.title, 22, Color("#fff4d5"), true)
	title.add_theme_constant_override("line_spacing", 0)
	if on_pick.is_valid():
		touch(base, Rect2(Vector2.ZERO, rect.size), book.title, on_pick)

func action_button(x: float, y: float, width: float, value: String, action: Callable, secondary := false) -> void:
	var rect := Rect2(x, y, width, 96)
	box(page, rect, PAPER if secondary else TEAL, 46, HONEY, 7)
	caption(page, rect, value, 30, INK if secondary else PAPER, true)
	touch(page, rect, value, action)

func draw_ending(cx: float, top: float, bottom: float) -> void:
	var item: Dictionary = Catalog.DECOR[story.item_index(story.day)] if story.decor >= 0 else {}
	var heading := "Смена завершена"
	var note := "Три читателя нашли свои книги! Выберите один предмет для читального зала."
	if story.week > 1:
		heading = "Зал после заката"
		note = "Сохраните прежний предмет или замените его. Три звезды пойдут на уход за залом."
	if confirming_reset:
		heading = "Начать заново?"
		note = "Начать с первой недели? Весь прогресс, включая комнаты и коллекции, будет потерян."
	elif story.stage == Stage.FINAL:
		heading = "Вечер чтений"
		note = "Костя читает, Тимур играет, а на стене плывёт кораблик Сони. Все шесть читателей снова вместе!"
		if story.week > 1:
			heading = "Ночная встреча"
			note = "Семь гостей вернулись в свои книги. Из-под обложек доносится тихий смех."
	elif story.stage == Stage.GALLERY:
		heading = "Ваш зал"
		note = "Семь смен, семь покупок и один бумажный кораблик. Спасибо за эту неделю!"
	elif story.stage in [Stage.HALL, Stage.MEMORY]:
		heading = "Читальный зал"
		note = item.note if story.week == 1 else "Рыжик обошёл зал и свернулся у окна. На полках снова слышен шёпот."
		if story.stage == Stage.HALL and story.staff.last >= 0:
			heading = Story.Staff.NAMES[story.staff.last] + " · Отчёт"
			note = story.staff.report()
	elif story.stage == Stage.MORNING:
		heading = "Соня"
		note = "Мы прочли две истории! Дедушка научил меня складывать кораблики. Этот — для вас!"

	box(page, Rect2(cx - 334, top, 668, bottom - top - 38), PAPER, 32, HONEY, 8)
	box(page, Rect2(cx - 244, top - 37, 488, 76), TEAL, 38, HONEY, 4)
	caption(page, Rect2(cx - 244, top - 37, 488, 76), heading, 34, PAPER, true)
	caption(page, Rect2(cx - 298, top + 50, 596, 150), note, 29, INK)
	var area_top := top + 218
	var area_bottom := bottom - 65
	var cy := (area_top + area_bottom) / 2
	if confirming_reset:
		ornament(preload("res://assets/boat.png"), Rect2(cx - 132, cy - 66, 264, 132))
		action_button(cx + 14, bottom, 304, "Отмена", cancel_reset)
		action_button(cx - 318, bottom, 304, "Заново", restart, true)
	elif story.stage in [Stage.FINAL, Stage.GALLERY]:
		if story.stage == Stage.FINAL:
			caption(page, Rect2(cx - 292, cy - 154, 584, 76), "Неделя %d завершена" % story.week, 34, TEAL, true)
			var next := "На полке светится книга. На второй неделе из неё выйдут первые ночные гости."
			if story.week == 2:
				next = "Все семь портретов в альбоме! На следующей неделе гости принесут новые просьбы и поделятся секретами."
			elif story.can_read():
				next = "В альбоме гостей открылись ночные чтения! Пригласите двух героев и выберите концовку."
			if story.week + 1 == story.debut:
				next = "На следующей неделе ждём Асю, Марка и Зою. Заглянут и семь гостей из книг."
			caption(page, Rect2(cx - 285, cy - 77, 570, 146), next, 27, INK)
			action_button(cx - 276, cy + 74, 552, "Начать неделю %d" % (story.week + 1), story.next_week)
		else:
			draw_collection(cx, cy, Story.DAYS)
		var label := "В зал" if story.stage == Stage.FINAL else "На вечер"
		action_button(cx - 317, bottom, 300, label, story.toggle_hall)
		action_button(cx + 17, bottom, 300, "Заново", confirm_reset, true)
	elif story.stage == Stage.SHOP:
		draw_shop(cx, cy, bottom)
	elif story.stage == Stage.MEMORY:
		ornament(preload("res://assets/boat.png"), Rect2(cx - 111, cy - 148, 222, 111))
		caption(page, Rect2(cx - 300, cy - 12, 600, 112), item.name + " и кораблик Сони", 31, TEAL, true)
		action_button(cx - 317, bottom, 300, "К Соне", story.toggle_hall)
		action_button(cx + 17, bottom, 300, "К стойке", story.advance)
	elif story.stage == Stage.MORNING:
		ornament(preload("res://assets/boat.png"), Rect2(cx - 147, cy - 170, 294, 147))
		caption(page, Rect2(cx - 310, cy - 28, 620, 75), "Бумажный кораблик", 32, TEAL, true)
		caption(page, Rect2(cx - 281, cy + 47, 562, 125), "Подарок Сони останется в зале. Первая смена пройдена!", 28, INK)
		action_button(cx - 317, bottom, 300, "В зал", story.toggle_hall)
		action_button(cx + 17, bottom, 300, "К стойке", story.advance)
	else:
		caption(page, Rect2(cx - 290, cy - 198, 580, 56), "Книги за смену", 31, TEAL, true)
		for i in Catalog.READERS.size():
			var person := story.visit(i)
			var title: String = Catalog.BOOKS[person.answer].title.replace("\n", " ")
			caption(page, Rect2(cx - 300, cy - 142 + i * 53, 600, 53), "%s  ·  «%s»" % [person.name, title], 27, INK)
		var purchase := "Покупка" if story.week == 1 else "В зале"
		caption(page, Rect2(cx - 300, cy + 19, 600, 55), "%s  ·  %s за 3 звезды" % [purchase, item.name.to_lower()], 26, TEAL, true)
		expansion.shortcut(self, cx, cy + 94, true)
		var evening := "На вечер чтений" if story.week == 1 else "На ночную встречу"
		action_button(cx - 306, bottom, 612, evening if story.day == Story.DAYS else "На следующее утро", story.advance)

func draw_shop(cx: float, cy: float, bottom: float) -> void:
	for i in 2:
		var entry: Dictionary = Catalog.DECOR[(story.day - 1) * 2 + i]
		var x := cx - 303 + i * 311
		var rect := Rect2(x, cy - 169, 295, 270)
		var active := story.decor == i
		box(page, rect, TEAL if active else Color("#edd7ad"), 18, HONEY if active else Color("#d2ab75"), 4)
		if story.day == 1:
			picture(illustration(3 + i), Rect2(x + 10, cy - 159, 275, 183))
		else:
			box(page, Rect2(x + 10, cy - 159, 275, 183), Color("#5d3525"), 12)
			var preview := Rect2(x + 17, cy - 151, 261, 167)
			if story.day == 4:
				# Крупный план середины гирлянды, целиком она видна в зале.
				var detail: AtlasTexture = entry.image.duplicate()
				if i == 0:
					detail.region = Rect2(406, 161, 380, 122)
				else:
					detail.region = Rect2(389, 435, 417, 155)
				ornament(detail, preview)
			elif story.day == 7:
				# В магазине показываем узор ковра под более высоким углом.
				ornament(entry.image, preview.grow_individual(0, -23, 0, -23), true)
			else:
				ornament(entry.image, preview)
		caption(page, Rect2(x, cy + 24, 295, 72), entry.name, 31, PAPER if active else INK, true)
		touch(page, rect, entry.name, story.preview.bind(i))
	caption(page, Rect2(cx - 300, cy + 113, 600, 65), "Стоимость  ·  %d звезды" % Story.PRICE, 29, INK, true)
	if story.decor == -1:
		caption(page, Rect2(cx - 320, bottom, 640, 96), "Нажмите, чтобы увидеть в зале", 28, PAPER, true)
		return
	var title: String = Catalog.DECOR[story.item_index(story.day)].name
	var verb := "Купить"
	if story.week > 1:
		verb = "Оставить" if ((story.choices >> (story.day - 1)) & 1) == story.decor else "Заменить"
	action_button(cx - 317, bottom, 634, verb + " · " + title, story.buy)

func ornament(texture: Texture2D, rect: Rect2, project_on_floor := false) -> void:
	var image := TextureRect.new()
	image.texture = texture
	image.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC if project_on_floor else TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_SCALE if project_on_floor else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.position = rect.position
	image.size = rect.size
	image.mouse_filter = MOUSE_FILTER_IGNORE
	page.add_child(image)

func draw_room(w: float, desk: float, count: int) -> void:
	var base := desk * 0.94
	var width := minf(w, 720)
	# Оставляем место под кнопкой погоды, даже на коротком экране.
	var wall_top := maxf(215, base * 0.325)
	var wall_bottom := minf(wall_top + 128, base * 0.74)
	var floor_top := maxf(base * 0.68, wall_bottom + 8)
	var slots := [
		Rect2(width * 0.01, base * 0.60, width * 0.205, base * 0.43),
		Rect2(width * 0.79, wall_top, width * 0.19, wall_bottom - wall_top),
		Rect2(0, -26, width, 134),
		Rect2(width * 0.165, base * 0.27, width * 0.14, base * 0.24),
		Rect2(width * 0.80, floor_top, width * 0.19, base * 1.02 - floor_top),
	]
	for number in range(2, mini(count + 1, slots.size() + 2)):
		var rect: Rect2 = slots[number - 2]
		rect.position.x += (w - width) / 2
		var art: Texture2D = Catalog.DECOR[story.item_index(number)].image
		# Учитываем высоту самого рисунка при привязке к полу или подвесу.
		var height := minf(rect.size.y, rect.size.x * art.get_height() / art.get_width())
		if number in [2, 6]:
			rect.position.y = rect.end.y - height
		elif number in [3, 5]:
			rect.position.y += (rect.size.y - height) / 2
		if number == 5:
			var crane := art == preload("res://assets/paper_crane.tres")
			var loop := Vector2(0.52, 0.33) if crane else Vector2(0.5, 0.06)
			var hook := rect.position + Vector2(rect.size.x * loop.x, height * loop.y)
			box(page, Rect2(hook.x - 1, 0, 2, hook.y), Color("#e0ae61"))
		rect.size.y = height
		ornament(art, rect)
	if story.seasons.hanging >= 0:
		# Второй подвес справа от лампы, между гирляндой и настенной покупкой.
		var side := minf(116, width * 0.155)
		var center := Vector2(w / 2 + width * 0.205, maxf(214 + side / 2, base * 0.44))
		var rect := Rect2(center - Vector2.ONE * side / 2, Vector2.ONE * side)
		box(page, Rect2(center.x - 1, 0, 2, rect.position.y + side * 0.12), Color("#e0ae61"))
		ornament(Seasons.art(story.seasons.hanging, true), rect)
		page.get_child(-1).name = "SeasonCharm"
	if story.festival.f.gift:
		var gift_box:=Rect2(w/2-48,base*0.49,96,96)
		box(page,gift_box.grow(5),HONEY,5)
		picture(year.art(self,story.festival.f.gift+7),gift_box)
	if story.framed >= 0:
		var side := minf(131, base * 0.26)
		var center := Vector2(w / 2 - width * 0.195, base * 0.72)
		var rect := Rect2(center - Vector2.ONE * side / 2, Vector2.ONE * side)
		var cord := Line2D.new()
		cord.points = PackedVector2Array([rect.position, center - Vector2(0, side * 0.72), rect.position + Vector2(side, 0)])
		cord.width = 3
		cord.default_color = HONEY
		page.add_child(cord)
		friends.frame(self, rect, story.framed)

func draw_collection(cx: float, cy: float, count: int) -> void:
	var items := PackedStringArray()
	for number in range(1, count + 1):
		items.append(Catalog.DECOR[story.item_index(number)].name)
	caption(page, Rect2(cx - 287, cy - 156, 574, 70), "Читальный зал", 32, TEAL, true)
	var summary := "  ·  ".join(items) if count else "После смены выберите первое украшение за три звезды."
	caption(page, Rect2(cx - 270, cy - 80, 540, 173), summary, 28, INK)
	if count > 0 and (story.week > 1 or story.day > 1 or story.stage in [Stage.MORNING, Stage.MEMORY]):
		var boat_x := cx - 58
		if story.framed >= 0:
			boat_x = cx - 245
			var title: String = Friends.LETTERS[story.framed][0]
			caption(page, Rect2(cx - 129, cy + 88, 392, 64), "«%s»" % title, 26, TEAL, true)
		ornament(preload("res://assets/boat.png"), Rect2(boat_x, cy + 89, 116, 58))

func draw_reading_room(cx: float, top: float, bottom: float) -> void:
	box(page, Rect2(cx - 334, top, 668, bottom - top - 38), PAPER, 32, HONEY, 8)
	var owned := story.day - 1 + int(story.stage not in [Stage.REQUEST, Stage.THANKS, Stage.SHOP])
	draw_collection(cx, (top + bottom) / 2, Story.DAYS if story.week > 1 else owned)
	action_button(cx - 285, bottom, 570, "К меню", close_panel)

func draw_album(cx: float, top: float, bottom: float) -> void:
	var cy := (top + bottom) / 2 - 20
	box(page, Rect2(cx - 334, top, 668, bottom - top - 38), PAPER, 32, HONEY, 8)
	box(page, Rect2(cx - 260, top - 34, 520, 72), VIOLET, 34, HONEY, 4)
	caption(page, Rect2(cx - 260, top - 34, 520, 72), "Альбом ночных гостей", 32, PAPER, true)
	if album_index >= 0:
		var entry: Dictionary = Night.GUESTS[album_index]
		var title: String = Catalog.BOOKS[entry.source].title.replace("\n", " ")
		caption(page, Rect2(cx - 310, cy - 230, 620, 84), entry.name, 44, VIOLET, true)
		caption(page, Rect2(cx - 300, cy - 142, 600, 60), entry.title, 30, TEAL, true)
		caption(page, Rect2(cx - 299, cy - 72, 598, 80), "Из книги «%s»" % title, 28, INK)
		var secret := "Секрет откроется после второй встречи. Подберите гостю ещё одну книгу на следующей неделе."
		if story.has_secret(album_index):
			secret = entry.secret
		caption(page, Rect2(cx - 275, cy + 34, 550, 196), secret, 29, INK)
		action_button(cx - 285, bottom, 570, "К портретам", open_album)
		return
	if story.can_read():
		action_button(cx - 292, cy - 261, 584, "Ночные чтения · %d/21" % Story.Readings.count(story.readings), readings.show)
	else:
		var secrets := 0
		for i in Night.GUESTS.size():
			secrets += int(story.has_secret(i))
		var note := "Гости придут на второй неделе." if story.week == 1 else "При второй встрече гость откроет секрет."
		caption(page, Rect2(cx - 307, cy - 266, 614, 117), note + " Для ночных чтений нужно 7 секретов. Открыто %d из 7." % secrets, 26, INK)
	for i in Night.GUESTS.size():
		var x := cx - (300 if i < 4 else 224) + (i % 4) * 151
		var y := cy - 145 + (191 if i >= 4 else 0)
		var rect := Rect2(x, y, 143, 171)
		box(page, rect, VIOLET, 14, HONEY, 3)
		if story.has_portrait(i):
			picture(night_art(i), Rect2(x + 6, y + 6, 131, 115))
			var label: String = Night.GUESTS[i].name
			caption(page, Rect2(x, y + 120, 143, 44), label, 23, PAPER)
			if story.has_secret(i):
				star(Vector2(x + 121, y + 25), 19)
			touch(page, rect, label, open_album.bind(i))
		else:
			caption(page, rect, "?", 46, HONEY, true)
	action_button(cx - 285, bottom, 570, "К меню", close_panel)

func open_album(index := -1) -> void:
	album_open = true
	album_index = index

func show_collection() -> void:
	collection_open = true

func close_panel() -> void:
	hideout = false
	bookmark_index = -1
	habit = -1
	album_open = false
	collection_open = false
	album_index = -1

func change_track() -> void:
	story.world.seasonal=0
	story.track = (story.track + 1) % sound.TRACKS.size()

func toggle_sound(index: int) -> void:
	if index == 0:
		story.music = 1 - story.music
	else:
		story.effects = 1 - story.effects

func confirm_reset() -> void:
	confirming_reset = true

func cancel_reset() -> void:
	confirming_reset = false

func restart() -> void:
	confirming_reset = false
	var previous := story
	story = Story.new()
	story.district.state.compact = previous.district.state.compact
	story.simple_menu = previous.simple_menu
	story.idle_tips = previous.idle_tips
	story.legacy.options=previous.legacy.options.duplicate()
	story.world.library=previous.world.library
	story.world.avatar=previous.world.avatar
	story.world.quality=previous.world.quality
	story.world.seasonal=previous.world.seasonal
	story.world.battery=previous.world.battery
	story.track = previous.track
	story.music = previous.music
	story.effects = previous.effects
	story.music_level = previous.music_level
	story.effects_level = previous.effects_level

func deselect() -> void:
	story.selected = -1

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if browser and atlas.mode == atlas.Page.TITLE and not haven.opened: return
		if haven.opened:
			haven.back()
		elif year.opened:
			year.back()
		elif district.opened:
			district.back()
		elif hearth.opened:
			hearth.back()
		elif heritage.opened:
			if heritage.exporting: return
			heritage.back()
		elif annals.opened:
			annals.back()
		elif atlas.mode==atlas.Page.TITLE:
			get_tree().quit()
			return
		elif atlas.mode!=atlas.Page.CLOSED:
			atlas.back()
		elif readings.opened:
			readings.back()
		elif exhibition.opened:
			exhibition.back()
		elif mail.opened:
			mail.back()
		elif bulletin.opened:
			bulletin.back()
		elif guide.mode != guide.Mode.CLOSED:
			guide.back()
		elif campaign.opened:
			campaign.back()
		elif apartment.opened:
			apartment.back()
		elif walk.opened:
			walk.back()
		elif team.opened:
			team.back()
		elif honors.opened:
			honors.back()
		elif workshop.opened:
			workshop.back()
		elif yard.opened:
			yard.back()
		elif cafe.opened:
			cafe.back()
		elif expansion.opened:
			expansion.back()
		elif friends.opened:
			friends.back()
		elif story.weather.view != View.CLOSED:
			story.weather.back()
			persist()
		elif bookmark_index >= 0:
			open_hideout()
		elif hideout:
			close_panel()
		elif album_index >= 0:
			open_album()
		elif album_open or collection_open:
			close_panel()
		elif found >= 0:
			take_bookmark()
		elif story.hiding_place >= 0:
			story.skip_search()
			persist()
		elif confirming_reset:
			cancel_reset()
		elif story.stage in [Stage.MEMORY, Stage.GALLERY]:
			story.toggle_hall()
			persist()
		elif story.selected >= 0:
			deselect()
			sound.update(story, true)
			persist()
		else:
			atlas.open_menu()
		render()

func celebrate() -> void:
	var reward := star(Vector2(size.x * 0.5, size.y * 0.64), 56)
	var tween := reward.create_tween().set_parallel()
	tween.tween_property(reward, "position", Vector2(size.x - 110, 75), 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(reward, "rotation", TAU, 0.75)
	tween.tween_property(reward, "scale", Vector2.ONE * 0.43, 0.75)
	tween.chain().tween_callback(reward.queue_free)

func check_shelf(place: int) -> void:
	if story.search(place):
		found = story.bookmarks - 1
		if story.effects:
			sound.pet()
	elif place not in misses:
		misses.append(place)

func take_bookmark() -> void:
	if found == Story.BOOKMARKS - 1:
		found = Story.BOOKMARKS
	else:
		found = -1

func open_hideout(index := -1) -> void:
	hideout = true
	bookmark_index = index

func pet_cat() -> void:
	story.pet()
	habit = (habit + 1) % Ginger.HABITS.size()
	if story.effects:
		sound.pet()

func draw_cat(cx: float, top: float, bottom: float) -> void:
	var cy := (top + bottom) / 2 - 20
	var index := bookmark_index if hideout else found
	var title := "Тайник Рыжика"
	if index >= 0:
		title = "Подарок Рыжика" if index == Story.BOOKMARKS else "Закладка %d из 7" % (index + 1)
	box(page, Rect2(cx - 334, top, 668, bottom - top - 38), PAPER, 32, HONEY, 8)
	box(page, Rect2(cx - 224, top - 34, 448, 70), VIOLET, 34, HONEY, 4)
	caption(page, Rect2(cx - 224, top - 34, 448, 70), title, 33, PAPER, true)
	if index >= 0:
		var entry: Array = Ginger.FINDS[index]
		box(page, Rect2(cx - 300, cy - 221, 238, 470), INK, 10, HONEY, 6)
		picture(Ginger.bookmark(index), Rect2(cx - 295, cy - 216, 228, 460))
		caption(page, Rect2(cx - 45, cy - 210, 355, 110), entry[0], 33, TEAL, true)
		caption(page, Rect2(cx - 34, cy - 95, 331, 338), entry[1], 28, INK)
		if hideout:
			action_button(cx - 285, bottom, 570, "К закладкам", open_hideout)
		else:
			var next := "Открыть подарок" if index == Story.BOOKMARKS - 1 else "К читателю"
			action_button(cx - 285, bottom, 570, next, take_bookmark)
	elif hideout:
		draw_bookmarks(cx, cy, top)
		action_button(cx - 285, bottom, 570, "К меню", close_panel)
	else:
		var clue := "Куда смотрит Рыжик? Коснитесь книг на полке и найдите закладку."
		if not misses.is_empty():
			clue = Ginger.HINTS[story.hiding_place]
		caption(page, Rect2(cx - 293, cy - 239, 586, 130), clue, 30, INK)
		Ginger.draw_shelf(self, cx, cy - 77, misses)
		action_button(cx - 290, bottom, 580, "Пропустить паузу", story.skip_search, true)

func draw_bookmarks(cx: float, cy: float, top: float) -> void:
	touch(page, Rect2(cx - 305, 55, 610, top - 100), "Погладить Рыжика", pet_cat)
	var note := "Рыжик ищет закладки между визитами. Погладьте его по голове!"
	if story.bookmarks == Story.BOOKMARKS:
		note = "Коллекция собрана! Откройте любую закладку или погладьте Рыжика."
	if habit >= 0:
		note = Ginger.HABITS[habit]
	caption(page, Rect2(cx - 302, cy - 274, 604, 124), note, 27, INK)
	for i in Ginger.FINDS.size():
		var x := cx - 265 + 141 * (i % 4)
		var y := cy - 138 + 218 * floori(i / 4.0)
		var rect := Rect2(x, y, 107, 206)
		box(page, rect, VIOLET, 8, HONEY, 4)
		if i < story.bookmarks or story.bookmarks == Story.BOOKMARKS:
			picture(Ginger.bookmark(i), rect.grow(-5))
			touch(page, rect.grow(5), Ginger.FINDS[i][0], open_hideout.bind(i))
		else:
			box(page, rect.grow(-10), Color.TRANSPARENT, 4, Color("#98758a"))
			if i == Story.BOOKMARKS:
				star(rect.get_center(), 28)
			else:
				caption(page, rect, str(i + 1), 37, HONEY, true)

func draw_weather_badge(w: float) -> void:
	var y := 44 if story.stage == Stage.FINAL else 124
	var badge := Rect2(w - 221, y, 195, 79)
	box(page, badge, VIOLET if not story.weather.helped else TEAL, 38, HONEY, 4)
	page.add_child(WeatherEffect.new(story.sky, Rect2(w - 211, y + 13, 54, 54), true))
	caption(page, Rect2(w - 160, y + 3, 119, 36), Weather.GUESTS[story.sky], 20, PAPER, true)
	caption(page, Rect2(w - 160, y + 36, 119, 35), "К окну", 23, HONEY, true)
	touch(page, badge.grow(8), "К окну", open_window)

func open_window() -> void:
	arrival.stop()
	story.weather.view = View.WINDOW

func meet_guest() -> void:
	story.weather.view = View.READER

func draw_window(cx: float, top: float, bottom: float, shelf: float, card_h: float) -> void:
	var weather := story.weather
	var sky := story.sky
	if weather.view == View.READER:
		draw_window_guest(cx, top, bottom, shelf, card_h)
		return
	var cy := (top + bottom) / 2 - 20
	box(page, Rect2(cx - 334, top, 668, bottom - top - 38), PAPER, 32, HONEY, 8)
	box(page, Rect2(cx - 268, top - 36, 536, 72), VIOLET, 34, HONEY, 4)
	caption(page, Rect2(cx - 268, top - 36, 536, 72), "Окно чудес  ·  " + Weather.NAMES[sky], 30, PAPER, true)
	caption(page, Rect2(cx - 300, cy - 266, 600, 125), Weather.NOTES[sky], 28, INK)
	var heading := "Подберите книгу, чтобы открыть портрет"
	if weather.portraits == 7:
		heading = "Все три портрета собраны!"
	elif weather.helped:
		heading = "Портрет в коллекции!"
	caption(page, Rect2(cx - 315, cy - 134, 630, 64), heading, 26, TEAL, true)
	for i in 3:
		var x := cx - 289 + i * 195
		var y := cy - 54
		box(page, Rect2(x, y, 188, 193), TEAL if i == sky else VIOLET, 12, HONEY, 3)
		if weather.portraits & (1 << i):
			picture(Weather.art(i, 1), Rect2(x + 6, y + 6, 176, 132))
		else:
			page.add_child(WeatherEffect.new(i, Rect2(x + 66, y + 45, 56, 56), true))
		var label: String = Weather.GUESTS[i] if weather.portraits & (1 << i) else Weather.NAMES[i]
		caption(page, Rect2(x, y + 136, 188, 52), label, 25, PAPER, true)
	var action := "Встретить гостя" if not weather.helped else "Книга выдана"
	action_button(cx - 272, cy + 177, 544, action + " · " + Weather.GUESTS[sky], meet_guest)
	action_button(cx - 288, bottom, 576, "В библиотеку", weather.back, true)

func draw_window_guest(cx: float, top: float, bottom: float, shelf: float, card_h: float) -> void:
	var weather := story.weather
	var task := weather.task(story.day, story.week)
	var title: String = Weather.GUESTS[story.sky]
	var text: String = task.request
	var prompt := "Гость у окна  ·  Выберите книгу"
	if weather.selected >= 0:
		var book: Dictionary = Catalog.BOOKS[task.options[weather.selected]]
		title = book.title.replace("\n", " ")
		text = book.summary
		prompt = "Выдать или выбрать другую?"
	elif weather.helped:
		text = task.thanks
		prompt = "Книга выдана  ·  Портрет у окна"
	elif weather.retry:
		text = task.hint
		prompt = "Попробуйте другую книгу"
	box(page, Rect2(cx - 335, top, 670, card_h), PAPER, 32, HONEY, 8)
	var width := SERIF.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 80
	box(page, Rect2(cx - width / 2, top - 36, width, 68), VIOLET, 32, HONEY, 4)
	caption(page, Rect2(cx - width / 2, top - 36, width, 68), title, 32, PAPER, true)
	caption(page, Rect2(cx - 302, top + 33, 604, card_h - 58), text, 29, INK).name = "Speech"
	caption(page, Rect2(0, top + card_h, size.x, 68), prompt, 27, PAPER, true).name = "Instruction"
	for i in 3:
		var chosen: bool = weather.selected == i or (weather.helped and task.options[i] == task.answer)
		var pos := Vector2(cx + (i - 1) * 224 - 100, shelf - 281 - (13 if chosen else 0))
		var pick := weather.choose.bind(i) if not weather.helped else Callable()
		draw_book(Catalog.BOOKS[task.options[i]], pos, chosen, pick)
	draw_ledge(size.x, shelf)
	if weather.selected >= 0:
		action_button(cx - 320, bottom, 220, "Назад", weather.back, true)
		action_button(cx - 78, bottom, 398, "Выдать книгу", weather.give.bind(story.day, story.week))
	else:
		action_button(cx - 288, bottom, 576, "К окну", weather.back)

var edge:=false
var edge_y:=0.0
func _input(event:InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			edge=event.position.x<25 and not (profiles.protected_file or haven.exporting or heritage.exporting or year.exporting)
			edge_y=event.position.y
		elif edge:
			edge=false
			if event.position.x>139 and absf(event.position.y-edge_y)<125:
				if haven.opened:
					if haven.screen==haven.STAY: haven.back()
					if haven.screen!=haven.EVENING: haven.push(haven.EVENING)
				else: haven.show(haven.EVENING)
				get_viewport().set_input_as_handled()
				render()
				return
	if haven.opened:
		haven.input(event)
		return
	if year.opened or hearth.opened or district.opened: return
	var reading:=heritage.opened and heritage.screen==heritage.LIFE
	var catalogue:=not heritage.opened and atlas.mode==atlas.Page.BOOKS
	if not (reading or catalogue) or heritage.exporting: return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			heritage.start_drag=event.position
			heritage.swiping=event.position.y<437+(size.y-1280)*0.62
		elif heritage.swiping:
			heritage.swiping=false
			var distance:Vector2=event.position-heritage.start_drag
			if absf(distance.x)<92 or absf(distance.x)<absf(distance.y)*1.3: return
			var step:=1 if distance.x<0 else -1
			if reading: heritage.jump(step,heritage.memories().size())
			elif atlas.index<0: atlas.turn(step)
			elif story.world.volumes>0:
				atlas.index=posmod(atlas.index+step,story.world.volumes)
				atlas.shelf=atlas.index/10
			if story.effects and catalogue: sound.pages.play()
			render()
			if story.legacy.options[2]: page.add_child(Motion.new(Motion.Kind.PAGE,Rect2(Vector2.ZERO,size)))
