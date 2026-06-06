class_name VehicleBase
extends RigidBody3D

@export var vehicle_data: VehicleData
@export var steering_speed: float = 7.0 # How fast the wheels turn to match steering input

@onready var wheels_node: Node3D = $Wheels

var max_steer_angle: float = deg_to_rad(35.0) # Maximum turning angle of steering wheels
var current_steering: float = 0.0 # Interpolated steering value (-1.0 to 1.0)

func _ready() -> void:
	if not vehicle_data: 
		push_error("VehicleData resource is missing from VehicleBase!")
		return
	
	# Assign mass and center of mass offset from our custom Resource configuration
	mass = vehicle_data.mass
	center_of_mass = vehicle_data.center_of_mass_offset

func _physics_process(delta: float) -> void:
	# 1. Gather raw inputs from the Input Map
	var raw_accelerate = Input.get_action_strength("accelerate") # Assumed bound to W / Up Arrow
	var raw_brake = Input.get_action_strength("brake")           # Assumed bound to S / Down Arrow
	
	# 2. Prevent stick drift/accidental micro-inputs on controllers
	if raw_accelerate < 0.05: raw_accelerate = 0.0
	if raw_brake < 0.05: raw_brake = 0.0
	
	# 3. Calculate net throttle (Accelerate is positive forward, Brake is negative reverse)
	var throttle = raw_accelerate - raw_brake
	
	# 4. Calculate target steering direction (Left is positive Y-axis turn, Right is negative Y-axis turn)
	var target_steering = Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")
	
	# 5. Smoothly interpolate steering to prevent instant snapping, which causes high-speed spinouts
	current_steering = move_toward(current_steering, target_steering, steering_speed * delta)
	
	# 6. Distribute physics states down to individual raycast wheels
	for wheel in wheels_node.get_children():
		if wheel is WheelRaycast:
			wheel.throttle_input = throttle
			
			# Only rotate wheels flagged as steering components
			if wheel.is_steering_wheel:
				wheel.rotation.y = current_steering * max_steer_angle
