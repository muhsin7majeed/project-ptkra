extends Node3D

# Impacts: sound, sparks and camera shake, mixed afresh for every hit. No damage.
signal struck(body: Node, strength: float)

const FOLDER := "res://assets/audio/car/%s_%d.ogg"
const QUIET := 1.4 # Change of speed in m/s that starts to register.
const HARD := 9.0
const PAUSE := 0.16

var car: RigidBody3D
var camera: Camera3D
var sounds := {"tap": [], "knock": [], "debris": []}
var recent := {}
var voices: Array[AudioStreamPlayer3D] = []
var bursts: Array[CPUParticles3D] = []
var before := Vector3.ZERO
var resting := 0.0
var since_bump := 0.0
var bumps := 0
var history: Array[Dictionary] = []
var total := 0
var jolts := 0.0 # Every pothole so far, by depth.


func setup(owner_car: RigidBody3D, view: Camera3D) -> void:
	car = owner_car
	camera = view
	car.contact_monitor = true
	car.max_contacts_reported = 6
	for kind: String in sounds:
		for i in range(1, (4 if kind == "tap" else 6) + 1):
			sounds[kind].append(load(FOLDER % [kind, i]))
	for i in 5:
		var voice := AudioStreamPlayer3D.new()
		voice.bus = &"Vehicles"
		voice.unit_size = 9.0
		voice.max_polyphony = 1
		add_child(voice)
		voices.append(voice)
	for i in 3:
		bursts.append(spark_burst())


func spark_burst() -> CPUParticles3D:
	var burst := CPUParticles3D.new()
	burst.emitting = false
	burst.one_shot = true
	burst.explosiveness = 0.95
	burst.local_coords = false
	burst.gravity = Vector3(0, -9.8, 0)
	burst.particle_flag_align_y = true
	var streak := QuadMesh.new()
	streak.size = Vector2(0.022, 0.2)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	streak.material = glow
	burst.mesh = streak
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.93, 0.66))
	fade.set_color(1, Color(1.0, 0.32, 0.05, 0.0))
	burst.color_ramp = fade
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(burst)
	return burst


func _physics_process(delta: float) -> void:
	resting = maxf(0.0, resting - delta)
	bump(delta)
	var state := PhysicsServer3D.body_get_direct_state(car.get_rid())
	var change := car.linear_velocity - before
	before = car.linear_velocity
	if state == null or resting > 0.0 or state.get_contact_count() == 0:
		return
	# Ignore the suspension landing on the road; only sideways and frontal blows count.
	var strength := change.slide(Vector3.UP).length()
	if strength < QUIET:
		return
	hit(state.get_contact_local_position(0), state.get_contact_local_normal(0), strength, state.get_contact_collider_object(0))


# A pothole gives a dull thump and a small shake, and isn't a crash.
func bump(delta: float) -> void:
	since_bump += delta
	var depth: float = car.jolt
	car.jolt = 0.0
	if depth < 0.25 or since_bump < 0.22:
		return
	since_bump = 0.0
	bumps += 1
	jolts += depth
	var used: Array[String] = []
	play(pick("knock", used), car.global_position, lerpf(-24.0, -12.0, depth), randf_range(0.42, 0.6))
	if camera and camera.has_method("shake"):
		camera.shake(0.16 + 0.2 * depth, randf_range(16.0, 24.0))


func hit(at: Vector3, normal: Vector3, strength: float, other: Object = null) -> void:
	resting = PAUSE
	var force := clampf(inverse_lerp(QUIET, HARD, strength), 0.0, 1.0)
	var used: Array[String] = []
	play(pick("tap" if force < 0.22 else "knock", used), at, lerpf(-9.0, 2.0, force), randf_range(0.86, 1.2) - 0.15 * force)
	if force > 0.3 or randf() < 0.25:
		play(pick("knock" if randf() < 0.5 else "tap", used), at, lerpf(-14.0, -3.0, force), randf_range(0.75, 1.35))
	if force > 0.5 or (force > 0.25 and randf() < 0.4):
		play(pick("debris", used), at, lerpf(-13.0, -3.0, force), randf_range(0.85, 1.2), randf_range(0.03, 0.14))
	var sparks := 0
	if force > 0.12 and randf() < 0.55 + force:
		sparks = roundi(lerpf(6.0, 46.0, force) * randf_range(0.5, 1.3))
		throw_sparks(at, normal, sparks, force)
	var shake := lerpf(0.12, 0.85, force) * randf_range(0.75, 1.2)
	if camera and camera.has_method("shake"):
		camera.shake(shake, randf_range(13.0, 27.0))
	history.append({"sounds": used, "sparks": sparks, "shake": shake})
	total += 1
	if history.size() > 24:
		history.pop_front()
	struck.emit(other as Node, strength)


# A random sound of this kind, avoiding the last few.
func pick(kind: String, used: Array[String]) -> AudioStream:
	var pool: Array = sounds[kind]
	var heard: Array = recent.get_or_add(kind, [])
	var fresh := range(pool.size()).filter(func(i: int) -> bool: return not i in heard)
	var choice: int = fresh.pick_random()
	heard.append(choice)
	if heard.size() > pool.size() / 2:
		heard.pop_front()
	used.append("%s%d" % [kind, choice])
	return pool[choice]


func play(sound: AudioStream, at: Vector3, volume: float, pitch: float, delay := 0.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if delay > 0.0:
		get_tree().create_timer(delay).timeout.connect(play.bind(sound, at, volume, pitch))
		return
	for voice in voices:
		if not voice.playing or voice == voices[-1]:
			voice.stream = sound
			voice.global_position = at
			voice.volume_db = volume
			voice.pitch_scale = pitch
			voice.play()
			return


func throw_sparks(at: Vector3, normal: Vector3, amount: int, force: float) -> void:
	var burst := bursts[0]
	bursts.push_back(bursts.pop_front())
	burst.global_position = at + Vector3.UP * randf_range(0.0, 0.25)
	burst.amount = maxi(1, amount)
	burst.lifetime = randf_range(0.28, 0.6)
	burst.direction = (normal + Vector3(randf_range(-0.5, 0.5), randf_range(0.2, 0.9), randf_range(-0.5, 0.5)) + car.linear_velocity * 0.03).normalized()
	burst.spread = randf_range(18.0, 62.0)
	burst.initial_velocity_min = lerpf(1.5, 4.0, force)
	burst.initial_velocity_max = lerpf(3.5, 11.0, force) * randf_range(0.8, 1.3)
	burst.scale_amount_min = 0.5
	burst.scale_amount_max = randf_range(0.9, 1.5)
	burst.restart()
	burst.emitting = true
