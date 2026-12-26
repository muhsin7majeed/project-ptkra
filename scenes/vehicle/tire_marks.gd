extends MultiMeshInstance3D

# What the tyres leave behind: black skids on asphalt when they slide, and brown
# tracks on earth and grass wherever they roll. The oldest marks make room for
# new ones, so the cost never grows.
const MOST := 1600
const STEP := 0.3 # Metres of travel for each piece.
const WIDTH := 0.19
const SLIDING := 1.7 # Metres a second before asphalt is marked.
const RUBBER := Color(0.03, 0.03, 0.035)
const EARTH := Color(0.2, 0.135, 0.08)

var car: RigidBody3D
var last: Array[Vector3] = [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]
var next := 0
var layout: RefCounted # The world's roads, to know asphalt from the red shoulder.
var near := -1 # The road sample the car is beside.
var laid := 0
var skids := 0
var squeal := AudioStreamPlayer3D.new()
var lever := AudioStreamPlayer.new()
var pulled := false


func setup(owner_car: RigidBody3D) -> void:
	name = "TireMarks"
	car = owner_car
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.roughness = 1.0
	look.metallic_specular = 0.0
	quad.material = look
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = MOST
	for i in MOST:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	multimesh.custom_aabb = AABB(Vector3.ONE * -9000.0, Vector3.ONE * 18000.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	squeal.stream = preload("res://assets/audio/car/squeal.ogg")
	(squeal.stream as AudioStreamOggVorbis).loop = true
	squeal.bus = &"Vehicles"
	squeal.unit_size = 7.0
	squeal.volume_db = -60.0
	add_child(squeal)
	lever.stream = preload("res://assets/audio/car/handbrake.ogg")
	lever.bus = &"Vehicles"
	lever.volume_db = -14.0
	add_child(lever)


func _physics_process(delta: float) -> void:
	var worst := 0.0
	follow_road()
	for i in 4:
		var here: Vector3 = car.touching[i]
		var sliding: float = car.slip[i]
		var earth: bool = car.loose[i] or here != Vector3.INF and on_shoulder(here)
		var dark := 0.0
		if here != Vector3.INF:
			if earth:
				dark = 0.4 + clampf(sliding * 0.12, 0.0, 0.35)
			else:
				dark = clampf((sliding - SLIDING) * 0.22, 0.0, 0.75)
				worst = maxf(worst, sliding)
		if dark <= 0.02 or here.distance_to(last[i]) > 3.0:
			last[i] = here
			continue
		var run := here - last[i]
		if run.length() < STEP:
			continue
		lay(last[i], here, Color(EARTH if earth else RUBBER, dark))
		if not earth:
			skids += 1
		last[i] = here
	cry(worst, delta)


# Keeps the nearest road sample by looking a few either side of the last one.
func follow_road() -> void:
	if layout == null:
		return
	var ring: PackedVector3Array = layout.ring
	var spot: Vector3 = car.global_position
	var span := 6
	if near < 0 or ring[near].distance_squared_to(spot) > 2500.0:
		if near >= 0 and Engine.get_physics_frames() % 30 != 0:
			return
		near = 0
		span = ring.size() / 2
	var best := near
	for step in range(-span, span + 1):
		var i := posmod(near + step, ring.size())
		if ring[i].distance_squared_to(spot) < ring[best].distance_squared_to(spot):
			best = i
	near = best


func on_shoulder(point: Vector3) -> bool:
	if layout == null or near < 0:
		return false
	var across: Vector3 = layout.lateral(layout.ring, near, true)
	var away := absf((point - layout.ring[near]).dot(across))
	return away > layout.paved[near] and away < layout.widths[near]


func lay(from: Vector3, to: Vector3, colour: Color) -> void:
	var run := to - from
	var side := Vector3.UP.cross(run).normalized() * WIDTH
	# A little longer than the step, so the pieces join.
	multimesh.set_instance_transform(next, Transform3D(Basis(side, run.cross(side).normalized(), run * 1.06), (from + to) * 0.5 + Vector3.UP * 0.018))
	multimesh.set_instance_color(next, colour)
	next = (next + 1) % MOST
	laid += 1


# Tyres cry on asphalt, in proportion to how fast they slide.
func cry(sliding: float, delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	squeal.global_position = car.global_position
	if (car.handbrake > 0.5) != pulled:
		pulled = not pulled
		if pulled:
			lever.play()
	var loud := smoothstep(2.2, 7.0, sliding)
	squeal.volume_db = lerpf(squeal.volume_db, linear_to_db(maxf(loud, 0.001)) - 11.0, 1.0 - exp(-14.0 * delta))
	squeal.pitch_scale = lerpf(0.86, 1.08, smoothstep(2.0, 12.0, sliding))
	if loud > 0.0 and not squeal.playing:
		squeal.play()
	elif squeal.playing and squeal.volume_db < -50.0:
		squeal.stop()
