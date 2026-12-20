extends "res://year_base.gd"

const H=preload("res://harbor_text.gd")
const V=preload("res://volumes.gd")
const W=preload("res://wishes.gd")
enum { PORT=200,LOBBY,MOON,WING,PETS,GROVE,QUIET,READING,CITYMAP,TREE,WISH,WORDS,AWARDS,STORAGE,DOZE,ITEMS,STREET,STROLL,SCENE,FINAL,VAULT,PAGE110,BUY,ENDINGS,ADDRESS }
const ROUTES110=[
 ["Дневные гости","Поговорить или выбрать книгу",LOBBY],
 ["Лунная смена","Магические истории",MOON],
 ["Мои залы","Расстановка и фотографии",WING],
 ["Друзья Рыжика","Шесть питомцев",PETS],
 ["Большой сад","Пруд и оранжерея",GROVE],
 ["Абсолютное спокойствие","Музыка и таймер сна",QUIET],
 ["Читать самому","Пятьдесят миниатюр",READING],
 ["Прогулка по городу","Десять адресов",CITYMAP],
 ["Поколения","Семейное дерево",TREE],
 ["Библиотека несбывшихся желаний","Сюжет и загадки",WISH],
 ["Тёплые слова","Письма Рыжика",WORDS],
 ["Мои достижения","Сто наград",AWARDS],
 ["Личное облако","Синхронизация профиля",STORAGE]]
const FURNITURE=["Кресло","Шкаф","Овальный стол","Камин","Торшер","Пряничный стул","Грибная полка","Аквариум","Люстра","Звёздный ковёр","Кушетка","Секретер","Часы","Глобус","Картина","Скамейка","Диван","Стеллаж","Чайный столик","Фикус","Пенёк","Арка","Витраж","Фонтан","Ковёр из папоротника"]
const STYLES=["Классика","Сказка","Викторианский","Северный","Лесной"]
const TINTS=[Color.WHITE,Color("ffcea3"),Color("b3e4ff"),Color("f7baff")]
const LIGHT=["Дневной","Золотой","Сумерки","Сирень","Старинный"]
const WINGS=["Гостиная","Читальный зал","Мансарда"]
# The silhouettes have unequal margins. Keep neighbouring objects outside the atlas region.
const BOUNDS=[
 Rect2(27,4,224,247),Rect2(274,0,239,250),Rect2(530,5,248,245),Rect2(800,1,250,246),Rect2(1112,0,130,252),
 Rect2(46,253,190,237),Rect2(268,251,231,228),Rect2(534,251,242,227),Rect2(796,253,227,229),Rect2(1029,288,283,180),
 Rect2(0,504,278,212),Rect2(285,476,248,248),Rect2(602,478,105,237),Rect2(807,482,186,229),Rect2(1045,482,252,224),
 Rect2(8,726,263,211),Rect2(273,748,276,176),Rect2(560,712,199,222),Rect2(798,722,241,216),Rect2(1064,711,229,220),
 Rect2(10,973,251,193),Rect2(269,935,257,241),Rect2(538,934,221,241),Rect2(769,938,269,243),Rect2(1039,984,271,184)]
var sheets:Dictionary={}
var grab:=-1
var drag:=-1
var delta_pos:Vector2
var nodes:Dictionary={}
var floor_area:Rect2
var filter_colors:=[Color.WHITE,Color("ffd098"),Color("adc4ff"),Color("ebbdff"),Color("dec698")]
var welcome_letter:=randi_range(0,8) if randf()<0.45 else -1

func tile110(key:String,i:int,cols:=4,rows:=4) -> AtlasTexture:
	if not sheets.has(key): sheets[key]=load("res://assets/"+key+"110.png")
	var part:=StageArt.Rooms.tile(sheets[key],Vector2(i%cols,i/cols),Vector2(cols,rows))
	if key=="furniture": part.region=BOUNDS[i]
	return part

func place(i:int) -> AtlasTexture:
	return tile110("places",i) if i<16 else tile110("wishes",i-16)

func guest_tex(i:int) -> Texture2D:
	return tile110("readers",i) if i<15 else tile110("magic",i-15,5,4)

func animate(tex:TextureRect,kind:int) -> void:
	if not motion: return
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://breeze.gdshader")
	mat.set_shader_parameter("kind",kind)
	tex.material=mat

func greeting(game,cx:float,height:float,welcome:bool) -> void:
	if welcome_letter<0 or welcome or not game.story.harbor.f.gentle: return
	var r:=Rect2(cx-300,height-932,600,213)
	game.box(game.page,r,Color("#2a1923eb"),28,game.HONEY,3)
	game.picture(tile110("pets",6,3,3),Rect2(cx-282,r.position.y+50,116,116))
	game.caption(game.page,Rect2(cx-154,r.position.y+12,430,45),"От Рыжика  ›",25,game.HONEY,true)
	game.caption(game.page,Rect2(cx-153,r.position.y+55,430,145),H.LETTERS[welcome_letter],22,game.PAPER)
	game.touch(game.page,r,"От Рыжика",show.bind(WORDS,welcome_letter))

func music() -> int:
	if screen in [WISH,FINAL,VAULT,ENDINGS]: return 30
	if screen in [MOON,READING,PAGE110]: return 29
	if screen in [GROVE,CITYMAP,PETS]: return 22
	return -1

func switch_to(id:int,who:=-1) -> void:
	super.switch_to(id,who)
	grab=-1
	drag=-1
	nodes.clear()

func back() -> void:
	if exporting: return
	grab=-1
	drag=-1
	super.back()
	if not opened:
		nodes.clear()
		sheets.clear()
		banner=null

func open_gate(id:int) -> void:
	push(id)

func map110() -> void:
	var wide:bool=ui.size.x>=930
	var width:float=minf(ui.size.x-52,1090 if wide else 672)
	var cols:=4 if wide else 3
	var rows:=12/cols
	var dx:=width/cols
	var dy:float=(h-375)/rows
	line(32,70,"Карта библиотеки",42,true,ui.PAPER)
	line(104,48,"Куда заглянем сегодня?",25,false,ui.HONEY)
	var icons:=[guest_tex(0),guest_tex(15),tile110("rooms",5,5,4),tile110("pets",0,3,3),place(10),place(13),place(31),place(0),place(6),place(30),tile110("pets",6,3,3),place(15)]
	for j in 12:
		var r:=Rect2(x-width/2+(j%cols)*dx,163+(j/cols)*dy,dx-10,dy-12)
		var lower:=72
		ui.box(ui.page,r,Color("#214943") if j not in [1,5,9,10] else Color("#4c2b46"),18,ui.HONEY,3)
		var img=ui.picture(icons[j],Rect2(r.position+Vector2(7,7),r.size-Vector2(14,lower+5)))
		if j in [3,10]: img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var text:String=ROUTES110[j][0]
		ui.caption(ui.page,Rect2(r.position.x+5,r.end.y-lower,r.size.x-10,lower-2),"Несбывшиеся желания" if j==9 else text,22,ui.PAPER,true)
		ui.touch(ui.page,r,text,open_gate.bind(ROUTES110[j][2]))
	ui.atlas.button(ui,Rect2(x-305,h-207,299,62),"Личное облако",push.bind(STORAGE),ui.TEAL,23)
	ui.atlas.button(ui,Rect2(x+6,h-207,299,62),"Мой вечер",push.bind(300),ui.VIOLET,23)

func room_style(front_side:=false) -> Texture2D:
	return tile110("rooms",a.faces[a.room] if front_side else (a.room+1)*5+a.looks[a.room],5,4)

func tint_node(o,rect:Rect2) -> TextureRect:
	var img:TextureRect=ui.picture(tile110("furniture",o[1]%25,5,5),rect)
	img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.modulate=TINTS[o[1]/25]
	return img

func backdrop130(_r:Rect2,_paint:PackedInt32Array) -> void: pass
func make_cat(_r:Rect2,_guest:bool) -> void: pass
func name130(id:int) -> String: return FURNITURE[id%25]
func finish_name(id:int) -> String: return LIGHT[id/25] if id/25 else "Натуральная"

func space() -> void:
	var full:=screen in [STROLL,SCENE]
	var width:=minf(ui.size.x-26,1050)
	var rh:float=h-26 if full else h-599
	var area:=Rect2(x-width/2,13,width,rh)
	var ratio:float=[0.78,0.9,1.0][a.scale[a.room]]
	floor_area=area.grow_individual(-width*(1-ratio)/2,-rh*(1-ratio)/2,-width*(1-ratio)/2,-rh*(1-ratio)/2)
	ui.box(ui.page,floor_area.grow(5),ui.HONEY,5)
	ui.picture(room_style(),floor_area)
	if not s.hearthbook.f.plans[0]: s.hearthbook.save_layout(0,a,s.calendar_day)
	backdrop130(floor_area,s.hearthbook.f.paint)
	nodes.clear()
	for k in a.objects.size():
		var o=a.objects[k]
		if o[0]!=a.room: continue
		var pt:Vector2=floor_area.position+floor_area.size*Vector2(o[2],o[3])/1000
		var span:float=width*[0.24,0.31,0.39,0.17][o[4]]*ratio
		var r:=Rect2(pt-Vector2.ONE*span/2,Vector2.ONE*span)
		if k==grab and not full: ui.box(ui.page,r,Color("#ffdd8844"),15,ui.HONEY,3)
		nodes[k]=tint_node(o,r)
		if full and not exporting and screen==STROLL:
			ui.touch(ui.page,r,name130(o[1]),interact.bind(o[1]%25))
		if o[1]%25 in [3,7,23] and motion:
			var tween=nodes[k].create_tween().set_loops()
			tween.tween_property(nodes[k],"self_modulate",Color(1.22,1.11,1.02),1.2)
			tween.tween_property(nodes[k],"self_modulate",Color.WHITE,1.1)
	if full:
		if screen==STROLL: make_cat(Rect2(x-326,h*0.15,652,h*0.49),false)
		if a.seat:
			inset(guest_tex(a.seat-1),x+width*0.23,h*0.36,171)
			if screen==STROLL:
				ui.touch(ui.page,Rect2(x+width*0.23-90,h*0.36-90,180,180),"Спросить о книге",talk_seated)
		ui.ornament(tile110("pets",a.together,3,3),Rect2(x-width*0.32,h*0.56,188,188))
		if screen==STROLL: ui.touch(ui.page,Rect2(x-width*0.32,h*0.56,188,188),"Погладить друга",push.bind(PETS,a.together))
		if screen==SCENE and a.effect:
			ui.box(ui.page,area,Color(filter_colors[a.effect],0.27),0)
		if exporting: return
		ui.box(ui.page,Rect2(x-325,36,650,115),Color("#271824dc"),22)
		line(45,99,note if note else WINGS[a.room],26,true,ui.PAPER)
		if screen==SCENE:
			button(h-341,LIGHT[a.effect],step_key.bind("effect",5),ui.VIOLET,0)
			button(h-341,"Снять PNG",take_picture,ui.TEAL,1)
			button(h-240,"Сменить питомца",step_key.bind("together",6))
		else:
			button(h-341,"Следующий зал",next_room,ui.TEAL,0)
			button(h-341,"Фотография",push.bind(SCENE),ui.VIOLET,1)
			button(h-240,"Выйти во двор",push.bind(STREET))
		return
	var y:=h-584
	line(y,62,"Перетащите вещь пальцем  ·  %d / 24" % nodes.size(),23,true,ui.PAPER)
	button(y+65,WINGS[a.room]+" ›",next_room,ui.VIOLET,0)
	button(y+65,"Вещи  +",push.bind(ITEMS,a.chosen%25),ui.TEAL,1)
	if nodes.has(grab):
		button(y+159,"Масштаб вещи",resize_piece,ui.TEAL,0)
		button(y+159,"Убрать",remove_piece,RUST,1)
	else:
		button(y+159,STYLES[a.looks[a.room]],roll.bind("looks",a.room,5),ui.TEAL,0)
		button(y+159,"Площадь · %d" % (a.scale[a.room]+1),roll.bind("scale",a.room,3),ui.TEAL,1)
	button(y+253,"Фасад",push.bind(STREET),ui.VIOLET,0)
	button(y+253,"Пройтись",push.bind(STROLL),ui.VIOLET,1)
	button(y+348,"Творческий режим · "+("вкл" if a.free else "выкл"),creative)

func interact(id:int) -> void:
	match id:
		1,6,17: push(READING)
		3: push(QUIET)
		7,19,21,23,24: push(GROVE)
		11: push(WORDS)
		12,22: push(MOON)
		13,14: push(CITYMAP)
		_: note="Здесь можно присесть с книгой. Сегодня читаем «%s»." % V.BOOKS[a.book][0]

func talk_seated() -> void:
	var i:int=a.seat-1
	note=H.PEOPLE[i][a.choices[i]+3] if i<15 and a.choices[i] in [1,2] else "Как здесь спокойно. Посижу ещё немного."

func next_room() -> void:
	step_key("room",3)
	grab=-1
	note=""

func take_picture() -> void:
	exporting=true
	await ui.get_tree().process_frame
	await RenderingServer.frame_post_draw
	note=Keepsake.image_to_gallery(ui.get_viewport().get_texture().get_image())
	exporting=false
	ui.render()

func step_key(key:String,n:int) -> void:
	a[key]=(a[key]+1)%n

func roll(key:String,i:int,n:int) -> void:
	a[key][i]=(a[key][i]+1)%n

func creative() -> void:
	a.free^=1
	s.festival.f.free=a.free

func resize_piece() -> void:
	a.objects[grab][4]=(a.objects[grab][4]+1)%4

func remove_piece() -> void:
	a.objects.remove_at(grab)
	grab=-1

func input(event:InputEvent) -> void:
	if screen!=WING or not ui: return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			if event.position.y>h-594: return
			grab=-1
			for i in nodes:
				if nodes[i].get_rect().has_point(event.position): grab=i
			drag=grab
			if drag>=0: delta_pos=nodes[grab].get_rect().get_center()-event.position
		elif drag>=0 or event.position.y<h-594:
			drag=-1
			ui.persist()
			ui.render()
	elif event is InputEventMouseMotion and drag>=0 and nodes.has(drag):
		var half:Vector2=nodes[drag].size/2
		var pt:Vector2=(event.position+delta_pos).clamp(floor_area.position+half,floor_area.end-half)
		nodes[drag].position=pt-half
		var p:Vector2=(pt-floor_area.position)/floor_area.size*1000
		a.objects[drag][2]=roundi(p.x)
		a.objects[drag][3]=roundi(p.y)

func catalog110() -> void:
	index=maxi(index,0)
	var id:int=index+(a.chosen/25)*25
	var w:=minf(ui.size.x-54,minf(h-598,830))
	var span:=w/5
	line(18,71,"Мебель и украшения",35,true,ui.PAPER)
	for i in 25:
		var r:=Rect2(x-w/2+span*(i%5),100+span*(i/5),span-6,span-6)
		ui.box(ui.page,r,Color("#7d5743") if index==i else Color("#412937"),15,ui.HONEY if index==i else ui.VIOLET,3)
		tint_node([0,i+id/25*25],r.grow(-6))
		ui.touch(ui.page,r,name130(i+id/25*25),set.bind("index",i))
	var y:=h-478
	var preview:=minf(284,y-114-w)
	if preview>52: tint_node([0,id],Rect2(x-preview/2,104+w,preview,preview))
	line(y,72,note if note else name130(id)+"  ·  "+(STYLES[index/5] if id<100 else finish_name(id)),28,true,ui.PAPER)
	button(y+90,finish_name(id)+" ›",finish_tint,ui.VIOLET,0,21)
	button(y+90,"Новая мебель" if id<100 else "Классика",toggle_items,ui.TEAL,1,21)
	if id in range(75,85) and not a.free and not a.dust_spent&(1<<index):
		button(y+197,"Открыть в лунной лавке",push.bind(BUY,index))
	else: button(y+197,"Поставить в зал",put_item.bind(id))

func toggle_items() -> void:
	a.chosen=(a.chosen+100)%200

func finish_tint() -> void:
	a.chosen=(a.chosen+25)%100+(100 if a.chosen>=100 else 0)

func put_item(id:int) -> void:
	var n:int=s.harbor.put(id,randi_range(350,650),randi_range(380,620))
	if n<0:
		note="В этом зале уже 24 вещи."
		return
	a.chosen=id
	back()
	grab=n

func facade110() -> void:
	ui.picture(room_style(true),Rect2(Vector2.ZERO,ui.size))
	for j in 4:
		if a.plans[a.room]&(1<<j):
			tint_node([0,[19,15,4,23][j]],Rect2(x-340+j*166,h*0.48,170,170))
	ui.box(ui.page,Rect2(x-320,38,640,85),Color("#241422cf"),15)
	line(47,65,WINGS[a.room],33,true,ui.PAPER)
	button(h-450,"Фасад  ·  "+STYLES[a.faces[a.room]],roll.bind("faces",a.room,5),ui.VIOLET)
	for j in 4: button(h-350+98*(j/2),["Зелень","Скамейка","Свет","Фонтан"][j],yard_toggle.bind(j),ui.TEAL,j%2)

func yard_toggle(j:int) -> void:
	a.plans[a.room]^=1<<j
