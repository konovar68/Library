extends Control

const Post = preload("res://window_mail_view.gd")
const Visit = preload("res://hall_visit.gd")
const FloorArt = preload("res://hall_floor.gd")
const WALK := preload("res://assets/cast60.png")
const REST := preload("res://assets/hall_readers.png")
const CAT := preload("res://assets/pets50.png")
const HALL := preload("res://assets/live_hall.png")
const GOLD := Color("#ffd88d")
var visit: Visit
var animate: bool
var purr: Callable
var heading: Label
var message: Label
var text_size: int
var selected := -1
var remaining := 0.0
var targets: Array[Button] = []

func setup(ui, state:Visit) -> void:
	name = "LiveHall"
	visit = state
	animate = ui.story.legacy.options[1]
	text_size = 25+2*(ui.story.legacy.options[0]-1)
	purr = pet.bind(ui)
	var cx:float = ui.size.x/2
	var h:float = ui.size.y
	var zoom := minf(cx/360,(h-160)/1080)
	var top := h-160-1080*zoom
	var shelves := AtlasTexture.new()
	shelves.atlas = HALL
	shelves.region = Rect2(95,65,257,600)
	ui.picture(shelves,Rect2(0,0,cx*2,h))
	ui.box(ui.page,Rect2(0,0,cx*2,h),Color("#290f1bd9"))
	ui.box(ui.page,Rect2(cx-360*zoom,top,720*zoom,1080*zoom).grow(4),GOLD)
	size = Vector2(720,1080)
	scale = Vector2.ONE*zoom
	position = Vector2(cx-360*zoom,top)
	ui.page.add_child(self)
	Post.perch(ui,state.mail,position,zoom)
	for i in 3:
		var b := Button.new()
		b.flat = true
		b.accessibility_name = Visit.NAMES[i] if i<2 else "Погладить Рыжика"
		b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		b.add_theme_stylebox_override("hover",StyleBoxEmpty.new())
		b.button_down.connect(inspect.bind(i))
		add_child(b)
		targets.append(b)
	var y := maxf(45,(top-194)*0.5)
	ui.box(ui.page,Rect2(cx-310,y,620,194),Color("#321c22f0"),32,GOLD,6)
	heading = ui.caption(ui.page,Rect2(cx-288,y+10,576,54),"",29,GOLD,true)
	message = ui.caption(ui.page,Rect2(cx-287,y+59,574,123),"",25,ui.PAPER)
	var bottom := h-135
	ui.atlas.button(ui,Rect2(cx-302,bottom,215,88),"Назад",ui.atlas.back,ui.atlas.PLUM)
	var call_rect := Rect2(cx-70,bottom,372,88)
	ui.box(ui.page,call_rect,ui.atlas.EMERALD,24,ui.HONEY,5)
	ui.caption(ui.page,call_rect,"Позвать Рыжика",26,ui.PAPER,true)
	var call_button := Button.new()
	call_button.flat = true
	call_button.accessibility_name = "Позвать Рыжика"
	call_button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	call_button.position = call_rect.position
	call_button.size = call_rect.size
	call_button.pressed.connect(summon)
	ui.page.add_child(call_button)
	refresh()

func pet(ui) -> void:
	if ui.story.pet_day != ui.story.calendar_day and not ui.profiles.protected_file:
		ui.story.pet()
		ui.persist()
	if ui.story.effects: ui.sound.pet()

func summon() -> void:
	visit.call_cat()
	selected = -1
	remaining = 0
	refresh()

func inspect(i:int) -> void:
	selected = i
	remaining = 5.5 if i<2 else 2.8
	if i==2 and purr.is_valid(): purr.call()
	refresh()

func _process(delta:float) -> void:
	if remaining>0:
		remaining -= delta
		if remaining>0: return
		selected = -1
	visit.step(delta,animate)
	refresh()

func refresh() -> void:
	var head := "Живой зал"
	var body := "Коснитесь читателя, чтобы узнать о книге, или погладьте Рыжика."
	var i := visit.speaker
	if selected == 2:
		head = "Рыжик"
		body = "Мур-р-р… Ещё за ушком, пожалуйста!"
	elif selected >= 0:
		head = Visit.NAMES[selected]
		if visit.books[selected]:
			head += "  ·  «%s»" % visit.title(selected)
			body = Visit.Books.BOOKS[visit.books[selected]].summary
		else:
			body = "Ищу кое-что на полках. Загляните ко мне через минутку!"
	elif visit.called:
		head = "Рыжик"
		body = "Вот и я! Погладишь?" if visit.cat_wait>0 else "Уже бегу!"
	elif i>=0:
		head = Visit.NAMES[i] + "  ·  «%s»" % visit.title(visit.starter)
		body = "— " + visit.line()
	elif visit.phase == Visit.Phase.READ:
		head = "Читают у окна"
		body = "Соня  ·  «%s»\nДедушка  ·  «%s»" % [visit.title(0),visit.title(1)]
	elif visit.phase == Visit.Phase.MEET:
		head = "Находка Сони"
		body = "«%s»" % visit.title(0)
	if heading.text!=head: heading.text = head
	if message.text!=body:
		message.text = body
		var points := text_size
		message.add_theme_font_size_override("font_size",points)
		while points>20 and message.get_minimum_size().y>123:
			points -= 1
			message.add_theme_font_size_override("font_size",points)
		message.size.y = 123
	for j in 3:
		var h := height(j) if j<2 else 135.0
		var point:Vector2 = visit.pos[j] if j<2 else visit.cat
		targets[j].size = Vector2(140,h)
		targets[j].position = point-Vector2(70,h)
	queue_redraw()

func height(i:int) -> float:
	return 266 if visit.seated(i) else lerpf(194,265,(visit.pos[i].y-540)/376)

func sprite(sheet:Texture2D,cols:int,cell:Vector2,point:Vector2,h:float,flip:bool) -> void:
	var tile := sheet.get_size()/cols
	draw_set_transform(point,0,Vector2(-1 if flip else 1,1))
	draw_texture_rect_region(sheet,Rect2(-h*0.5,-h,h,h),Rect2(tile*cell,tile).grow(-3))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func reader(i:int) -> void:
	var p:Vector2 = visit.pos[i]
	var h := height(i)
	var left := p.x>360
	if visit.seated(i):
		draw_texture_rect(FloorArt.shadow(),Rect2(p-Vector2(88,101),Vector2(176,51)),false)
		sprite(REST,2,Vector2(i,0),p,h,false)
	else:
		draw_texture_rect(FloorArt.shadow(),Rect2(p-Vector2(77,23),Vector2(154,39)),false)
		if visit.phase==Visit.Phase.SEARCH and not visit.walking(i):
			sprite(REST,2,Vector2(i,1),p,h,not left)
		else:
			var frame := 2
			if visit.walking(i):
				left = visit.destination[i].x<visit.origin[i].x
				if animate: frame = int(visit.distance[i]/22)%4
			sprite(WALK,4,Vector2(frame,i),p,h,left)
	if i==visit.speaker or i==selected:
		var anchor := p-Vector2(0,h+25)
		draw_colored_polygon(PackedVector2Array([anchor+Vector2(-12,10),anchor+Vector2(12,10),anchor+Vector2(0,29)]),GOLD)
		draw_circle(anchor,24,GOLD,true,-1,true)
		draw_circle(anchor,21,Color("#164d48"),true,-1,true)
		for j in 3: draw_circle(anchor+Vector2((j-1)*10,0),3,GOLD,true,-1,true)

func _draw() -> void:
	draw_texture_rect(HALL,Rect2(Vector2.ZERO,size),false)
	var first := 0 if visit.pos[0].y<=visit.pos[1].y else 1
	reader(first)
	reader(1-first)
	var resting := visit.cat_wait>0
	draw_texture_rect(FloorArt.shadow(),Rect2(visit.cat-Vector2(72,20),Vector2(144,32)),false)
	var cell := Vector2(0,1) if resting else Vector2(int(visit.cat_steps/18)%4,0)
	sprite(CAT,4,cell,visit.cat+Vector2(0,4 if resting else 14),135,visit.cat_left)
