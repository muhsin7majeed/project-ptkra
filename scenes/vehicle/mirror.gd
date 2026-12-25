extends Node3D

# Centre rear-view mirror. It renders only from the driver's seat, every other
# frame, at low resolution and with a short view.
const GLASS := Vector2(0.21, 0.052)
const PIXELS := Vector2i(384, 96)

var view := SubViewport.new()
var eye := Camera3D.new()
var active := false
var tick := 0


func _ready() -> void:
	view.size = PIXELS
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.positional_shadow_atlas_size = 0
	add_child(view)
	eye.fov = 17.0
	eye.far = 140.0
	eye.near = 0.4
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	view.add_child(eye)
	var frame := MeshInstance3D.new()
	var shell := BoxMesh.new()
	shell.size = Vector3(GLASS.x + 0.022, GLASS.y + 0.018, 0.02)
	frame.mesh = shell
	frame.position.z = 0.012
	var plastic := StandardMaterial3D.new()
	plastic.albedo_color = Color("1d2023")
	frame.material_override = plastic
	add_child(frame)
	var glass := MeshInstance3D.new()
	var pane := QuadMesh.new()
	pane.size = GLASS
	glass.mesh = pane
	# The quad faces +Z, so turn it toward the driver behind it.
	glass.rotation.y = PI
	var reflection := StandardMaterial3D.new()
	reflection.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	reflection.albedo_texture = view.get_texture()
	reflection.uv1_scale = Vector3(-1, 1, 1)
	reflection.uv1_offset = Vector3(1, 0, 0)
	glass.material_override = reflection
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)


func set_active(shown: bool) -> void:
	active = shown
	tick = 0


func _process(_delta: float) -> void:
	if not active:
		return
	tick += 1
	if tick % 2 == 0:
		return
	var car := get_parent_node_3d()
	while not car is RigidBody3D:
		car = car.get_parent_node_3d()
	var pose := car.get_global_transform_interpolated()
	# Above the boot, looking straight back, so seats and pillars never block it.
	var back: float = car.get_node("ChassisCollision").shape.size.z * 0.5
	eye.global_transform = pose * Transform3D(Basis(Vector3.RIGHT, -0.035), Vector3(0, 1.25, -back - 0.1))
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
