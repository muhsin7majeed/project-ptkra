extends Node3D

# Lamps change brightness only. Switching emission on or off makes the engine
# rebuild the material's shader, which freezes a frame for 70 to 200 ms.
const HEAD_ENERGY := 2.6
const REVERSE_ENERGY := 3.5
const RUNNING_ENERGY := 0.42
const BRAKE_ENERGY := 3.4

@onready var car := get_parent() as RigidBody3D
@onready var head_material := lamp_material("kiri86_Headlights", Color("fff0cc"))
@onready var tail_material := lamp_material("kiri86_Brakelights001", Color("ff0803"))
@onready var reverse_material := lamp_material("kiri86_Reverse", Color("fff5df"))
@onready var left_beam: SpotLight3D = $LeftBeam
@onready var right_beam: SpotLight3D = $RightBeam


func _ready() -> void:
	var glass := local_material("kiri86_Taillights_Glass")
	glass.albedo_color.a = 0.27


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"drive_headlights"):
		var enabled := not left_beam.visible
		left_beam.visible = enabled
		right_beam.visible = enabled
		head_material.emission_energy_multiplier = HEAD_ENERGY if enabled else 0.0
		get_viewport().set_input_as_handled()


func _physics_process(_delta: float) -> void:
	var braking: bool = car.get("brake_applied")
	tail_material.emission_energy_multiplier = BRAKE_ENERGY if braking else (RUNNING_ENERGY if left_beam.visible else 0.0)
	reverse_material.emission_energy_multiplier = REVERSE_ENERGY if car.get("reversing") else 0.0


func lamp_material(lamp: String, tint: Color) -> StandardMaterial3D:
	var material := local_material(lamp)
	material.emission = tint
	material.emission_energy_multiplier = 0.0
	material.emission_enabled = true
	return material


func local_material(part: String) -> StandardMaterial3D:
	var housing := car.find_child(part, true, false)
	var lens := housing.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var material := lens.get_active_material(0).duplicate() as StandardMaterial3D
	lens.set_surface_override_material(0, material)
	return material
