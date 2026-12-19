extends Control

enum Kind { TOWN, WALK, CAT, ROOM, MAGIC, WIND, GUEST }
const Rooms=preload("res://rooms.gd")
const CAST=preload("res://assets/cast60.png")
const CAT=preload("res://assets/pets50.png")
const ROWS:=[0,174,338,513,680,838,994,1116,1254]
const CACHES:=[1,4,6,8,11,13,14,16,19,22,25,27]
var kind:int
var t:=0.0
var variant:int
var start:=0
var target:=0
var era
var moving:=true
var stuff:Texture2D
var addition:Texture2D

static func sprite(id:int) -> AtlasTexture:
	return Rooms.tile(CAST,Vector2(id%4,id/4),Vector2(4,4))

static func item(id:int) -> AtlasTexture:
	var tex:=AtlasTexture.new()
	if id>=64:
		var row:=id/8-8
		var col:=id%8
		var xs:=[0,198,397,594,791,990,1188,1395,1586]
		var ys:=[0,208,416,607,800,992]
		tex.atlas=load("res://assets/objects100.png")
		tex.region=Rect2(xs[col],ys[row],xs[col+1]-xs[col],ys[row+1]-ys[row]).grow(-2)
		tex.filter_clip=true
		return tex
	tex.atlas=load("res://assets/design60.png")
	tex.region=Rect2(id%8*156.75,ROWS[id/8],156.75,ROWS[id/8+1]-ROWS[id/8]).grow(-3)
	tex.filter_clip=true
	return tex

func _init(type:int,frame:Rect2,s,id:=0) -> void:
	kind=type
	era=s.era
	variant=id
	position=frame.position
	size=frame.size
	mouse_filter=MOUSE_FILTER_IGNORE
	clip_contents=true
	moving=bool(s.legacy.options[1]) and bool(s.world.quality)
	if kind==Kind.ROOM: stuff=load("res://assets/design60.png")
	if not moving:
		t=6
		set_process(false)

func _process(delta:float) -> void:
	t+=delta
	queue_redraw()
	if kind==Kind.GUEST and t>=1.8: queue_free()
	if kind==Kind.CAT and t>0.42: set_process(false)

func actor(pos:Vector2,h:float,frame:int,mirror:bool,texture:=CAST) -> void:
	var tile:=texture.get_size()/4
	draw_set_transform(pos-Vector2(0,h*0.04),0,Vector2(1,0.19))
	draw_circle(Vector2.ZERO,h*0.28,Color("#29152552"),true,-1,true)
	draw_set_transform(pos,0,Vector2(-1 if mirror else 1,1))
	draw_texture_rect_region(texture,Rect2(-h*0.5,-h,h,h),Rect2(tile*Vector2(frame%4,frame/4),tile).grow(-3))
	draw_set_transform(Vector2.ZERO)

func grid(i:int) -> Vector2:
	return Vector2((i%7+0.5)*size.x/7,(i/7+0.94)*size.y/4)

func room() -> void:
	var grid_size:=size/Vector2(6,4)
	var colors:=[Color("#885037"),Color("#c58355"),Color("#774459"),Color("#36675e")]
	for i in 24:
		var r:=Rect2(Vector2(i%6,i/6)*grid_size,grid_size)
		var floor_color:Color=colors[era.style[1]]
		floor_color.a=0.36 if (i%2+i/6)%2 else 0.53
		draw_rect(r,floor_color)
		if variant!=-2: draw_rect(r.grow(-1),Color("#ffe9b680") if i!=target else Color.GOLD,false,2)
	var chairs:=[]
	for i in 24:
		var value:int=era.furniture[i]
		if value<0: continue
		var id:=value/4
		var at:=Vector2(i%6+0.5,i/6+0.5)*grid_size
		if id<8 or id in range(48,56) or id in range(64,72): chairs.append(at)
		var h:=minf(grid_size.x,grid_size.y)*0.97
		draw_set_transform(at,(value%4)*PI/2)
		if id>=64:
			var pic:=item(id)
			addition=pic.atlas
			draw_texture_rect_region(addition,Rect2(-h/2,-h/2,h,h),pic.region)
		else: draw_texture_rect_region(stuff,Rect2(-h/2,-h/2,h,h),Rect2(id%8*156.75,ROWS[id/8],156.75,ROWS[id/8+1]-ROWS[id/8]).grow(-3))
	draw_set_transform(Vector2.ZERO)
	if variant==-2:
		for j in mini(3,chairs.size()):
			var f:=clampf(t*0.38-j*0.21,0,1)
			var endpoint:Vector2=chairs[(j+era.placed)%chairs.size()]
			var pos:=Vector2(-60,size.y*0.94).lerp(endpoint+Vector2(0,grid_size.y*0.36),f)
			actor(pos,minf(103,grid_size.y),4*(j%2)+(int(t*7)%4 if f<1 else 0),false)

func _draw() -> void:
	match kind:
		Kind.TOWN,Kind.WALK,Kind.GUEST:
			var count:int=1 if kind==Kind.GUEST else (2+era.places if kind==Kind.TOWN else 2)
			for i in count:
				var phase:=fposmod(t*0.105+i*0.413,2)
				var x:=phase if phase<1 else 2-phase
				if kind==Kind.GUEST: x=t/1.53
				var y:=0.93-0.18*(i%3)
				if kind==Kind.WALK and size.y<175: y=0.98-0.11*i
				var h:=size.y*(0.62 if kind==Kind.GUEST else ((0.79 if size.y<175 else 0.44) if kind==Kind.WALK else 0.22))
				var frame:=((i+variant)%2)*4+int(t*7+i)%4
				actor(Vector2(lerpf(-h/2,size.x+h/2,x),size.y*y),h,frame,phase>1)
		Kind.ROOM: room()
		Kind.CAT:
			for i in 28:
				var p:=grid(i)
				draw_line(p-Vector2(size.x/14,0),p+Vector2(size.x/14,0),Color("#a36036"),9)
				draw_line(p-Vector2(size.x/14,4),p+Vector2(size.x/14,-4),Color("#efbc71"),2)
				if i in [3,24]: draw_arc(p-Vector2(0,29),25,0,TAU,32,Color("#8ae2e5"),5,true)
				var k:=CACHES.find(i)
				if k>=0 and not era.secrets&(1<<k):
					draw_circle(p-Vector2(0,26),14,Color("#713b26"),true,-1,true)
					draw_circle(p-Vector2(0,26),9,Color("#ffe38c"),true,-1,true)
			var f:=minf(t/0.4,1)
			var pos:=grid(start).lerp(grid(target),f)
			pos.y-=sin(f*PI)*minf(size.y/9,58) if start!=target else 0
			if era.costume and f==1: actor(pos,95,12+era.costume,false)
			else: actor(pos,99,int(t*10)%4 if f<1 else 0,target%7<start%7,CAT)
		Kind.MAGIC,Kind.WIND:
			if kind==Kind.WIND:
				for side in [-1,1]:
					draw_set_transform(Vector2(size.x if side<0 else 0,0),0,Vector2(side,1))
					for j in 3:
						var tip:=Vector2(70+j*32,57-j*18+8*sin(1.7*t+j))
						draw_line(Vector2(-4,106),tip,Color("#6a402b"),5,true)
						for n in 5:
							var leaf:=tip.lerp(Vector2(0,104),n*0.2)
							draw_circle(leaf+Vector2(0,8 if n%2 else -8),11,Color("#819643") if n%2 else Color("#4c6c35"),true,-1,true)
				draw_set_transform(Vector2.ZERO)
			for i in 26:
				var p:=Vector2(fposmod(i*0.716+0.042*sin(1.7*t+i),1),fposmod(i*0.318-0.05*t,1))*size
				var a:=0.55+0.39*sin(2*t+i)
				if kind==Kind.WIND:
					var v:=Vector2(10*sin(t*1.6+i),12)
					draw_line(p,p+v,Color(0.82,1,0.65,a*0.46),3,true)
				else:
					draw_circle(p,8,Color(1,0.74,0.24,a*0.24))
					draw_circle(p,3,Color(1,0.95,0.61,a))
