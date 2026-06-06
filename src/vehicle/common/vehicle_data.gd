class_name VehicleData
extends Resource

@export_category("Chassis")
@export var mass: float = 1500.0
@export var center_of_mass_offset: Vector3 = Vector3(0, -0.3, 0) # Low center of gravity prevents rolling

@export_category("Suspension")
@export var spring_strength: float = 45000.0 # How hard the spring pushes back
@export var spring_damping: float = 3000.0   # How quickly it absorbs bounces
@export var max_travel: float = 0.5          # How far the wheel can drop down

@export_category("Engine")
@export var engine_power: float = 4000.0     # Simplified Phase 1 force
