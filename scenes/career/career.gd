extends Control

const Save := preload("res://scenes/career/career_save.gd")
const District := preload("res://scenes/world/north_alappuzha.tscn")
const Kiri := preload("res://scenes/vehicle/kiri86.tscn")

var save_path := "user://career.cfg"
var save: Save
var world: Node3D
var clock: Label
var checkpoint_elapsed := 0.0
var ledger: Label
var unsaved_fares := 0
var touch: Control

@onready var buy_button: Button = $Menu/Options/Buy
@onready var continue_button: Button = $Menu/Options/Continue
@onready var message: Label = $Menu/Options/Message


func _ready() -> void:
	save = Save.new(save_path)
	buy_button.text = "Buy Kiri ’86 · ₹%d loan" % Save.STARTING_DEBT
	buy_button.pressed.connect(buy)
	continue_button.pressed.connect(start_drive)
	if not FileAccess.file_exists(save_path):
		continue_button.hide()
		buy_button.grab_focus()
		return
	buy_button.hide()
	var error := save.restore()
	if error != OK:
		continue_button.disabled = true
		message.text = "Could not read the career save: %s" % error_string(error)
		return
	message.text = "Kiri ’86 · ₹%d balance · ₹%d loan remaining" % [save.balance, save.debt]
	continue_button.grab_focus()


func buy() -> void:
	if world != null or FileAccess.file_exists(save_path):
		return
	var error := save.store(false, 0, Save.STARTING_DEBT)
	if error != OK:
		message.text = "Could not save the purchase: %s" % error_string(error)
		return
	start_drive()


func start_drive() -> void:
	if world != null:
		return
	$Menu.hide()
	world = District.instantiate()
	world.vehicle_scene = Kiri
	world.career_mode = true
	world.needs_registration = not save.registered
	world.registration_requested.connect(register_car)
	world.fare_paid.connect(credit_fare)
	add_child(world)
	var trip_status := world.get_node("HUD/TripStatus") as Label
	clock = Label.new()
	clock.label_settings = trip_status.label_settings
	trip_status.get_parent().add_child(clock)
	clock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	clock.offset_left = -40.0
	clock.offset_right = 40.0
	clock.offset_top = 22.0
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	advance_time(0.0)
	ledger = Label.new()
	ledger.position = Vector2(26.0, 249.0)
	ledger.label_settings = trip_status.label_settings
	trip_status.get_parent().add_child(ledger)
	if OS.has_feature("android"):
		enable_touch()
	update_ledger("Follow the marked route to registration" if not save.registered else "Unfinished fares are not resumed")


func enable_touch() -> void:
	touch = preload("res://scenes/career/mobile_controls.gd").new()
	touch.name = "Touch"
	world.get_node("HUD").add_child(touch)
	world.get_node("Camera").compact_hud = true
	world.get_node("HUD/Status").position = Vector2(54, 20)
	world.get_node("HUD/TripStatus").position = Vector2(54, 56)
	ledger.position = Vector2(54, 182)
	var attribution := world.get_node("HUD/Attribution") as Label
	attribution.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	attribution.position.y -= 12
	update_ledger()


func _process(delta: float) -> void:
	if world != null:
		advance_time(delta)


func advance_time(delta: float) -> void:
	save.seconds = fmod(save.seconds + delta * 12.0, 86400.0)
	world.weather.apply_time(save.seconds)
	clock.text = "%02d:%02d" % [int(save.seconds / 3600.0), int(save.seconds / 60.0) % 60]
	checkpoint_elapsed += delta
	if checkpoint_elapsed >= 30.0:
		checkpoint_elapsed = 0.0
		if checkpoint() != OK:
			update_ledger("Could not save driving progress")


func checkpoint() -> Error:
	var error := save.store(save.registered, save.balance + unsaved_fares, save.debt)
	if error == OK:
		unsaved_fares = 0
	return error


func _exit_tree() -> void:
	if world != null and checkpoint() != OK:
		push_error("Could not save driving progress on exit.")


func register_car() -> void:
	if save.registered:
		return
	var error := save.store(true, save.balance, save.debt)
	if error != OK:
		update_ledger("Could not save registration: %s" % error_string(error))
		return
	world.enable_fares()
	update_ledger("Registered · roadside fares unlocked")


func credit_fare(amount: int) -> void:
	unsaved_fares += amount
	var error := checkpoint()
	if error == OK:
		update_ledger()
	else:
		update_ledger("Could not save fare: %s" % error_string(error))


func _unhandled_input(event: InputEvent) -> void:
	if world != null and event.is_action_pressed(&"career_repay"):
		repay()
		get_viewport().set_input_as_handled()


func repay() -> void:
	var amount := mini(save.balance + unsaved_fares, save.debt)
	if amount == 0:
		update_ledger("No loan remaining" if save.debt == 0 else "Earn a fare before repaying")
		return
	var error := save.store(save.registered, save.balance + unsaved_fares - amount, save.debt - amount)
	if error != OK:
		update_ledger("Could not save repayment: %s" % error_string(error))
		return
	unsaved_fares = 0
	update_ledger("Loan paid off · keep driving" if save.debt == 0 else "Repaid ₹%d" % amount)


func update_ledger(notice := "") -> void:
	ledger.text = "Wallet ₹%d   ·   Loan ₹%d" % [save.balance + unsaved_fares, save.debt]
	if touch:
		touch.get_node("fare_switch").visible = save.registered
		touch.get_node("career_repay").visible = save.debt > 0 and save.balance + unsaved_fares > 0
	else:
		if save.debt > 0:
			ledger.text += "   ·   P / D-pad ↓ repay"
		ledger.text += "\nH / LB headlights"
	if not notice.is_empty():
		ledger.text += "\n" + notice
