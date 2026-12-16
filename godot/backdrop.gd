class_name Backdrop
extends Control

# Sky, sun, clouds and two parallax hill layers. Cheap: a handful of polys.

var cam := Vector2.ZERO
var time := 0.0
var sky: GradientTexture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = Vector2(800, 600)
	var g := Gradient.new()
	g.set_color(0, Color(0.16, 0.28, 0.48))
	g.set_color(1, Color(0.99, 0.72, 0.52))
	g.add_point(0.55, Color(0.42, 0.5, 0.66))
	sky = GradientTexture2D.new()
	sky.gradient = g
	sky.fill_from = Vector2(0.0, 0.0)
	sky.fill_to = Vector2(0.0, 1.0)
	sky.width = 4
	sky.height = 256


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(sky, Rect2(Vector2.ZERO, size), false)
	# sun
	var sun := Vector2(size.x * 0.52, size.y * 0.3)
	draw_circle(sun, 96.0, Color(1.0, 0.85, 0.6, 0.07))
	draw_circle(sun, 56.0, Color(1.0, 0.9, 0.7, 0.16))
	draw_circle(sun, 34.0, Color(1.0, 0.96, 0.82, 0.85))

	_clouds()
	_hills(0.12, size.y * 0.5, Color(0.35, 0.42, 0.6, 0.55), 0.0016, 90.0)
	_hills(0.26, size.y * 0.6, Color(0.24, 0.3, 0.45, 0.75), 0.0026, 70.0)


func _clouds() -> void:
	var span := 520.0
	var shift := fposmod(cam.x * 0.08, span)
	var i := -1
	while i < 5:
		var cx := float(i) * span - shift + 120.0
		var cy := 90.0 + fmod(float(i) * 137.0, 120.0)
		_puff(Vector2(cx, cy), 1.0)
		_puff(Vector2(cx + span * 0.5, cy + 60.0), 0.7)
		i += 1


func _puff(p: Vector2, s: float) -> void:
	var c := Color(1.0, 1.0, 1.0, 0.3)
	draw_circle(p, 30.0 * s, c)
	draw_circle(p + Vector2(34.0, 8.0) * s, 24.0 * s, c)
	draw_circle(p + Vector2(-32.0, 10.0) * s, 20.0 * s, c)
	draw_circle(p + Vector2(4.0, -16.0) * s, 22.0 * s, c)


func _hills(par: float, base: float, col: Color, freq: float, amp: float) -> void:
	var pts := PackedVector2Array()
	var x := -40.0
	while x <= size.x + 40.0:
		var wx := x + cam.x * par
		var y := base - sin(wx * freq) * amp - sin(wx * freq * 2.7 + 1.2) * amp * 0.35
		pts.append(Vector2(x, y))
		x += 26.0
	var poly := PackedVector2Array(pts)
	poly.append(Vector2(size.x + 40.0, size.y))
	poly.append(Vector2(-40.0, size.y))
	draw_colored_polygon(poly, col)
