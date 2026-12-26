extends Node3D

@export var vehicle_scene := preload("res://scenes/vehicle/quickstep.tscn")
@export var car_id := "" # A car from cars.gd instead.


func _enter_tree() -> void:
	var car := vehicle_scene.instantiate() as RigidBody3D if car_id.is_empty() else preload("res://scenes/vehicle/car_builder.gd").build({"id": car_id, "registered": true})
	car.name = "Car"
	car.position.y = 0.06
	add_child(car)


func _ready() -> void:
	add_markings(Vector3(0.10, 0.02, 2.6), 0.0, 12, 520)
	add_markings(Vector3(0.15, 0.65, 0.15), -6.7, 32, 194)
	add_markings(Vector3(0.15, 0.65, 0.15), 6.7, 32, 194)


func _physics_process(_delta: float) -> void:
	if $Car.position.y < -2.0:
		$Car.reset_pending = true


func add_markings(size: Vector3, across: float, spacing: int, count: int) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("e7d9ad")
	mesh.material = paint
	var marks := MultiMesh.new()
	marks.transform_format = MultiMesh.TRANSFORM_3D
	marks.mesh = mesh
	marks.instance_count = count
	for i in count:
		marks.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(across, size.y * 0.5, 8.0 + i * spacing)))
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = marks
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
