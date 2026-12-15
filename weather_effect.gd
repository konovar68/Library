extends Control

const Condition = preload("res://weather.gd").Condition
static var leaf_outline := PackedVector2Array([
	Vector2(-10, 0), Vector2(-4, -4), Vector2(-6, -8), Vector2(0, -6),
	Vector2(4, -10), Vector2(5, -4), Vector2(13, 0), Vector2(5, 4),
	Vector2(4, 10), Vector2(0, 6), Vector2(-6, 8), Vector2(-4, 4)])
const AUTUMN := [Color("#f9992c"), Color("#ffcf57"), Color("#df5623")]
var sky: int
var clock := 0.0
var icon: bool

func _init(kind: int, rect: Rect2, badge := false) -> void:
	sky = kind
	icon = badge
	position = rect.position
	size = rect.size
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	set_process(not icon)

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func leaf(pos: Vector2, angle: float, scale_by: Vector2, color: Color) -> void:
	draw_set_transform(pos, angle, scale_by)
	draw_colored_polygon(leaf_outline, color)
	draw_line(Vector2(-15, 0), Vector2(6, 0), Color("#97421f"), 1.4, true)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if icon:
		draw_icon()
		return
	var count: int = [70, 13, 45][sky]
	for i in count:
		var depth := fposmod(i * 0.618, 1.0)
		var speed := 0.6 + depth * 0.7
		var base := Vector2(fposmod(i * 0.3743, 1.0), fposmod(i * 0.7357, 1.0)) * size
		var t := clock * speed
		match sky:
			Condition.RAIN:
				# Короткие струйки оставляют блик на стекле.
				var p := (base + Vector2(-54, 390) * t).posmodv(size)
				draw_line(p, p + Vector2(3, -21) * speed, Color(0.79, 0.9, 1, 0.24 + depth * 0.38), 1.8 * speed, true)
				if i % 4 == 0:
					var drop := (base + Vector2(0, 28 * t + 5 * sin(i + t * 4))).posmodv(size)
					draw_circle(drop, 3.2 * speed, Color("#426b90a0"), true, -1, true)
					draw_arc(drop, 3 * speed, 0.3, 2.8, 10, Color("#deefffd5"), 1.6, true)
			Condition.LEAVES:
				var p := (base + Vector2(58 * t + 43 * sin(i + t * 1.6), 69 * t + 14 * sin(t * 3 + i))).posmodv(size)
				leaf(p, t * 1.8 + i, Vector2(1, cos(i + t * 2.4) * 0.4 + 0.68) * speed, AUTUMN[i % 3])
			Condition.SNOW:
				var p := (base + Vector2(23 * sin(i + t * 1.5) + 10 * t, 59 * t)).posmodv(size)
				draw_circle(p, 1.8 + 3 * depth, Color(1, 1, 1, 0.54 + depth * 0.44), true, -1, true)

func draw_icon() -> void:
	var c := size / 2
	match sky:
		Condition.RAIN:
			for i in 3:
				draw_circle(c + Vector2(10 * (i - 1), -5 if i != 1 else -10), 10, Color("#c4efff"), true, -1, true)
				draw_line(c + Vector2(10 * i - 8, 10), c + Vector2(10 * i - 12, 18), Color("#92deff"), 3, true)
		Condition.LEAVES:
			leaf(c, -0.75, Vector2.ONE * 1.65, AUTUMN[1])
		Condition.SNOW:
			for i in 6:
				var v := Vector2.UP.rotated(i * TAU / 6)
				draw_line(c, c + v * 20, Color.WHITE, 3, true)
				for side in [-1, 1]:
					draw_line(c + v * 10, c + v * 10 + v.rotated(0.8 * side) * 9, Color.WHITE, 2, true)
