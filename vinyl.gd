extends Control
var cover:Texture2D
var live:=true
func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	set_process(live)
func _process(delta:float) -> void:
	rotation+=delta*0.55
func _draw() -> void:
	draw_circle(Vector2.ZERO,146,Color("d69237"))
	draw_circle(Vector2.ZERO,140,Color("201c2b"))
	for j in 19: draw_arc(Vector2.ZERO,62+4*j,0,TAU,82,Color("524359"),1,true)
	for j in 2: draw_arc(Vector2.ZERO,97,PI*j,PI*j+0.44,25,Color("fef3df22"),70,true)
	draw_texture_rect(cover,Rect2(-43,-43,86,86),false)
	draw_circle(Vector2.ZERO,9,Color("ffc774"))
