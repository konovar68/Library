extends Control
# The four walking poses advance with distance. Feet stay on the same baseline
# during a stride, and the same vertical acceleration is used on both jump arcs.
var poses:Array=[]
var t:=0.0
var lag:=0.0
var pos:=Vector2.ZERO
var still:=false
var held:=false
var love:=0.0
var guest:Texture2D
var toy:Texture2D
var mode:=0
var table:=false
var direction:=1

func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	clip_contents=true
	update_pose()
	set_process(not still)

func _process(dt:float) -> void:
	lag+=dt
	if lag<0.042: return
	if not held: t+=lag
	love=maxf(0,love-lag)
	lag=0
	update_pose()
	queue_redraw()

func update_pose() -> void:
	var v:=fposmod(t,24.0)
	var floor_y:=size.y*0.91
	var top:=size.y*0.64
	var x0:=size.x*0.17
	var x1:=size.x*0.83
	var k:=size.x*0.61
	direction=1
	if v<6:
		pos=Vector2(lerpf(x0,x1,v/6),floor_y)
		mode=int(v*7)%4
	elif v<9:
		pos=Vector2(x1,floor_y)
		mode=7
	elif v<10:
		var j:=v-9
		pos=Vector2(lerpf(x1,k,j),lerpf(floor_y,top,j)-size.y*0.64*j*(1-j))
		mode=4
		direction=-1
	elif v<16:
		pos=Vector2(k,top)
		mode=5
	elif v<17:
		var j:=v-16
		pos=Vector2(lerpf(k,x1,j),lerpf(top,floor_y,j)-size.y*0.64*j*(1-j))
		mode=4
	elif v<23:
		pos=Vector2(lerpf(x1,x0,(v-17)/6),floor_y)
		mode=int(v*7)%4
		direction=-1
	else:
		pos=Vector2(x0,floor_y)
		mode=6

func pet(point:Vector2) -> bool:
	return (point-position).distance_to(pos-Vector2(0,size.x*0.082))<size.x*0.16

func _draw() -> void:
	var w:=size.x
	var v:=fposmod(t,24.0)
	if guest and v<9:
		var r:=Rect2(w*0.7,18,w*0.24,w*0.24)
		draw_rect(r.grow(5),Color("eac581"))
		draw_texture_rect(guest,r,false)
	if toy:
		draw_texture_rect(toy,Rect2(w*0.30,size.y*0.62,w*0.54,size.y*0.22),false)
	if v<7.5: draw_circle(Vector2(pos.x+64,size.y*0.78+sin(t*3)*28),14,Color(1,0.93,0.54,0.75))
	var pic:Texture2D=poses[mode]
	var width:=w*0.27
	var height:=width*pic.get_height()/pic.get_width()
	var zoom:=1.0+0.013*sin(t*3)
	draw_set_transform(pos,0,Vector2(direction,zoom))
	draw_texture_rect(pic,Rect2(-width/2,-height,width,height),false)
	draw_set_transform(Vector2.ZERO)
	if love>0:
		for i in 4:
			var p:=pos+Vector2((i-2)*31,-height-12-30*(1-love))
			draw_circle(p,6,Color(1,0.76,0.35,love))
