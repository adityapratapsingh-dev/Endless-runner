class_name Hud
extends Control

signal retry_pressed
signal garage_pressed
signal pause_pressed

const PEDAL_R := 58.0

var distance := 0.0
var best := 0.0
var coins := 0
var fuel_frac := 1.0
var speed := 0.0
var gas_down := false
var brake_down := false
var over := false

var _over_root: Control
var _over_title: Label
var _over_body: Label
var _pause_btn: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = Vector2(800, 600)
	_pause_btn = Ui.button("II", 52.0, 42.0, Color(0.3, 0.36, 0.5))
	_pause_btn.position = Vector2(size.x * 0.5 - 26.0, 12.0)
	_pause_btn.add_theme_font_size_override("font_size", 18)
	_pause_btn.pressed.connect(func() -> void: pause_pressed.emit())
	add_child(_pause_btn)
	_build_over()


func _build_over() -> void:
	_over_root = Control.new()
	_over_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over_root.size = size
	_over_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_over_root.visible = false
	add_child(_over_root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.62)
	dim.size = size
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over_root.add_child(dim)

	var card := Ui.panel(Rect2(size.x * 0.5 - 190.0, 120.0, 380.0, 330.0), Color(0.1, 0.12, 0.17, 0.98), 18, Color(0.35, 0.85, 0.65))
	_over_root.add_child(card)

	_over_title = Ui.label("RUN OVER", 32, Color(1.0, 0.86, 0.4))
	_over_title.position = Vector2(size.x * 0.5 - 180.0, 146.0)
	_over_title.size = Vector2(360.0, 40.0)
	_over_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_over_root.add_child(_over_title)

	_over_body = Ui.label("", 20, Color(0.85, 0.9, 1.0))
	_over_body.position = Vector2(size.x * 0.5 - 170.0, 200.0)
	_over_body.size = Vector2(340.0, 140.0)
	_over_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_over_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_over_root.add_child(_over_body)

	var retry := Ui.button("DRIVE AGAIN", 220.0, 54.0, Color(0.3, 0.85, 0.6))
	retry.position = Vector2(size.x * 0.5 - 230.0, 366.0)
	retry.pressed.connect(func() -> void: retry_pressed.emit())
	_over_root.add_child(retry)

	var gar := Ui.button("GARAGE", 200.0, 54.0, Color(0.95, 0.78, 0.32))
	gar.position = Vector2(size.x * 0.5 + 10.0, 366.0)
	gar.pressed.connect(func() -> void: garage_pressed.emit())
	_over_root.add_child(gar)


func show_over(dist: float, earned: int, new_best: bool, reason: String) -> void:
	over = true
	_pause_btn.visible = false
	_over_root.visible = true
	_over_title.text = "NEW BEST!" if new_best else reason.to_upper()
	_over_title.add_theme_color_override("font_color", Color(0.5, 1.0, 0.7) if new_best else Color(1.0, 0.86, 0.4))
	_over_body.text = "%d m   ·   %d coins earned\nBest: %d m" % [int(dist), earned, int(best)]
	_over_body.text = _over_body.text + "\n\nCoins: %d" % coins


func hide_over() -> void:
	over = false
	_over_root.visible = false
	_pause_btn.visible = true


func gas_center() -> Vector2:
	return Vector2(size.x - 96.0, size.y - 96.0)


func brake_center() -> Vector2:
	return Vector2(96.0, size.y - 96.0)


func hit_gas(p: Vector2) -> bool:
	return p.distance_to(gas_center()) < PEDAL_R + 12.0


func hit_brake(p: Vector2) -> bool:
	return p.distance_to(brake_center()) < PEDAL_R + 12.0


func _draw() -> void:
	var font := ThemeDB.fallback_font
	# distance
	_text(font, Vector2(26.0, 54.0), "%d m" % int(distance), 42, Color(1, 1, 1, 0.95))
	_text(font, Vector2(28.0, 84.0), "BEST %d m" % int(best), 18, Color(0.8, 0.9, 1.0, 0.75))

	# coins
	var cpos := Vector2(size.x - 150.0, 40.0)
	draw_circle(cpos + Vector2(0.0, 12.0), 13.0, Color(1.0, 0.84, 0.3))
	draw_circle(cpos + Vector2(0.0, 12.0), 13.0, Color(0.72, 0.5, 0.1), false, 2.0)
	_text(font, cpos + Vector2(20.0, 24.0), str(coins), 30, Color(1.0, 0.94, 0.7))

	# speed
	_text(font, Vector2(size.x - 150.0, 92.0), "%d km/h" % int(absf(speed) * 0.11), 17, Color(0.85, 0.92, 1.0, 0.8))

	# fuel
	var bar := Rect2(size.x * 0.5 - 130.0, size.y - 42.0, 260.0, 16.0)
	draw_rect(bar.grow(2.0), Color(0, 0, 0, 0.45))
	var col := Color(0.35, 0.9, 0.55).lerp(Color(1.0, 0.3, 0.25), clampf(1.0 - fuel_frac * 2.2, 0.0, 1.0))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(fuel_frac, 0.0, 1.0), bar.size.y)), col)
	_text(font, Vector2(bar.position.x, bar.position.y - 8.0), "FUEL", 13, Color(0.9, 0.95, 1.0, 0.7))

	_pedal(gas_center(), gas_down, true)
	_pedal(brake_center(), brake_down, false)
	_text(font, Vector2(gas_center().x - 30.0, gas_center().y + 78.0), "GAS", 15, Color(1, 1, 1, 0.6))
	_text(font, Vector2(brake_center().x - 40.0, brake_center().y + 78.0), "BRAKE", 15, Color(1, 1, 1, 0.6))


func _pedal(c: Vector2, down: bool, forward: bool) -> void:
	var base := Color(0.25, 0.85, 0.55) if forward else Color(0.9, 0.4, 0.35)
	var a := 0.55 if down else 0.24
	draw_circle(c, PEDAL_R + 4.0, Color(base.r, base.g, base.b, a * 0.5))
	draw_circle(c, PEDAL_R, Color(0.08, 0.09, 0.13, 0.45))
	draw_arc(c, PEDAL_R, 0.0, TAU, 48, Color(base.r, base.g, base.b, 0.55 + (0.4 if down else 0.0)), 4.0, true)
	var s := 1.0 if down else 0.85
	if forward:
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(18.0 * s, 0.0), c + Vector2(-12.0 * s, -18.0 * s), c + Vector2(-12.0 * s, 18.0 * s),
		]), base)
	else:
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(-18.0 * s, 0.0), c + Vector2(12.0 * s, -18.0 * s), c + Vector2(12.0 * s, 18.0 * s),
		]), base)


func _text(font: Font, at: Vector2, txt: String, font_size: int, col: Color) -> void:
	draw_string(font, at + Vector2(2.0, 2.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color(0, 0, 0, col.a * 0.5))
	draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, col)
