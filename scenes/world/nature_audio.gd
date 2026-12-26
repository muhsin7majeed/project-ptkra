extends Node

# Birds by day, insects by night, wind, water, rain and rough ground. Everything
# goes through the Nature bus, which is muffled inside the car.
const FOLDER := "res://assets/audio/nature/%s.ogg"
const Settings := preload("res://scenes/career/settings.gd")
const Mix := preload("res://scenes/career/sound_mix.gd")
const NAMES := {"stream": "river", "rain_roof": "rain on roof", "rough_road": "road"}
const LOOPS := ["birds", "insects", "wind", "stream", "rain", "rain_roof", "rough_road"]

var world: Node3D
var car: RigidBody3D
var camera: Camera3D
var players := {}
var levels := {}
var muffle: AudioEffectLowPassFilter
var water_near := 0.0
var until_look := 0.0


static func bus() -> int:
	Settings.bus(&"World")
	var index: int = Settings.bus(&"Nature", &"World")
	if AudioServer.get_bus_effect_count(index) == 0:
		AudioServer.add_bus_effect(index, AudioEffectLowPassFilter.new())
	return index


func setup(owner_world: Node3D) -> void:
	name = "Nature"
	world = owner_world
	car = world.get_node("Car")
	camera = world.get_node("Camera")
	muffle = AudioServer.get_bus_effect(bus(), 0)
	for label: String in LOOPS:
		var player := AudioStreamPlayer.new()
		player.name = label.to_pascal_case()
		player.stream = load(FOLDER % label)
		(player.stream as AudioStreamOggVorbis).loop = true
		player.bus = &"Nature" if not label in ["rain_roof", "rough_road"] else &"World"
		player.volume_db = -80.0
		add_child(player)
		players[label] = player
		levels[label] = 0.0
		if DisplayServer.get_name() != "headless":
			player.play(randf() * player.stream.get_length())


# Loudness of each loop from 0 to 1, before its own mixing level.
func targets() -> Dictionary:
	var weather = world.weather
	var speed := car.linear_velocity.length()
	var inside: bool = camera.cockpit
	var shower: float = weather.shower
	var day: float = weather.daylight
	# Trees are full of sound when the car is quiet; at speed the wind wins.
	var calm := 1.0 - 0.75 * smoothstep(3.0, 20.0, speed)
	var rough := 0.0
	if car.grounded_wheels > 0:
		rough = float(car.loose_wheels) / car.grounded_wheels
	return {
		"birds": day * (1.0 - shower) * (1.0 - 0.5 * weather.cloud) * calm,
		"insects": (1.0 - day) * (1.0 - 0.7 * shower) * calm,
		"wind": clampf(0.1 + 0.25 * weather.cloud + 0.9 * smoothstep(8.0, 38.0, speed), 0.0, 1.0),
		"stream": water_near * (0.5 + 0.5 * calm),
		"rain": shower,
		"rain_roof": shower * (1.0 if inside else 0.12),
		# Dry asphalt stays quiet: a constant tyre hiss was tiring.
		"rough_road": (rough if car.engine_id == "" else 0.0) * 1.0 + weather.wet * 0.22 * smoothstep(1.5, 16.0, speed),
	}


const MIX := {"birds": -15.0, "insects": -18.0, "wind": -21.0, "stream": -10.0, "rain": -7.0, "rain_roof": -14.0, "rough_road": -13.0}


func _process(delta: float) -> void:
	until_look -= delta
	if until_look <= 0.0:
		until_look = 0.4
		water_near = nearness_to_water()
	var blend := 1.0 - exp(-2.5 * delta)
	var quick := 1.0 - exp(-9.0 * delta)
	var wanted := targets()
	for label: String in LOOPS:
		levels[label] = lerpf(levels[label], wanted[label], quick if label == "rough_road" else blend)
		players[label].volume_db = MIX[label] + Mix.at(NAMES.get(label, label)) + linear_to_db(maxf(levels[label], 0.0001))
	players["rough_road"].pitch_scale = 0.8 + 0.5 * smoothstep(2.0, 25.0, car.linear_velocity.length())
	muffle.cutoff_hz = lerpf(muffle.cutoff_hz, 2600.0 if camera.cockpit else 18000.0, quick)


func nearness_to_water() -> float:
	var here := Vector2(car.global_position.x, car.global_position.z)
	for reach: float in [6.0, 14.0, 24.0, 38.0]:
		for turn in 8:
			if world.layout.in_deep_water(here + Vector2.from_angle(turn * TAU / 8.0) * reach):
				return 1.0 - reach / 50.0
	return 0.0


func _exit_tree() -> void:
	for player: AudioStreamPlayer in players.values():
		player.stop()
