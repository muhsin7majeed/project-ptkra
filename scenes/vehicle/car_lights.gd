extends Node3D

# Headlights, tail lights, reversing lights and indicators for any built car.
# Lamps change brightness only. Switching emission on or off makes the engine
# rebuild the material's shader, which freezes a frame for 70 to 200 ms.
const HEAD_ENERGY := 2.6
const REVERSE_ENERGY := 3.0
const RUNNING_ENERGY := 0.42
const BRAKE_ENERGY := 3.4
const AMBER := Color("ff8a12")
const BLINK := 0.36 # Seconds on, then off.

var parts: Dictionary
var length := 4.0
var car: RigidBody3D
var head_material: StandardMaterial3D
var tail_material: StandardMaterial3D
var reverse_material: StandardMaterial3D
var sides: Array[StandardMaterial3D] = [] # Left, right.
var left_beam := beam("LeftBeam")
var right_beam := beam("RightBeam")
var signal_side := 0 # -1 left, 1 right, 0 off.
var hazards := false
var clock := 0.0
var lit := false
var swung := 0.0 # How far the wheel has been turned toward the signal.
var click := AudioStreamPlayer.new()

signal blinked(left: bool, right: bool)


func _ready() -> void:
	car = get_parent()
	head_material = lamp([parts.head], Color("ffdd9c"))
	tail_material = lamp(parts.tail, Color("ff0803"))
	reverse_material = lamp([parts.reverse], Color("fff5df"))
	split_blinkers(parts.blinkers)
	var front: AABB = car.global_transform.affine_inverse() * parts.head.global_transform * parts.head.get_aabb()
	# A little above the lenses: from their real height the light only grazes the road.
	for light: SpotLight3D in [left_beam, right_beam]:
		add_child(light)
		light.position = Vector3(front.size.x * 0.42 * (1.0 if light == left_beam else -1.0), front.get_center().y + 0.5, front.end.z + 0.05)
	click.stream = preload("res://assets/audio/car/tap_1.ogg")
	click.volume_db = -24.0
	click.pitch_scale = 1.9
	click.bus = &"Vehicles"
	add_child(click)


func beam(label: String) -> SpotLight3D:
	var light := SpotLight3D.new()
	light.name = label
	light.rotation_degrees = Vector3(-5.5, 180, 0)
	light.visible = false
	light.light_color = Color("ffd596")
	light.light_energy = 17.0
	light.spot_range = 62.0
	light.spot_attenuation = 0.45
	light.spot_angle = 27.0
	return light


func lamp(meshes: Array, tint: Color) -> StandardMaterial3D:
	var material := (meshes[0] as MeshInstance3D).get_active_material(0).duplicate() as StandardMaterial3D
	material.emission = tint
	material.emission_energy_multiplier = 0.0
	material.emission_enabled = true
	for mesh: MeshInstance3D in meshes:
		mesh.material_override = material
	return material


# All four lenses are one mesh. Cut it down the middle so each side can blink.
func split_blinkers(lens: MeshInstance3D) -> void:
	var arrays := lens.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var to_car := car.global_transform.affine_inverse() * lens.global_transform
	for side in 2:
		var kept := PackedInt32Array()
		for i in range(0, order.size(), 3):
			var middle := to_car * ((points[order[i]] + points[order[i + 1]] + points[order[i + 2]]) / 3.0)
			# The car faces +Z, so its left is +X.
			if (middle.x > 0.0) == (side == 0):
				kept.append_array([order[i], order[i + 1], order[i + 2]])
		if kept.is_empty():
			continue
		var half := arrays.duplicate()
		half[Mesh.ARRAY_INDEX] = kept
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, half)
		mesh.surface_set_material(0, lens.mesh.surface_get_material(0))
		var piece := MeshInstance3D.new()
		piece.mesh = mesh
		lens.get_parent().add_child(piece)
		piece.transform = lens.transform
		sides.append(lamp([piece], AMBER))
	lens.hide()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return # Nobody is driving yet.
	if event.is_action_pressed(&"drive_headlights"):
		set_headlights(not left_beam.visible)
	elif event.is_action_pressed(&"signal_left"):
		set_signal(0 if signal_side == -1 else -1)
	elif event.is_action_pressed(&"signal_right"):
		set_signal(0 if signal_side == 1 else 1)
	elif event.is_action_pressed(&"signal_hazards"):
		hazards = not hazards
		clock = 0.0
	else:
		return
	get_viewport().set_input_as_handled()


func set_headlights(on: bool) -> void:
	left_beam.visible = on
	right_beam.visible = on
	head_material.emission_energy_multiplier = HEAD_ENERGY if on else 0.0


func set_signal(side: int) -> void:
	signal_side = side
	clock = 0.0
	swung = 0.0


func _physics_process(delta: float) -> void:
	var braking: bool = car.brake_applied
	tail_material.emission_energy_multiplier = BRAKE_ENERGY if braking else (RUNNING_ENERGY if left_beam.visible else 0.0)
	reverse_material.emission_energy_multiplier = REVERSE_ENERGY if car.reversing else 0.0
	# Like a real stalk: once the wheel has turned and come back, it cancels.
	if signal_side != 0:
		var toward: float = -car.steering * signal_side
		swung = maxf(swung, toward)
		if swung > 0.16 and toward < 0.03:
			set_signal(0)
	clock += delta
	var active := hazards or signal_side != 0
	var now := active and fmod(clock, BLINK * 2.0) < BLINK
	if now != lit:
		lit = now
		if active and DisplayServer.get_name() != "headless":
			click.volume_db = -24.0 + preload("res://scenes/career/sound_mix.gd").at("indicator")
			click.play()
		for i in sides.size():
			var mine := hazards or signal_side == (-1 if i == 0 else 1)
			sides[i].emission_energy_multiplier = 4.5 if lit and mine else 0.0
		blinked.emit(lit and (hazards or signal_side == -1), lit and (hazards or signal_side == 1))
