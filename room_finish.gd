extends Control
var finish:PackedInt32Array
func _ready() -> void: mouse_filter=MOUSE_FILTER_IGNORE
func _draw() -> void:
	var w:=size.x
	var h:=size.y
	var r:=Rect2(Vector2.ZERO,size)
	if finish[0]:
		draw_rect(Rect2(0,0,w,h*0.68),[Color.TRANSPARENT,Color("3c682a70"),Color("80255170"),Color("1d436870")][finish[0]])
		for row in 8:
			for col in 14:
				var p:=Vector2((col+0.25+0.5*(row%2))*w/14,(row+0.5)*h*0.085)
				for k in 4:
					draw_circle(p+Vector2.UP.rotated(k*PI/2)*6,3,Color("ffe69566"))
	if finish[1]:
		var color:Color=[Color.TRANSPARENT,Color("71411bca"),Color("371d29bf"),Color("ae7540ba")][finish[1]]
		draw_rect(Rect2(0,h*0.68,w,h*0.32),color)
		for j in 9:
			draw_line(Vector2(w*(j+3)/14,h*0.68),Vector2(w*j/8,h),Color("#30162099"),3)
		for j in 6:
			var y:=h*(0.68+0.32*pow(j/6.0,1.56))
			draw_line(Vector2(0,y),Vector2(w,y),Color("#ffd59966"),2)
	if finish[3]: draw_rect(r,[Color.TRANSPARENT,Color("fba84345"),Color("1d194978"),Color("df98b149")][finish[3]])
