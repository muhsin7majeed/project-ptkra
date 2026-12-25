extends Marker3D


func set_cockpit(active: bool) -> void:
	for part in ["Windshield", "Glass_Driver", "Glass_Passenger", "Body_Glass"]:
		var glass := get_parent().find_child("kiri86_" + part, true, false) as Node3D
		glass.visible = not active
