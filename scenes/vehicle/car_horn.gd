extends AudioStreamPlayer3D

# Each car has its own horn. Most sound for as long as the button is held; the
# old Kiri gives one proud call.
const ONE_CALL := ["kiri86"]

var id := "ace"


func _ready() -> void:
	bus = &"Vehicles"
	unit_size = 9.0
	max_distance = 160.0
	volume_db = -6.0
	var sound := load("res://assets/audio/car/horn_%s.ogg" % id) as AudioStreamOggVorbis
	sound.loop = not id in ONE_CALL
	stream = sound


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return # Nobody is driving yet.
	if event.is_action_pressed(&"horn"):
		press(true)
	elif event.is_action_released(&"horn"):
		press(false)
	else:
		return
	get_viewport().set_input_as_handled()


func press(down: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if down and not (playing and id in ONE_CALL):
		volume_db = -6.0 + preload("res://scenes/career/sound_mix.gd").at("horn")
		play()
	elif not down and not id in ONE_CALL:
		stop()


func _notification(what: int) -> void:
	# Pausing or leaving the window must not leave it blaring.
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_DISABLED] and is_inside_tree() and not id in ONE_CALL:
		stop()
