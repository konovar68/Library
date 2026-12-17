extends Control

# Лепестки и светлячки в уголке для чтения. Осенью и зимой используем
# уже знакомые по волшебному окну листья и снежинки.
var summer: bool
var clock := 0.0

func _init(id: int, rect: Rect2) -> void:
	summer = id == 1
	position = rect.position
	size = rect.size
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	for i in 15:
		var origin := Vector2(fposmod(i * 0.382, 1.0), fposmod(i * 0.735, 1.0)) * size
		var t := clock * (0.65 + 0.4 * sin(i * 5.6))
		if summer:
			var p := origin + Vector2(32 * sin(t + i), 20 * cos(t * 1.6 + i))
			var light := 0.55 + 0.44 * sin(i + clock * 2.3)
			for r in [16, 10, 6]:
				draw_circle(p, r, Color(1, 0.74, 0.2, 0.15 * light), true, -1, true)
			draw_circle(p, 3.2, Color(1, 1, 0.65, light), true, -1, true)
		else:
			var p := (origin + Vector2(28 * sin(t * 2 + i) + t * 38, 75 * t)).posmodv(size)
			draw_set_transform(p, t + i, Vector2(1.0, 0.42 + 0.24 * sin(t * 3)))
			draw_circle(Vector2.ZERO, 8, Color("#ffb9cfdf"), true, -1, true)
			draw_circle(Vector2(-3, -2), 4, Color("#fff1ecbf"), true, -1, true)
			draw_set_transform(Vector2.ZERO)
