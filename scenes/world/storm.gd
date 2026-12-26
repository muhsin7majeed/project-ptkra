extends Node

# Lightning during the heavy part of a shower, with thunder that arrives later
# the further away it struck.
const THUNDER := "res://assets/audio/nature/thunder_%d.ogg"
const SOUND_SPEED := 340.0

# Players who dislike flashing light can turn it off and keep the thunder.
static var flashes := true

var weather: RefCounted
var rng := RandomNumberGenerator.new()
var until_strike := 6.0
var pulses: Array[Vector2] = [] # Start time and strength of each flicker.
var since := 10.0
var pending: Array[Dictionary] = []
var voices: Array[AudioStreamPlayer] = []
var claps: Array[AudioStream] = []
var strikes := 0


func setup(owner_weather: RefCounted) -> void:
	name = "Storm"
	weather = owner_weather
	rng.randomize()
	for i in range(1, 6):
		claps.append(load(THUNDER % i))
	for i in 3:
		var voice := AudioStreamPlayer.new()
		voice.bus = &"Nature"
		add_child(voice)
		voices.append(voice)


func _process(delta: float) -> void:
	since += delta
	if weather.shower > 0.7:
		until_strike -= delta
		if until_strike <= 0.0:
			until_strike = rng.randf_range(9.0, 26.0)
			strike(rng.randf_range(350.0, 2600.0))
	weather.flash = glow() if flashes else 0.0
	for i in range(pending.size() - 1, -1, -1):
		pending[i].wait -= delta
		if pending[i].wait <= 0.0:
			roll(pending[i].distance)
			pending.remove_at(i)


func strike(distance: float) -> void:
	strikes += 1
	since = 0.0
	var near := 1.0 - smoothstep(300.0, 2800.0, distance)
	# One bright stroke and one or two weaker flickers, never a rapid strobe.
	pulses = [Vector2(0.0, lerpf(0.35, 1.0, near))]
	var at := 0.0
	for i in rng.randi_range(1, 2):
		at += rng.randf_range(0.34, 0.5)
		pulses.append(Vector2(at, pulses[0].y * rng.randf_range(0.3, 0.6)))
	weather.sky.set_shader_parameter("bolt", Vector3(rng.randf_range(-PI, PI), rng.randf_range(0.0, 90.0), 1.0 if rng.randf() < 0.65 else 0.0))
	pending.append({"wait": distance / SOUND_SPEED, "distance": distance})


func glow() -> float:
	var light := 0.0
	for pulse in pulses:
		if since >= pulse.x:
			light = maxf(light, pulse.y * exp(-(since - pulse.x) * 9.0))
	return light if light > 0.01 else 0.0


func roll(distance: float) -> void:
	var near := 1.0 - smoothstep(300.0, 2800.0, distance)
	for voice in voices:
		if not voice.playing:
			voice.stream = claps[rng.randi() % claps.size()]
			voice.volume_db = lerpf(-15.0, -1.0, near) + preload("res://scenes/career/sound_mix.gd").at("thunder")
			voice.pitch_scale = lerpf(0.72, 1.0, near) * rng.randf_range(0.94, 1.05)
			voice.play()
			return


func _exit_tree() -> void:
	for voice in voices:
		voice.stop()
