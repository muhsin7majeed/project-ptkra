extends Node3D

# Rain around the camera and splashes on the road. The shaders do the moving.
const DROPS := 6500
const SPLASHES := 1100
const FALL := Vector3(1.4, -13.5, 0.5)
const EXPOSURE := 0.045

var car: RigidBody3D
var beam: SpotLight3D
var drops := ShaderMaterial.new()
var splashes := ShaderMaterial.new()
var fallen := Vector3.ZERO
var clock := 0.0
var box := Vector3(34, 15, 34)


func setup(owner_car: RigidBody3D) -> void:
	name = "Rain"
	car = owner_car
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	drops.shader = preload("res://scenes/world/rain_drops.gdshader")
	splashes.shader = preload("res://scenes/world/rain_splashes.gdshader")
	drops.set_shader_parameter("box", box)
	fit()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var spots: Array[Transform3D] = []
	for i in DROPS:
		spots.append(Transform3D(Basis(), Vector3(rng.randf(), rng.randf(), rng.randf()) * box))
	scatter("Drops", drops, spots)
	spots.resize(SPLASHES)
	scatter("Splashes", splashes, spots)
	hide()


# Keeps drops out of the cabin and finds the headlights, for each car.
func fit() -> void:
	beam = car.find_child("LeftBeam", true, false) as SpotLight3D
	var half := Vector3(0.9, 1.35, 2.2)
	var shape := car.get_node_or_null("ChassisCollision") as CollisionShape3D
	if shape and shape.shape is BoxShape3D:
		half = Vector3(shape.shape.size.x * 0.5 + 0.05, 1.42, shape.shape.size.z * 0.5)
	drops.set_shader_parameter("car_size", half)


func scatter(label: String, look: ShaderMaterial, spots: Array[Transform3D]) -> void:
	var quad := QuadMesh.new()
	quad.material = look
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = quad
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i])
	# The shader places everything, so the renderer must not cull it.
	many.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
	var view := MultiMeshInstance3D.new()
	view.name = label
	view.multimesh = many
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)


# Fewer drops on lower graphics settings.
func thin(share: float) -> void:
	for view: MultiMeshInstance3D in get_children():
		view.multimesh.visible_instance_count = roundi(view.multimesh.instance_count * share)


func pour(amount: float, daylight: float, flash: float) -> void:
	visible = amount > 0.0
	for look: ShaderMaterial in [drops, splashes]:
		look.set_shader_parameter("intensity", amount)
		look.set_shader_parameter("daylight", daylight)
		look.set_shader_parameter("lamps", 1.0 if beam and beam.visible else 0.0)
	drops.set_shader_parameter("flash", flash)


func _process(delta: float) -> void:
	if not visible or not is_inside_tree():
		return
	clock = fposmod(clock + delta, 9970.0 / 2.6)
	fallen = (fallen + FALL * delta).posmodv(box)
	var pose := car.get_global_transform_interpolated()
	drops.set_shader_parameter("fallen", fallen)
	drops.set_shader_parameter("streak", (FALL - car.linear_velocity * 0.75) * EXPOSURE)
	drops.set_shader_parameter("to_car", Projection(pose.affine_inverse()))
	splashes.set_shader_parameter("clock", clock)
	splashes.set_shader_parameter("car", Projection(pose))
