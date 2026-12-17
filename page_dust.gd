extends Control

# Жесты Android поступают как события левой кнопки через эмуляцию мыши Godot.
signal swept(mask: int)
var mask := 0
var dragging := false
var previous: Vector2

func center(i: int) -> Vector2:
	return Vector2((i % 3 + 0.5) * size.x / 3, (floori(i / 3.0) + 0.5) * size.y / 2)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		if dragging:
			previous = event.position
			sweep(previous)
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		sweep(event.position)
		accept_event()

func sweep(point: Vector2) -> void:
	var before := mask
	for i in 6:
		var at := center(i)
		var nearest := previous
		if point != previous:
			nearest = Geometry2D.get_closest_point_to_segment(at, previous, point)
		if at.distance_to(nearest) <= 73:
			mask |= 1 << i
	previous = point
	if before != mask:
		queue_redraw()
		swept.emit(mask)

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	for i in 6:
		if mask & (1 << i):
			continue
		rng.seed = 190 + i
		var at := center(i)
		for j in 55:
			var p := at + Vector2(rng.randfn(0, 27), rng.randfn(0, 17))
			draw_circle(p, rng.randf_range(14, 32), Color("#64402352"), true, -1, true)
		for j in 130:
			var p := at + Vector2(rng.randfn(0, 39), rng.randfn(0, 25))
			draw_circle(p, rng.randf_range(0.9, 3.7), Color("#efce8c98"), true, -1, true)
		draw_arc(at, 25, 0, TAU, 48, Color("#ffe4a0"), 3, true)
		draw_circle(at, 6, Color("#ffe4a0"), true, -1, true)
