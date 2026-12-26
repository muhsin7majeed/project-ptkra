extends RefCounted

# Player settings: kept apart from the career save and shared by every screen.
const QUALITY := {
	"low": {"name": "Low", "scale": 0.7, "msaa": Viewport.MSAA_DISABLED, "plants": 0.62, "shadow": 45.0, "atlas": 1024, "soft": 1, "rain": 0.45},
	"medium": {"name": "Medium", "scale": 0.85, "msaa": Viewport.MSAA_DISABLED, "plants": 0.82, "shadow": 62.0, "atlas": 2048, "soft": 2, "rain": 0.75},
	"high": {"name": "High", "scale": 1.0, "msaa": Viewport.MSAA_DISABLED, "plants": 1.0, "shadow": 74.0, "atlas": 4096, "soft": 2, "rain": 1.0},
	"ultra": {"name": "Ultra", "scale": 1.0, "msaa": Viewport.MSAA_4X, "plants": 1.0, "shadow": 110.0, "atlas": 4096, "soft": 5, "rain": 1.0},
}
const DEFAULTS := {
	"quality": "high", "fullscreen": true, "vsync": true,
	"master": 1.0, "vehicles": 1.0, "traffic": 1.0, "world": 1.0, "menu": 1.0,
	"look": 1.0, "shake": true, "flashes": true, "steer": "buttons", "tilt": 1.0,
	"music": 0.8, "station": "calm", "effects": 1.0,
}
const STEERING := {"buttons": "Buttons", "wheel": "Wheel", "tilt": "Tilt"}
const BUSES := {"master": &"Master", "effects": &"Effects", "vehicles": &"Vehicles", "traffic": &"Traffic", "world": &"World", "menu": &"Menu", "music": &"Music"}
# Everything in the world goes through Effects, apart from music and menus.
const PARENTS := {&"Vehicles": &"Effects", &"Traffic": &"Effects", &"World": &"Effects"}
const FILE := "user://settings.cfg"

static var path := FILE
static var values := DEFAULTS.duplicate()


# Checks run without a screen and must never touch the player's own file.
static func locked() -> bool:
	return DisplayServer.get_name() == "headless" and path == FILE


static func restore() -> void:
	values = DEFAULTS.duplicate()
	if OS.has_feature("android"):
		values.quality = "medium"
	if not OS.has_feature("template"):
		values.fullscreen = false
	if locked():
		return
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	for key: String in DEFAULTS:
		var kept: Variant = file.get_value("settings", key, values[key])
		# A damaged or unknown value falls back to the default.
		if typeof(kept) != typeof(DEFAULTS[key]):
			continue
		if key == "quality" and not QUALITY.has(kept) or key == "steer" and not STEERING.has(kept):
			continue
		if kept is float:
			kept = clampf(kept, 0.2, 3.0) if key in ["look", "tilt"] else clampf(kept, 0.0, 1.0)
		values[key] = kept


static func change(key: String, value: Variant, tree: SceneTree) -> void:
	values[key] = value
	apply(tree)
	if locked():
		return
	var file := ConfigFile.new()
	for each: String in values:
		file.set_value("settings", each, values[each])
	var error := file.save(path)
	if error != OK:
		push_warning("Could not save settings: %s" % error_string(error))


static func bus(label: StringName, into := &"Master") -> int:
	var index := AudioServer.get_bus_index(label)
	if index >= 0:
		return index
	if PARENTS.has(label):
		into = PARENTS[label]
		bus(into) # A bus can only send to one made before it.
	index = AudioServer.bus_count
	AudioServer.add_bus(index)
	AudioServer.set_bus_name(index, label)
	AudioServer.set_bus_send(index, into)
	if label == &"Effects":
		# Horn, engine and road together must not distort.
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -1.5
		AudioServer.add_bus_effect(index, limiter)
	return index


static func apply(tree: SceneTree) -> void:
	for key: String in BUSES:
		var index := bus(BUSES[key])
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(values[key], 0.0001)))
		AudioServer.set_bus_mute(index, values[key] <= 0.001)
	preload("res://scenes/world/storm.gd").flashes = values.flashes
	preload("res://scenes/vehicle/chase_camera.gd").look_scale = values.look
	preload("res://scenes/vehicle/chase_camera.gd").shaking = values.shake
	tree.call_group(&"touch_keys", &"set_steering", values.steer)
	var level: Dictionary = QUALITY[values.quality]
	RenderingServer.global_shader_parameter_set(&"plant_reach", level.plants)
	preload("res://scenes/world/grove.gd").shade_reach = level.shadow
	RenderingServer.directional_shadow_atlas_set_size(level.atlas, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(level.soft)
	apply_scale(tree)
	if not OS.has_feature("android"):
		tree.root.msaa_3d = level.msaa
	if DisplayServer.get_name() != "headless" and not OS.has_feature("android"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)
		var wanted := DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		var now := DisplayServer.window_get_mode()
		if values.fullscreen != (now == DisplayServer.WINDOW_MODE_FULLSCREEN):
			DisplayServer.window_set_mode(wanted)
	for world in tree.get_nodes_in_group(&"career_world"):
		apply_world(world)


static func apply_scale(tree: SceneTree) -> void:
	# Phones have far more pixels than detail needs; the HUD stays sharp.
	var least := 0.86 if OS.has_feature("android") else 1.0
	tree.root.scaling_3d_scale = QUALITY[values.quality].scale * least * preload("res://scenes/career/frame_keeper.gd").share


static func apply_world(world: Node3D) -> void:
	var level: Dictionary = QUALITY[values.quality]
	world.weather.sun.directional_shadow_max_distance = level.shadow
	# One shadow picture stays still while the camera moves. Two are sharper, but
	# their edges shimmer, so only the highest level uses them.
	world.weather.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if values.quality != "ultra" else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	world.weather.rain.thin(level.rain)
