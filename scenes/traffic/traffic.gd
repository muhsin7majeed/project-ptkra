extends Node3D

# Light left-hand traffic on the loop. Vehicles follow the ring's samples, keep
# their distance and are recycled around the player.
const LIMIT := 14
# Built once at the start. Making them while driving causes long hitches on phones.
const POOL := 22
const NEAR := 95.0
const FAR := 260.0
const BRAKING := 3.2
const PATIENCE := 4.0
const HOLD_BACK := 24.0
const WIDEST := 4.0 # Metres from the centre line that traffic uses.
const TIGHTEST := 6.0 # Radius in metres.
const LEAN := 0.011 # Radians for each m/s² of cornering.
const SWING := 11.0 # Metres of travel to move fully across.
const ROOM := 8.0 # Gap kept behind a stopped taxi, enough to steer out.
const CARS := [
	["res://assets/vehicles/pack/hatchback.glb", 14.0], ["res://assets/vehicles/pack/sedan.glb", 15.0],
	["res://assets/vehicles/pack/suv.glb", 15.0], ["res://assets/vehicles/pack/minivan.glb", 13.5],
	["res://assets/vehicles/pack/wagon.glb", 14.5], ["res://assets/vehicles/pack/pickup.glb", 13.0],
]
# Sourced models keep their own layout: size, turn to face +Z, and name patterns.
const RICKSHAW := {"file": "autorickshaw_nirmal", "scale": 0.92, "turn": 0.0, "wheels": "", "front": "", "rear": ""}
const BUSES := [
	{"file": "bus_laz", "scale": 0.86, "turn": 0.0, "wheels": "", "front": "", "rear": ""},
	{"file": "bus_old", "scale": 0.98, "turn": -PI * 0.5, "wheels": "", "front": "", "rear": ""},
]
const SOURCED := [
	{"file": "delivery_van", "scale": 0.0262, "turn": PI * 0.5, "wheels": "wheel_*", "front": "lihgts*", "rear": "", "cruise": 11.5},
	{"file": "farm_truck", "scale": 1.0, "turn": 0.0, "wheels": "car_Wheel_*", "front": "", "rear": "", "cruise": 10.5},
	{"file": "kiri94", "scale": 1.0, "turn": -PI * 0.5, "wheels": "KIRI95_WheelStock_??", "front": "KIRI95_Headlights", "rear": "KIRI95_Brakelights", "cruise": 15.0},
]
const AMBER := Color("ff9a1f")
const HEAD := Color("fff0cc")
const TAIL := Color("ff2a1c")
# Small, medium and large, each a loop of a real engine near 2,000 rpm.
const Mix := preload("res://scenes/career/sound_mix.gd")
const ENGINES := [preload("res://assets/audio/engines/ace_on_2165.wav"), preload("res://assets/audio/engines/kiri_on_1932.wav"), preload("res://assets/audio/engines/eugene_on_2025.wav")]
const SHIFTS := [0.0, 4.5, 8.5, 13.0, 40.0] # Metres a second at which traffic changes up.
const Shade := preload("res://scenes/vehicle/contact_shadow.gd")
const HORN := preload("res://assets/audio/car/horn_held.ogg")
const TINTS := [Color.WHITE, Color(0.75, 0.75, 0.8), Color(0.55, 0.6, 0.72), Color(0.9, 0.72, 0.6)]


class Vehicle:
	var last_speed := 0.0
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
	var frames: Array[Basis] = [] # Each wheel's parent, seen from the vehicle.
	var radius := 0.3
	var steers: Array[bool] = [] # Which wheels are at the front.
	var front_axle := 1.3 # Metres ahead of the middle.
	var rear_axle := -1.3
	var rear_at := Vector3.INF
	var front_was := Vector3.INF
	var steer := 0.0 # Radians, positive to the left.
	var lean := 0.0
	var spin := 0.0
	var front: StandardMaterial3D
	var rear: StandardMaterial3D
	var glare := 1.0
	var braking := false
	var hazard := 0.0
	var halted := 0.0
	var solid: CollisionShape3D
	var engine := AudioStreamPlayer3D.new()
	var horn := AudioStreamPlayer3D.new()
	var next_horn := 0.0
	var beeps: Array[float] = [] # Seconds on, then off, in turn.
	var impatience := 0.0 # Seconds stuck behind a slow taxi.
	var corner_limit := 0.0
	var corner_age := 99
	var voice := 1.0

	func _init() -> void:
		engine.bus = &"Traffic"
		horn.bus = &"Traffic"


var world: Node3D
var layout: RefCounted
var player: RigidBody3D
var line := PackedVector3Array()
var sides := PackedVector3Array()
var halves := PackedFloat32Array()
var bends := PackedFloat32Array()
var vehicles: Array[Vehicle] = []
var idle: Array[Vehicle] = []
var rng := RandomNumberGenerator.new()
var until_spawn := 0.0
var fixed_seed := 0 # Set by tests for repeatable traffic.
var player_at := 0.0
var player_side := 0.0
var player_on_loop := false


static func model_files() -> Array[String]:
	var files: Array[String] = []
	for car: Array in CARS:
		files.append(car[0])
	for look: Dictionary in [RICKSHAW] + BUSES + SOURCED:
		files.append("res://assets/vehicles/traffic/%s.glb" % look.file)
	return files


func setup(owner_world: Node3D) -> void:
	world = owner_world
	layout = world.layout
	player = world.get_node("Car")
	draw_line()
	if world.has_node("Crash"):
		world.get_node("Crash").struck.connect(was_hit)
	if fixed_seed != 0:
		rng.seed = fixed_seed
	else:
		rng.randomize()
	locate_player()
	for i in POOL:
		# A fixed mix: autorickshaws, two buses, then vans and cars.
		var vehicle := build([0.1, 0.5, 0.8, 0.1, 0.9, 0.5, 0.7, 0.1, 0.8, 0.35, 0.95][i % 11])
		add_child(vehicle.body)
		rest(vehicle)
	for i in limit() * 2:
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
		sound(vehicle, delta)


# A vehicle that is hit stops, blinks its hazards and complains.
func was_hit(body: Node, strength: float) -> void:
	for vehicle in vehicles:
		if vehicle.body == body:
			react(vehicle, strength)
			return


func react(vehicle: Vehicle, strength: float) -> void:
	vehicle.hazard = rng.randf_range(6.0, 10.0) + strength * 0.4
	vehicle.halted = rng.randf_range(1.8, 4.0)
	vehicle.next_horn = rng.randf_range(0.25, 0.9)
	vehicle.blocked = 0.0


func sound(vehicle: Vehicle, delta: float) -> void:
	vehicle.next_horn -= delta
	var waiting := vehicle.blocked > 1.6 or vehicle.halted > 0.0 or vehicle.impatience > 2.5
	if waiting and vehicle.next_horn <= 0.0:
		honk(vehicle, maxf(vehicle.blocked, vehicle.impatience))
	if not vehicle.beeps.is_empty():
		vehicle.beeps[0] -= delta
		if vehicle.beeps[0] <= 0.0:
			vehicle.beeps.pop_front()
		# An odd number left means the horn is held down.
		press_horn(vehicle, vehicle.beeps.size() % 2 == 1)
	# Revs climb through each gear and fall back at the change.
	var gear := 1
	while vehicle.speed > SHIFTS[gear] and gear < SHIFTS.size() - 1:
		gear += 1
	var revs := 0.42 if vehicle.speed < 0.3 else lerpf(0.6, 1.25, minf(1.0, vehicle.speed / minf(SHIFTS[gear], 19.0)))
	vehicle.engine.pitch_scale = lerpf(vehicle.engine.pitch_scale, vehicle.voice * revs, 1.0 - exp(-7.0 * delta))
	var working: bool = vehicle.speed > vehicle.last_speed + 0.2 * delta
	vehicle.last_speed = vehicle.speed
	vehicle.engine.volume_db = lerpf(vehicle.engine.volume_db, (-10.0 if working else (-19.0 if vehicle.speed < 0.3 else -14.5)) + Mix.at("traffic engines"), 1.0 - exp(-4.0 * delta))


# Polite taps at first, longer and more often the longer the driver waits.
func honk(vehicle: Vehicle, waited: float) -> void:
	var temper := clampf(waited / 14.0, 0.0, 1.0)
	var roll := rng.randf() + temper * 0.5
	if roll < 0.35:
		vehicle.beeps = [rng.randf_range(0.18, 0.35), rng.randf_range(0.1, 0.18), rng.randf_range(0.25, 0.6)]
	elif roll < 0.95:
		vehicle.beeps = [rng.randf_range(0.7, 1.6)]
	else:
		vehicle.beeps = [rng.randf_range(1.6, 3.0)]
		if rng.randf() < 0.4:
			vehicle.beeps.append_array([rng.randf_range(0.15, 0.3), rng.randf_range(0.5, 1.2)])
	var length := 0.0
	for part in vehicle.beeps:
		length += part
	vehicle.next_horn = length + rng.randf_range(2.6, 6.5) * lerpf(1.0, 0.55, temper)
	vehicle.horn.pitch_scale = vehicle.voice * rng.randf_range(0.97, 1.03)
	press_horn(vehicle, true)


func press_horn(vehicle: Vehicle, down: bool) -> void:
	vehicle.horn.volume_db = -7.0 + Mix.at("traffic horns")
	if DisplayServer.get_name() == "headless":
		return
	if down and not vehicle.horn.playing:
		vehicle.horn.play()
	elif not down and vehicle.horn.playing:
		vehicle.horn.stop()


func locate_player() -> void:
	var where := player.global_position
	var i: int = layout.nearest_index(where)
	var across: Vector3 = layout.lateral(layout.ring, i, true)
	var gap: Vector3 = where - layout.ring[i]
	player_side = gap.dot(across)
	player_at = i + gap.dot(across.cross(Vector3.UP)) / layout.spacing
	player_on_loop = absf(player_side) < layout.widths[i] + 0.8 and absf(gap.y) < 3.0


# The mapped centre line has corners that nobody could drive. Traffic follows an
# eased copy, with its directions and widths evened out in the same way.
func draw_line() -> void:
	var size: int = layout.ring.size()
	line = layout.ring.duplicate()
	halves = layout.paved.duplicate()
	# NH66 carries two lanes for now, also where a bridge or junction is wider.
	for i in size:
		halves[i] = minf(halves[i], WIDEST)
	for turn in 4:
		var before := line.duplicate()
		var wide := halves.duplicate()
		for i in size:
			line[i] = before[i] * 0.5 + (before[i - 1] + before[(i + 1) % size]) * 0.25
			halves[i] = wide[i] * 0.5 + (wide[i - 1] + wide[(i + 1) % size]) * 0.25
	# The loop turns off at right angles in two places. Open those up as a driver
	# would, until the inside lane can be driven.
	for turn in 120:
		var tight := {}
		for i in size:
			var a := (line[i] - line[i - 3]).slide(Vector3.UP)
			var b := (line[(i + 3) % size] - line[i]).slide(Vector3.UP)
			if a.angle_to(b) / a.length() > 1.0 / TIGHTEST:
				for k in range(-7, 8):
					tight[posmod(i + k, size)] = true
		if tight.is_empty():
			break
		var before := line.duplicate()
		for i: int in tight:
			line[i] = before[i] * 0.5 + (before[i - 1] + before[(i + 1) % size]) * 0.25
	sides.resize(size)
	for i in size:
		sides[i] = layout.lateral(line, i, true)
	for turn in 3:
		var before := sides.duplicate()
		for i in size:
			sides[i] = (before[i] * 2.0 + before[i - 1] + before[(i + 1) % size]).normalized()
	bends.resize(size)
	for i in size:
		bends[i] = sides[i - 2].signed_angle_to(sides[(i + 2) % size], Vector3.UP) / (4.0 * layout.spacing)
	for turn in 3:
		var before := bends.duplicate()
		for i in size:
			bends[i] = before[i] * 0.5 + (before[i - 1] + before[(i + 1) % size]) * 0.25


func sample(at: float) -> Dictionary:
	var size := line.size()
	var i := posmod(floori(at), size)
	var j := (i + 1) % size
	var h := (i + size - 1) % size
	var k := (i + 2) % size
	var share := at - floorf(at)
	return {
		# Curves through the samples: straight pieces would kick the steering.
		"point": line[i].cubic_interpolate(line[j], line[h], line[k], share),
		"across": sides[i].cubic_interpolate(sides[j], sides[h], sides[k], share).normalized(),
		"half": lerpf(halves[i], halves[j], share),
		"bend": lerpf(bends[i], bends[j], share), # 1/m, positive to the left.
	}


# Distance to the left of the vehicle's own direction, from the centre line.
func lane_offset(vehicle: Vehicle, half: float, shift := -1.0) -> float:
	shift = vehicle.shift if shift < 0.0 else shift
	# Wide vehicles keep further left on two-lane roads.
	# Buses may put a wheel on the shoulder.
	var margin := -0.25 if vehicle.length > 7.0 else 0.1
	var narrow := maxf(half * 0.49, minf(half - vehicle.width * 0.5 - margin, 2.0))
	var wide := lerpf(2.75, 6.1, vehicle.lane)
	var offset := lerpf(narrow, wide, smoothstep(4.2, 7.8, half))
	if shift > 0.0:
		var other := -half * 0.49 if half < 6.0 else lerpf(6.1, 2.75, vehicle.lane)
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
	# The road ahead changes slowly, so look again six times less often.
	vehicle.corner_age += 1
	if vehicle.corner_age >= 6:
		vehicle.corner_age = 0
		vehicle.corner_limit = corner_speed(vehicle)
	var target := vehicle.corner_limit
	var half: float = sample(vehicle.at).half
	var mine := lane_offset(vehicle, half)
	for other in vehicles:
		if other == vehicle:
			continue
		var gap := ahead(vehicle.at, other.at, vehicle.heading)
		if gap <= 0.0 or gap > 70.0:
			continue
		var theirs := lane_offset(other, half) * other.heading * vehicle.heading
		var follows_passer := other.passing and other.heading == vehicle.heading
		if absf(theirs - mine) > (vehicle.width + other.width) * 0.5 + 0.25 and not follows_passer:
			continue
		var along := other.speed * other.heading * vehicle.heading
		target = minf(target, follow_speed(gap - (vehicle.length + other.length) * 0.5, maxf(0.0, along)))
	var taxi := ahead(vehicle.at, player_at, vehicle.heading)
	# Wait well short of a stopped taxi while someone comes round it.
	if half < 6.0 and not vehicle.passing and taxi > 0.0 and taxi < 90.0 and someone_passing(vehicle.heading):
		target = minf(target, follow_speed(taxi - HOLD_BACK - vehicle.length * 0.5, 0.0))
	var others := target
	var taxi_side := player_side * vehicle.heading
	# A long vehicle needs more road to swing out.
	var room := ROOM + maxf(0.0, vehicle.length - 4.7) * 1.5
	var clear := (vehicle.width + 1.75) * 0.5 + 0.35
	if player_on_loop and taxi > 0.0 and taxi < 70.0 and absf(taxi_side - mine) < clear:
		var forward: Vector3 = sample(player_at).across.cross(Vector3.UP) * vehicle.heading
		var along := player.linear_velocity.dot(forward)
		var gap := taxi - (vehicle.length + 4.3) * 0.5
		target = minf(target, follow_speed(gap - (room - 2.8 if absf(along) < 1.0 and not vehicle.passing else 0.0), maxf(0.0, along)))
		vehicle.blocked = vehicle.blocked + delta if absf(along) < 1.0 and gap < room + 4.0 else 0.0
		var crawling := along > -1.0 and along < vehicle.cruise * 0.6 and gap < 16.0
		vehicle.impatience = vehicle.impatience + delta if crawling else 0.0
		if along < -3.0 and gap < 45.0 and vehicle.next_horn <= 0.0:
			honk(vehicle, 12.0) # The taxi is coming at them in their own lane.
		if vehicle.blocked > PATIENCE and not vehicle.passing and can_pass(vehicle, half):
			vehicle.passing = true
	else:
		vehicle.blocked = 0.0
		vehicle.impatience = 0.0
	if vehicle.passing:
		# Swing out while still behind, then go past at a crawl.
		var passed := taxi < -(vehicle.length + 4.3) * 0.5 - 1.5 or taxi > 40.0
		vehicle.turning = -1.0 if passed else 1.0
		vehicle.shift = clampf(vehicle.shift + vehicle.turning * vehicle.speed * delta / SWING, 0.0, 1.0)
		target = minf(minf(maxf(target, 1.4), 4.0), others)
		if absf(taxi_side - mine) < clear - 0.3 and absf(taxi) < (vehicle.length + 4.3) * 0.5 + 0.7:
			target = 0.0
		if passed and vehicle.shift == 0.0:
			vehicle.passing = false
			vehicle.turning = 0.0
	if vehicle.halted > 0.0:
		vehicle.halted -= delta
		target = 0.0
	vehicle.braking = target < vehicle.speed - 0.4 or (target < 0.2 and vehicle.speed < 0.3)
	vehicle.speed = move_toward(vehicle.speed, target, delta * (1.9 if target > vehicle.speed else 6.5))


func someone_passing(heading: int) -> bool:
	return vehicles.any(func(other: Vehicle) -> bool: return other.passing and other.heading != heading)


func can_pass(vehicle: Vehicle, half: float) -> bool:
	for other in vehicles:
		var gap := ahead(vehicle.at, other.at, vehicle.heading)
		if other == vehicle:
			continue
		if half < 6.0 and other.heading != vehicle.heading and gap > -10.0 and gap < 100.0:
			return false
		if other.heading == vehicle.heading and other.passing and absf(gap) < 40.0:
			return false
		if half >= 6.0 and other.heading == vehicle.heading and other.lane != vehicle.lane and gap > -22.0 and gap < 25.0:
			return false
	return half >= 6.0 or sample(vehicle.at).point.y < 0.3


func place(vehicle: Vehicle, delta: float) -> void:
	vehicle.at = fposmod(vehicle.at + vehicle.speed * vehicle.heading * delta / layout.spacing, layout.ring.size())
	var ahead_by: float = vehicle.front_axle * vehicle.heading / layout.spacing
	var behind_by: float = vehicle.rear_axle * vehicle.heading / layout.spacing
	# A long vehicle swings wide, because its tail will cut in.
	var bend := sample(vehicle.at + ahead_by)
	var base := vehicle.front_axle - vehicle.rear_axle
	var front: Vector3 = spot(vehicle, vehicle.at + ahead_by) - bend.across * clampf(bend.bend * base * base * 0.32, -0.9, 0.9)
	var rear := spot(vehicle, vehicle.at + behind_by)
	roll_along(vehicle, front, rear, delta)
	animate(vehicle, delta)


# The front axle keeps to its line and the rear axle rolls after it, so nothing
# slides sideways and a long bus cuts the corner as real ones do. The rear given
# here is only the place to start from, and its height.
func roll_along(vehicle: Vehicle, front: Vector3, rear: Vector3, delta: float) -> void:
	var base := vehicle.front_axle - vehicle.rear_axle
	var gap := vehicle.rear_at.distance_to(front)
	if delta == 0.0 or gap > base * 1.4 or gap < base * 0.6:
		vehicle.rear_at = rear
		vehicle.lean = 0.0
		vehicle.steer = 0.0
	var forward := (front - vehicle.rear_at).slide(Vector3.UP).normalized()
	vehicle.rear_at = Vector3(front.x - forward.x * base, rear.y, front.z - forward.z * base)
	if delta > 0.0 and vehicle.speed > 0.2:
		var moved := (front - vehicle.front_was).slide(Vector3.UP)
		if moved.length() > 0.004 and moved.length() < 2.0:
			var blend := 1.0 - exp(-14.0 * delta)
			vehicle.steer = lerp_angle(vehicle.steer, clampf(forward.signed_angle_to(moved, Vector3.UP), -0.7, 0.7), blend)
	vehicle.front_was = front
	# The body leans out of a bend by what the bend would throw at it.
	var pull := vehicle.speed * vehicle.speed * tan(vehicle.steer) / base
	vehicle.lean = lerpf(vehicle.lean, clampf(pull * LEAN, -0.045, 0.045), 1.0 - exp(-4.0 * delta))
	var nose := front - vehicle.rear_at
	var frame := Basis.looking_at(-nose, Vector3.UP) * Basis(Vector3.BACK, vehicle.lean)
	vehicle.body.global_transform = Transform3D(frame, front - nose.normalized() * vehicle.front_axle)


# Wheels, lamps and hazards.
func animate(vehicle: Vehicle, delta: float) -> void:
	vehicle.spin = fposmod(vehicle.spin + vehicle.speed * delta / vehicle.radius, TAU)
	for i in vehicle.wheels.size():
		var turn := Basis(Vector3.RIGHT, vehicle.spin)
		if vehicle.steers[i]:
			turn = Basis(Vector3.UP, vehicle.steer) * turn
		vehicle.wheels[i].basis = vehicle.frames[i].inverse() * turn * vehicle.frames[i] * vehicle.rests[i]
	var night: bool = world.weather.lamps_on
	# Brightness only: turning emission on or off rebuilds shaders and freezes a frame.
	vehicle.front.emission_energy_multiplier = vehicle.glare if night else 0.0
	vehicle.rear.emission_energy_multiplier = 3.2 if vehicle.braking else (0.8 if night else 0.0)
	vehicle.hazard = maxf(0.0, vehicle.hazard - delta)
	var blink := vehicle.hazard > 0.0 and fmod(vehicle.hazard, 0.8) > 0.4
	for lens: StandardMaterial3D in [vehicle.front, vehicle.rear]:
		lens.emission = AMBER if blink else (HEAD if lens == vehicle.front else TAIL)
		if vehicle.hazard > 0.0:
			lens.emission_energy_multiplier = 4.0 if blink else (0.8 if night else 0.0)


func rest(vehicle: Vehicle) -> void:
	vehicle.body.hide()
	vehicle.solid.set_deferred(&"disabled", true)
	vehicle.engine.stop()
	vehicle.horn.stop()
	idle.append(vehicle)


func wake(vehicle: Vehicle) -> void:
	idle.erase(vehicle)
	vehicle.shift = 0.0
	vehicle.turning = 0.0
	vehicle.passing = false
	vehicle.blocked = 0.0
	vehicle.hazard = 0.0
	vehicle.halted = 0.0
	vehicle.impatience = 0.0
	vehicle.beeps.clear()
	vehicle.corner_age = 99
	vehicle.rear_at = Vector3.INF
	vehicle.solid.set_deferred(&"disabled", false)
	vehicle.body.show()
	if DisplayServer.get_name() != "headless":
		vehicle.engine.play()


func recycle() -> void:
	for i in range(vehicles.size() - 1, -1, -1):
		var vehicle := vehicles[i]
		if vehicle.body.global_position.distance_to(player.global_position) > FAR + 25.0:
			vehicles.remove_at(i)
			rest(vehicle)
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
	# Two buses can't pass on the tight bends of the narrow road.
	var bus_out := vehicles.any(func(other: Vehicle) -> bool: return other.length > 7.0)
	var ready := idle.filter(func(other: Vehicle) -> bool: return other.length < 7.0 or not (bus_out and limit() < LIMIT))
	if ready.is_empty():
		return
	var vehicle: Vehicle = ready[rng.randi() % ready.size()]
	wake(vehicle)
	vehicle.at = at
	vehicle.heading = heading
	vehicle.lane = lane
	vehicle.speed = vehicle.cruise * 0.6
	vehicles.append(vehicle)
	place(vehicle, 0.0)
	vehicle.body.reset_physics_interpolation()


func build(roll := -1.0) -> Vehicle:
	var vehicle := Vehicle.new()
	if roll < 0.0:
		roll = rng.randf()
	var model: Node3D
	var look := {"wheels": "wheel_*", "front": "lamps_front", "rear": "lamps_rear"}
	if roll < 0.3:
		look = RICKSHAW
		model = adopt(RICKSHAW)
		vehicle.cruise = rng.randf_range(8.5, 10.5)
	elif roll < 0.42:
		look = BUSES[rng.randi() % BUSES.size()]
		model = adopt(look)
		vehicle.cruise = rng.randf_range(11.0, 13.0)
	elif roll < 0.6:
		look = SOURCED[rng.randi() % SOURCED.size()]
		model = adopt(look)
		vehicle.cruise = look.cruise * rng.randf_range(0.88, 1.05)
	else:
		var choice: Array = CARS[rng.randi() % CARS.size()]
		model = load(choice[0]).instantiate()
		vehicle.cruise = choice[1] * rng.randf_range(0.85, 1.05)
		dress(model, TINTS[rng.randi() % TINTS.size()])
	vehicle.body.sync_to_physics = false
	vehicle.body.add_child(model)
	var bounds := extent(model)
	vehicle.front = lamp(model, look.front, bounds, 1.0, HEAD)
	vehicle.rear = lamp(model, look.rear, bounds, -1.0, TAIL)
	vehicle.glare = vehicle.front.emission_energy_multiplier
	vehicle.length = bounds.size.z
	vehicle.width = minf(bounds.size.x, 2.4)
	# Models without separate wheels: about where axles usually are.
	vehicle.front_axle = bounds.size.z * 0.3
	vehicle.rear_axle = -bounds.size.z * 0.3
	Shade.add(vehicle.body, vehicle.width, vehicle.length)
	for part: Node3D in model.find_children(look.wheels if look.wheels else "no wheels", "Node3D", true, false):
		# Skip the meshes inside a wheel; turning their parent is enough.
		if vehicle.wheels.any(func(wheel: Node3D) -> bool: return wheel.is_ancestor_of(part)):
			continue
		var frame := pose_in(model, part.get_parent()).basis.orthonormalized()
		vehicle.wheels.append(part)
		vehicle.rests.append(frame.inverse() * straighten(frame * part.basis))
		vehicle.frames.append(frame)
		var hub := pose_in(model, part).origin
		vehicle.radius = maxf(0.2, hub.y)
		vehicle.steers.append(hub.z > 0.0)
		if hub.z > 0.0:
			vehicle.front_axle = hub.z
		else:
			vehicle.rear_axle = hub.z
	for part: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
		if not part is Label3D:
			part.visibility_range_end = FAR + 20.0
	var shape := CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = Vector3(vehicle.width * 0.94, bounds.size.y - 0.15, vehicle.length)
	shape.shape = solid
	shape.position = Vector3(0, bounds.size.y * 0.5 + 0.08, 0)
	vehicle.body.add_child(shape)
	vehicle.solid = shape
	# Bigger vehicles sound deeper.
	var size := clampf(inverse_lerp(2.6, 9.0, vehicle.length), 0.0, 1.0)
	vehicle.voice = lerpf(1.35, 0.72, size) * rng.randf_range(0.93, 1.07)
	var recording: AudioStreamWAV = ENGINES[2 if size > 0.6 else (0 if size < 0.1 else rng.randi() % 3)]
	recording.loop_mode = AudioStreamWAV.LOOP_FORWARD
	recording.loop_end = roundi(recording.get_length() * recording.mix_rate)
	for player_node: AudioStreamPlayer3D in [vehicle.engine, vehicle.horn]:
		player_node.max_distance = 55.0 if player_node == vehicle.engine else 110.0
		player_node.unit_size = 4.0 if player_node == vehicle.engine else 9.0
		player_node.position = Vector3(0, 0.7, vehicle.length * 0.35)
		vehicle.body.add_child(player_node)
	vehicle.engine.stream = recording
	vehicle.engine.volume_db = -11.0
	vehicle.horn.stream = HORN
	vehicle.horn.volume_db = -7.0
	return vehicle


# Some models are posed with the front wheels turned. Point every axle sideways.
func straighten(basis: Basis) -> Basis:
	var axle := basis.x.normalized()
	for side: Vector3 in [basis.y.normalized(), basis.z.normalized()]:
		if absf(side.x) > absf(axle.x):
			axle = side
	axle *= signf(axle.x)
	return Basis(Vector3.UP, atan2(axle.z, axle.x)) * basis


func pose_in(model: Node3D, node: Node) -> Transform3D:
	var pose := model.transform
	var chain: Array[Node3D] = []
	while node != model and node is Node3D:
		chain.push_front(node)
		node = node.get_parent()
	for link in chain:
		pose = pose * link.transform
	return pose


func extent(model: Node3D) -> AABB:
	var bounds := AABB()
	var first := true
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var box := pose_in(model, part) * part.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	return bounds


# Any model, turned to face +Z and set down centred on the road.
func adopt(look: Dictionary) -> Node3D:
	var model := load("res://assets/vehicles/traffic/%s.glb" % look.file).instantiate() as Node3D
	model.transform = Transform3D(Basis(Vector3.UP, look.turn).scaled(Vector3.ONE * float(look.scale)), Vector3.ZERO)
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var skin := part.mesh.surface_get_material(i) as BaseMaterial3D
			if skin != null and skin.resource_name == "Farmer_truck":
				# The whole truck is one see-through material, so its far side
				# showed through its near side.
				var solid := skin.duplicate() as BaseMaterial3D
				solid.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				solid.albedo_texture = preload("res://assets/vehicles/traffic/farm_truck_solid.png")
				part.set_surface_override_material(i, solid)
	var bounds := extent(model)
	var middle := bounds.get_center()
	model.position = -Vector3(middle.x, bounds.position.y, middle.z)
	return model


# The model's own lamps, or a pair of small lights where it has none.
func lamp(model: Node3D, pattern: String, bounds: AABB, end: float, tint: Color) -> StandardMaterial3D:
	var found: Array[Node] = []
	if pattern:
		found = model.find_children(pattern, "Node3D", true, false)
	if not found.is_empty():
		var lens: MeshInstance3D = found[0] if found[0] is MeshInstance3D else found[0].find_children("*", "MeshInstance3D", true, false)[0]
		return glow(lens, tint, 2.4 if end > 0.0 else 0.8)
	var light := StandardMaterial3D.new()
	light.albedo_color = Color(tint, 0.0)
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light.emission = tint
	light.emission_enabled = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.13
	var holder := Node3D.new()
	holder.transform = model.transform.affine_inverse()
	model.add_child(holder)
	for side: float in [-1.0, 1.0]:
		var spark := MeshInstance3D.new()
		spark.mesh = quad
		spark.material_override = light
		spark.position = Vector3(side * bounds.size.x * 0.33, 0.62, end * (bounds.size.z * 0.5 + 0.02))
		spark.rotation.y = 0.0 if end > 0.0 else PI
		holder.add_child(spark)
	return light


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


func glow(lens: MeshInstance3D, tint: Color, energy: float) -> StandardMaterial3D:
	var material := lens.get_active_material(0).duplicate() as StandardMaterial3D
	material.emission = tint
	material.emission_energy_multiplier = energy
	material.emission_enabled = true
	material.metallic = 0.0
	if material.albedo_texture:
		material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		material.emission_texture = material.albedo_texture
	lens.material_override = material
	return material
