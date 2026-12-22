extends "res://scenes/world/taxi_stops.gd"


func decorate(registration: Transform3D, pickup: Transform3D, ground_y: float) -> void:
	var office := facing_bay(registration, -7.75, 0.6)
	office.position.y = ground_y
	build_office(office)
	var shop := facing_bay(pickup, -7.9, 1.0)
	shop.position.y = ground_y
	build_tea_shop(shop, "THOTTAPPALLY TEA")
	frontage(office, Color("887963"))
	frontage(shop, Color("917a62"))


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