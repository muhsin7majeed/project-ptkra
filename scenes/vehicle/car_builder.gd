extends RefCounted

# Builds any car in cars.gd from its model. Daniel Zhabotinsky's cars share one
# way of naming parts, so one builder fits them all.
const Cars := preload("res://scenes/career/cars.gd")
const Drive := preload("res://scenes/vehicle/quickstep_drive.gd")
const Cabin := preload("res://scenes/vehicle/car_cabin.gd")
const Lights := preload("res://scenes/vehicle/car_lights.gd")
const Plates := preload("res://scenes/vehicle/car_plates.gd")
const FLAT := 0.38

# choice: id, version, colour, plate, registered.
static func build(choice: Dictionary) -> RigidBody3D:
	var id: String = choice.get("id", Cars.FIRST)
	var spec: Dictionary = Cars.LIST[id]
	var version: Dictionary = Cars.VERSIONS[choice.get("version", 0)]
	var car := RigidBody3D.new()
	car.name = "Car"
	car.set_script(Drive)
	car.set_meta(&"choice", choice)
	car.mass = spec.mass
	car.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	car.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	car.can_sleep = false
	car.continuous_cd = true
	car.torque_scale = spec.torque * version.torque
	car.rough_road = spec.rough
	car.eased = true
	car.engine_id = id
	car.idle_rpm = spec.engine.idle
	car.red_rpm = spec.engine.red
	car.has_turbo = spec.engine.get("turbo", false)
	car.crackles = spec.engine.get("crackles", false)
	var model := (load("res://assets/vehicles/%s.glb" % spec.model) as PackedScene).instantiate() as Node3D
	model.name = "Model"
	model.rotation.y = -PI * 0.5
	car.add_child(model)
	var parts := find_parts(model)
	car.wheel_names = Array([parts.fl.name, parts.fr.name, parts.rl.name, parts.rr.name].map(func(label: StringName) -> String: return str(label)), TYPE_STRING, "", null)
	var body := bounds(car, model)
	car.center_of_mass = Vector3(0, 0.5, 0.04)
	var hull := CollisionShape3D.new()
	hull.name = "ChassisCollision"
	var shape := BoxShape3D.new()
	shape.size = Vector3(minf(body.size.x * 0.94, 1.8), 0.62, body.size.z * 0.96)
	hull.shape = shape
	hull.position = Vector3(0, 0.58, body.get_center().z)
	car.add_child(hull)
	repaint(model, Cars.COLOURS[choice.get("colour", spec.colour)])
	var eye := Cabin.new()
	eye.name = "DriverEye"
	eye.parts = parts
	eye.seat = spec.seat
	eye.mirror_at = spec.mirror
	eye.panel = spec.panel
	car.set_meta(&"tank", spec.tank)
	car.add_child(eye)
	var lights := Lights.new()
	lights.name = "Lights"
	lights.parts = parts
	lights.length = body.size.z
	car.add_child(lights)
	var horn := preload("res://scenes/vehicle/car_horn.gd").new()
	horn.name = "Horn"
	horn.id = id
	horn.position = Vector3(0, 0.6, body.size.z * 0.45)
	car.add_child(horn)
	var plates := Plates.new()
	plates.name = "Plates"
	plates.parts = parts
	plates.roof = body.end.y
	plates.front = body.end.z
	car.add_child(plates)
	return car


# Meshes by role. Glass over a lamp is not the lamp.
static func find_parts(model: Node3D) -> Dictionary:
	var parts := {"glass": []}
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var label := str(mesh.name).to_lower()
		if "glass_ucb" in label.replace("lights_and_glass", "") or "windshield" in label or "transperent" in label:
			parts.glass.append(mesh)
			continue
		for role: Array in [["steering", "steering"], ["interior", "interior"], ["blinkers", "blinkers"], ["headlights", "head"], ["reverse", "reverse"], ["brakelights", "tail"], ["_fl", "fl"], ["_fr", "fr"], ["_rl", "rl"], ["_rr", "rr"]]:
			if role[0].begins_with("_") and not ("stock" in label or "wheel_" in label):
				continue # "Bumper_Front" also contains "_fr".
			if role[0] in label and not "caliper" in label:
				if role[1] == "tail":
					parts.get_or_add("tail", []).append(mesh)
				elif not parts.has(role[1]):
					parts[role[1]] = mesh
				break
		if "numberplate" in label:
			parts["plate_rear" if "_rear" in label else "plate_front"] = mesh
	return parts


# The builder works outside the scene tree, so positions are added up by hand.
static func pose_in(car: Node3D, node: Node3D) -> Transform3D:
	var pose := node.transform
	var parent := node.get_parent()
	while parent != car and parent is Node3D:
		pose = parent.transform * pose
		parent = parent.get_parent()
	return pose


static func bounds(car: Node3D, within: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for mesh: MeshInstance3D in within.find_children("*", "MeshInstance3D", true, false):
		var box := pose_in(car, mesh) * mesh.get_aabb()
		result = box if first else result.merge(box)
		first = false
	return result


static func repaint(model: Node3D, colour: Color) -> void:
	var fresh := {}
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var old := mesh.mesh.surface_get_material(i) as BaseMaterial3D
			if old == null or not ("bodymat" in old.resource_name.to_lower() or old.resource_name.to_lower().ends_with("_body")):
				continue
			if not fresh.has(old):
				var paint := old.duplicate() as BaseMaterial3D
				paint.albedo_color = colour
				paint.albedo_texture = null
				# The sourced flakes are far too large at this distance.
				paint.metallic = 0.0
				paint.metallic_texture = null
				paint.roughness_texture = null
				paint.roughness = FLAT
				fresh[old] = paint
			mesh.set_surface_override_material(i, fresh[old])
