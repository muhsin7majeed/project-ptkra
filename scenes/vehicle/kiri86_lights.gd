extends Node3D

@onready var car := get_parent() as RigidBody3D
@onready var head_material := lamp_material("kiri86_Headlights", Color("fff0cc"), 2.6)
@onready var brake_material := lamp_material("kiri86_Taillights_Glass", Color("ff2413"), 3.4, true)
@onready var left_beam: SpotLight3D = $LeftBeam
@onready var right_beam: SpotLight3D = $RightBeam


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"drive_headlights"):
		var enabled := not left_beam.visible
		left_beam.visible = enabled
		right_beam.visible = enabled
		head_material.emission_enabled = enabled
		get_viewport().set_input_as_handled()


func _physics_process(_delta: float) -> void:
	brake_material.emission_enabled = car.get("brake_applied")


func lamp_material(lamp: String, tint: Color, energy: float, use_lens_texture := false) -> StandardMaterial3D:
	var housing := car.find_child(lamp, true, false)
	var lens := housing.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var material := lens.get_active_material(0).duplicate() as StandardMaterial3D
	material.emission = tint
	material.emission_energy_multiplier = energy
	if use_lens_texture:
		material.emission_texture = material.albedo_texture
		material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	material.emission_enabled = false
	lens.set_surface_override_material(0, material)
	return material
