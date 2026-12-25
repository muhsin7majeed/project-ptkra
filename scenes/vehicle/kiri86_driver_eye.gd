extends Marker3D


var drops := ShaderMaterial.new()
var rain_pane := MeshInstance3D.new()
var cockpit := false
var rain := 0.0


func _ready() -> void:
	var windshield := get_parent().find_child("kiri86_Windshield", true, false)
	var pane := windshield.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	drops.shader = preload("res://scenes/vehicle/windshield_rain.gdshader")
	rain_pane.mesh = pane.mesh
	rain_pane.material_override = drops
	rain_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain_pane.visible = false
	add_child(rain_pane)
	rain_pane.global_transform = pane.global_transform


func set_rain(amount: float) -> void:
	rain = amount
	rain_pane.visible = cockpit and rain > 0.0
	drops.set_shader_parameter("intensity", rain)


func set_cockpit(active: bool) -> void:
	cockpit = active
	set_rain(rain)
	for part in ["Windshield", "Glass_Driver", "Glass_Passenger", "Body_Glass"]:
		var glass := get_parent().find_child("kiri86_" + part, true, false) as Node3D
		glass.visible = not active
