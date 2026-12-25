extends RefCounted

# A soft dark patch under a car. Low sun and overcast light leave the ground
# below it bright, which makes cars look as if they float.
static var look: ShaderMaterial


static func add(body: Node3D, width: float, length: float) -> void:
	if look == null:
		look = ShaderMaterial.new()
		look.shader = preload("res://scenes/vehicle/contact_shadow.gdshader")
	var patch := MeshInstance3D.new()
	patch.name = "ContactShadow"
	var plane := PlaneMesh.new()
	plane.size = Vector2(width * 1.22, length * 1.1)
	patch.mesh = plane
	patch.material_override = look
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.position.y = 0.035
	patch.visibility_range_end = 90.0
	body.add_child(patch)
