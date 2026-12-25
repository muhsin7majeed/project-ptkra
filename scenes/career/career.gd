extends Control

const Save := preload("res://scenes/career/career_save.gd")
const District := preload("res://scenes/world/north_alappuzha.tscn")
const Hud := preload("res://scenes/career/driving_hud.gd")
const Cars := preload("res://scenes/career/cars.gd")
const Garage := preload("res://scenes/career/garage.gd")

var save_path := "user://career.cfg"
var save: Save
var world: Node3D
var clock: Label
var checkpoint_elapsed := 0.0
var hud: Hud
var unsaved_fares := 0
var touch: Control
var garage := Garage.new()
var loaded := false

@onready var buy_button: Button = $Menu/Options/Buy
@onready var continue_button: Button = $Menu/Options/Continue
@onready var message: Label = $Menu/Options/Message


func _ready() -> void:
	save = Save.new(save_path)
	buy_button.pressed.connect(buy)
	continue_button.pressed.connect(start_drive)
	$Menu.add_child(garage)
	$Menu.move_child(garage, 0)
	garage.setup($Menu/Options)
	garage.changed.connect(func(_id: String) -> void: refresh_menu())
	if FileAccess.file_exists(save_path):
		var error := save.restore()
		if error != OK:
			buy_button.hide()
			continue_button.disabled = true
			message.text = "Could not read the career save: %s" % error_string(error)
			garage.changed.disconnect(garage.changed.get_connections()[0].callable)
			return
		loaded = true
		garage.show_car(save.car)
	refresh_menu()
	(continue_button if continue_button.visible else buy_button).grab_focus()


func refresh_menu() -> void:
	var id := garage.selected
	var car: Dictionary = Cars.LIST[id]
	var mine := loaded and id in save.owned
	continue_button.visible = mine
	buy_button.visible = not mine
	continue_button.text = "Drive %s" % car.name
	if not loaded:
		buy_button.text = "Buy %s  ·  %s loan" % [car.name, Hud.rupees(car.price)]
		message.text = "Choose a used car, then drive it to registration.\nRepay when you want. No interest or deadlines."
		return
	buy_button.text = "Buy %s  ·  %s" % [car.name, Hud.rupees(car.price)]
	buy_button.disabled = save.balance < car.price
	message.text = "Wallet %s" % Hud.rupees(save.balance)
	message.text += "  ·  Loan %s" % Hud.rupees(save.debt) if save.debt > 0 else "  ·  Loan paid"
	if buy_button.visible and buy_button.disabled:
		message.text += "\nEarn %s more to buy this car." % Hud.rupees(car.price - save.balance)


# The first car comes with a loan. Later cars are paid for from the wallet.
func buy() -> void:
	var id := garage.selected
	var price: int = Cars.LIST[id].price
	if world != null or (loaded and (id in save.owned or save.balance < price)) or (not loaded and FileAccess.file_exists(save_path)):
		return
	var garage_before := save.owned.duplicate()
	var car_before := save.car
	save.car = id
	if loaded:
		save.owned.append(id)
	else:
		save.owned.assign([id])
	var error := save.store(true, save.balance - price, save.debt) if loaded and save.registered else save.store(false, save.balance - price if loaded else 0, save.debt if loaded else price)
	if error != OK:
		save.owned.assign(garage_before)
		save.car = car_before
		message.text = "Could not save the purchase: %s" % error_string(error)
		return
	loaded = true
	start_drive()


func start_drive() -> void:
	if world != null:
		return
	if garage.selected in save.owned and save.car != garage.selected:
		save.car = garage.selected
		var error := save.store(save.registered, save.balance, save.debt)
		if error != OK:
			message.text = "Could not save the change: %s" % error_string(error)
			return
	$Menu.hide()
	world = District.instantiate()
	world.vehicle_scene = load(Cars.LIST[save.car].scene)
	world.career_mode = true
	world.needs_registration = not save.registered
	world.registration_requested.connect(register_car)
	world.fare_paid.connect(credit_fare)
	add_child(world)
	var traffic := preload("res://scenes/traffic/traffic.gd").new()
	traffic.name = "Traffic"
	world.add_child(traffic)
	traffic.setup(world)
	var quiet := preload("res://scenes/traffic/lane_traffic.gd").new()
	quiet.name = "LaneTraffic"
	world.add_child(quiet)
	quiet.setup(world, traffic)
	hud = Hud.new()
	world.get_node("HUD").add_child(hud)
	hud.setup(world)
	hud.pause.garage_requested.connect(open_garage)
	clock = hud.clock
	advance_time(0.0)
	if OS.has_feature("android"):
		enable_touch()
	update_ledger("Follow the marked route to registration" if not save.registered else "Unfinished fares are not resumed")


# Going back to the garage drops an unfinished fare, like quitting does.
func open_garage() -> void:
	if checkpoint() != OK:
		update_ledger("Could not save driving progress")
		return
	hud.pause.toggle()
	world.queue_free()
	world = null
	hud = null
	touch = null
	$Menu.show()
	garage.show_car(save.car)
	continue_button.grab_focus()


func enable_touch() -> void:
	# Phones have far more pixels than detail needs; the HUD stays sharp.
	if OS.has_feature("android"):
		get_viewport().scaling_3d_scale = 0.8
	touch = preload("res://scenes/career/mobile_controls.gd").new()
	touch.name = "Touch"
	world.get_node("HUD").add_child(touch)
	touch.get_node("fare_accept").hide()
	hud.use_touch()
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
	hud.set_money(save.balance + unsaved_fares, save.debt)
	if touch:
		touch.get_node("fare_switch").visible = save.registered
		touch.get_node("career_repay").visible = save.debt > 0 and save.balance + unsaved_fares > 0
	if not notice.is_empty():
		hud.say(notice)
