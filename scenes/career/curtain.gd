extends CanvasLayer

# Covers the screen for a moment while the scene behind it changes, so nobody sees
# cars being set down or cameras jumping. Dark within a quarter of a second, held
# until things have settled, then a slower return.
const DOWN := 0.26
const UP := 0.55
const SETTLE := 0.45

static var plain := DisplayServer.get_name() == "headless" # Checks change at once.

var cover := ColorRect.new()
var busy := false


func _ready() -> void:
	name = "Curtain"
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	cover.color = Color(0.03, 0.03, 0.055, 0.0)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.hide()
	add_child(cover)


# Runs the change in the dark. While one is under way, further wishes are ignored,
# so a double click can't buy two cars.
func through(change: Callable, settle := SETTLE) -> void:
	if plain:
		change.call()
		return
	if busy:
		return
	busy = true
	cover.show()
	await fade(1.0, DOWN)
	change.call()
	await get_tree().create_timer(settle).timeout
	await fade(0.0, UP)
	cover.hide()
	busy = false


func fade(to: float, seconds: float) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(cover, "color:a", to, seconds)
	await tween.finished


# Nothing behind the curtain should answer keys meant for the screen before it.
func _input(event: InputEvent) -> void:
	if busy and not event is InputEventMouseMotion and event.is_pressed():
		get_viewport().set_input_as_handled()
