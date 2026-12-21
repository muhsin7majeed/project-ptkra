extends Node

@onready var car := get_node("../Car")
@onready var road := get_parent()
@onready var engine: AudioStreamPlayer = $Engine
@onready var tire: AudioStreamPlayer = $Tire
@onready var gravel: AudioStreamPlayer = $Gravel
@onready var surf := get_node_or_null("Surf") as AudioStreamPlayer


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	for player: AudioStreamPlayer in [engine, tire, gravel, surf]:
		if player == null:
			continue
		(player.stream as AudioStreamOggVorbis).loop = true
		player.play()


func _exit_tree() -> void:
	for player: AudioStreamPlayer in [engine, tire, gravel, surf]:
		if player != null:
			player.stop()


func _process(delta: float) -> void:
	var blend := 1.0 - exp(-8.0 * delta)
	var speed: float = car.linear_velocity.length()
	var road_gain := smoothstep(0.4, 18.0, speed)
	var loose := float(car.loose_wheels) * 0.25
	var contact := float(car.grounded_wheels) * 0.25
	engine.pitch_scale = lerpf(engine.pitch_scale, clampf(car.engine_rpm / 1500.0, 0.6, 4.25), blend)
	var shift_dip: float = (1.0 - car.shift_engagement) * 5.0
	engine.volume_db = lerpf(engine.volume_db, -17.0 + car.throttle * 8.0 - shift_dip, blend)
	tire.volume_db = mix_gain(tire.volume_db, road_gain * contact * (1.0 - loose) * 0.095, blend)
	gravel.volume_db = mix_gain(gravel.volume_db, road_gain * loose * 0.15, blend)
	if surf != null:
		var distance_from_surf: float = car.position.x - road.shoreline(car.position.z)
		var wave_gain := 1.0 - smoothstep(11.0, 56.0, distance_from_surf)
		surf.volume_db = mix_gain(surf.volume_db, wave_gain * 0.30, blend)


func mix_gain(current_db: float, target: float, blend: float) -> float:
	return linear_to_db(lerpf(db_to_linear(current_db), maxf(target, 0.0001), blend))
