extends Node3D

# A few slow vehicles on the small streets. Each follows a route of joined lanes
# and stops at the end of it, like someone arriving home.
const LIMIT := 4
const POOL := 6
const NEAR := 70.0
const FAR := 190.0
const SIDE := 0.8 # Metres left of the middle.
const LONGEST := 90 # Samples in one trip.

var world: Node3D
var layout: RefCounted
var player: RigidBody3D
var fleet: Node3D # The main traffic, which knows how to build vehicles.
var active: Array[Dictionary] = []
var idle: Array = []
var corners := {}
var rng := RandomNumberGenerator.new()
var until_spawn := 0.0


func setup(owner_world: Node3D, main_traffic: Node3D) -> void:
	world = owner_world
	layout = world.layout
	player = world.get_node("Car")
	fleet = main_traffic
	if fleet.fixed_seed != 0:
		rng.seed = fleet.fixed_seed
	else:
		rng.randomize()
	for i in layout.lanes.size():
		for end in 2:
			var key := corner(i, end)
			corners.get_or_add(key, []).append(Vector2i(i, end))
	for i in POOL:
		var vehicle = fleet.build([0.1, 0.8, 0.1, 0.9, 0.75, 0.1][i])
		vehicle.cruise = rng.randf_range(5.0, 7.0)
		add_child(vehicle.body)
		rest(vehicle)
	if world.has_node("Crash"):
		world.get_node("Crash").struck.connect(was_hit)


func corner(lane: int, end: int) -> Vector2i:
	var points: PackedVector3Array = layout.lanes[lane].points
	var tip := points[0] if end == 0 else points[-1]
	return Vector2i(roundi(tip.x), roundi(tip.z))


func rest(vehicle: Object) -> void:
	vehicle.body.hide()
	vehicle.solid.set_deferred(&"disabled", true)
	vehicle.engine.stop()
	idle.append(vehicle)


# Joins lanes end to end until the trip is long enough or the street ends.
func plan_route() -> PackedVector3Array:
	var lane: int = rng.randi() % layout.lanes.size()
	var end := rng.randi() % 2
	var route := PackedVector3Array()
	var used := {}
	while not used.has(lane):
		used[lane] = true
		var points: PackedVector3Array = layout.lanes[lane].points.duplicate()
		if end == 1:
			points.reverse()
		route.append_array(points if route.is_empty() else points.slice(1))
		if route.size() > LONGEST or layout.lanes[lane].joins[1 - end] >= 0:
			break
		var ways: Array = corners[corner(lane, 1 - end)].filter(func(way: Vector2i) -> bool: return not used.has(way.x))
		if ways.is_empty():
			break
		var next: Vector2i = ways[rng.randi() % ways.size()]
		lane = next.x
		end = next.y
	return ease_corners(route)


# Streets meet at sharp corners. A driver rounds them off.
static func ease_corners(route: PackedVector3Array) -> PackedVector3Array:
	for turn in 3:
		var before := route.duplicate()
		for i in range(1, route.size() - 1):
			route[i] = before[i] * 0.5 + (before[i - 1] + before[i + 1]) * 0.25
	return route


func _physics_process(delta: float) -> void:
	until_spawn -= delta
	if until_spawn <= 0.0:
		until_spawn = 0.5
		refill()
	for trip in active:
		drive(trip, delta)


func refill() -> void:
	for i in range(active.size() - 1, -1, -1):
		if active[i].vehicle.body.global_position.distance_to(player.global_position) > FAR + 30.0:
			rest(active[i].vehicle)
			active.remove_at(i)
	if active.size() >= LIMIT or idle.is_empty():
		return
	var route := plan_route()
	if route.size() < 24:
		return
	var away := route[4].distance_to(player.global_position)
	if away < NEAR or away > FAR:
		return
	for trip in active:
		for k in range(0, route.size(), 6):
			# Two vehicles can't pass on these streets, so routes never share one.
			if trip.route[trip.route.size() / 2].distance_to(route[k]) < 60.0:
				return
	var vehicle: Object = idle.pop_at(rng.randi() % idle.size())
	vehicle.hazard = 0.0
	vehicle.halted = 0.0
	vehicle.blocked = 0.0
	vehicle.speed = 0.0
	vehicle.solid.set_deferred(&"disabled", false)
	vehicle.body.show()
	if DisplayServer.get_name() != "headless":
		vehicle.engine.play()
	active.append({"vehicle": vehicle, "route": route, "at": 4.0})
	place(active[-1], 0.0)
	vehicle.body.reset_physics_interpolation()


func spot(route: PackedVector3Array, at: float) -> Vector3:
	at = clampf(at, 0.0, route.size() - 1.001)
	var i := floori(at)
	var before := route[maxi(i - 1, 0)]
	var after := route[mini(i + 2, route.size() - 1)]
	var share := at - i
	var here := route[i].cubic_interpolate(route[i + 1], before, after, share)
	# The direction changes evenly too, or the offset to the left would jump.
	var way := (route[i + 1] - before).lerp(after - route[i], share).slide(Vector3.UP).normalized()
	return here + Vector3.UP.cross(way) * SIDE


func drive(trip: Dictionary, delta: float) -> void:
	var vehicle: Object = trip.vehicle
	var route: PackedVector3Array = trip.route
	var at: float = trip.at
	var target: float = vehicle.cruise
	for reach: float in [1.0, 3.0, 5.0]:
		var a := spot(route, at + reach)
		var b := spot(route, at + reach + 1.5)
		var c := spot(route, at + reach + 3.0)
		if a.distance_to(b) > 0.3 and b.distance_to(c) > 0.3:
			target = minf(target, maxf(1.8, 7.0 - (b - a).angle_to(c - b) * 9.0))
	var left := (route.size() - 3.0 - at) * 2.2
	target = minf(target, sqrt(maxf(0.0, 2.0 * 1.6 * left)))
	# Stop for the player, wherever they are on the way ahead.
	var ahead: Vector3 = vehicle.body.global_transform.affine_inverse() * player.global_position
	var gap: float = ahead.z - vehicle.length * 0.5 - 2.3
	var in_way: bool = ahead.z > 0.0 and absf(ahead.x) < vehicle.width * 0.5 + 1.05 and absf(ahead.y) < 2.0
	if in_way and gap < 22.0:
		target = minf(target, sqrt(maxf(0.0, 2.0 * 3.0 * (gap - 1.6))))
	vehicle.blocked = vehicle.blocked + delta if in_way and gap < 4.0 else 0.0
	if vehicle.halted > 0.0:
		vehicle.halted -= delta
		target = 0.0
	vehicle.braking = target < vehicle.speed - 0.4
	vehicle.speed = move_toward(vehicle.speed, target, delta * (1.5 if target > vehicle.speed else 6.0))
	place(trip, delta)
	fleet.sound(vehicle, delta)


func place(trip: Dictionary, delta: float) -> void:
	var vehicle: Object = trip.vehicle
	trip.at = minf(trip.at + vehicle.speed * delta / 2.2, trip.route.size() - 2.0)
	var front := spot(trip.route, trip.at + vehicle.front_axle / 2.2)
	var rear := spot(trip.route, trip.at + vehicle.rear_axle / 2.2)
	front.y += layout.hump_lift(front)
	rear.y += layout.hump_lift(rear)
	fleet.roll_along(vehicle, front, rear, delta)
	fleet.animate(vehicle, delta)


func was_hit(body: Node, strength: float) -> void:
	for trip in active:
		if trip.vehicle.body == body:
			fleet.react(trip.vehicle, strength)
