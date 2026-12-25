extends "res://scenes/world/taxi_stops.gd"


const TILED := preload("res://assets/environment/thottappally/old_indian_village_house.glb")
const COTTAGE := preload("res://assets/environment/thottappally/indian_house_2_game_asset.glb")
const HOUSE := preload("res://assets/environment/thottappally/indian_house_gameasset.glb")
const BRICK := preload("res://assets/environment/thottappally/under_construction_indian_house.glb")
const KIOSK := preload("res://assets/environment/thottappally/indian_street_shop.glb")


var driveways: Array[MeshInstance3D] = []
var garden_shrubs: Array[Transform3D] = []


func on_driveway(site: Vector3) -> bool:
	for path in driveways:
		var lot := path.get_parent() as Node3D
		if lot.position.distance_squared_to(site) > 1600.0:
			continue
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
	build_lots(layout, ground_y, [
		[22, 14.0, COTTAGE], [29, 22.0, TILED], [42, -15.0, HOUSE],
		[49, -11.0, COTTAGE], [55, 13.0, BRICK], [61, 14.0, TILED],
		[70, -10.5, KIOSK], [76, 16.0, HOUSE], [86, -13.0, TILED],
		[92, -11.5, COTTAGE], [100, 12.0, KIOSK], [106, 16.0, BRICK],
		[122, 22.0, HOUSE], [133, 12.0, COTTAGE], [142, -13.0, TILED],
		[151, 27.0, COTTAGE], [158, 29.0, HOUSE], [172, -12.0, BRICK],
		[186, 15.5, HOUSE], [194, -12.0, COTTAGE], [199, 13.0, TILED],
		[206, 9.0, KIOSK], [210, -17.0, HOUSE], [218, 11.0, COTTAGE],
		[235, -14.0, TILED], [243, 15.5, BRICK], [251, -12.5, COTTAGE],
		[270, 18.5, HOUSE], [277, 12.5, COTTAGE], [281, -13.5, TILED],
		[290, -10.0, KIOSK], [298, 15.0, HOUSE], [308, -14.5, BRICK],
		[322, 13.5, TILED],
		[405, -9.0, KIOSK], [407, 15.5, BRICK],
		[417, 14.5, COTTAGE], [424, -13.0, TILED], [432, 16.0, HOUSE],
		[448, -11.5, COTTAGE], [457, 14.0, TILED],
	])


func build_lots(layout: RefCounted, ground_y: float, entries: Array, inland := false, group := "") -> void:
	var tiled_material: BaseMaterial3D
	var lots := Node3D.new()
	lots.name = group if group else ("Lots" if inland else "CoastalLots")
	add_child(lots)
	var road: PackedVector3Array = layout.connector if inland else layout.ring
	for entry: Array in entries:
		var index: int = entry[0]
		var offset: float = entry[1]
		if crosses_lane(layout, road[index], layout.lateral(road, index, not inland) * offset):
			continue
		var half_width: float = layout.CONNECTOR_HALF_WIDTH if inland else layout.widths[index]
		var across: Vector3 = layout.lateral(road, index, not inland)
		var lot := Node3D.new()
		lot.name = "Lot%d" % index
		lot.position = road[index] + across * offset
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
			geometry.visibility_range_end = 250.0
			geometry.visibility_range_end_margin = 15.0
			var local := lot.global_transform.affine_inverse() * geometry.global_transform
			bounds = bounds.merge(local * geometry.get_aabb())
		collision_box(lot, bounds.get_center(), bounds.size)
		var length: float = absf(offset) - half_width - 1.0 - bounds.end.z
		if length > 0.0 and length < 12.0:
			var path := piece(lot, Color("a2957a"), Vector3(0, 0.006, bounds.end.z + length * 0.5), Vector3(2.2, 0.012, length))
			driveways.append(path)
			var gravel := path.material_override as StandardMaterial3D
			gravel.albedo_texture = preload("res://assets/environment/first_pickup/gravel_road_diff_1k.jpg")
			gravel.uv1_triplanar = true
			gravel.uv1_world_triplanar = true
			gravel.uv1_scale = Vector3.ONE * 0.4
			if (inland or index > layout.pocket_junctions[1]) and length > 4.5 and entry[2] != BRICK and entry[2] != KIOSK:
				build_boundary(lot, absf(offset) - half_width - 3.0, entry[2] == HOUSE)


# Older lots give way to the mapped lanes.
func crosses_lane(layout: RefCounted, road_point: Vector3, reach: Vector3) -> bool:
	var along := reach.normalized().cross(Vector3.UP)
	for depth: float in [0.45, 0.75, 1.0, 1.3]:
		for side: float in [-5.0, 0.0, 5.0]:
			if layout.lane_gap(road_point + reach * depth + along * side) < layout.LANE_HALF_WIDTH + 1.6:
				return true
	return false


func build_boundary(lot: Node3D, depth: float, tall: bool) -> void:
	var wall := Node3D.new()
	wall.name = "Boundary"
	lot.add_child(wall)
	var height := 1.35 if tall else 0.86
	var plaster := Color("d4c5a6") if tall else Color("b0a189")
	for side: float in [-1.0, 1.0]:
		var center := Vector3(side * 3.55, height * 0.5, depth)
		var size := Vector3(4.0, height, 0.18)
		var panel := piece(wall, plaster, center, size)
		var concrete := panel.material_override as StandardMaterial3D
		concrete.albedo_texture = preload("res://assets/environment/first_pickup/concrete_floor_02_diff_1k.jpg")
		concrete.uv1_triplanar = true
		concrete.uv1_world_triplanar = true
		piece(wall, Color("716757"), center + Vector3.UP * height * 0.5, Vector3(4.0, 0.1, 0.24))
		piece(wall, plaster, Vector3(side * 1.55, height * 0.5 + 0.12, depth), Vector3(0.32, height + 0.24, 0.32))
		collision_box(lot, center, size)
		for k in 4:
			var yard := lot.transform * Vector3(side * (2.85 + k * 0.76), 0, depth - 0.65)
			var scale_factor := 0.012 + 0.004 * sin(yard.x + yard.z)
			garden_shrubs.append(Transform3D(Basis(Vector3.UP, k * 2.1).scaled_local(Vector3.ONE * scale_factor), yard))
	for part: MeshInstance3D in wall.get_children():
		part.visibility_range_end = 125.0
		part.visibility_range_end_margin = 10.0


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