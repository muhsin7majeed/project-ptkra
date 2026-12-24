extends "res://scenes/world/taxi_stops.gd"


const TILED := preload("res://assets/environment/thottappally/old_indian_village_house.glb")
const COTTAGE := preload("res://assets/environment/thottappally/indian_house_2_game_asset.glb")
const HOUSE := preload("res://assets/environment/thottappally/indian_house_gameasset.glb")
const BRICK := preload("res://assets/environment/thottappally/under_construction_indian_house.glb")
const KIOSK := preload("res://assets/environment/thottappally/indian_street_shop.glb")


var driveways: Array[MeshInstance3D] = []


func on_driveway(site: Vector3) -> bool:
	for path in driveways:
		var lot := path.get_parent() as Node3D
		if (path.transform * path.get_aabb()).grow(0.32).has_point(lot.transform.affine_inverse() * site):
			return true
	return false


func decorate(registration: Transform3D, pickup: Transform3D, ground_y: float, layout: RefCounted) -> void:
	var office := facing_bay(registration, -7.75, 0.6)
	office.position.y = ground_y
	build_office(office)
	var shop := facing_bay(pickup, -7.9, 1.0)
	shop.position.y = ground_y
	build_tea_shop(shop, "THOTTAPPALLY TEA")
	frontage(office, Color("887963"))
	frontage(shop, Color("917a62"))
	var tiled_material: BaseMaterial3D
	var lots := Node3D.new()
	lots.name = "CoastalLots"
	add_child(lots)
	for entry: Array in [
		[22, 14.0, COTTAGE], [29, 22.0, TILED], [42, -15.0, HOUSE],
		[49, -11.0, COTTAGE], [55, 13.0, BRICK], [61, 14.0, TILED],
		[70, -10.5, KIOSK], [76, 16.0, HOUSE], [86, -13.0, TILED],
		[92, -11.5, COTTAGE], [100, 12.0, KIOSK], [106, 16.0, BRICK],
		[122, 22.0, HOUSE], [133, 12.0, COTTAGE], [142, -13.0, TILED],
		[151, 27.0, COTTAGE], [158, 29.0, HOUSE], [172, -12.0, BRICK],
	]:
		var index: int = entry[0]
		var offset: float = entry[1]
		var across: Vector3 = layout.lateral(layout.ring, index, true)
		var lot := Node3D.new()
		lot.name = "Lot%d" % index
		lot.position = layout.ring[index] + across * offset
		lot.position.y = ground_y
		lot.basis = Basis.looking_at(across * signf(offset), Vector3.UP)
		lots.add_child(lot)
		var model := (entry[2] as PackedScene).instantiate() as Node3D
		lot.add_child(model)
		if entry[2] == KIOSK:
			model.scale = Vector3.ONE * 0.004
			model.position.y = 0.83
		elif entry[2] == COTTAGE:
			model.rotate_y(-PI / 2.0)
		else:
			model.rotate_y(PI)
		var bounds := AABB()
		for geometry: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if entry[2] == TILED:
				if tiled_material == null:
					tiled_material = geometry.get_active_material(0).duplicate()
					tiled_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
				geometry.set_surface_override_material(0, tiled_material)
			var local := lot.global_transform.affine_inverse() * geometry.global_transform
			bounds = bounds.merge(local * geometry.get_aabb())
		collision_box(lot, bounds.get_center(), bounds.size)
		var length: float = absf(offset) - layout.widths[index] - 1.0 - bounds.end.z
		if length > 0.0 and length < 12.0:
			var path := piece(lot, Color("a2957a"), Vector3(0, 0.006, bounds.end.z + length * 0.5), Vector3(2.2, 0.012, length))
			driveways.append(path)
			var gravel := path.material_override as StandardMaterial3D
			gravel.albedo_texture = preload("res://assets/environment/first_pickup/gravel_road_diff_1k.jpg")
			gravel.uv1_triplanar = true
			gravel.uv1_world_triplanar = true
			gravel.uv1_scale = Vector3.ONE * 0.4


func build_office(office: Node3D) -> void:
	office.name = "RegistrationOffice"
	var foundation := Color("89867b")
	var plaster := Color("ccc8ae")
	var blue := Color("426472")
	var trim := Color("90aab0")
	var glass := Color("263b40")
	piece(office, foundation, Vector3(0, 0.10, 0.25), Vector3(6.0, 0.20, 5.1))
	piece(office, plaster, Vector3(0, 1.42, -0.35), Vector3(5.6, 2.62, 3.9))
	piece(office, blue, Vector3(0, 0.45, 1.63), Vector3(5.58, 0.49, 0.08))
	piece(office, glass, Vector3(-1.43, 1.72, 1.64), Vector3(1.30, 0.88, 0.08))
	piece(office, trim, Vector3(-1.43, 1.23, 1.69), Vector3(1.47, 0.09, 0.18))
	piece(office, blue, Vector3(1.21, 1.22, 1.65), Vector3(0.95, 2.03, 0.10))
	piece(office, trim, Vector3(1.45, 1.13, 1.72), Vector3(0.14, 0.05, 0.08))
	piece(office, blue, Vector3(0, 2.82, -0.28), Vector3(6.02, 0.20, 4.15))
	piece(office, blue, Vector3(0, 2.49, 2.28), Vector3(5.95, 0.15, 1.60)).rotation_degrees.x = 5.0
	for x: float in [-2.65, 2.65]:
		piece(office, trim, Vector3(x, 1.33, 2.76), Vector3(0.09, 2.25, 0.09))
	board(office, "MOTOR VEHICLE OFFICE", Vector3(0, 2.98, 1.89), Vector2(4.12, 0.48), blue)
	collision_box(office, Vector3(0, 1.45, -0.35), Vector3(5.6, 2.75, 3.9))


func frontage(site: Node3D, tone: Color) -> void:
	var path := piece(site, tone, Vector3(0, 0.022, 2.35), Vector3(9.0, 0.045, 3.9))
	path.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var concrete := path.material_override as StandardMaterial3D
	concrete.albedo_texture = preload("res://assets/environment/first_pickup/concrete_floor_02_diff_1k.jpg")
	concrete.uv1_triplanar = true
	concrete.uv1_world_triplanar = true
	concrete.uv1_scale = Vector3.ONE * 0.45
	var foliage := preload("res://assets/environment/first_pickup/trop_shrub_05.obj")
	var leaves := StandardMaterial3D.new()
	leaves.albedo_texture = preload("res://assets/environment/first_pickup/trop_shrub_05.png")
	leaves.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaves.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leaves.alpha_scissor_threshold = 0.45
	for side: float in [-1.0, 1.0]:
		piece(site, Color("9c8e75"), Vector3(4.0 * side, 0.28, -0.5), Vector3(0.31, 0.56, 5.4))
		piece(site, Color("c1ab87"), Vector3(4.0 * side, 0.59, -0.5), Vector3(0.40, 0.09, 5.5))
		for i in 4:
			var plant := MeshInstance3D.new()
			plant.mesh = foliage
			plant.material_override = leaves
			plant.position = Vector3((4.76 + 0.16 * (i % 2)) * side, 0.12, 1.55 - 1.16 * i)
			plant.scale = Vector3.ONE * (0.006 + (i % 2) * 0.0014)
			plant.rotation.y = (i * 2.4 + side)
			site.add_child(plant)