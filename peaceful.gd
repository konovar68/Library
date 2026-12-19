extends Control
# A transient scene. Render moving objects at a modest rate, and stop entirely in still mode.
var ticks:=0.0
var lag:=0.0
var live:=true
var outdoor:=true
var frames:Array=[]
var companions:Array=[]
var pattern:=0
var hour:=18.0
var real_clock:=false
var stars:=0
var kitten:=0
var toy:=0
var bed:=0
var mood:=-1
var ink:PackedVector2Array=[]
var sketch:=false
var night_sky:=false
var cloak:=0
var change:=0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	set_process(live and not sketch)

func _process(dt:float) -> void:
	lag+=dt
	if lag<0.043: return
	ticks+=lag
	lag=0
	if real_clock:
		var now:=Time.get_time_dict_from_system()
		hour=now.hour+now.minute/60.0
	queue_redraw()

func paint(pic:Texture2D,base:Vector2,w:float,flip:=false,alpha:=1.0) -> void:
	var dy:=w*pic.get_height()/pic.get_width()
	draw_set_transform(base,0,Vector2(-1 if flip else 1,1))
	draw_texture_rect(pic,Rect2(-w/2,-dy,w,dy),false,Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if sketch:
		draw_circle(size/2,152,Color("ffe7bf"))
		draw_circle(size/2,135,Color("a75f36"))
		draw_arc(size/2,122,0,TAU,90,Color("dfa66f"),8,true)
		if ink.size()>1: draw_polyline(ink,Color("fff0ca"),13,true)
		return
	var w:=size.x
	var h:=size.y
	if night_sky:
		for i in 25:
			var pt:=Vector2(w*(0.1+(i*29%41)/50.0),h*(0.14+(i*19%29)/40.0))
			var light:=Color("ffe6a4") if i<stars else Color("9587a6")
			if i>0 and i<stars and i%5: draw_line(Vector2(w*(0.1+((i-1)*29%41)/50.0),h*(0.14+((i-1)*19%29)/40.0)),pt,Color("ffd98666"),1.5,true)
			glint(pt,8+sin(ticks+i)*2 if i<stars else 3,light)
		return
	if not outdoor:
		playing(w,h)
		return
	var dawn:=clampf(1.0-absf(hour-6.0)/2.0,0,1)
	var dusk:=clampf(1.0-absf(hour-18.0)/2.0,0,1)
	var dark:=1.0-smoothstep(4,8,hour)+smoothstep(17,21,hour)
	if pattern in [6,7]: dark=maxf(dark,0.76)
	if mood>=0: dark=[0.0,0.32,0.66,0.20,0.52][mood]
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.06,0.10,0.26,dark*0.78))
	draw_rect(Rect2(Vector2.ZERO,size),Color(1,0.61,0.6,dawn*0.15))
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.95,0.34,0.11,dusk*0.10))
	if dark>0.15:
		for i in 46:
			glint(Vector2(w*(0.14+(i*53%72)/100.0),h*(0.14+(i*27%153)/950.0)),2+i%4,Color(1,0.94,0.68,dark*(0.65+0.33*sin(ticks*1.6+i))))
	if pattern==5:
		for j in 6:
			draw_arc(Vector2(w*0.5,h*0.38),w*(0.38-0.012*j),PI,TAU,64,Color.from_hsv(j*0.13,0.66,1,0.46),w*0.013,true)
	if pattern==6:
		for k in 3:
			for i in 62:
				var p:=i/61.0
				var y:=h*(0.23+0.025*sin(ticks*0.6+p*7+k*1.1))
				draw_line(Vector2(w*(0.09+0.82*p),y),Vector2(w*(0.09+0.82*p),y-h*(0.065+0.05*cos(ticks+p*13+k))),Color(0.16,0.94,0.78,0.15),w/71,true)
	if pattern==7:
		for j in 3:
			var k:=fmod(ticks*0.27+j*0.33,1.0)
			var pos:=Vector2(w*(0.92-k*0.72),h*(0.117+k*0.21))
			draw_line(pos,pos+Vector2(w*0.11,-h*0.033),Color(1,0.89,0.71,0.58*sin(k*PI)),2.5,true)
			glint(pos,6,Color(1,1,0.8,sin(k*PI)))
	var t:=ticks+float(change)
	for j in 3:
		var idx:int=[8,9,10+int(t/15)%2][j]
		var phase:=fmod(t/[29.0,14.0,19.0][j]+j*0.28,1.0)
		var xx:float=(1.34*phase-0.17) if j!=2 else (1.17-phase*1.34)
		var width:float=w*[0.21,0.116,0.08][j]
		if pattern==2 and j==2:
			for k in 9:
				draw_ellipse_mark(Vector2(w*(xx+k*0.029),h*(0.588+0.006*(k%2))),4,Color("#643c3099"))
		if xx>0.05 and xx<0.89: paint(frames[idx],Vector2(w*xx,h*(0.577+0.007*j)+sin(t*7)*1.6),width,j==2,0.9)
	if pattern in [1,2,3,4]:
		for i in 62:
			var v:=fmod(i*0.673+ticks*(0.049+i%5*0.014)*(2.2 if pattern==1 else 1.0),1.0)
			var pt:=Vector2(w*(0.07+fmod(i*0.473,0.82))+sin(i+ticks)*9,h*(0.12+v*0.475))
			if pattern==1:
				draw_line(pt,pt+Vector2(1,-13),Color(0.9,0.95,1,0.52),1.4,true)
				draw_circle(pt,2.4,Color(1,1,1,0.6))
			elif pattern==2: draw_circle(pt,2+i%4,Color(1,1,1,0.82))
			else: draw_ellipse_mark(pt,4+i%4,Color("ee9f32") if pattern==3 else Color("ffbdd7"))
	var sleeping:=mood in [1,2,3,4]
	paint(frames[5 if sleeping or fmod(t,18)<12 else 7],Vector2(w*0.61,h*0.66+sin(t*1.6)*1.5),minf(w*0.44,h*0.27))

func draw_ellipse_mark(pt:Vector2,r:float,c:Color) -> void:
	draw_set_transform(pt,sin(ticks+pt.x),Vector2(1,0.48))
	draw_circle(Vector2.ZERO,r,c)
	draw_set_transform(Vector2.ZERO)

func glint(pt:Vector2,r:float,c:Color) -> void:
	draw_circle(pt,r*0.4,c)
	draw_line(pt-Vector2(0,r),pt+Vector2(0,r),c,1.7)
	draw_line(pt-Vector2(r,0),pt+Vector2(r,0),c,1.7)

func playing(w:float,h:float) -> void:
	var t:=fmod(ticks+change,32)
	if bed:
		paint(frames[12],Vector2(w*0.72,h*0.95),w*(0.25+bed*0.035))
	var point:=Vector2(w*(0.5+0.30*sin(t*0.56)),h*0.90)
	if toy:
		paint(frames[12+toy],point+Vector2(65*cos(t*0.56),-9*absf(sin(t*4))),w*0.112)
	var f:=int(t*6)%4
	if t>=7 and t<8:
		point.y-=h*0.30*sin(PI*(t-7))
		f=4
	elif t>=8 and t<13:
		point=Vector2(w*0.32,h*0.55)
		f=7
		var falling:=clampf(t-9,0,1)
		draw_line(Vector2(w*0.42,h*(0.50+falling*falling*0.35)),Vector2(w*0.45,h*(0.54+falling*falling*0.35)),Color("b13931"),12)
	elif t>=13 and t<19: f=6
	elif t>=24:
		f=5
		point=Vector2(w*0.72,h*0.89)
	paint(frames[f],point,w*0.27,f<4 and cos(t*0.56)<0)
	for i in companions.size():
		var walk:=t*(0.44+i*0.12)+i*2.7
		var pet:=Vector2(w*(0.5+0.31*cos(walk)),h*(0.74-0.10*i)-absf(sin(walk*4))*14)
		if t>19 and t<24: pet=point+Vector2((-1 if i==0 else 1)*w*0.18,-h*0.09)
		paint(companions[i],pet,w*0.216,sin(walk)<0)
		if i==0 and cloak: paint(frames[15],pet-Vector2(0,w*0.042),w*0.086)
