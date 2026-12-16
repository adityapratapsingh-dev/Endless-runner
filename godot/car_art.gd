class_name CarArt
extends RefCounted

# Shared drawing so the garage preview and the live car look identical.


static func paint(t: Dictionary) -> Color:
	return Color.from_hsv(float(t["hue_body"]), 0.62, 0.96)


static func rim(t: Dictionary) -> Color:
	return Color.from_hsv(float(t["hue_rim"]), 0.45, 0.92)


static func accent(t: Dictionary) -> Color:
	return Color.from_hsv(float(t["hue_accent"]), 0.7, 0.98)


static func axle_y(t: Dictionary) -> float:
	return float(t["body_h"]) * 0.5 + float(t["clearance"])


static func rest_points(t: Dictionary) -> Array:
	var ay := axle_y(t)
	var wb: float = t["wheelbase"]
	return [Vector2(-wb * 0.5, ay), Vector2(wb * 0.5, ay)]


static func draw(c: CanvasItem, t: Dictionary, rear_pos: Vector2, front_pos: Vector2, rear_rot: float, front_rot: float, throttle: float, time: float) -> void:
	var L: float = t["body_len"]
	var H: float = t["body_h"]
	var r: float = t["wheel_r"]
	var dual: bool = t["dual"] > 0.5

	# ---- wheels (behind the body) ----
	_wheel(c, rear_pos, r, t, rear_rot, dual)
	_wheel(c, front_pos, r, t, front_rot, false)

	# ---- body ----
	var hx := L * 0.5
	var hy := H * 0.5
	var nose := clampf(L * 0.2, 12.0, 40.0)
	var tail := clampf(L * 0.09, 6.0, 18.0)
	var pts := PackedVector2Array([
		Vector2(-hx + tail, -hy),
		Vector2(hx - nose, -hy),
		Vector2(hx, -hy + nose * 0.55),
		Vector2(hx, hy - 6.0),
		Vector2(hx - 6.0, hy),
		Vector2(-hx + 6.0, hy),
		Vector2(-hx, hy - 6.0),
		Vector2(-hx, -hy + tail * 0.6),
	])
	var base := paint(t)
	c.draw_colored_polygon(pts, base)
	c.draw_polyline(pts + PackedVector2Array([pts[0]]), base.darkened(0.45), 2.0, true)

	# top highlight
	var hi := PackedVector2Array([
		Vector2(-hx + tail + 4.0, -hy + 3.0),
		Vector2(hx - nose - 2.0, -hy + 3.0),
		Vector2(hx - nose * 0.35, -hy + H * 0.34),
		Vector2(-hx + 6.0, -hy + H * 0.34),
	])
	c.draw_colored_polygon(hi, base.lightened(0.16))
	# shadow skirt
	c.draw_rect(Rect2(-hx + 4.0, hy - H * 0.22, L - 8.0, H * 0.22 - 2.0), base.darkened(0.3))

	# side stripe in the accent colour
	c.draw_rect(Rect2(-hx + L * 0.08, -hy + H * 0.42, L * 0.84, maxf(3.0, H * 0.1)), accent(t))

	# cabin
	var cab_w := clampf(L * 0.42, 26.0, 96.0)
	var cab_h := clampf(H * 0.55, 12.0, 34.0)
	var cab_x := -hx + L * 0.3
	var cab := PackedVector2Array([
		Vector2(cab_x, -hy + 2.0),
		Vector2(cab_x + cab_w * 0.22, -hy - cab_h),
		Vector2(cab_x + cab_w * 0.78, -hy - cab_h),
		Vector2(cab_x + cab_w, -hy + 2.0),
	])
	c.draw_colored_polygon(cab, base.darkened(0.16))
	c.draw_polyline(cab + PackedVector2Array([cab[0]]), base.darkened(0.5), 2.0, true)
	# windscreen
	var glass := PackedVector2Array([
		Vector2(cab_x + cab_w * 0.16, -hy - 1.0),
		Vector2(cab_x + cab_w * 0.3, -hy - cab_h + 3.0),
		Vector2(cab_x + cab_w * 0.62, -hy - cab_h + 3.0),
		Vector2(cab_x + cab_w * 0.7, -hy - 1.0),
	])
	c.draw_colored_polygon(glass, Color(0.55, 0.78, 0.95, 0.85))

	# head light + tail light
	var lamp := Vector2(hx - 5.0, -hy + H * 0.3)
	c.draw_circle(lamp, maxf(2.5, H * 0.09), Color(1.0, 0.95, 0.6))
	c.draw_circle(lamp, maxf(6.0, H * 0.2), Color(1.0, 0.9, 0.45, 0.16))
	c.draw_rect(Rect2(-hx + 1.0, -hy + H * 0.28, 4.0, maxf(3.0, H * 0.14)), Color(0.95, 0.25, 0.25))

	# rear wing
	if t["wing"] > 0.5:
		var wx := -hx - 4.0
		var wy := -hy - 10.0
		c.draw_line(Vector2(wx + 10.0, -hy + 4.0), Vector2(wx + 10.0, wy), base.darkened(0.5), 3.0)
		c.draw_line(Vector2(wx + 34.0, -hy + 4.0), Vector2(wx + 34.0, wy), base.darkened(0.5), 3.0)
		c.draw_rect(Rect2(wx, wy - 5.0, 46.0, 6.0), accent(t))
		c.draw_rect(Rect2(wx, wy - 5.0, 46.0, 2.0), accent(t).lightened(0.35))

	# exhaust puff when the throttle is down
	if throttle > 0.05 and fmod(time, 0.12) < 0.07:
		var p := Vector2(-hx - 2.0, hy - H * 0.25)
		c.draw_circle(p, 5.0 + sin(time * 40.0) * 1.5, Color(0.75, 0.75, 0.8, 0.35))


static func _wheel(c: CanvasItem, at: Vector2, r: float, t: Dictionary, rot: float, wide: bool) -> void:
	var tire := Color(0.11, 0.12, 0.15)
	var tread := Color(0.2, 0.21, 0.25)
	c.draw_circle(at, r, tire)
	if wide:
		c.draw_circle(at, r * 0.86, tread.darkened(0.25))
	# tread blocks
	for i in 8:
		var a := rot + TAU * float(i) / 8.0
		var p1 := at + Vector2(cos(a), sin(a)) * (r * 0.72)
		var p2 := at + Vector2(cos(a), sin(a)) * (r * 0.99)
		c.draw_line(p1, p2, tread, maxf(2.0, r * 0.12))
	# rim
	var rim_col := rim(t)
	c.draw_circle(at, r * 0.56, rim_col)
	c.draw_circle(at, r * 0.56, rim_col.darkened(0.35), false, maxf(1.5, r * 0.06))
	for i in 5:
		var a := rot * 1.0 + TAU * float(i) / 5.0
		c.draw_line(at, at + Vector2(cos(a), sin(a)) * (r * 0.52), rim_col.darkened(0.45), maxf(2.0, r * 0.09))
	c.draw_circle(at, r * 0.17, rim_col.darkened(0.55))
	c.draw_circle(at, r * 0.09, Color(0.85, 0.87, 0.9))
