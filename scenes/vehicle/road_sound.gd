extends Node3D

# What the tyres tell the driver: the road's roar growing with speed, loose stones,
# a squeal once a tyre really slides, and every hole at the wheel that found it.
const FOLDER := "res://assets/audio/car/%s.ogg"
const Mix := preload("res://scenes/career/sound_mix.gd")

var car: RigidBody3D
var camera: Camera3D
var roar := AudioStreamPlayer.new()
var gravel := AudioStreamPlayer.new()
var squeal := AudioStreamPlayer.new()
var tyres: Array[AudioStream] = []
var bodies: Array[AudioStream] = []
var voices: Array[AudioStreamPlayer3D] = []
var was_deep := [0.0, 0.0, 0.0, 0.0]
var thumps := 0
var loudest := 0.0
var turn := 0


func setup(owner_car: RigidBody3D, view: Camera3D) -> void:
	name = "RoadSound"
	car = owner_car
	camera = view
	for i in range(1, 7):
		tyres.append(load(FOLDER % ("tyre_thump_%d" % i)))
	for i in range(1, 5):
		bodies.append(load(FOLDER % ("body_thump_%d" % i)))
	for item: Array in [[roar, "road_roar"], [gravel, "road_gravel"], [squeal, "squeal"]]:
		item[0].stream = load(FOLDER % item[1])
		(item[0].stream as AudioStreamOggVorbis).loop = true
		item[0].bus = &"Vehicles"
		item[0].volume_db = -80.0
		add_child(item[0])
	for i in 6:
		var voice := AudioStreamPlayer3D.new()
		voice.bus = &"Vehicles"
		voice.unit_size = 8.0
		voice.panning_strength = 1.4
		add_child(voice)
		voices.append(voice)


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var speed := car.linear_velocity.length()
	var down: float = car.grounded_wheels / 4.0
	var rough: float = float(car.loose_wheels) / maxi(1, car.grounded_wheels) if down > 0.0 else 0.0
	var inside := 2.5 if camera.cockpit else 0.0
	ease_to(roar, Mix.at("road") - 37.0 + 15.0 * smoothstep(4.0, 36.0, speed) + inside, speed > 2.0 and down > 0.0, delta)
	roar.pitch_scale = 0.75 + 0.45 * smoothstep(3.0, 36.0, speed)
	ease_to(gravel, Mix.at("gravel") + gravel_level(speed, rough), rough > 0.0 and speed > 0.8, delta)
	gravel.pitch_scale = 0.7 + 0.45 * smoothstep(1.0, 20.0, speed)
	var worst := 0.0
	for i in 4:
		if car.touching[i] != Vector3.INF and not car.loose[i]:
			worst = maxf(worst, car.slip[i])
	# From a murmur at the edge of grip to a full cry, lower as it gets worse.
	ease_to(squeal, Mix.at("squeal") + lerpf(-34.0, -13.0, smoothstep(2.0, 7.5, worst)), worst > 2.0, delta, 14.0)
	squeal.pitch_scale = lerpf(1.12, 0.88, smoothstep(2.0, 14.0, worst))


static func gravel_level(speed: float, rough: float) -> float:
	return -30.0 + 13.0 * smoothstep(1.0, 16.0, speed) + linear_to_db(maxf(rough, 0.01)) * 0.5


func ease_to(player: AudioStreamPlayer, wanted: float, wanting: bool, delta: float, pace := 6.0) -> void:
	player.volume_db = lerpf(player.volume_db, wanted if wanting else -80.0, 1.0 - exp(-(pace if wanting else 5.0) * delta))
	if wanting and not player.playing:
		player.volume_db = maxf(player.volume_db, -50.0)
		player.play(randf() * player.stream.get_length())
	elif not wanting and player.playing and player.volume_db < -62.0:
		player.stop()


# Each wheel has its own thump: the tyre hitting the edge, louder and sharper with
# speed, and the body's low answer when the hole is deep.
func _physics_process(_delta: float) -> void:
	var speed := car.linear_velocity.length()
	for i in 4:
		var deep: float = car.holes_were[i] if car.touching[i] != Vector3.INF else 0.0
		var fell: float = deep - was_deep[i]
		was_deep[i] = deep
		if fell > 0.02 and speed > 1.0:
			thump(i, clampf(fell / 0.1, 0.2, 1.0), speed)


func thump(wheel: int, depth: float, speed: float) -> void:
	thumps += 1
	var force := depth * smoothstep(0.5, 15.0, speed)
	loudest = maxf(loudest, force)
	if DisplayServer.get_name() == "headless":
		return
	var at: Vector3 = car.touching[wheel]
	play(tyres.pick_random(), at, lerpf(-20.0, 0.0, force), lerpf(0.75, 1.1, smoothstep(2.0, 20.0, speed)) * randf_range(0.93, 1.07))
	if force > 0.25:
		# Heavy cars answer lower.
		play(bodies.pick_random(), at, lerpf(-24.0, -7.0, force), clampf(1150.0 / car.mass, 0.65, 1.2) * randf_range(0.9, 1.1))


func play(sound: AudioStream, at: Vector3, volume: float, pitch: float) -> void:
	var voice := voices[turn]
	turn = (turn + 1) % voices.size()
	voice.stream = sound
	voice.global_position = at
	voice.volume_db = volume + Mix.at("potholes")
	voice.pitch_scale = pitch
	voice.play()
