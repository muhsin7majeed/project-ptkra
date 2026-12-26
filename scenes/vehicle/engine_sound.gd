extends Node

# The player's engine, from loops of a real one held at many speeds, pulling and
# coasting. Neighbouring loops play in step with each other, cycle for cycle, so
# blending them sounds like one engine and not two. tools/engine_audio makes them.
const FOLDER := "res://assets/audio/engines/"
const SILENT := 0.0005

static var ladders := {}

var car: RigidBody3D
var camera: Camera3D
var ladder := {"on": [], "off": []} # Each loop: rpm, cycles, player, loudness.
var rpm := 850.0
var work := 0.0
var volume := 0.0
var cabin: AudioEffectLowPassFilter
var clock := 0.0
var last_load := 0.0
var last_gear := 1
var pops := 0
var until_pop := 0.0
var pop := AudioStreamPlayer.new()
var turbo := AudioStreamPlayer.new()
var shifter := AudioStreamPlayer.new()
var pop_sounds: Array[AudioStream] = []


# The engine has its own bus, so the cabin can muffle it alone.
static func bus() -> int:
	const Settings := preload("res://scenes/career/settings.gd")
	Settings.bus(&"Vehicles")
	var index: int = Settings.bus(&"Engine", &"Vehicles")
	if AudioServer.get_bus_effect_count(index) == 0:
		AudioServer.add_bus_effect(index, AudioEffectLowPassFilter.new())
	return index


func setup(owner_car: RigidBody3D, view: Camera3D) -> void:
	name = "EngineSound"
	car = owner_car
	camera = view
	cabin = AudioServer.get_bus_effect(bus(), 0)
	cabin.cutoff_hz = 20000.0
	for i in range(1, 7):
		pop_sounds.append(load_sound("res://assets/audio/car/pop_%d.ogg" % i))
	turbo.stream = load_sound("res://assets/audio/car/blow_off.ogg")
	shifter.stream = load_sound("res://assets/audio/car/gear_shift.ogg")
	for player in [pop, turbo, shifter]:
		player.bus = &"Engine"
		add_child(player)
	fit()
	if car.has_signal(&"refitted"):
		car.refitted.connect(fit)
	set_process(DisplayServer.get_name() != "headless")


static func load_sound(path: String) -> AudioStream:
	return ResourceLoader.load(path)


# Loads the ladder of the engine now in the car.
func fit() -> void:
	for side: String in ladder:
		for step: Dictionary in ladder[side]:
			step.player.queue_free()
		ladder[side] = []
	if ladders.is_empty():
		ladders = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "loops.json"))
	var known: Dictionary = ladders[car.engine_id]
	var idle := make_step(car.engine_id, "idle", known.idle[0])
	for side: String in ladder:
		ladder[side].append(idle)
		for entry: Array in known[side]:
			if entry[0] > known.idle[0][0] * 1.15:
				ladder[side].append(make_step(car.engine_id, side, entry))


func make_step(id: String, side: String, entry: Array) -> Dictionary:
	var player := AudioStreamPlayer.new()
	var sound := load_sound(FOLDER + "%s_%s_%d.wav" % [id, side, entry[0]]) as AudioStreamWAV
	sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sound.loop_begin = 0
	sound.loop_end = roundi(sound.get_length() * sound.mix_rate)
	player.stream = sound
	player.bus = &"Engine"
	player.volume_db = -80.0
	add_child(player)
	return {"rpm": float(entry[0]), "cycles": float(entry[1]), "player": player, "loud": 0.0}


func _process(delta: float) -> void:
	if not car.visible:
		hush()
		return
	clock += delta
	# An idling engine never holds quite still.
	var hunting := (sin(clock * 5.1) + sin(clock * 7.7 + 1.0)) * 7.0 * (1.0 - smoothstep(950.0, 1500.0, rpm))
	rpm = lerpf(rpm, car.shown_rpm() + hunting, 1.0 - exp(-22.0 * delta))
	work = lerpf(work, car.engine_load, 1.0 - exp(-(16.0 if car.engine_load > work else 9.0) * delta))
	var share := clampf((rpm - car.idle_rpm) / (car.red_rpm - car.idle_rpm), 0.0, 1.1)
	volume = loudness(share, work)
	blend(volume + preload("res://scenes/career/sound_mix.gd").at("engine"))
	accents(delta, share)
	# Inside, the bulkhead keeps the bite out and lets the deep notes in.
	cabin.cutoff_hz = lerpf(cabin.cutoff_hz, lerpf(900.0, 1900.0, work) if camera.cockpit else 20000.0, 1.0 - exp(-9.0 * delta))


# In decibels: quiet at idle, and mostly a matter of how hard it works.
static func loudness(share: float, effort: float) -> float:
	return -10.5 + 5.0 * sqrt(clampf(share, 0.0, 1.0)) + 6.5 * effort * (0.65 + 0.35 * share)


# Which loops sound now, and how loud each is.
func mix() -> Dictionary:
	var wanted := {}
	for side: String in ladder:
		var part := sqrt(clampf(work if side == "on" else 1.0 - work, 0.0, 1.0))
		var steps: Array = ladder[side]
		var k := 0
		while k < steps.size() - 2 and steps[k + 1].rpm < rpm:
			k += 1
		# Loops far apart hand over halfway, so neither is stretched too far.
		var low: float = steps[k].rpm
		var high: float = steps[k + 1].rpm
		var middle := sqrt(low * high)
		var across := clampf(inverse_lerp(maxf(low, middle * 0.86), minf(high, middle * 1.16), rpm), 0.0, 1.0)
		for pair: Array in [[steps[k], 1.0 - across], [steps[k + 1], across]]:
			# Idle is on both ladders and must not count twice.
			var other: float = wanted[pair[0].player][1] if wanted.has(pair[0].player) else 0.0
			wanted[pair[0].player] = [pair[0], sqrt(other * other + pow(part * pair[1], 2.0))]
	return wanted


func blend(level: float) -> void:
	var wanted := mix()
	var leader := {}
	for side: String in ladder:
		for step: Dictionary in ladder[side]:
			if step.player.playing and (leader.is_empty() or step.loud > leader.loud):
				leader = step
	AudioServer.lock()
	for side: String in ladder:
		for step: Dictionary in ladder[side]:
			var player: AudioStreamPlayer = step.player
			step.loud = wanted[player][1] if wanted.has(player) else 0.0
			if step.loud > SILENT:
				player.pitch_scale = clampf(rpm / step.rpm, 0.3, 3.0)
				player.volume_db = level + linear_to_db(step.loud)
				if not player.playing:
					player.play(in_step(step, leader))
			elif player.playing:
				player.stop()
	AudioServer.unlock()


# Where to start a loop so its cycles fall together with the one already playing.
func in_step(step: Dictionary, leader: Dictionary) -> float:
	if leader.is_empty() or not leader.player.playing:
		return 0.0
	# Two turns to a cycle.
	var cycles: float = leader.player.get_playback_position() * leader.rpm / 120.0
	return fmod(cycles, step.cycles) / (step.rpm / 120.0)


# The small things: a click of the lever, a sigh from the turbo, and a crackle
# when a sporty engine is lifted off at high revs.
func accents(delta: float, share: float) -> void:
	if car.target_gear != last_gear:
		last_gear = car.target_gear
		shifter.volume_db = (-22.0 if camera.cockpit else -34.0) + preload("res://scenes/career/sound_mix.gd").at("turbo and crackle")
		shifter.pitch_scale = randf_range(0.92, 1.1)
		shifter.play()
	var dropped: bool = last_load > 0.7 and work < 0.45
	if work > 0.7 or dropped:
		last_load = work
	if dropped:
		last_load = 0.0
		if car.has_turbo and share > 0.3 and not turbo.playing:
			turbo.volume_db = lerpf(-27.0, -19.0, share) + preload("res://scenes/career/sound_mix.gd").at("turbo and crackle")
			turbo.pitch_scale = randf_range(0.95, 1.12)
			turbo.play()
		if car.crackles and share > 0.55 and car.throttle < 0.3:
			pops = randi_range(2, 5)
			until_pop = randf_range(0.08, 0.2)
	if pops > 0:
		until_pop -= delta
		if until_pop <= 0.0:
			pops -= 1
			until_pop = randf_range(0.05, 0.19)
			pop.stream = pop_sounds.pick_random()
			pop.volume_db = randf_range(-17.0, -10.0) + preload("res://scenes/career/sound_mix.gd").at("turbo and crackle")
			pop.pitch_scale = randf_range(0.75, 1.1)
			pop.play()
		if car.throttle > 0.5:
			pops = 0


func hush() -> void:
	for side: String in ladder:
		for step: Dictionary in ladder[side]:
			step.player.stop()


func _exit_tree() -> void:
	hush()
