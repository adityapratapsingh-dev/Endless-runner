class_name Ui
extends RefCounted


static func box(bg: Color, radius: int, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.corner_detail = 8
	if bw > 0:
		s.set_border_width_all(bw)
		s.border_color = border
	s.content_margin_left = 10.0
	s.content_margin_right = 10.0
	s.content_margin_top = 4.0
	s.content_margin_bottom = 4.0
	return s


static func button(text: String, w: float, h: float, bg: Color = Color(0.22, 0.75, 0.55)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, h)
	b.size = Vector2(w, h)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", box(bg, 10, bg.darkened(0.35), 2))
	b.add_theme_stylebox_override("hover", box(bg.lightened(0.12), 10, bg.darkened(0.35), 2))
	b.add_theme_stylebox_override("pressed", box(bg.darkened(0.22), 10, bg.darkened(0.5), 2))
	b.add_theme_stylebox_override("disabled", box(bg.darkened(0.5), 10))
	b.add_theme_color_override("font_color", Color(0.05, 0.07, 0.09))
	b.add_theme_color_override("font_hover_color", Color(0.05, 0.07, 0.09))
	b.add_theme_color_override("font_pressed_color", Color(0.05, 0.07, 0.09))
	b.add_theme_font_size_override("font_size", 20)
	return b


static func label(text: String, font_size: int, color: Color = Color(0.92, 0.95, 1.0)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func panel(rect: Rect2, bg: Color, radius: int = 14, border: Color = Color(0, 0, 0, 0)) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", box(bg, radius, border, 2 if border.a > 0.0 else 0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p
