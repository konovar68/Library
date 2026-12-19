extends Control

func _init(symbol:String,r:Rect2) -> void:
	position=r.position
	size=r.size
	mouse_filter=MOUSE_FILTER_IGNORE
	name="ShelfIcon"
	set_meta("symbol",symbol)

func _draw() -> void:
	var gold:=Color("#ffd77c")
	var brown:=Color("#582d26")
	var blush:=Color("#ec9991")
	var fur:=Color("#cab1a2")
	draw_set_transform(size/2,0,size/80)
	match get_meta("symbol"):
		"M":
			for s in [-1,1]:
				draw_circle(Vector2(22*s,-16),17,fur,true,-1,true)
				draw_circle(Vector2(22*s,-16),12,blush,true,-1,true)
			draw_circle(Vector2(0,5),28,fur,true,-1,true)
			for s in [-1,1]:
				draw_circle(Vector2(11*s,1),4,brown,true,-1,true)
				draw_circle(Vector2(11*s-1,0),1.6,Color.WHITE)
				draw_circle(Vector2(7*s,16),9,Color("#fff0cf"))
				for k in [-1,1]:
					draw_line(Vector2(s*13,15),Vector2(s*36,16+k*6),Color("#fff3c6"),1.8,true)
			draw_circle(Vector2(0,12),5,brown,true,-1,true)
		"*":
			draw_set_transform(size/2,0.76,size/80)
			for i in 2:
				var c:=gold if i else brown
				var w:=6 if i else 11
				draw_line(Vector2(0,-7),Vector2(0,38),c,w,true)
				for k in [23,34]: draw_line(Vector2(0,k),Vector2(13,k),c,w,true)
				draw_arc(Vector2(0,-21),14,0,TAU,32,c,w,true)
		"D":
			draw_rect(Rect2(-26,-6,52,43),gold)
			draw_circle(Vector2(0,-6),26,gold,true,-1,true)
			draw_rect(Rect2(-21,-6,42,38),brown)
			draw_circle(Vector2(0,-6),21,brown,true,-1,true)
			for p in range(-14,21,7): draw_line(Vector2(p,-19),Vector2(p,31),Color("#a8633c"),2)
			draw_circle(Vector2(12,9),4,gold,true,-1,true)
		_:
			for ring in 3: draw_arc(Vector2.ZERO,14+ring*9,0,TAU,40,Color("#9be2e4"),4,true)
