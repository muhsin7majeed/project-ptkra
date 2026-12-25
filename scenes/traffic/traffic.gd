extends Node3D

# Light left-hand traffic on the loop. Vehicles follow the ring's samples, keep
# their distance and are recycled around the player.
const Local := preload("res://scenes/traffic/local_vehicles.gd")
const LIMIT := 14
const NEAR := 95.0
const FAR := 260.0
const BRAKING := 3.2
const PATIENCE := 4.0
const SWING := 11.0 # Metres of travel to move fully across.
const ROOM := 8.0 # Gap kept behind a stopped taxi, enough to steer out.
const CARS := [
	["res://assets/vehicles/pack/hatchback.glb", 14.0], ["res://assets/vehicles/pack/sedan.glb", 15.0],
	["res://assets/vehicles/pack/suv.glb", 15.0], ["res://assets/vehicles/pack/minivan.glb", 13.5],
	["res://assets/vehicles/pack/wagon.glb", 14.5], ["res://assets/vehicles/pack/pickup.glb", 13.0],
]
const TINTS := [Color.WHITE, Color(0.75, 0.75, 0.8), Color(0.55, 0.6, 0.72), Color(0.9, 0.72, 0.6)]


class Vehicle:
	var body := AnimatableBody3D.new()
	var at := 0.0 # Ring sample, as a fraction.
	var heading := 1
	var speed := 0.0
	var cruise := 12.0
	var lane := 0.0 # 0 is beside the median, 1 is the kerb lane.
	var shift := 0.0 # Sideways move while passing, 0 to 1.
	var passing := false
	var turning := 0.0
	var blocked := 0.0
	var length := 4.0
	var width := 1.8
	var wheels: Array[Node3D] = []
	var rests: Array[Basis] = []
	var radius := 0.3
	var spin := 0.0
	var front: StandardMaterial3D
	var rear: StandardMaterial3D
	var braking := false


var world: Node3D
var layout: RefCounted
var player: RigidBody3D
var vehicles: Array[Vehicle] = []
var rng := RandomNumberGenerator.new()
var until_spawn := 0.0
var player_at := 0.0
var player_side := 0.0
var player_on_loop := false


func setup(owner_world: Node3D) -> void:
	world = owner_world
	layout = world.layout
	player = world.get_node("Car")
	rng.randomize()
	locate_player()
	for i in limit():
		add_vehicle(45.0)


func _physics_process(delta: float) -> void:
	locate_player()
	until_spawn -= delta
	if until_spawn <= 0.0:
		until_spawn = 0.4
		recycle()
	for vehicle in vehicles:
		drive(vehicle, delta)
		place(vehicle, delta)


func locate_player() -> void:
	var where := player.global_position
	var i: int = layout.nearest_index(where)
	var across: Vector3 = layout.lateral(layout.ring, i, true)
	var gap: Vector3 = where - layout.ring[i]
	player_side = gap.dot(across)
	player_at = i + gap.dot(across.cross(Vector3.UP)) / layout.spacing
	player_on_loop = absf(player_side) < layout.widths[i] + 0.8 and absf(gap.y) < 3.0


func sample(at: float) -> Dictionary:
	var size: int = layout.ring.size()
	var i := posmod(floori(at), size)
	var j := (i + 1) % size
	var share := at - floorf(at)
	return {
		"point": layout.ring[i].lerp(layout.ring[j], share),
		"across": layout.lateral(layout.ring, i, true).slerp(layout.lateral(layout.ring, j, true), share),
		"half": lerpf(layout.widths[i], layout.widths[j], share),
	}


# Distance to the left of the vehicle's own direction, from the centre line.
func lane_offset(vehicle: Vehicle, half: float, shift := -1.0) -> float:
	shift = vehicle.shift if shift < 0.0 else shift
	var narrow := half * 0.49
	var wide := lerpf(2.75, 6.1, vehicle.lane)
	var offset := lerpf(narrow, wide, smoothstep(4.2, 7.8, half))
	if shift > 0.0:
		var other := -narrow if half < 6.0 else lerpf(6.1, 2.75, vehicle.lane)
		offset = lerpf(offset, other, smoothstep(0.0, 1.0, shift))
	return offset


func spot(vehicle: Vehicle, at: float, shift := -1.0) -> Vector3:
	var here := sample(at)
	return here.point + here.across * vehicle.heading * lane_offset(vehicle, here.half, shift)


# Metres from one sample to another in a direction of travel, the short way round.
func ahead(from: float, to: float, heading: int) -> float:
	var size: float = layout.ring.size()
	return (fposmod((to - from) * heading + size * 0.5, size) - size * 0.5) * layout.spacing


func corner_speed(vehicle: Vehicle) -> float:
	var limit := vehicle.cruise
	for reach: float in [1.0, 3.0, 5.0, 8.0]:
		var a := spot(vehicle, vehicle.at + vehicle.heading * reach)
		var b := spot(vehicle, vehicle.at + vehicle.heading * (reach + 2.0))
		var c := spot(vehicle, vehicle.at + vehicle.heading * (reach + 4.0))
		var bend := (b - a).slide(Vector3.UP).angle_to((c - b).slide(Vector3.UP)) / maxf(1.0, a.distance_to(b))
		var safe := sqrt(2.2 / maxf(bend, 0.001))
		limit = minf(limit, sqrt(safe * safe + 2.0 * BRAKING * 0.6 * reach * layout.spacing))
	return maxf(limit, 2.6)


func follow_speed(gap: float, lead_speed: float) -> float:
	return sqrt(maxf(0.0, lead_speed * lead_speed + 2.0 * BRAKING * (gap - 2.8))) if gap > 2.8 else 0.0


func drive(vehicle: Vehicle, delta: float) -> void:
	var target := corner_speed(vehicle)
	var half: float = sample(vehicle.at).half
	var mine := lane_offset(vehicle, half)
	for other in vehicles:
		if other == vehicle:
			continue
		var gap := ahead(vehicle.at, other.at, vehicle.heading)
		if gap <= 0.0 or gap > 70.0:
			continue
		var theirs := lane_offset(other, half) * other.heading * vehicle.heading
		if absf(theirs - mine) > (vehicle.width + other.width) * 0.5 + 0.25:
			continue
		var along := other.speed * other.heading * vehicle.heading
		target = minf(target, follow_speed(gap - (vehicle.length + other.length) * 0.5, maxf(0.0, along)))
	var taxi := ahead(vehicle.at, player_at, vehicle.heading)
	var taxi_side := player_side * vehicle.heading
	var clear := (vehicle.width + 1.75) * 0.5 + 0.35
	if player_on_loop and taxi > 0.0 and taxi < 70.0 and absf(taxi_side - mine) < clear:
		var forward: Vector3 = sample(player_at).across.cross(Vector3.UP) * vehicle.heading
		var along := player.linear_velocity.dot(forward)
		var gap := taxi - (vehicle.length + 4.3) * 0.5
		target = minf(target, follow_speed(gap - (ROOM - 2.8 if absf(along) < 1.0 and not vehicle.passing else 0.0), maxf(0.0, along)))
		vehicle.blocked = vehicle.blocked + delta if absf(along) < 1.0 and gap < ROOM + 4.0 else 0.0
		if vehicle.blocked > PATIENCE and not vehicle.passing and can_pass(vehicle, half):
			vehicle.passing = true
	else:
		vehicle.blocked = 0.0
	if vehicle.passing:
		# Swing out while still behind, then go past at a crawl.
		var passed := taxi < -(vehicle.length + 4.3) * 0.5 - 1.5 or taxi > 40.0
		vehicle.turning = -1.0 if passed else 1.0
		vehicle.shift = clampf(vehicle.shift + vehicle.turning * vehicle.speed * delta / SWING, 0.0, 1.0)
		target = minf(maxf(target, 1.4), 4.0)
		if absf(taxi_side - mine) < clear - 0.3 and absf(taxi) < (vehicle.length + 4.3) * 0.5 + 0.7:
			target = 0.0
		if passed and vehicle.shift == 0.0:
			vehicle.passing = false
			vehicle.turning = 0.0
	vehicle.braking = target < vehicle.speed - 0.4 or (target < 0.2 and vehicle.speed < 0.3)
	vehicle.speed = move_toward(vehicle.speed, target, delta * (1.9 if target > vehicle.speed else 6.5))


func can_pass(vehicle: Vehicle, half: float) -> bool:
	for other in vehicles:
		var gap := ahead(vehicle.at, other.at, vehicle.heading)
		if other == vehicle:
			continue
		if half < 6.0 and other.heading != vehicle.heading and gap > -10.0 and gap < 75.0:
			return false
		if other.heading == vehicle.heading and other.passing and absf(gap) < 40.0:
			return false
		if half >= 6.0 and other.heading == vehicle.heading and other.lane != vehicle.lane and gap > -22.0 and gap < 25.0:
			return false
	return half >= 6.0 or sample(vehicle.at).point.y < 0.3


func place(vehicle: Vehicle, delta: float) -> void:
	vehicle.at = fposmod(vehicle.at + vehicle.speed * vehicle.heading * delta / layout.spacing, layout.ring.size())
	var here := spot(vehicle, vehicle.at)
	var reach: float = vehicle.length * 0.3 / layout.spacing
	# The nose leads and the tail trails along the same curve, so it steers out.
	var lead := vehicle.turning * vehicle.length * 0.3 / SWING
	var nose := spot(vehicle, vehicle.at + vehicle.heading * reach, clampf(vehicle.shift + lead, 0.0, 1.0))
	var tail := spot(vehicle, vehicle.at - vehicle.heading * reach, clampf(vehicle.shift - lead, 0.0, 1.0))
	vehicle.body.global_transform = Transform3D(Basis.looking_at(tail - nose, Vector3.UP), here)
	vehicle.spin = fposmod(vehicle.spin + vehicle.speed * delta / vehicle.radius, TAU)
	for i in vehicle.wheels.size():
		vehicle.wheels[i].basis = Basis(Vector3.RIGHT, vehicle.spin) * vehicle.rests[i]
	var night: bool = world.weather.streetlights[0].visible
	vehicle.front.emission_enabled = night
	vehicle.rear.emission_enabled = night or vehicle.braking
	vehicle.rear.emission_energy_multiplier = 3.2 if vehicle.braking else 0.8


func recycle() -> void:
	for i in range(vehicles.size() - 1, -1, -1):
		var vehicle := vehicles[i]
		if vehicle.body.global_position.distance_to(player.global_position) > FAR + 25.0:
			vehicle.body.queue_free()
			vehicles.remove_at(i)
	if vehicles.size() < limit():
		add_vehicle(NEAR)


# Kumarakodi Road is narrow and quiet; the highway is busy.
func limit() -> int:
	return 7 if layout.kind[posmod(roundi(player_at), layout.ring.size())] == 1 else LIMIT


func add_vehicle(nearest: float) -> void:
	var heading := 1 if rng.randf() < 0.5 else -1
	var at: float = fposmod(player_at + (1 if rng.randf() < 0.5 else -1) * rng.randf_range(nearest, FAR) / layout.spacing, layout.ring.size())
	var point: Vector3 = sample(at).point
	if point.distance_to(player.global_position) < nearest * 0.8 or point.distance_to(player.global_position) > FAR:
		return
	var lane := 1.0 if rng.randf() < 0.6 else 0.0
	for other in vehicles:
		if other.heading == heading and absf(ahead(at, other.at, heading)) < 24.0:
			return
	var vehicle := build()
	vehicle.at = at
	vehicle.heading = heading
	vehicle.lane = lane
	vehicle.speed = vehicle.cruise * 0.6
	add_child(vehicle.body)
	vehicles.append(vehicle)
	place(vehicle, 0.0)
	vehicle.body.reset_physics_interpolation()


func build() -> Vehicle:
	var vehicle := Vehicle.new()
	var roll := rng.randf()
	var model: Node3D
	if roll < 0.3:
		model = Local.rickshaw()
		vehicle.cruise = rng.randf_range(8.5, 10.5)
	elif roll < 0.42:
		model = Local.bus(rng.randi() % 4)
		vehicle.cruise = rng.randf_range(11.0, 13.0)
	else:
		var choice: Array = CARS[rng.randi() % CARS.size()]
		model = load(choice[0]).instantiate()
		vehicle.cruise = choice[1] * rng.randf_range(0.85, 1.05)
		dress(model, TINTS[rng.randi() % TINTS.size()])
	vehicle.body.sync_to_physics = false
	vehicle.body.add_child(model)
	vehicle.front = glow(model, "lamps_front", Color("fff0cc"), 2.4)
	vehicle.rear = glow(model, "lamps_rear", Color("ff2a1c"), 0.8)
	var bounds := (model.find_child("body", true, false) as MeshInstance3D).get_aabb()
	vehicle.length = bounds.size.z
	vehicle.width = minf(bounds.size.x, 2.4)
	for part in model.find_children("wheel_*", "Node3D", true, false):
		vehicle.wheels.append(part)
		vehicle.rests.append(part.basis)
		vehicle.radius = part.position.y
	for part: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
		if not part is Label3D:
			part.visibility_range_end = FAR + 20.0
	var shape := CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = Vector3(vehicle.width * 0.94, bounds.size.y - 0.15, vehicle.length)
	shape.shape = solid
	shape.position = bounds.get_center() + Vector3.UP * 0.08
	vehicle.body.add_child(shape)
	return vehicle


func dress(model: Node3D, tint: Color) -> void:
	var body := model.find_child("body", true, false) as MeshInstance3D
	var paint := body.get_active_material(0).duplicate() as BaseMaterial3D
	paint.albedo_color *= tint
	paint.metallic = 0.0
	paint.roughness = 0.42
	body.material_override = paint
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("141b1f")
	glass.roughness = 0.1
	(model.find_child("glass", true, false) as MeshInstance3D).material_override = glass


func glow(model: Node3D, part: String, tint: Color, energy: float) -> StandardMaterial3D:
	var lens := model.find_child(part, true, false) as MeshInstance3D
	var material := lens.get_active_material(0).duplicate() as StandardMaterial3D
	material.emission = tint
	material.emission_energy_multiplier = energy
	material.metallic = 0.0
	if material.albedo_texture:
		material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		material.emission_texture = material.albedo_texture
	lens.material_override = material
	return material
