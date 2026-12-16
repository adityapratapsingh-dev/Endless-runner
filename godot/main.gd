extends Node2D

const METER := 30.0

var data: Dictionary
var tuning: Dictionary
var world: Node2D
var terrain: Terrain
var car: Car
var cam: Camera2D
var hud: Hud
var garage: Garage
var bg: Backdrop
var pause_root: Control

var state := "menu"
var is_paused := false
var distance := 0.0
var run_coins := 0
var start_x := 0.0
var empty_timer := 0.0
var flip_timer := 0.0
var reason := "CRASHED"

var sim := false
var sim_t := 0.0
var sim_log := 0.0
var _touch_gas := {}
var _touch_brake := {}
var _mouse_down := false
var _mouse_pos := Vector2.ZERO


func _ready() -> void:
	sim = OS.get_cmdline_user_args().has("--sim") or OS.get_cmdline_args().has("--sim")
	data = SaveData.load_all()
	tuning = data["tuning"]
	var args := OS.get_cmdline_user_args() + OS.get_cmdline_args()
	for a in args:
		if a.begins_with("--preset="):
			var idx := int(a.split("=")[1])
			if idx >= 0 and idx < Tuning.PRESETS.size():
				tuning = Tuning.apply_preset(tuning, Tuning.PRESETS[idx])

	var layer_bg := CanvasLayer.new()
	layer_bg.layer = -10
	add_child(layer_bg)
	bg = Backdrop.new()
	layer_bg.add_child(bg)

	world = Node2D.new()
	add_child(world)

	cam = Camera2D.new()
	cam.zoom = Vector2(0.88, 0.88)
	cam.position = Vector2(400, 300)
	add_child(cam)

	var layer_hud := CanvasLayer.new()
	layer_hud.layer = 10
	add_child(layer_hud)
	hud = Hud.new()
	layer_hud.add_child(hud)
	hud.visible = false
	hud.retry_pressed.connect(_start_run)
	hud.garage_pressed.connect(_to_menu)
	hud.pause_pressed.connect(_toggle_pause)

	var layer_ui := CanvasLayer.new()
	layer_ui.layer = 20
	add_child(layer_ui)
	garage = Garage.new()
	layer_ui.add_child(garage)
	garage.drive_pressed.connect(_start_run)
	garage.changed.connect(_on_tuning_changed)
	garage.set_wallet(int(data["coins"]), float(data["best"]))
	garage.set_tuning(tuning)

	_build_pause()
	if sim:
		_start_run()


func _build_pause() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	pause_root = Control.new()
	pause_root.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_root.size = Vector2(800, 600)
	pause_root.visible = false
	pause_root.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(pause_root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.7)
	dim.size = Vector2(800, 600)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_root.add_child(dim)

	var t := Ui.label("PAUSED", 40, Color(0.6, 1.0, 0.8))
	t.position = Vector2(0, 170)
	t.size = Vector2(800, 60)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_root.add_child(t)

	var resume := Ui.button("RESUME", 220.0, 56.0, Color(0.35, 0.92, 0.62))
	resume.position = Vector2(290, 270)
	resume.pressed.connect(_toggle_pause)
	pause_root.add_child(resume)

	var to_garage := Ui.button("GARAGE", 220.0, 56.0, Color(0.95, 0.78, 0.32))
	to_garage.position = Vector2(290, 340)
	to_garage.pressed.connect(_leave_to_menu)
	pause_root.add_child(to_garage)


func _leave_to_menu() -> void:
	_toggle_pause()
	_to_menu()


func _on_tuning_changed(t: Dictionary) -> void:
	tuning = t
	data["tuning"] = t


func _start_run() -> void:
	_clear_world()
	is_paused = false
	get_tree().paused = false
	pause_root.visible = false

	terrain = Terrain.new()
	terrain.z_index = -4
	world.add_child(terrain)
	terrain.setup(randi())

	car = Car.new()
	world.add_child(car)
	var spawn_x := 150.0
	car.build(tuning, Vector2(spawn_x, terrain.height_at(spawn_x)))
	terrain.update(spawn_x)

	start_x = spawn_x
	distance = 0.0
	run_coins = 0
	empty_timer = 0.0
	flip_timer = 0.0
	reason = "CRASHED"
	state = "play"

	garage.visible = false
	hud.visible = true
	hud.hide_over()
	hud.distance = 0.0
	hud.coins = 0
	hud.best = float(data["best"])
	hud.fuel_frac = 1.0
	hud.speed = 0.0
	hud.gas_down = false
	hud.brake_down = false
	_touch_gas.clear()
	_touch_brake.clear()
	_mouse_down = false

	cam.position = car.position() + Vector2(170, -70)
	bg.cam = cam.position
	_update_view_bounds()


func _clear_world() -> void:
	for c in world.get_children():
		world.remove_child(c)
		c.queue_free()
	car = null
	terrain = null


func _to_menu() -> void:
	state = "menu"
	_clear_world()
	garage.set_wallet(int(data["coins"]), float(data["best"]))
	garage.visible = true
	hud.visible = false
	hud.hide_over()
	cam.position = Vector2(400, 300)
	bg.cam = cam.position
	data["tuning"] = tuning
	SaveData.save_all(data)


func _process(delta: float) -> void:
	if sim:
		sim_t += delta
		if state == "over" or sim_t > 90.0:
			print("SIM END dist=%.0f state=%s reason=%s coins=%d" % [distance, state, reason, run_coins])
			get_tree().quit()
			return
	if state != "play" or is_paused:
		return
	if sim:
		car.throttle = 1.0
		hud.gas_down = true
	else:
		var gas := Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)
		var brake := Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)
		if _touch_gas.size() > 0:
			gas = true
		if _touch_brake.size() > 0:
			brake = true
		if _mouse_down:
			if hud.hit_gas(_mouse_pos):
				gas = true
			elif hud.hit_brake(_mouse_pos):
				brake = true
		car.throttle = (1.0 if gas else 0.0) - (1.0 if brake else 0.0)
		hud.gas_down = gas
		hud.brake_down = brake

	_update_play(delta)

	if sim:
		sim_log += delta
		if sim_log >= 1.0:
			sim_log = 0.0
			print("SIM t=%.1f x=%.0f y=%.0f v=%.0f fuel=%.0f rot=%.2f gnd=%s" % [
				sim_t, car.position().x, car.position().y, car.speed(), car.fuel, car.chassis.rotation, str(car.grounded)])


func _update_play(delta: float) -> void:
	var px := car.position().x
	terrain.update(px)

	var got := terrain.collect(car.position(), 64.0)
	if int(got["coins"]) > 0:
		run_coins += int(got["coins"])
	if float(got["fuel"]) > 0.0:
		car.add_fuel(float(got["fuel"]))

	distance = maxf(distance, (px - start_x) / METER)
	hud.distance = distance
	hud.coins = run_coins
	hud.fuel_frac = car.fuel / maxf(car.fuel_max, 1.0)
	hud.speed = car.speed()
	hud.queue_redraw()

	var want := car.position() + Vector2(170.0, -70.0)
	cam.position = cam.position.lerp(want, 1.0 - exp(-5.0 * delta))
	var z := clampf(0.95 - absf(car.speed()) / 3200.0, 0.76, 0.95)
	cam.zoom = cam.zoom.lerp(Vector2(z, z), 1.0 - exp(-2.0 * delta))
	bg.cam = cam.position
	_update_view_bounds()

	if car.fuel <= 0.0:
		empty_timer += delta
		if empty_timer > 2.2:
			_game_over("OUT OF FUEL")
			return
	else:
		empty_timer = 0.0

	if car.flipped() and car.grounded:
		flip_timer += delta
		if flip_timer > 0.9:
			_game_over("CRASHED")
			return
	else:
		flip_timer = 0.0

	if car.position().y > 1800.0:
		_game_over("LOST")


func _update_view_bounds() -> void:
	if terrain == null:
		return
	var half := 470.0 / maxf(cam.zoom.x, 0.1)
	terrain.cam_left = cam.position.x - half
	terrain.cam_right = cam.position.x + half


func _game_over(why: String) -> void:
	if state != "play":
		return
	state = "over"
	reason = why
	if car:
		car.throttle = 0.0
	var earned := run_coins
	data["coins"] = int(data["coins"]) + earned
	var new_best := distance > float(data["best"])
	if new_best:
		data["best"] = distance
	data["runs"] = int(data["runs"]) + 1
	data["tuning"] = tuning
	SaveData.save_all(data)
	garage.set_wallet(int(data["coins"]), float(data["best"]))
	hud.best = float(data["best"])
	hud.coins = int(data["coins"])
	hud.show_over(distance, earned, new_best, why)


func _toggle_pause() -> void:
	if state != "play":
		return
	is_paused = not is_paused
	get_tree().paused = is_paused
	pause_root.visible = is_paused
	if is_paused and car:
		car.throttle = 0.0
		_touch_gas.clear()
		_touch_brake.clear()
		_mouse_down = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			if state == "menu" or state == "over":
				_start_run()
				return
	if state != "play" or is_paused:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if hud.hit_gas(event.position):
				_touch_gas[event.index] = true
			elif hud.hit_brake(event.position):
				_touch_brake[event.index] = true
		else:
			_touch_gas.erase(event.index)
			_touch_brake.erase(event.index)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse_down = event.pressed
		_mouse_pos = event.position
	elif event is InputEventMouseMotion:
		_mouse_pos = event.position
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ESCAPE:
			_toggle_pause()
