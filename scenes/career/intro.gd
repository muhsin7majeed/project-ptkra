extends CanvasLayer

# The opening: five quiet views of the real map, with wind, waves and birds,
# while a radio host sets the scene.
# Any key or button skips it.
signal finished

const Hud := preload("res://scenes/career/driving_hud.gd")
const SECONDS := 6.6 # For each view and its line.
const FADE := 0.45 # Seconds to and from black.
const DRIFT := 0.22 # Metres a second.
# Where to stand and where to look: ring sample, metres to the left, height.
const VIEWS := [
	[[60, -24.0, 2.2], [95, -34.0, 2.0]],
	[[1700, 9.0, 4.0], [1730, -9.0, 2.0]],
	[[110, -30.0, 3.0], [70, -20.0, 2.5]],
	[[1480, 8.0, 3.0], [1506, -3.0, 2.5]],
	[[960, 2.0, 1.3], [985, 0.0, 2.0]],
]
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
var over := false
var veil := ColorRect.new()
var view := -1
var stand := Transform3D.IDENTITY


func setup(owner_world: Node3D) -> void:
	world = owner_world
	layer = 40
	name = "Intro"
	eye.fov = 50.0
	eye.near = 0.2
	# Moved every frame, so the physics smoothing must leave it alone.
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	eye.far = 1400.0
	world.add_child(eye)
	eye.make_current()
	veil.color = Color.BLACK
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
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
	skip.text = "Tap to skip" if preload("res://scenes/career/style.gd").on_phone() else "Press any key to skip"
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
	var passed := fmod(clock, SECONDS)
	if k != view:
		view = k
		stand = look(VIEWS[k])
	words.text = LINES[k]
	words.modulate.a = smoothstep(0.2, 0.9, passed) * (1.0 - smoothstep(SECONDS - 0.6, SECONDS - 0.1, passed))
	veil.color.a = 1.0 - smoothstep(0.1, 0.1 + FADE, passed) * (1.0 - smoothstep(SECONDS - FADE, SECONDS - 0.05, passed))
	# Drift sideways, a different way each time, and ease in no hurry.
	var side := (1.0 if k % 2 == 0 else -1.0) * (passed - SECONDS * 0.5) * DRIFT
	eye.global_transform = stand.translated_local(Vector3(side, 0.0, -passed * DRIFT * 0.5))
	# Close detail and sounds follow the car, so keep it unseen behind the view.
	world.get_node("Car").global_position = stand.origin + stand.basis.z.slide(Vector3.UP).normalized() * 6.0


func look(ends: Array) -> Transform3D:
	var layout: RefCounted = world.layout
	var points: Array[Vector3] = []
	for end: Array in ends:
		points.append(layout.ring[end[0]] + layout.lateral(layout.ring, end[0], true) * float(end[1]) + Vector3.UP * float(end[2]))
	return Transform3D(Basis.looking_at(points[1] - points[0]), points[0])


func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed() and clock > 0.4:
		get_viewport().set_input_as_handled()
		finish()


func finish() -> void:
	if over:
		return
	over = true
	set_process(false)
	finished.emit()


# The last view stays until the curtain has closed over it.
func close() -> void:
	eye.queue_free()
	queue_free()
