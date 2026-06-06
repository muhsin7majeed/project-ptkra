extends Node3D

@export var mouse_sensitivity: float = 0.2

func _ready() -> void:
	# Captures the mouse cursor so it doesn't leave the game window
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(event: InputEvent) -> void:
	# Rotate the pivot based on relative mouse movements
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation_degrees.y -= event.relative.x * mouse_sensitivity
		rotation_degrees.x -= event.relative.y * mouse_sensitivity
		
		# Clamp vertical rotation so you don't flip upside down
		rotation_degrees.x = clamp(rotation_degrees.x, -50.0, 15.0)

	# Press Escape to free your mouse pointer, click back into window to capture again
	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
