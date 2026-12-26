extends CanvasLayer

# The opening: a flight along the real map while a radio host sets the scene.
# Any key or button skips it.
signal finished

const Hud := preload("res://scenes/career/driving_hud.gd")
const SECONDS := 6.2 # For each line.
const LINES := [
	"Good morning, Thottappally! This is Theeram FM, and the sea is calm today.",
	"For those of you just coming home: yes, they are still building the highway. Bring patience.",
	"Our listeners in Pathiyankara miss the old PTKRA taxi stand. Three years closed now.",
	"They say old Raghavan’s family is back in town. Somebody should tell them we need a ride.",
	"New drivers, get your papers ready. The road is long, and it is a beautiful day for it.",
]

var world: Node3D
var eye := Camera3D.new()
var words: Label = Hud.label(25, Hud.INK)
var clock := 0.0
var path: Array[Array] = []


func setup(owner_world: Node3D) -> void:
	world = owner_world
	layer = 40
	name = "Intro"
	eye.fov = 58.0
	eye.far = 1400.0
	world.add_child(eye)
	eye.make_current()
	var layout: RefCounted = world.layout
	# Each flight: ring samples from and to, height, and how far to the side.
	for flight: Array in [[70, 170, 15.0, -26.0], [1420, 1530, 13.0, 9.0], [500, 420, 14.0, 22.0], [345, 405, 8.5, 0.0], [1500, 1560, 11.0, -16.0]]:
		path.append(flight)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		if top:
			bar.offset_bottom = 62.0
		else:
			bar.offset_top = -112.0
		add_child(bar)
	var host: Label = Hud.label(15, Hud.GOLD)
	host.text = "THEERAM FM  ·  101.4"
	add_child(host)
	host.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	host.offset_top = -100.0
	add_child(words)
	words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	words.offset_top = -76.0
	words.offset_bottom = -20.0
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for line: Label in [host, words]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var skip: Label = Hud.label(15, Hud.SOFT)
	skip.text = "Press any key to skip"
	add_child(skip)
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	show_moment()


func _process(delta: float) -> void:
	clock += delta
	if clock >= SECONDS * LINES.size():
		finish()
	else:
		show_moment()


func show_moment() -> void:
	var k := mini(int(clock / SECONDS), LINES.size() - 1)
	var share := fmod(clock, SECONDS) / SECONDS
	words.text = LINES[k]
	words.modulate.a = smoothstep(0.0, 0.08, share) * (1.0 - smoothstep(0.93, 1.0, share))
	var layout: RefCounted = world.layout
	var flight: Array = path[k]
	var at := lerpf(flight[0], flight[1], share)
	var way := signf(flight[1] - flight[0])
	var here: Vector3 = along(layout, at) + layout.lateral(layout.ring, int(at), true) * float(flight[3]) + Vector3.UP * float(flight[2])
	var ahead: Vector3 = along(layout, at + way * 24.0) + Vector3.UP * 1.0
	eye.global_transform = Transform3D(Basis.looking_at(ahead - here), here)
	# Close detail loads around the car, so bring it along unseen.
	world.get_node("Car").global_position = along(layout, at + way * 14.0) + Vector3.UP * 0.2


func along(layout: RefCounted, at: float) -> Vector3:
	var i := posmod(floori(at), layout.ring.size())
	return layout.ring[i].lerp(layout.ring[(i + 1) % layout.ring.size()], at - floorf(at))


func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed() and clock > 0.4:
		get_viewport().set_input_as_handled()
		finish()


func finish() -> void:
	if is_queued_for_deletion():
		return
	set_process(false)
	eye.queue_free()
	queue_free()
	finished.emit()
