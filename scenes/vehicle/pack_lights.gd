extends Node3D

# Lamps change brightness only. Switching emission on or off makes the engine
# rebuild the material's shader, which freezes a frame for 70 to 200 ms.

@onready var car := get_parent() as RigidBody3D
@onready var front := lamps("lamps_front", Color("fff0cc"))
@onready var rear := lamps("lamps_rear", Color("ff2a1c"))
@onready var left_beam: SpotLight3D = $LeftBeam
@onready var right_beam: SpotLight3D = $RightBeam


# Head and tail lamps share one texture, so it doubles as the glow mask.
func lamps(part: String, tint: Color) -> StandardMaterial3D:
	var lens := car.find_child(part, true, false) as MeshInstance3D
	var material := lens.get_active_material(0).duplicate() as StandardMaterial3D
	material.emission = tint
	material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	material.emission_texture = material.albedo_texture
	material.metallic = 0.0
	material.emission_energy_multiplier = 0.0
	material.emission_enabled = true
	lens.material_override = material
	return material


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"drive_headlights"):
		var enabled := not left_beam.visible
		left_beam.visible = enabled
		right_beam.visible = enabled
		front.emission_energy_multiplier = 2.6 if enabled else 0.0
		get_viewport().set_input_as_handled()


func _physics_process(_delta: float) -> void:
	var braking: bool = car.brake_applied
	rear.emission_energy_multiplier = 3.6 if braking else (0.9 if left_beam.visible else 0.0)
