class_name VehicleBase
extends RigidBody3D

@export var vehicle_data: VehicleData
@onready var wheels_node: Node3D = $Wheels

var max_steer_angle: float = deg_to_rad(30.0)

func _ready() -> void:
	if not vehicle_data:
		push_error("VehicleData resource missing!")
		return
		
	mass = vehicle_data.mass
	center_of_mass = vehicle_data.center_of_mass_offset

func _physics_process(_delta: float) -> void:
	# Get normalized inputs (-1.0 to 1.0)
	var throttle = Input.get_action_strength("accelerate") - Input.get_action_strength("brake")
	var steering = Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")
	
	for wheel in wheels_node.get_children():
		if wheel is WheelRaycast:
			wheel.throttle_input = throttle
			
			if wheel.is_steering_wheel:
				# Rotate the raycast visually/logically for steering
				wheel.rotation.y = steering * max_steer_angle
