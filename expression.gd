extends Control

# Координаты глаз на исходной иллюстрации, в долях сетки 240 × 240.
# У улыбающихся с закрытыми глазами движется только румянец.
const EYES := {
	0:[108,84,130,79,4,"#fdb174"],1:[110,73,129,67,0,"#ef9b68"],2:[115,78,134,70,0,"#e68756"],
	5:[110,76,129,65,3,"#f7b478"],6:[113,68,130,61,0,"#f2a474"],7:[109,41,122,46,0,"#e99d5d"],
	9:[103,119,140,126,7,"#da6b14"],10:[102,119,140,108,7,"#e6b269"],
	11:[106,93,135,80,5,"#68b9df"],12:[107,133,146,120,7,"#ead88e"],
	13:[109,139,142,137,5,"#f9d895"],14:[106,130,147,114,8,"#b299db"],
	15:[110,106,152,87,7,"#40a075"],18:[108,75,131,66,4,"#efaa78"],
	19:[107,66,129,55,3,"#b97347"],20:[108,78,132,65,0,"#fbac76"]
}
var id:int
var t:=0.0
var ink:Color
var mood:int

func _init(face:int,texture:Texture2D,area:Vector2,state:int) -> void:
	id=face
	mood=state
	mouse_filter=MOUSE_FILTER_IGNORE
	var drawn:=texture.get_size()*maxf(area.x/texture.get_width(),area.y/texture.get_height())
	position=(area-drawn)*0.5
	scale=drawn/240.0
	ink=Color(EYES[id][5])
	t=Time.get_ticks_msec()*0.001

func _process(delta:float) -> void:
	t+=delta
	queue_redraw()

func _draw() -> void:
	var pair:Array=EYES[id]
	var radius:float=pair[4]
	var beat:=sin(t*2.7+id)
	if id<9 or id>=18:
		# Тонкие блики на пряди у виска и складках под воротом.
		var temple:=Vector2(pair[0]-17,pair[1]-10)
		var lock:=PackedVector2Array()
		for n in 12:
			var u:=n/11.0
			lock.append(temple+Vector2(-3*sin(5*u)+1.6*beat*u,20*u))
		draw_polyline(lock,Color(1,0.81,0.50,0.32),0.75,true)
		var collar:=Vector2(pair[0]+8,pair[1]+47-1.6*beat)
		for side in [-1,1]:
			draw_arc(collar+Vector2(side*29,10),21+beat,3.8,5.25,12,Color(1,0.92,0.73,0.15),1,true)
	var blink:=clampf(1.0-absf(fposmod(t,3.8+0.12*(id%4))-1.8)*10.0,0.0,1.0)
	for side in 2:
		var eye:=Vector2(pair[side*2],pair[side*2+1])
		var cheek:=eye+Vector2((-4 if side==0 else 4),10+radius)
		var warmth:=0.045+0.025*beat+0.03*mood
		for i in 4:
			draw_set_transform(cheek,0,Vector2(1.3,1))
			draw_circle(Vector2.ZERO,3+i,Color(1.0,0.27,0.15,warmth),true,-1,true)
		if radius>0:
			draw_set_transform(eye,0,Vector2(1,1.55))
			if blink>0:
				for sign_y in [-1,1]:
					var y:float=sign_y*(1-blink)*radius
					draw_line(Vector2(-radius,y),Vector2(radius,y),Color(ink,blink),radius*1.72*blink,true)
				draw_arc(Vector2(0,-radius*1.6),radius*1.68,0.98,2.16,16,Color("#4e291c",blink),1.1,true)
			else:
				draw_circle(Vector2(-radius*0.28,-radius*0.34),radius*0.185,Color(1,1,0.92,0.57+0.38*beat),true,-1,true)
		if mood==1:
			draw_set_transform(cheek+Vector2(9 if side else -9,beat*2),0,Vector2.ONE)
			var r:=1.4+beat*0.7
			draw_line(Vector2(-r,0),Vector2(r,0),Color("#fff6a1"),0.7,true)
			draw_line(Vector2(0,-r*1.8),Vector2(0,r*1.8),Color("#fff6a1"),0.7,true)
