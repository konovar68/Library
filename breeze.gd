extends Control

const Rooms=preload("res://rooms.gd")
const CHECKOUT=0
const GLASS=1
const EVENING=2
const LIGHT=3
const STAMP=4
const POND=5
var kind:int
var t:=0.0
var sprites:Texture2D
var plants:Texture2D

# Larger versions of the desk, greenhouse, bedroom and the locked book.
const DAYLIGHT := preload("res://assets/daylight.png")
const SCENES := {0: Vector2(0,0), 6: Vector2(1,0), 4: Vector2(0,1)}

static func tile(sheet:String,n:int) -> AtlasTexture:
	if sheet == "scenes" and SCENES.has(n):
		return Rooms.tile(DAYLIGHT, SCENES[n], Vector2(2,2))
	if sheet == "souls" and n == 0:
		return Rooms.tile(DAYLIGHT, Vector2.ONE, Vector2(2,2))
	return Rooms.tile(load("res://assets/"+sheet+"70.png"),Vector2(n%4,n/4),Vector2(4,4))

static func person(ui,at:Vector2,h:float) -> void:
	var a:PackedInt32Array=ui.story.hearth.look
	var head:=h*0.57
	var start:=at-Vector2(0,h)
	var collar:=start+Vector2(0,head*0.83)
	ui.ornament(tile("keeper",4+a[1]),Rect2(collar-Vector2(head*0.52,head*0.09),Vector2.ONE*head*1.04))
	var skin:Color=[Color("#f4ae75"),Color("#c48247"),Color("#87452b"),Color("#e79a67")][a[0]]
	ui.box(ui.page,Rect2(collar-Vector2(0.13*head,head*0.054),Vector2(0.26*head,head*0.276)),skin,roundi(head*0.10))
	ui.ornament(tile("keeper",a[0]),Rect2(start-Vector2(head/2,0),Vector2.ONE*head))
	if a[2]:
		var eye:float=[0.57,0.55,0.60,0.53][a[0]]
		var width:float=[0.58,0.58,0.57,0.61][a[0]]
		ui.ornament(tile("keeper",8),Rect2(start+Vector2(-width/2,eye-width*0.42)*head,Vector2.ONE*head*width))
	if a[3]: ui.ornament(tile("keeper",9),Rect2(start+Vector2(0.13,0.19)*head,Vector2.ONE*head*0.32))

func _init(type:int,r:Rect2) -> void:
	kind=type
	mouse_filter=MOUSE_FILTER_IGNORE
	position=r.position
	size=r.size
	clip_contents=true
	if kind==GLASS: plants=load("res://assets/garden70.png")
	if kind==CHECKOUT or kind==STAMP: sprites=load("res://assets/keeper70.png")
	if kind in [LIGHT,GLASS,EVENING,POND]: t=Time.get_ticks_msec()*0.001

func _process(delta:float) -> void:
	t+=delta
	queue_redraw()
	if (kind==STAMP and t>0.58) or (kind==CHECKOUT and t>0.94): queue_free()

func icon(sheet:Texture2D,n:int,p:Vector2,h:float,tilt:float=0.0,mirror:=false) -> void:
	var cell:=sheet.get_size()/4
	draw_set_transform(p,tilt,Vector2(-1 if mirror else 1,1))
	draw_texture_rect_region(sheet,Rect2(-h/2,-h/2,h,h),Rect2(cell*Vector2(n%4,n/4),cell).grow(-5))
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	match kind:
		CHECKOUT:
			var u:=smoothstep(0,0.63,t)
			var wide:=128-65*u+maxf(0,t-0.60)*230
			var y:=lerpf(size.y-380,319,u)+maxf(0,t-0.66)*145
			modulate.a=clampf((0.93-t)*3.2,0,1)
			for i in 2:
				var k:=2*i-1
				icon(sprites,10+i,Vector2(size.x/2+k*wide,y),207-69*u,k*(0.11+0.38*u))
		STAMP:
			icon(sprites,12,Vector2(size.x/2,66+85*sin(t*5.4)),131,0.17)
			if t>0.28: draw_arc(Vector2(size.x/2,202),47,0,TAU,48,Color("#a23926"),4,true)
		POND:
			for i in 2:
				var angle:=t*1.6+i*PI
				var p:=size*(Vector2(0.48,0.52)+Vector2(0.14*cos(angle),0.08*sin(angle)))
				draw_set_transform(p,angle+PI/2,Vector2.ONE*size.x/100)
				draw_colored_polygon(PackedVector2Array([Vector2(-4,0),Vector2(-9,-3),Vector2(-9,3)]),Color("#fdbe62"))
				draw_line(Vector2(-4,0),Vector2(3,0),Color("#ffc96c") if i else Color("#ff752c"),4,true)
				draw_set_transform(Vector2.ZERO)
				draw_arc(p,7+fposmod(t*11+i*6,10),angle,angle+1.6,12,Color("#ecfeffb5"),1,true)
		GLASS:
			for i in 3:
				var x:=fposmod(t*(0.06+i*0.014)+0.4*i,1.35)-0.15
				var y:=0.22+0.14*i+0.12*sin(2*t+i)
				icon(plants,13+i,Vector2(x,y)*size,[52,45,68][i],sin(t*3+i)*0.19,i==2)
		EVENING:
			for j in 3:
				var at:=size*Vector2([0.11,0.86,0.68][j],[0.61,0.23,0.77][j])
				for k in 8:
					draw_circle(at,10+11*k+sin(t*3+j)*3,Color(1.0,0.64,0.21,0.035))
			for j in 14:
				var p:=Vector2(fposmod(j*0.71+0.04*sin(t+j),1),fposmod(j*0.39+t*0.038,1))*size
				draw_circle(p,3,Color(1,0.89,0.49,0.5+0.45*sin(t*1.9+j)))
		LIGHT:
			for i in 12:
				var x:=size.x*(0.42+0.18*sin(0.37*t)+i*0.018)
				var drift:=sin(t*1.6+i*0.4)*12
				draw_line(Vector2(x,0),Vector2(x-size.y*0.57+drift,size.y),Color(1.0,0.91,0.58,0.026),18+6*sin(i+t),true)
