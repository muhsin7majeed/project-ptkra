class_name WheelRaycast
extends RayCast3D

@export var is_driven_wheel: bool = false
@export var is_steering_wheel: bool = false

var vehicle_data: VehicleData
var chassis: RigidBody3D

var last_compression: float = 0.0
var steering_angle: float = 0.0
var throttle_input: float = 0.0

func _ready() -> void:
	# Look up the tree to find the main RigidBody chassis
	chassis = get_parent().get_parent()
	vehicle_data = chassis.vehicle_data
	
	# Point the raycast down by the max suspension travel
	target_position = Vector3(0, -vehicle_data.max_travel, 0)
	
	# Mobile optimization: Only check the Environment layer (Layer 2)
	set_collision_mask_value(1, false) 
	set_collision_mask_value(2, true)

func _physics_process(delta: float) -> void:
	if is_colliding():
		var contact_point = get_collision_point()
		var distance = global_position.distance_to(contact_point)
		
		# 1. SUSPENSION (Hooke's Law)
		var compression = vehicle_data.max_travel - distance
		var spring_velocity = (compression - last_compression) / delta
		last_compression = compression
		
		var spring_force = (compression * vehicle_data.spring_strength) + (spring_velocity * vehicle_data.spring_damping)
		var up_vector = global_transform.basis.y
		
		# Apply suspension force pushing the chassis up
		var apply_pos = contact_point - chassis.global_position
		chassis.apply_force(up_vector * max(0.0, spring_force), apply_pos)
		
		# 2. PHASE 1 ACCELERATION (Simple Forward Force)
		if is_driven_wheel and throttle_input != 0.0:
			var forward_vector = -global_transform.basis.z
			var drive_force = forward_vector * throttle_input * vehicle_data.engine_power
			chassis.apply_force(drive_force, apply_pos)
			
	else:
		last_compression = 0.0 # Reset when in the air
