extends Control

# Координаты движения заданы в логических пикселях. Время общее между
# перерисовками страницы, поэтому касания не возвращают кота в начало пути.
enum Kind { LIGHT, CURTAINS, WALK, READER, CANDLE, BALL }
const FUR := Color("#df762b")
const DARK := Color("#46251e")
const CREAM := Color("#fff1cc")
const BRASS := Color("#ffd173")
var kind: int
var variant: int
var t := 0.0
var light := 0.0

func _init(type: int, rect: Rect2, id := 0, previous := 0.0) -> void:
	kind = type
	variant = id
	position = rect.position
	size = rect.size
	light = previous
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	if kind != Kind.BALL: t = Time.get_ticks_msec() / 1000.0

func _process(delta: float) -> void:
	t += delta
	light = move_toward(light,variant,delta*1.35)
	queue_redraw()
	if kind == Kind.BALL and t > 2.4: set_process(false)

func _draw() -> void:
	match kind:
		Kind.LIGHT:
			var wash := Color("#ffc36f").lerp(Color("#fff2dd"),minf(1,light)).lerp(Color("#593471"),maxf(0,light-1))
			wash.a = 0.09 - 0.07*minf(1,light) + 0.17*maxf(0,light-1)
			draw_rect(Rect2(Vector2.ZERO,size),wash)
			for i in 16:
				var p := Vector2(fposmod(i*0.387 + 0.028*sin(t+i),1.0), fposmod(i*0.67-t*0.025,1.0))*size
				var c := Color(1,0.89,0.57,0.31+0.29*sin(2*t+i))
				draw_circle(p,1.7+float(i%3),c)
		Kind.CURTAINS:
			for side in [-1,1]:
				draw_set_transform(Vector2(size.x if side == -1 else 0,0),0,Vector2(side,1))
				for k in 6:
					var cloth := PackedVector2Array([Vector2.ZERO])
					for i in 25:
						var y := i/24.0
						var x := (87-11*k)*(1-0.64*sin(PI*y*0.96)) + (4*sin(t*1.6+y*4)+4)*y
						cloth.append(Vector2(x,y*size.y))
					cloth.append(Vector2(0,size.y))
					draw_colored_polygon(cloth,Color("#642642") if k%2==0 else Color("#8c3c4d"))
					if k == 0: draw_polyline(cloth,BRASS,3,true)
				draw_line(Vector2(0,size.y*0.55),Vector2(42,size.y*0.55-7),BRASS,7,true)
		Kind.WALK: walk()
		Kind.READER: reader()
		Kind.CANDLE:
			var p := size * 0.5
			for i in 7:
				draw_circle(p, (5+i*4)*(1.0+0.10*sin(t*7.7)),Color(1,0.66,0.11,0.065))
			draw_line(p,p+Vector2(2*sin(9*t),-8+2*sin(16*t)),CREAM,4,true)
		Kind.BALL:
			var x := minf(1,t/2.2)
			var pos := Vector2(size.x*(0.1+0.73*x),size.y-57-absf(sin(PI*x*3))*size.y*0.37*(1-x))
			draw_set_transform(pos,t*6,Vector2.ONE)
			draw_circle(Vector2.ZERO,29,DARK)
			draw_circle(Vector2.ZERO,26,Color("#c84244"))
			for i in 4:
				draw_arc(Vector2(0,29+i*6),44,4.21,5.21,18,Color("#ffac82"),3,true)

func walk() -> void:
	var cycle := fposmod(t,18.0)
	var f := minf(1.0,fposmod(cycle,9.0)/7.0)
	var x := lerpf(124,size.x-124,f)
	var dir := 1 if cycle<9 else -1
	if dir == -1: x = size.x-x
	var stride := t*7.2 if f<1.0 else 0.0
	var y := size.y-36
	var base := Vector2(x,y)
	draw_set_transform(base,0,Vector2(dir,1))
	for j in 2:
		var tail := PackedVector2Array()
		for i in 18:
			var a := i/17.0
			tail.append(Vector2(-36-42*sin(a*2.35)+10*a*sin(t*2+a),-36-a*63))
		draw_polyline(tail,DARK if j==0 else FUR,15 if j==0 else 11,true)
	for j in 4:
		var phase := stride+j*PI/2
		var hip := Vector2(-30 if j<2 else 29,-32)
		var paw := hip+Vector2(cos(phase)*11,29-minf(1,maxf(0,sin(phase)))*9)
		draw_line(hip,paw,Color("#a3451c") if j%2==0 else FUR,14,true)
		draw_circle(paw,7,CREAM)
	draw_set_transform(base+Vector2(0,-39+2*sin(2*stride)),0,Vector2(dir*1.72,1))
	draw_circle(Vector2.ZERO,29,DARK)
	draw_circle(Vector2.ZERO,27,FUR)
	draw_set_transform(base+Vector2(40*dir,-62+2*sin(2*stride)),0,Vector2(dir,1))
	for j in [-1,1]:
		var ear := PackedVector2Array([Vector2(j*29,-6),Vector2(j*24,-43),Vector2(j*7,-24)])
		draw_colored_polygon(ear,FUR)
		draw_polyline(ear,DARK,3,true)
	draw_circle(Vector2.ZERO,31,DARK)
	draw_circle(Vector2.ZERO,28,FUR)
	for j in [-1,1]:
		draw_circle(Vector2(j*11+4,-3),4,DARK)
		draw_circle(Vector2(j*6+5,9),9,CREAM)
	draw_circle(Vector2(5,5),4,DARK)
	draw_line(Vector2(-18,26),Vector2(17,26),Color("#20695b"),8,true)
	draw_circle(Vector2(8,31),5,BRASS)

func reader() -> void:
	# Маленькие портреты пассажиров библиобуса.
	var hair: Color = [Color("#8b421e"),Color("#674537"),Color("#352539")][variant%3]
	var skin: Color = [Color("#ffcea1"),Color("#e4a071"),Color("#ffd7bc")][(variant/3)%3]
	var coat: Color = [Color("#27675d"),Color("#91405c"),Color("#413361")][(variant+variant/3)%3]
	draw_set_transform(size*0.5,0,Vector2.ONE)
	draw_circle(Vector2.ZERO,80,DARK)
	draw_circle(Vector2.ZERO,77,BRASS)
	draw_circle(Vector2.ZERO,72,coat)
	draw_circle(Vector2(0,-7),60,hair)
	var pos := Vector2(0,1.8*sin(t*2))
	draw_circle(pos,51,skin)
	for j in [-1,1]:
		draw_circle(pos+Vector2(53*j,7),8,skin)
		draw_circle(pos+Vector2(j*33,17),8,Color("#e074681a"))
		if fposmod(t+variant,3.8) < 0.18:
			draw_line(pos+Vector2(j*21-7,1),pos+Vector2(j*21+7,1),DARK,4)
		else:
			draw_circle(pos+Vector2(21*j,0),7,DARK)
			draw_circle(pos+Vector2(21*j+2,-2),2,Color.WHITE)
		if variant%3 == 1: draw_arc(pos+Vector2(j*21,1),18,0,TAU,32,DARK,3,true)
	var smile := 0.53+0.33*sin(t*2)
	draw_arc(pos+Vector2(0,8),19,PI/2-smile,PI/2+smile,24,DARK,4,true)
	for k in 5:
		draw_circle(pos+Vector2(18*k-36,-39+5*sin(k+variant)),15,hair)
	draw_circle(Vector2(0,62),6,BRASS)
