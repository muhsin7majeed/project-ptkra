extends Camera3D

@onready var car := get_node("../Car")
@onready var status: Label = get_node("../HUD/Status")
@onready var title := status.text


func _process(delta: float) -> void:
	var pose: Transform3D = car.get_global_transform_interpolated()
	var heading := pose.basis.z.slide(Vector3.UP).normalized()
	if heading.is_zero_approx():
		heading = Vector3.BACK
	var desired := pose.origin + Vector3.UP * 2.65 - heading * 6.0
	var blend := 1.0 if position.distance_to(desired) > 10.0 else 1.0 - exp(-7.0 * delta)
	position = position.lerp(desired, blend)
	look_at(pose.origin + Vector3.UP * 0.85 + heading * 2.0)
	var gear_label := "R" if car.reversing else str(car.gear)
	status.text = "%s\n%3.0f km/h  |  %s  |  %4.0f RPM  |  %d/4 wheels grounded\nWASD / arrows or stick + triggers · R / Y reset" % [title, car.linear_velocity.length() * 3.6, gear_label, car.engine_rpm, car.grounded_wheels]
