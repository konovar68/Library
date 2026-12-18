extends RefCounted

const Motion = preload("res://living_scene.gd")
const Life = preload("res://life.gd")
const Rooms = preload("res://rooms.gd")
const SHEET = preload("res://assets/floors.png")
const DECOR = [preload("res://assets/mint_rug.tres"),preload("res://assets/lemon_tree.tres"),preload("res://assets/candles.tres"),preload("res://assets/peonies.tres")]
var selected := 0
var editing := false
var slot := 0
var notice := ""
const STYLES := ["Исходный","Викторианский","Лесной","Волшебный","Японский"]
const SCALE := [0.72,1.0,1.23]
const Atlas = preload("res://atlas_panel.gd")

static func wall(i: int) -> AtlasTexture:
	return Rooms.tile(SHEET,Vector2(i%2,i/2),Vector2(2,3))

func art(ui,i: int) -> Texture2D:
	if i == 0: return ui.apartment.item(2,1)
	if i == 1: return ui.apartment.item(4,1)
	return DECOR[i-2]

func stage(ui,index: int,w: float,desk: float) -> void:
	var l: Life = ui.story.life
	var size := Vector2(w,desk)
	if index<0 or not l.floors & (1<<index):
		ui.picture(wall(5 if index<0 else index),Rect2(Vector2.ZERO,size)).stretch_mode=TextureRect.STRETCH_SCALE
	else:
		decorate(ui,index,size)
	if index < 0:
		ui.page.add_child(Motion.new(Motion.Kind.WALK,Rect2(0,0,w,desk),ui.story.world.collar+4*int(bool(ui.story.world.purchases&2))))
		return
	if not l.floors & (1<<index): return
	var order := [0,1,3,4,5]
	var offset := index * Life.ITEMS.size()
	order.sort_custom(func(a,b): return l.layout[offset+a].y < l.layout[offset+b].y)
	order.push_front(2)
	for i in order:
		var pos := l.layout[offset+i]
		if pos == Vector2.ZERO: continue
		var side:float = width(ui,index,i,size)
		var dim := Vector2(side,side*0.32 if i==2 else side)
		ui.ornament(art(ui,i),Rect2(pos*size-Vector2(dim.x/2,dim.y),dim),i==2)
		ui.page.get_child(-1).name = "Placed%d" % i
	if l.layout[offset+4] != Vector2.ZERO:
		var at := l.layout[offset+4]*size-Vector2(0,minf(w,desk*1.65)*0.114*float(SCALE[ui.story.world.sizes[offset+4]]))
		ui.page.add_child(Motion.new(Motion.Kind.CANDLE,Rect2(at-Vector2(42,42),Vector2(84,84))))
	if l.layout[offset+1] == Vector2.ZERO:
		ui.page.add_child(Motion.new(Motion.Kind.WALK,Rect2(0,0,w,desk),ui.story.world.collar+4*int(bool(ui.story.world.purchases&2))))
	if editing: return
	var surface := Control.new()
	surface.name = "FloorSpace"
	surface.size = size
	ui.page.add_child(surface)
	surface.gui_input.connect(position_item.bind(ui,index,surface))

func width(ui,index:int,i:int,size:Vector2) -> float:
	return SCALE[ui.story.world.sizes[index*6+i]] * minf(size.x,size.y*1.65) * float([0.28,0.2,0.41,0.27,0.14,0.17][i])

func position_item(event: InputEvent,ui,index: int,surface: Control) -> void:
	var click: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	var drag: bool = event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT
	if not click and not drag: return
	var pos: Vector2 = (event.position / surface.size).clamp(Vector2(0.16,0.65),Vector2(0.84,0.97))
	var preview := surface.get_node_or_null("Preview") as TextureRect
	if click and not event.pressed:
		if preview == null: return
		ui.story.life.place(index,selected,pos)
		ui.persist()
		ui.render()
		return
	if preview == null:
		if not click: return
		preview = TextureRect.new()
		preview.name = "Preview"
		preview.texture = art(ui,selected)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var side:=width(ui,index,selected,surface.size)
		preview.size = Vector2(side,side*0.32 if selected==2 else side)
		if selected==2: preview.stretch_mode=TextureRect.STRETCH_SCALE
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview.modulate.a = 0.8
		surface.add_child(preview)
	preview.position = pos * surface.size - preview.size * Vector2(0.5,1.0)

func pick(i: int) -> void:
	selected = i

func draw(ui,p,index: int,cx: float,cy: float) -> void:
	var l: Life = ui.story.life
	if index < 0:
		p.line(ui,cx,cy-277,67,"Копилка · %d ★" % ui.story.savings,true)
		for i in 5:
			var r := Rect2(cx-300,cy-195+100*i,600,92)
			ui.box(ui.page,r,ui.TEAL if l.floors & (1<<i) else p.PLUM,17,ui.HONEY,4)
			ui.picture(wall(i),Rect2(r.position+Vector2(7,6),Vector2(138,80)))
			ui.caption(ui.page,Rect2(r.position+Vector2(151,0),Vector2(305,92)),Life.FLOORS[i],26,ui.PAPER,true)
			var label := "Войти" if l.floors & (1<<i) else "%d ★" % Life.COST[i]
			ui.caption(ui.page,Rect2(r.position+Vector2(462,0),Vector2(131,92)),label,25,p.GOLD)
			ui.touch(ui.page,r,Life.FLOORS[i],p.select.bind(i))
	elif not l.floors & (1<<index):
		p.line(ui,cx,cy-224,92,"Копилка · %d ★" % ui.story.savings,true)
		p.line(ui,cx,cy-109,197,"Откройте помещение за %d звёзд. Мебель можно переставлять бесплатно." % Life.COST[index])
		if ui.story.savings >= Life.COST[index]:
			ui.action_button(cx-274,cy+151,548,"Открыть помещение",l.unlock.bind(index,ui.story.savings))
		else:
			p.line(ui,cx,cy+136,131,"Завершайте смены, чтобы накопить звёзды.",true,25)
	else:
		if editing:
			editor(ui,p,index,cx,cy)
			return
		p.button(ui,Rect2(cx-300,cy-267,295,82),"Интерьер",edit,p.PLUM,23)
		var n:int = ui.story.world.sizes[index*6+selected]
		p.button(ui,Rect2(cx+5,cy-267,295,82),"Размер · "+["72%","100%","123%"][n],resize.bind(ui.story.world,index),ui.TEAL,23)
		for i in 6:
			var open := i < 3+l.level()
			var r := Rect2(cx-299+202*(i%3),cy-173+164*(i/3),193,155)
			ui.box(ui.page,r,p.RUST if selected == i else (ui.TEAL if open else p.PLUM),15,ui.HONEY,4)
			ui.ornament(art(ui,i),Rect2(r.position+Vector2(23,5),Vector2(147,98)))
			var label: String = Life.ITEMS[i] if open else "Слава · %d" % Life.MILESTONES[i-2]
			ui.caption(ui.page,Rect2(r.position+Vector2(0,104),Vector2(193,43)),label,23,ui.PAPER,true)
			if open: ui.touch(ui.page,r,label,pick.bind(i))
		if l.layout[index*6+selected] == Vector2.ZERO:
			p.line(ui,cx,cy+172,115,"Выберите предмет и коснитесь пола",true,24)
		else:
			ui.action_button(cx-274,cy+181,548,"Убрать предмет",l.place.bind(index,selected,Vector2.ZERO),true)

func edit() -> void:
	editing=true
	notice=""

func resize(d,room:int) -> void:
	var j:=room*6+selected
	d.sizes[j]=(d.sizes[j]+1)%3

func change(d,room:int,id:int) -> void:
	var start:=room*6
	var value:int=(d.design[start+id]+1)%5
	d.design[start+id]=value
	if id==0:
		for i in 6: d.design[start+i]=value
	notice=""

func select_plan() -> void:
	slot=(slot+1)%3
	notice=""

func plan(s,room:int,store:bool) -> void:
	if not store and not s.world.plans.has(room*3+slot):
		notice="Пока пусто"
		return
	s.world.plan(s.life,room,slot,store)
	notice="Сохранено" if store else "Загружено"

func editor(ui,p,room:int,cx:float,cy:float) -> void:
	var d=ui.story.world
	for i in 6:
		var r:=Rect2(cx-300+305*(i%2),cy-260+106*(i/2),295,100)
		var name:String=["Весь зал","Обои","Пол","Окно","Дверь","Стеллажи"][i]
		var j:int=d.design[room*6+i]
		p.button(ui,r,name+"\n"+STYLES[j],change.bind(d,room,i),p.PLUM if i==0 else ui.TEAL,23)
	var text:="Вариант %d/3" % (slot+1)
	if notice: text+=" · "+notice
	elif d.plans.has(room*3+slot): text+=" · Есть запись"
	p.button(ui,Rect2(cx-300,cy+74,600,89),text,select_plan,p.RUST,24)
	for i in 2:
		p.button(ui,Rect2(cx-300+i*305,cy+188,295,91),"Сохранить" if i==0 else "Применить",plan.bind(ui.story,room,i==0),ui.TEAL,24)

func backdrop(room:int,style:int) -> AtlasTexture:
	return wall(room) if style==0 else Atlas.tile(20+style)

func decorate(ui,room:int,size:Vector2) -> void:
	var styles:PackedInt32Array=ui.story.world.design.slice(room*6,room*6+6)
	ui.picture(backdrop(room,styles[0]),Rect2(Vector2.ZERO,size)).stretch_mode=TextureRect.STRETCH_SCALE
	# Резные рамки закрывают стыки фрагментов разных интерьеров.
	var parts:=[Rect2(0,0,1,0.65),Rect2(0,0.65,1,0.35),Rect2(0.34,0.08,0.32,0.51),Rect2(0.12,0.17,0.16,0.49),Rect2(0.72,0.04,0.28,0.62)]
	for i in [1,2,3,5,4]:
		var parent:int=styles[0] if i<=2 else styles[1]
		if styles[i]==parent and not (i==4 and styles[i]!=0): continue
		var part:Rect2=parts[i-1]
		var rect:=Rect2(part.position*size,part.size*size)
		var tex:=backdrop(room,styles[i])
		if i==4 and styles[i]>0:
			ui.picture(Atlas.prop(7+styles[i]),rect.grow(6)).stretch_mode=TextureRect.STRETCH_SCALE
			continue
		if i>=3: ui.box(ui.page,rect.grow(5),ui.INK,4,ui.HONEY,4)
		var region:=tex.region
		tex.region=Rect2(region.position+region.size*part.position,region.size*part.size)
		ui.picture(tex,rect).stretch_mode=TextureRect.STRETCH_SCALE
