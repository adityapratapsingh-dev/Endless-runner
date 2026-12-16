class_name Garage
extends Control

signal drive_pressed
signal changed(tuning: Dictionary)

var tuning: Dictionary = Tuning.defaults()
var coins := 0
var best := 0.0
var preview: Control
var stats_label: Label
var coins_label: Label
var best_label: Label
var rows: Array = []
var _syncing := false


class Preview:
	extends Control
	var tuning: Dictionary = Tuning.defaults()
	var time := 0.0

	func _process(delta: float) -> void:
		time += delta
		queue_redraw()

	func _draw() -> void:
		var L: float = tuning["body_len"]
		var H: float = tuning["body_h"]
		var r: float = tuning["wheel_r"]
		var ay := CarArt.axle_y(tuning)
		var span := L + r * 2.4
		var tall := ay + r + H * 0.5 + 40.0
		var s := minf(1.0, minf(size.x * 0.86 / span, size.y * 0.8 / tall))
		var top := -H * 0.5 - 40.0
		var bot := ay + r
		var mid := (top + bot) * 0.5
		var c := Vector2(size.x * 0.5, size.y * 0.5 - mid * s)

		# floor shadow
		var sh := PackedVector2Array()
		for i in 24:
			var a := TAU * float(i) / 24.0
			sh.append(c + Vector2(cos(a) * span * 0.42 * s, sin(a) * 14.0 * s + (bot - mid) * s))
		draw_colored_polygon(sh, Color(0.0, 0.0, 0.0, 0.2))

		draw_set_transform(c, 0.0, Vector2(s, s))
		var pts: Array = CarArt.rest_points(tuning)
		CarArt.draw(self, tuning, pts[0], pts[1], time * 2.4, time * 2.4, 0.0, time)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = Vector2(800, 600)
	_build()


func _build() -> void:
	var bg := Ui.panel(Rect2(0, 0, 800, 600), Color(0.06, 0.07, 0.11, 1.0), 0)
	add_child(bg)
	var glow := ColorRect.new()
	glow.color = Color(0.12, 0.16, 0.24, 1.0)
	glow.position = Vector2(0, 0)
	glow.size = Vector2(800, 74)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)

	var title := Ui.label("CUSTOM CLIMB", 30, Color(0.55, 1.0, 0.78))
	title.position = Vector2(22, 18)
	add_child(title)
	var sub := Ui.label("build it, break it, climb", 13, Color(0.7, 0.78, 0.9, 0.75))
	sub.position = Vector2(24, 50)
	add_child(sub)

	coins_label = Ui.label("0", 22, Color(1.0, 0.9, 0.55))
	coins_label.position = Vector2(600, 16)
	coins_label.size = Vector2(180, 30)
	coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(coins_label)
	best_label = Ui.label("BEST 0 m", 14, Color(0.75, 0.85, 1.0, 0.8))
	best_label.position = Vector2(600, 44)
	best_label.size = Vector2(180, 20)
	best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(best_label)

	var card := Ui.panel(Rect2(20, 84, 330, 300), Color(0.1, 0.12, 0.18), 16, Color(0.2, 0.5, 0.42))
	add_child(card)
	preview = Preview.new()
	preview.position = Vector2(20, 84)
	preview.size = Vector2(330, 300)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(preview)

	stats_label = Ui.label("", 14, Color(0.78, 0.86, 1.0))
	stats_label.position = Vector2(34, 388)
	stats_label.size = Vector2(302, 96)
	add_child(stats_label)

	var hint := Ui.label("Right / GAS to drive   ·   Left / BRAKE to reverse", 12, Color(0.65, 0.72, 0.85, 0.7))
	hint.position = Vector2(24, 574)
	add_child(hint)

	var head := Ui.label("CUSTOMISE EVERYTHING", 14, Color(0.55, 1.0, 0.78, 0.9))
	head.position = Vector2(362, 56)
	add_child(head)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(362, 78)
	scroll.size = Vector2(418, 464)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_theme_stylebox_override("panel", Ui.box(Color(0.08, 0.09, 0.14, 0.9), 14))
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	add_child(scroll)

	var presets := Ui.label("PRESETS", 12, Color(0.75, 0.82, 0.95, 0.7))
	list.add_child(presets)
	var prow := HFlowContainer.new()
	prow.add_theme_constant_override("h_separation", 6)
	prow.add_theme_constant_override("v_separation", 6)
	list.add_child(prow)
	for p in Tuning.PRESETS:
		var b := Ui.button(p["name"], 118.0, 34.0, Color(0.35, 0.55, 0.85))
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(_on_preset.bind(p))
		prow.add_child(b)
	var rnd := Ui.button("Random", 118.0, 34.0, Color(0.62, 0.45, 0.85))
	rnd.add_theme_font_size_override("font_size", 15)
	rnd.pressed.connect(_on_random)
	prow.add_child(rnd)

	var sep := HSeparator.new()
	list.add_child(sep)

	for spec in Tuning.SPECS:
		list.add_child(_make_row(spec))

	var drive := Ui.button("DRIVE", 418.0, 50.0, Color(0.35, 0.92, 0.62))
	drive.position = Vector2(362, 548)
	drive.add_theme_font_size_override("font_size", 24)
	drive.pressed.connect(func() -> void: drive_pressed.emit())
	add_child(drive)


func _make_row(spec: Dictionary) -> Control:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var head := HBoxContainer.new()
	var name := Ui.label(spec["name"], 15, Color(0.82, 0.88, 1.0))
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var val := Ui.label("", 15, Color(0.55, 1.0, 0.78))
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(name)
	head.add_child(val)
	row.add_child(head)

	var s := HSlider.new()
	s.min_value = spec["min"]
	s.max_value = spec["max"]
	s.step = spec["step"]
	s.custom_minimum_size = Vector2(0, 26)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_NONE
	s.value = float(tuning[spec["key"]])
	s.value_changed.connect(_on_slider.bind(spec, val))
	row.add_child(s)
	rows.append({"spec": spec, "slider": s, "value": val})
	val.text = _fmt(spec, float(tuning[spec["key"]]))
	return row


func _on_slider(v: float, spec: Dictionary, val: Label) -> void:
	if _syncing:
		return
	tuning[spec["key"]] = v
	val.text = _fmt(spec, v)
	tuning = Tuning.sanitize(tuning)
	preview.tuning = tuning
	_refresh_stats()
	changed.emit(tuning)


func _on_preset(p: Dictionary) -> void:
	set_tuning(Tuning.apply_preset(tuning, p))


func _on_random() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	set_tuning(Tuning.randomize_tuning(rng))


func set_tuning(t: Dictionary) -> void:
	tuning = Tuning.sanitize(t)
	_syncing = true
	for r in rows:
		var spec: Dictionary = r["spec"]
		var slider: HSlider = r["slider"]
		var val: Label = r["value"]
		slider.value = float(tuning[spec["key"]])
		val.text = _fmt(spec, float(tuning[spec["key"]]))
	_syncing = false
	preview.tuning = tuning
	_refresh_stats()
	changed.emit(tuning)


func set_wallet(c: int, b: float) -> void:
	coins = c
	best = b
	coins_label.text = "%d coins" % c
	best_label.text = "BEST %d m" % int(b)


func _refresh_stats() -> void:
	var st := Tuning.stats(tuning)
	stats_label.text = "TOP SPEED  %d km/h\nWEIGHT  %d kg\nGRIP  %.2fx\nCLIMB  %d\nFUEL  %d s" % [
		int(st["top_speed"] * 0.11), int(st["weight"]), st["grip"], int(st["climb"]), int(st["fuel_time"]),
	]


func _fmt(spec: Dictionary, v: float) -> String:
	var key: String = spec["key"]
	if key == "dual" or key == "wing":
		return "ON" if v > 0.5 else "OFF"
	if key == "susp":
		return "%d%%" % int(round(v * 100.0))
	if key.begins_with("hue"):
		return "#" + Color.from_hsv(v, 0.62, 0.96).to_html(false).to_upper()
	var unit: String = spec["unit"]
	if unit == "/10":
		return "%.1f" % v
	if unit == "x":
		return "%.2f×" % v
	if unit == "":
		return "%d" % int(v)
	return "%d %s" % [int(v), unit]
