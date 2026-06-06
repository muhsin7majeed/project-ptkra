class_name WheelRaycast
extends RayCast3D

@export var is_driven_wheel: bool = false   # Does this wheel receive engine torque?
@export var is_steering_wheel: bool = false # Does this wheel rotate horizontally?
@export var wheel_radius: float = 0.35      # Physical radius used for grounding offsets and wheel spin

@onready var visual_wheel: Node3D = get_child(0) # Expects the clean _Pivot wrapper node
@onready var chassis: RigidBody3D = get_parent().get_parent()

var vehicle_data: VehicleData
var last_compression: float = 0.0   # Tracks prior frame suspension state for damping calculation
var current_spin_rotation: float = 0.0 # Aggregates wheel mesh rotation step over time
var throttle_input: float = 0.0     # Received directly from VehicleBase master script

func _ready() -> void:
	vehicle_data = chassis.vehicle_data
	
	# Set raycast length to match max suspension travel extension
	target_position = Vector3(0, -vehicle_data.max_travel, 0)
	
	# Optimization: Ensure wheels ignore the car body (Layer 1) and target ground geometry (Layer 2)
	set_collision_mask_value(1, false) 
	set_collision_mask_value(2, true)

func _physics_process(delta: float) -> void:
	if is_colliding():
		var contact_point = get_collision_point()
		
		# Leverage position vector: From Center of Mass (COM) to the specific ground contact patch
		var apply_pos = contact_point - chassis.global_position
		
		# ==========================================
		# 1. SUSPENSION FORCE (Hooke's Law: F = kx + cv)
		# ==========================================
		var distance = global_position.distance_to(contact_point)
		var compression = vehicle_data.max_travel - distance # 'x' -> Distance compressed from rest
		
		# Damping speed ('v') -> Rate of change of compression over time
		var spring_velocity = (compression - last_compression) / delta
		last_compression = compression
		
		# Calculate total force (Stiffness Force + Shock Absorber Force)
		var spring_force = (compression * vehicle_data.spring_strength) + (spring_velocity * vehicle_data.spring_damping)
		
		# Always push straight up relative to the wheel assembly tilt
		var up_vector = global_transform.basis.y
		
		# Clamp to 0.0 to prevent suspension from unrealistically pulling down on the chassis
		chassis.apply_force(up_vector * max(0.0, spring_force), apply_pos)
		
		# ==========================================
		# 2. LONGITUDINAL FORCE (Engine Drive)
		# ==========================================
		if is_driven_wheel and throttle_input != 0.0:
			# Swapped to +Z because your chassis treats +Z as forward travel
			var forward_vector = -chassis.global_transform.basis.z
			var drive_force = forward_vector * throttle_input * vehicle_data.engine_power
			
			# FIX: Push the center of mass directly. 
			# Weight transfer will naturally make the rear squat and the nose lift!
			chassis.apply_central_force(drive_force)
			
		# ==========================================
		# 3. LATERAL FORCE (Side Grip / Anti-Skid)
		# ==========================================
		_apply_lateral_friction(contact_point, apply_pos)
	else:
		# If airborne, reset suspension spring memory to prevent sudden physics snaps upon landing
		last_compression = 0.0
		
	# Keep visual wheel mesh tracking physical constraints smoothly
	_update_visual_transform(delta)

func _apply_lateral_friction(contact_point: Vector3, apply_pos: Vector3) -> void:
	# Calculate total linear velocity of this specific wheel hub, incorporating chassis rotation physics
	var wheel_velocity = chassis.linear_velocity + chassis.angular_velocity.cross(apply_pos)
	
	# Determine the wheel's local horizontal side vector in global space
	var tire_lateral_axis = global_transform.basis.x
	
	# Project total velocity onto the lateral vector to find out how fast the tire is sliding sideways
	var lateral_velocity = wheel_velocity.dot(tire_lateral_axis)
	
	# Grip coefficient: 0.7 gives stable, predictable traction. Lower values cause drifting/sliding.
	var tire_grip_coefficient = 0.7 
	
	# Calculate corrective counter-force opposing the side slip velocity vector
	var lateral_friction_force = -tire_lateral_axis * lateral_velocity * (chassis.mass * tire_grip_coefficient)
	
	# Apply friction directly to the tire patch center point
	chassis.apply_force(lateral_friction_force, apply_pos)

func _update_visual_transform(delta: float) -> void:
	if not visual_wheel: return
		
	# 1. Update Suspension Height Position
	if is_colliding():
		var distance = global_position.distance_to(get_collision_point())
		# Offset position by wheel radius so bottom of visual mesh rests perfectly on ground
		visual_wheel.position.y = -distance + wheel_radius
	else:
		# Drop visual wheel fully to maximum suspension extension limits when airborne
		visual_wheel.position.y = -vehicle_data.max_travel + wheel_radius

	# 2. Update Wheel Rolling Rotation (Spin)
	# Project linear velocity into local space
	var local_velocity = chassis.global_transform.basis.inverse() * chassis.linear_velocity
	var forward_speed = local_velocity.z # Removed the '-' since +Z is your forward direction

	# Convert linear velocity to angular rotational step
	var rotation_step = (forward_speed * delta) / wheel_radius
	current_spin_rotation += rotation_step
		
	# Apply spin axis rotation
	visual_wheel.rotation.x = current_spin_rotation
