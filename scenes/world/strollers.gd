extends Node3D

# People walking up and down the footpaths outside the shops. They only move
# and show near the car, and wait when it comes close.
const FOLDER := "res://assets/characters/people/%s.glb"
const LOOKS := [
	{"file": "man_old", "scale": 0.93, "clip": &"Scene", "pace": 1.28},
	{"file": "man_casual", "scale": 0.51, "clip": &"walking", "pace": 1.15},
	{"file": "man_beard", "scale": 0.156, "clip": &"walk", "pace": 1.3},
]
const REACH := 85.0
const LONGEST := 13 # Ring samples in one beat.

var car: Node3D
var walkers: Array[Dictionary] = []


func setup(world: Node3D) -> void:
	name = "Strollers"
	car = world.get_node("Car")
	var layout: RefCounted = world.layout
	var roadside: Node3D = world.get_node("Roadside")
	var rng := RandomNumberGenerator.new()
	rng.seed = 902
	for town: Dictionary in roadside.TOWNS:
		for side: float in ([1.0, -1.0] if town.side == 0 else [float(town.side)]):
			var beat := PackedVector3Array()
			for i in range(town.from, town.to + 2):
				var spot: Vector3 = layout.ring[i] + layout.lateral(layout.ring, i, true) * side * (roadside.road_edge(i, side) + 1.35)
				var blocked: bool = i > town.to or roadside.leaves_loop(i, 4.0) or roadside.scooter_near(spot) or world.near_fare_stop(i)
				if blocked or beat.size() >= LONGEST:
					if beat.size() >= 6 and rng.randf() < 0.75:
						add_walker(beat, rng)
					beat = PackedVector3Array()
				if not blocked:
					beat.append(Vector3(spot.x, layout.ring[i].y + 0.05, spot.z))


func add_walker(beat: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	var look: Dictionary = LOOKS[rng.randi() % LOOKS.size()]
	var body := Node3D.new()
	add_child(body)
	var model := (load(FOLDER % look.file) as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * float(look.scale)
	body.add_child(model)
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_end = REACH
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var clip := player.get_animation(look.clip)
	clip.loop_mode = Animation.LOOP_LINEAR
	hold_in_place(clip)
	player.play(look.clip)
	player.seek(rng.randf() * clip.length, true)
	var walker := {"body": body, "player": player, "beat": beat, "at": rng.randf_range(0.0, beat.size() - 1.0), "way": 1.0 if rng.randf() < 0.5 else -1.0, "pace": look.pace}
	walkers.append(walker)
	step(walker, 0.0, true)


# One clip carries the whole body forward. Take that out, or he'd walk twice.
static func hold_in_place(clip: Animation) -> void:
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_POSITION_3D or not "Hips" in str(clip.track_get_path(track)):
			continue
		var last := clip.track_get_key_count(track) - 1
		if last < 1:
			continue
		var first: Vector3 = clip.track_get_key_value(track, 0)
		var drift: Vector3 = clip.track_get_key_value(track, last) - first
		if drift.length() < 0.5 * first.length():
			continue
		for key in last + 1:
			var part := clip.track_get_key_time(track, key) / clip.length
			clip.track_set_key_value(track, key, clip.track_get_key_value(track, key) - drift * part)


func _process(delta: float) -> void:
	for walker in walkers:
		var away: float = walker.body.global_position.distance_to(car.global_position)
		walker.body.visible = away < REACH + 5.0
		walker.player.active = away < REACH
		if away < REACH:
			step(walker, 0.0 if away < 3.6 else delta, false)


func step(walker: Dictionary, delta: float, place: bool) -> void:
	walker.player.speed_scale = 0.0 if delta == 0.0 and not place else 1.0
	var beat: PackedVector3Array = walker.beat
	walker.at += walker.way * walker.pace * delta / 2.2
	if walker.at <= 0.0 or walker.at >= beat.size() - 1.0:
		walker.at = clampf(walker.at, 0.0, beat.size() - 1.0)
		walker.way = 1.0 if walker.at <= 0.0 else -1.0
	var i := mini(floori(walker.at), beat.size() - 2)
	var body: Node3D = walker.body
	body.position = beat[i].lerp(beat[i + 1], walker.at - i)
	var ahead: Vector3 = (beat[i + 1] - beat[i]) * walker.way
	var facing := atan2(ahead.x, ahead.z)
	body.rotation.y = facing if place else lerp_angle(body.rotation.y, facing, minf(1.0, delta * 5.0))
