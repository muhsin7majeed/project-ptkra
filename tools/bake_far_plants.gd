extends SceneTree

# Photographs each plant for its distant version. Needs a display:
# godot --path . -s tools/bake_far_plants.gd
const Kit := preload("res://scenes/world/plant_kit.gd")


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var stage := SubViewport.new()
	stage.size = Vector2i(256, 256)
	stage.transparent_bg = true
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.75
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-62, 25, 0)
	sun.light_energy = 0.5
	stage.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.0
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0, 0.5, 4), Vector3(0, 0.5, 0))
	for kind: String in Kit.KINDS:
		# Trees also throw their shadows from this picture, so they get more detail.
		stage.size = Vector2i.ONE * (512 if Kit.KINDS[kind].get("far", false) else 256)
		var span := Kit.picture_span(kind)
		camera.size = span
		camera.position.y = span * 0.5
		var plant := MeshInstance3D.new()
		plant.mesh = Kit.mesh(kind)
		stage.add_child(plant)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var picture := stage.get_texture().get_image()
		picture.fix_alpha_edges()
		picture.save_png(Kit.FOLDER + kind + "_far.png")
		print(kind, " ", plant.get_aabb())
		plant.free()
	# One sheet with every picture, four across, for the crowds of distant plants.
	var sheet := Image.create_empty(2048, 1024, false, Image.FORMAT_RGBA8)
	var place := 0
	for kind: String in Kit.KINDS:
		var picture := Image.load_from_file(Kit.FOLDER + kind + "_far.png")
		picture.convert(Image.FORMAT_RGBA8)
		picture.resize(512, 512, Image.INTERPOLATE_CUBIC)
		sheet.blit_rect(picture, Rect2i(0, 0, 512, 512), Vector2i(place % 4, place / 4) * 512)
		place += 1
	sheet.save_png(Kit.FOLDER + "sheet_far.png")
	quit()
