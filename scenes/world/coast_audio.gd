extends Node

@onready var car := get_node("../Car")
@onready var road := get_parent()
@onready var engine: AudioStreamPlayer = $Engine
@onready var surf := get_node_or_null("Surf") as AudioStreamPlayer


func _ready() -> void:
	var usual := engine.stream
	tune(usual)
	if car.has_signal(&"refitted"):
		car.refitted.connect(tune.bind(usual))
	if AudioServer.get_bus_index(&"Vehicles") >= 0:
		engine.bus = &"Vehicles"
		if surf:
			surf.bus = &"World"
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	for player: AudioStreamPlayer in [engine, surf]:
		if player == null or player == engine and car.engine_id != "":
			continue
		(player.stream as AudioStreamOggVorbis).loop = true
		player.play()


func tune(usual: AudioStream) -> void:
	if car.engine_id != "":
		return # This car has a real engine; see engine_sound.gd.
	engine.stream = car.engine_sound if car.engine_sound else usual
	(engine.stream as AudioStreamOggVorbis).loop = true
	if DisplayServer.get_name() != "headless" and is_node_ready():
		engine.play()


func _exit_tree() -> void:
	for player: AudioStreamPlayer in [engine, surf]:
		if player != null:
			player.stop()


func _process(delta: float) -> void:
	var blend := 1.0 - exp(-8.0 * delta)
	if car.engine_id == "":
		plain_engine(blend)
	if surf != null:
		var distance_from_surf: float = car.position.x - road.shoreline(car.position.z)
		var wave_gain := 1.0 - smoothstep(11.0, 56.0, distance_from_surf)
		surf.volume_db = mix_gain(surf.volume_db, wave_gain * 0.17 * db_to_linear(preload("res://scenes/career/sound_mix.gd").at("sea")), blend)


func plain_engine(blend: float) -> void:
	engine.pitch_scale = lerpf(engine.pitch_scale, clampf(car.engine_rpm / car.engine_reference, 0.45, 4.25), blend)
	var shift_dip: float = (1.0 - car.shift_engagement) * 5.0
	engine.volume_db = lerpf(engine.volume_db, -17.0 + car.throttle * 8.0 - shift_dip, blend)


func mix_gain(current_db: float, target: float, blend: float) -> float:
	return linear_to_db(lerpf(db_to_linear(current_db), maxf(target, 0.0001), blend))
