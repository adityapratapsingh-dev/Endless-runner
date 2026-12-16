class_name Car
extends Node2D

# A two-wheeled rigid-body rig: chassis + wheels on soft pin joints. Every
# garage slider lands in here, so a build really does drive differently.

const AIR_ROT := 6.0

var t: Dictionary
var chassis: RigidBody2D
var wheels: Array[RigidBody2D] = []
var joints: Array[PinJoint2D] = []

var fuel := 0.0
var fuel_max := 0.0
var throttle := 0.0
var grounded := true
var dead := false
var time := 0.0

var _engine_torque := 0.0
var _max_omega := 0.0
var _air_torque := 0.0
var _kp := 0.0
var _wheel_r := 26.0


func build(tuning: Dictionary, at: Vector2) -> void:
	t = tuning
	time = 0.0
	throttle = 0.0
	dead = false
	var L: float = t["body_len"]
	var H: float = t["body_h"]
	var r: float = t["wheel_r"]
	var wb: float = t["wheelbase"]
	_wheel_r = r
	var ay := CarArt.axle_y(t)
	var mass: float = t["mass"]

	chassis = RigidBody2D.new()
	chassis.mass = mass
	chassis.position = at + Vector2(0.0, -ay - r - 6.0)
	chassis.can_sleep = false
	chassis.linear_damp = 0.05
	chassis.angular_damp = 0.8
	var cs := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = H * 0.5
	cap.height = maxf(L, H + 2.0)
	cs.shape = cap
	cs.rotation = PI * 0.5
	chassis.add_child(cs)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.3
	pm.bounce = 0.0
	chassis.physics_material_override = pm
	add_child(chassis)

	var wmat := PhysicsMaterial.new()
	wmat.friction = clampf(float(t["grip"]), 0.3, 3.0)
	wmat.bounce = 0.02
	var wheel_mass: float = mass * 0.085
	for side in [-1.0, 1.0]:
		var w := RigidBody2D.new()
		w.mass = wheel_mass
		w.position = chassis.position + Vector2(wb * 0.5 * side, ay)
		w.can_sleep = false
		w.linear_damp = 0.05
		w.angular_damp = 0.1
		w.physics_material_override = wmat
		var wcs := CollisionShape2D.new()
		var circ := CircleShape2D.new()
		circ.radius = r
		wcs.shape = circ
		w.add_child(wcs)
		add_child(w)
		chassis.add_collision_exception_with(w)
		wheels.append(w)

		var j := PinJoint2D.new()
		j.position = w.position
		j.softness = float(t["susp"]) * 1.6
		add_child(j)
		j.node_a = j.get_path_to(chassis)
		j.node_b = j.get_path_to(w)
		joints.append(j)

	var st := Tuning.stats(t)
	_max_omega = st["omega"]
	var w_inertia := 0.5 * wheel_mass * r * r
	_kp = w_inertia * 30.0
	_engine_torque = w_inertia * (100.0 + float(t["engine"]) * 36.0)
	var c_inertia := mass * (L * L + H * H) / 12.0
	_air_torque = c_inertia * AIR_ROT
	fuel_max = 120.0 + float(t["fuel"]) * 30.0
	fuel = fuel_max
	queue_redraw()


func _physics_process(delta: float) -> void:
	if chassis == null or dead:
		return
	time += delta
	var gas := throttle
	if fuel <= 0.0:
		gas = 0.0
	if gas != 0.0:
		fuel = maxf(0.0, fuel - (6.0 + 3.0 * absf(gas)) * delta)
		for w in wheels:
			var target := gas * _max_omega
			var err := target - w.angular_velocity
			w.apply_torque(clampf(err * _kp, -_engine_torque, _engine_torque))
	else:
		for w in wheels:
			w.apply_torque(-w.angular_velocity * w.mass * 0.5)
	grounded = _check_ground()
	if not grounded and gas != 0.0:
		chassis.apply_torque(-gas * _air_torque)
	queue_redraw()


func _check_ground() -> bool:
	var space := get_world_2d().direct_space_state
	for w in wheels:
		var from := w.global_position
		var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, _wheel_r + 14.0))
		var ex: Array[RID] = [chassis.get_rid(), w.get_rid()]
		q.exclude = ex
		if not space.intersect_ray(q).is_empty():
			return true
	return false


func speed() -> float:
	if chassis == null:
		return 0.0
	return chassis.linear_velocity.x


func position() -> Vector2:
	return chassis.position if chassis else Vector2.ZERO


func flipped() -> bool:
	if chassis == null:
		return false
	return absf(wrapf(chassis.rotation, -PI, PI)) > 2.1


func add_fuel(amount: float) -> void:
	fuel = minf(fuel_max, fuel + amount)


func _draw() -> void:
	if chassis == null:
		return
	var inv := chassis.global_transform.affine_inverse()
	var rear_pos := inv * wheels[0].global_position
	var front_pos := inv * wheels[1].global_position
	draw_set_transform(chassis.position, chassis.rotation)
	CarArt.draw(self, t, rear_pos, front_pos, wheels[0].rotation, wheels[1].rotation, throttle, time)
	draw_set_transform(Vector2.ZERO, 0.0)
