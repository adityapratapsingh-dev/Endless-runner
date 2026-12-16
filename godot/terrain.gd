class_name Terrain
extends Node2D

# Endless procedural hills. Collision lives in chunked StaticBody2D polylines,
# the visual is redrawn from the same height function, and pickups are spawned
# ahead of the car and pruned behind it.

const STEP := 24.0
const BASE_Y := 470.0
const CP := 40
const CHUNK_W := CP * STEP
const AHEAD := 2800.0
const BEHIND := 2000.0
const SAMPLE := 14.0

var noise := FastNoiseLite.new()
var chunks := {}
var first_chunk := 0
var last_chunk := -1
var coins: Array[Vector3] = []
var fuels: Array[Vector2] = []
var next_coin := 260.0
var next_fuel := 1500.0
var cam_left := 0.0
var cam_right := 1200.0
var time := 0.0


func setup(seed_value: int) -> void:
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.008
	noise.fractal_octaves = 2
	chunks.clear()
	coins.clear()
	fuels.clear()
	first_chunk = 0
	last_chunk = -1
	next_coin = 260.0
	next_fuel = 1500.0


func height_at(x: float) -> float:
	var ramp := clampf((x + 220.0) / 900.0, 0.0, 1.0)
	var diff := 0.55 + 0.6 * clampf(x / 16000.0, 0.0, 1.0)
	var h := sin(x * 0.0011) * 86.0
	h += sin(x * 0.0032 + 1.4) * 34.0
	h += sin(x * 0.0071 + 0.6) * 13.0
	h += noise.get_noise_1d(x) * 12.0
	h *= ramp * diff
	return BASE_Y - h


func update(car_x: float) -> void:
	var need := car_x + AHEAD
	while float(last_chunk + 1) * CHUNK_W < need:
		last_chunk += 1
		_make_chunk(last_chunk)
		_spawn_pickups(last_chunk)
	var cut := car_x - BEHIND
	while first_chunk <= last_chunk and float(first_chunk + 1) * CHUNK_W < cut:
		var body: StaticBody2D = chunks.get(first_chunk)
		if body:
			body.queue_free()
			chunks.erase(first_chunk)
		first_chunk += 1
	if not coins.is_empty() and coins[0].x < cut:
		coins = coins.filter(func(c: Vector3) -> bool: return c.x >= cut)
	if not fuels.is_empty() and fuels[0].x < cut:
		fuels = fuels.filter(func(f: Vector2) -> bool: return f.x >= cut)


func _make_chunk(k: int) -> void:
	var body := StaticBody2D.new()
	body.z_index = -4
	var mat := PhysicsMaterial.new()
	mat.friction = 1.0
	mat.bounce = 0.0
	body.physics_material_override = mat
	var segs := PackedVector2Array()
	var x0 := float(k) * CHUNK_W
	var prev := Vector2(x0, height_at(x0))
	for i in CP:
		var nx := x0 + float(i + 1) * STEP
		var np := Vector2(nx, height_at(nx))
		segs.append(prev)
		segs.append(np)
		prev = np
	var shape := ConcavePolygonShape2D.new()
	shape.segments = segs
	var cs := CollisionShape2D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	chunks[k] = body


func _spawn_pickups(k: int) -> void:
	var x1 := float(k + 1) * CHUNK_W
	while next_coin < x1:
		var x := next_coin
		next_coin += randf_range(240.0, 380.0)
		if randf() < 0.28:
			for i in 3:
				var cx := x + float(i) * 46.0
				coins.append(Vector3(cx, height_at(cx) - 64.0 - sin(float(i) * PI / 2.0) * 26.0, 0.0))
		else:
			coins.append(Vector3(x, height_at(x) - 58.0, 0.0))
	while next_fuel < x1:
		var fx := next_fuel
		next_fuel += randf_range(2400.0, 3200.0)
		fuels.append(Vector2(fx, height_at(fx) - 46.0))


func collect(at: Vector2, radius: float) -> Dictionary:
	var got_coins := 0
	var got_fuel := 0.0
	for i in range(coins.size() - 1, -1, -1):
		var c := coins[i]
		if at.distance_squared_to(Vector2(c.x, c.y)) < radius * radius:
			coins.remove_at(i)
			got_coins += 1
	for i in range(fuels.size() - 1, -1, -1):
		var f := fuels[i]
		if at.distance_squared_to(f) < radius * radius:
			fuels.remove_at(i)
			got_fuel += 50.0
	return {"coins": got_coins, "fuel": got_fuel}


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	var x := floorf(cam_left / STEP) * STEP - STEP * 2.0
	var x_end := cam_right + STEP * 2.0
	var top := PackedVector2Array()
	var left := x
	while x <= x_end:
		top.append(Vector2(x, height_at(x)))
		x += SAMPLE
	if top.size() < 2:
		return
	var bottom := 1500.0
	var poly := PackedVector2Array(top)
	poly.append(Vector2(top[top.size() - 1].x, bottom))
	poly.append(Vector2(left, bottom))
	draw_colored_polygon(poly, Color(0.14, 0.11, 0.19))

	# dirt band under the grass line
	var band := PackedVector2Array()
	for p in top:
		band.append(p + Vector2(0.0, 7.0))
	for i in range(top.size() - 1, -1, -1):
		band.append(top[i] + Vector2(0.0, 34.0))
	draw_colored_polygon(band, Color(0.2, 0.15, 0.24))

	draw_polyline(top, Color(0.33, 0.78, 0.62), 7.0, true)
	var hi := PackedVector2Array()
	for p in top:
		hi.append(p - Vector2(0.0, 4.0))
	draw_polyline(hi, Color(0.55, 0.95, 0.75), 2.0, true)

	for c in coins:
		if c.x < cam_left - 60.0 or c.x > cam_right + 60.0:
			continue
		var bob := sin(time * 3.0 + c.x * 0.02) * 4.0
		var p := Vector2(c.x, c.y + bob)
		draw_circle(p, 15.0, Color(1.0, 0.82, 0.25, 0.18))
		draw_circle(p, 10.0, Color(1.0, 0.84, 0.3))
		draw_circle(p, 10.0, Color(0.75, 0.5, 0.08), false, 2.0)
		draw_circle(p - Vector2(3.0, 3.0), 3.0, Color(1.0, 0.97, 0.75, 0.85))

	for f in fuels:
		if f.x < cam_left - 60.0 or f.x > cam_right + 60.0:
			continue
		var bob := sin(time * 2.2 + f.x * 0.02) * 3.0
		var p := f + Vector2(0.0, bob)
		draw_circle(p, 18.0, Color(0.35, 0.9, 0.45, 0.16))
		draw_rect(Rect2(p + Vector2(-11.0, -14.0), Vector2(22.0, 28.0)), Color(0.85, 0.28, 0.3))
		draw_rect(Rect2(p + Vector2(-11.0, -14.0), Vector2(22.0, 28.0)), Color(0.55, 0.15, 0.18), false, 2.0)
		draw_rect(Rect2(p + Vector2(-4.0, -19.0), Vector2(8.0, 5.0)), Color(0.6, 0.62, 0.66))
		draw_string(ThemeDB.fallback_font, p + Vector2(-6.0, 8.0), "F", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, Color(1, 1, 1, 0.9))
