extends Control

# Runs a career: title, intro and licence, showroom, test drives, driving and
# the daily accounts. The world, the profile and each screen know nothing of one
# another; they meet here.
const Profile := preload("res://scenes/career/profile.gd")
const District := preload("res://scenes/world/north_alappuzha.tscn")
const Hud := preload("res://scenes/career/driving_hud.gd")
const Mix := preload("res://scenes/career/sound_mix.gd")
const Arrival := preload("res://scenes/career/arrival.gd")
const Cars := preload("res://scenes/career/cars.gd")
const Settings := preload("res://scenes/career/settings.gd")
const PETROL := 105.0 # Rupees a litre.
const CHECKPOINT := 30.0

var save_path := "user://career.cfg"
var profile: Profile
var world: Node3D
var hud: Hud
var clock: Label
var phone: Control
var report: Control
var touch: Control
var loading: CanvasLayer
var intro: CanvasLayer
var curtain := preload("res://scenes/career/curtain.gd").new()
var radio := preload("res://scenes/career/radio.gd").new()
var arrival: CanvasLayer
var desk: Control
var licence: Control
var showroom := preload("res://scenes/career/showroom.gd").new()
var title := preload("res://scenes/career/title_screen.gd").new()
# Checks build the world in one go. The game shows a loading screen.
var staged := DisplayServer.get_name() != "headless"
var rng := RandomNumberGenerator.new()
var checkpoint_elapsed := 0.0
var testing := {} # The car on a test drive, or empty.
var front := CanvasLayer.new() # Showroom and licence, over the HUD.
var last_spot := Vector3.INF


func _ready() -> void:
	enable_pad_menus()
	Settings.restore()
	Settings.apply(get_tree())
	rng.randomize()
	front.layer = 30
	add_child(front)
	front.add_child(showroom)
	add_child(title)
	title.drive_requested.connect(start_drive)
	title.garage_requested.connect(open_garage_menu)
	title.restart_requested.connect(restart)
	showroom.test_requested.connect(func(choice: Dictionary) -> void: curtain.through(start_test.bind(choice), 0.75))
	showroom.bought.connect(func(choice: Dictionary, deposit: int, offer: Dictionary) -> void: curtain.through(buy.bind(choice, deposit, offer), 0.75))
	showroom.chosen.connect(func(index: int) -> void:
		if index < 0:
			choose_car(index)
		else:
			curtain.through(choose_car.bind(index)))
	showroom.left.connect(func() -> void:
		if world == null or profile.has_car():
			curtain.through(leave_showroom)
		else:
			leave_showroom())
	load_profile()
	show_title()
	if staged:
		showroom.prepare_ahead(preload("res://scenes/traffic/traffic.gd").model_files())


func load_profile() -> void:
	profile = Profile.new(save_path)
	Mix.restore()
	add_child(curtain)
	add_child(radio)
	radio.tuned.connect(func(station: String, track: String) -> void:
		if hud != null:
			hud.show_station(station, track))
	add_child(preload("res://scenes/career/menu_sounds.gd").new())
	add_child(preload("res://scenes/career/frame_keeper.gd").new())
	var error := profile.restore()
	if profile.set_aside:
		title.say("Your earlier career used the old rules, so it was set aside as career.cfg.old.")
	elif error != OK and error != ERR_FILE_NOT_FOUND:
		title.say("The career save could not be read: %s. Start a new career to continue." % error_string(error))
		title.broken = true


# The engine's own menu actions have no gamepad buttons.
static func enable_pad_menus() -> void:
	for pair: Array in [[&"ui_accept", JOY_BUTTON_A], [&"ui_cancel", JOY_BUTTON_B]]:
		var press := InputEventJoypadButton.new()
		press.button_index = pair[1]
		press.device = -1
		if not InputMap.action_has_event(pair[0], press):
			InputMap.action_add_event(pair[0], press)


func show_title() -> void:
	title.greet(FileAccess.file_exists(save_path), profile.has_car())


# Keeps the old career beside the new one instead of deleting it.
func restart() -> void:
	if world != null:
		return
	if FileAccess.file_exists(save_path):
		var error := DirAccess.rename_absolute(save_path, save_path + ".old")
		if error != OK:
			title.say("Could not set the old career aside: %s" % error_string(error))
			return
	get_tree().paused = false
	title.broken = false
	profile = Profile.new(save_path)
	start_drive()


func open_garage_menu() -> void:
	if profile.has_car():
		title.hide()
		showroom.open(profile, false)


func start_drive() -> void:
	if world != null or title.broken:
		return
	title.hide()
	showroom.hide()
	world = District.instantiate()
	world.career_mode = true
	world.profile = profile
	world.car_choice = profile.car() if profile.has_car() else {"id": Cars.FIRST}
	world.carless = not profile.has_car()
	world.needs_registration = profile.has_car() and not profile.car().registered
	world.start_pose = saved_spot()
	world.registration_requested.connect(register_car)
	world.fare_paid.connect(credit_fare)
	world.add_to_group(&"career_world")
	if staged:
		loading = preload("res://scenes/career/loading_screen.gd").new()
		add_child(loading)
		loading.show_step("Starting the engine", 0.0)
		world.staged = true
		world.loading.connect(loading.show_step)
		await get_tree().process_frame
	add_child(world)
	if not world.complete:
		await world.built
	Settings.apply_world(world)
	if staged:
		loading.show_step("Waking the traffic", 0.6)
		await get_tree().process_frame
	var traffic := preload("res://scenes/traffic/traffic.gd").new()
	traffic.name = "Traffic"
	world.add_child(traffic)
	traffic.setup(world)
	var quiet := preload("res://scenes/traffic/lane_traffic.gd").new()
	quiet.name = "LaneTraffic"
	world.add_child(quiet)
	quiet.setup(world, traffic)
	if staged:
		await warm_up()
	build_hud()
	advance_time(0.0)
	if staged:
		# Two hidden frames draw the first real view.
		await get_tree().process_frame
		await get_tree().process_frame
		loading.leave()
		loading = null
	if profile.has_car():
		fit_car()
		arrive()
		hud.say("Follow the marked route to registration" if world.needs_registration else "Good to see you, %s" % first_name())
	else:
		begin_story()


func build_hud() -> void:
	hud = Hud.new()
	world.get_node("HUD").add_child(hud)
	hud.setup(world)
	hud.pause.garage_requested.connect(curtain.through.bind(open_garage))
	hud.pause.test_ended.connect(func() -> void:
		hud.pause.toggle()
		curtain.through(end_test))
	if Mix.has_desk():
		desk = preload("res://scenes/career/sound_desk.gd").new()
		hud.add_child(desk)
		hud.pause.settings.desk_requested.connect(func() -> void:
			hud.pause.settings.close()
			hud.pause.toggle()
			desk.show())
	clock = hud.clock
	report = preload("res://scenes/career/day_report.gd").new()
	hud.add_child(report)
	phone = preload("res://scenes/career/phone.gd").new()
	hud.add_child(phone)
	phone.setup(profile, world)
	phone.repaid.connect(update_ledger)
	world.get_node("Car").refitted.connect(fit_car)
	if preload("res://scenes/career/style.gd").on_phone():
		enable_touch()
	update_ledger()


# Draws one of every model, so nothing has to be prepared while driving.
func warm_up() -> void:
	var samples := preload("res://scenes/world/warm_up.gd").new()
	world.add_child(samples)
	samples.gather(world)
	var grove: Node3D = world.get_node("Grove")
	for home: Array in grove.HOMES:
		var model := (home[0] as PackedScene).instantiate()
		samples.gather(model)
		model.free()
	for plant: String in grove.Kit.KINDS:
		samples.gather_mesh(grove.Kit.mesh(plant))
	world.visible = true
	await samples.draw(func(share: float) -> void: loading.show_step("Getting everything ready", 0.66 + 0.32 * share))
	world.get_node("Camera").make_current()
	world.process_mode = Node.PROCESS_MODE_INHERIT


# --- The opening -----------------------------------------------------------

func begin_story() -> void:
	park_away(true)
	if profile.driver.is_empty():
		intro = preload("res://scenes/career/intro.gd").new()
		add_child(intro)
		intro.setup(world)
		intro.finished.connect(curtain.through.bind(ask_licence))
	else:
		visit_showroom()


func ask_licence() -> void:
	intro.close()
	intro = null
	watch_showroom()
	licence = preload("res://scenes/career/licence_screen.gd").new()
	front.add_child(licence)
	licence.signed.connect(sign_licence)


func sign_licence(driver: String, face: int) -> void:
	profile.driver = driver
	profile.face = face
	profile.licence = "KL04 %d %07d" % [2026, rng.randi_range(100000, 9999999)]
	if checkpoint() != OK:
		return
	curtain.through(func() -> void:
		licence.queue_free()
		licence = null
		visit_showroom())


func first_name() -> String:
	return profile.driver.split(" ", false)[0] if not profile.driver.strip_edges().is_empty() else "driver"


# With no car yet, the empty body waits out of sight and the HUD is hidden.
func park_away(away: bool) -> void:
	var car: RigidBody3D = world.get_node("Car")
	car.freeze = away
	car.visible = not away
	hud.visible = not away
	if touch:
		touch.visible = not away
	world.get_node("Audio").process_mode = Node.PROCESS_MODE_DISABLED if away else Node.PROCESS_MODE_INHERIT
	var engine: AudioStreamPlayer = world.get_node("Audio/Engine")
	engine.stream_paused = away


# A still view of the showroom behind the licence.
func watch_showroom() -> void:
	var view: Camera3D = world.get_node("Camera")
	view.set_process(false)
	var frame: Transform3D = world.layout.sites[0].frame
	world.get_node("Car").global_position = frame * Vector3(0, 1.0, -12.0)
	view.global_position = frame * Vector3(-13.0, 3.6, 9.0)
	view.look_at(frame * Vector3(6.0, 2.6, -18.0))
	view.make_current()


# --- Showroom and test drives ----------------------------------------------

func visit_showroom() -> void:
	watch_showroom()
	park_away(true)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	showroom.open(profile, true)


func leave_showroom() -> void:
	if world == null:
		showroom.hide()
		show_title()
	elif profile.has_car():
		return_to_car()
	else:
		showroom.message.text = "You need a car to begin. The Ace is within reach, and test drives are free."


func return_to_car() -> void:
	showroom.hide()
	world.process_mode = Node.PROCESS_MODE_INHERIT
	park_away(false)
	var view: Camera3D = world.get_node("Camera")
	view.set_process(true)
	view.last_position = Vector3.INF
	view.make_current()


# The view glides to its place behind the car. A name shows a new car off first.
func arrive(title := "", below := "") -> void:
	if curtain.plain or not hud.visible:
		return
	if is_instance_valid(arrival):
		arrival.finish()
	arrival = Arrival.new()
	add_child(arrival)
	arrival.setup(world, hud, touch)
	# Let the car settle on its springs behind the curtain first.
	arrival.set_process(false)
	await get_tree().create_timer(0.5).timeout
	if not is_instance_valid(arrival):
		return
	arrival.set_process(true)
	if title:
		arrival.show_off(title, below)
	else:
		arrival.glide()


func start_test(choice: Dictionary) -> void:
	testing = choice.duplicate()
	var car: RigidBody3D = world.get_node("Car")
	if profile.has_car():
		keep_fuel()
	car.refit(testing)
	car.fuel = INF
	world.get_node("Places").stand_cones()
	set_down(world.get_node("Places").yard_start)
	return_to_car()
	arrive()
	hud.testing = Cars.full_name(testing.id, testing.version)
	hud.say("Try the cones, the slope and the rough patch")


func end_test() -> void:
	if testing.is_empty():
		return
	testing = {}
	hud.testing = ""
	if profile.has_car():
		world.get_node("Car").refit(profile.car())
		set_down(world.get_node("Places").showroom_bay)
	showroom.back_from_test = true
	visit_showroom()


func set_down(pose: Transform3D) -> void:
	var car: RigidBody3D = world.get_node("Car")
	pose.origin.y += 0.12
	car.spawn = pose
	car.global_transform = pose
	car.reset_pending = true
	car.reset_physics_interpolation()


func buy(choice: Dictionary, deposit: int, offer: Dictionary) -> void:
	if world == null:
		return
	if profile.has_car():
		keep_fuel()
	var before := profile.balance
	profile.buy(choice.id, choice.version, choice.colour, deposit, offer, rng)
	if checkpoint() != OK:
		profile.cars.pop_back()
		profile.balance = before
		profile.active = maxi(0, profile.cars.size() - 1)
		if not offer.is_empty():
			profile.loans.pop_back()
		showroom.message.text = "Could not save the purchase. Nothing was charged."
		return
	drive_off()


# The new car waits outside with its papers still to be done.
func drive_off() -> void:
	world.get_node("Car").refit(profile.car())
	set_down(world.get_node("Places").delivery)
	world.carless = false
	if profile.car().registered:
		world.needs_registration = false
		world.enable_fares()
	else:
		world.require_registration()
	return_to_car()
	fit_car()
	var now := profile.car()
	arrive("%s %s" % [Cars.LIST[now.id].maker, Cars.LIST[now.id].name], "%s. First, drive it to the registration office." % ["Paid in full" if profile.loan_for(now.plate).is_empty() else "%s a day to Theeram Bank" % Hud.rupees(profile.loan_for(now.plate).payment)])
	update_ledger("Drive to the registration office in Thottappally" if world.needs_registration else "")


# Called for the garage's own list. -1 means a car was sold.
func choose_car(index: int) -> void:
	if index < 0:
		checkpoint()
		return
	profile.active = index
	if checkpoint() == OK:
		start_drive()


func open_garage() -> void:
	if not testing.is_empty():
		hud.pause.toggle()
		end_test()
		return
	if checkpoint() != OK:
		hud.say("Could not save driving progress")
		return
	hud.pause.toggle()
	close_world()
	showroom.open(profile, false)


func close_world() -> void:
	world.queue_free()
	world = null
	hud = null
	phone = null
	touch = null


# --- Driving ---------------------------------------------------------------

func enable_touch() -> void:
	touch = preload("res://scenes/career/mobile_controls.gd").new()
	touch.name = "Touch"
	world.get_node("HUD").add_child(touch)
	# Under the HUD, so the map, phone and pause cover the driving keys.
	world.get_node("HUD").move_child(touch, hud.get_index())
	touch.hud = hud
	hud.use_touch()
	update_ledger()


func fit_car() -> void:
	if not testing.is_empty() or not profile.has_car():
		return
	var car: RigidBody3D = world.get_node("Car")
	car.fuel = profile.car().fuel
	car.mileage = Cars.mileage(profile.car().id, profile.car().version)
	last_spot = Vector3.INF
	meet_fares()


# Fares come and go with registration, so hook them up whenever a car is ready.
func meet_fares() -> void:
	var fares := world.get_node_or_null("TaxiFares")
	if fares == null:
		return
	fares.comfort = Cars.comfort(profile.car().id, profile.car().version)
	if not fares.said.is_connected(hud.speak):
		fares.said.connect(hud.speak)
		fares.rang.connect(hud.ring)


func keep_fuel() -> void:
	if world != null and profile.has_car() and testing.is_empty():
		var litres: float = world.get_node("Car").fuel
		if is_finite(litres):
			profile.car().fuel = litres


func _physics_process(delta: float) -> void:
	if world == null or hud == null or not hud.visible or not world.can_process():
		return
	var car: RigidBody3D = world.get_node("Car")
	if testing.is_empty() and profile.has_car():
		if last_spot != Vector3.INF:
			var moved := car.global_position.distance_to(last_spot) / 1000.0
			if moved < 0.05: # Resets and new starts aren't driving.
				profile.car().km += moved
				profile.distance += moved
		last_spot = car.global_position
	hud.offer_action(action_here(car))
	if car.has_node("Plates") and testing.is_empty():
		car.get_node("Plates").set_free(not on_trip(), world.weather.lamps_on)


# What the action key would do at this spot.
func action_here(car: RigidBody3D) -> Dictionary:
	if car.linear_velocity.length() > 0.6:
		return {}
	if not testing.is_empty():
		return {}
	var places: Node3D = world.get_node("Places")
	if in_bay(places.showroom_bay, car) and not on_trip():
		return {"text": "Enter the showroom", "do": curtain.through.bind(enter_showroom)}
	for bay: Transform3D in places.pumps:
		if in_bay(bay, car):
			var room: float = Cars.LIST[profile.car().id].tank - car.fuel
			if room < 0.5:
				return {}
			var cost := ceili(room * PETROL)
			if profile.balance >= cost:
				return {"text": "Fill up  ·  %s" % Hud.rupees(cost), "do": fill_up.bind(cost, room)}
			if profile.balance >= 100:
				return {"text": "Petrol for %s" % Hud.rupees(profile.balance), "do": fill_up.bind(profile.balance, profile.balance / PETROL)}
	return {}


static func in_bay(bay: Transform3D, car: Node3D) -> bool:
	var local := bay.affine_inverse() * car.global_position
	return absf(local.x) < 2.2 and absf(local.z) < 3.6 and absf(local.y) < 1.5


func on_trip() -> bool:
	var fares := world.get_node_or_null("TaxiFares")
	return fares != null and fares.accepted


func enter_showroom() -> void:
	keep_fuel()
	if checkpoint() == OK:
		visit_showroom()


func fill_up(cost: int, litres: float) -> void:
	if profile.spend(cost, "fuel"):
		world.get_node("Car").fuel += litres
		keep_fuel()
		checkpoint()
		update_ledger("Filled up")


func _process(delta: float) -> void:
	if world != null and hud != null and hud.visible and world.can_process():
		advance_time(delta)


func advance_time(delta: float) -> void:
	var morning := profile.pass_time(delta) if profile.has_car() and testing.is_empty() else {}
	# The first morning is always fine.
	world.weather.fair = profile.day == 1 and profile.seconds < 11.0 * 3600.0
	world.weather.apply_time(profile.seconds)
	clock.text = "Day %d  ·  %02d:%02d" % [profile.day, int(profile.seconds / 3600.0), int(profile.seconds / 60.0) % 60]
	if not morning.is_empty():
		report.present(morning)
		checkpoint()
		update_ledger("The bank could not collect today’s payment" if morning.missed > 0 else "")
	checkpoint_elapsed += delta
	if checkpoint_elapsed >= CHECKPOINT:
		checkpoint_elapsed = 0.0
		if checkpoint() != OK:
			hud.say("Could not save driving progress")


func checkpoint() -> Error:
	keep_fuel()
	if world != null and hud != null and profile.has_car() and testing.is_empty() and world.get_node("Car").visible:
		var pose: Transform3D = world.get_node("Car").transform
		profile.notes["spot"] = [pose.origin.x, pose.origin.y, pose.origin.z, atan2(pose.basis.z.x, pose.basis.z.z)]
	return profile.store()


# The road nearest to where the player stopped last time.
func saved_spot() -> Variant:
	var spot: Variant = profile.notes.get("spot")
	if not profile.has_car() or not spot is Array or spot.size() != 4:
		return null
	for value: Variant in spot:
		if not value is float or not is_finite(value):
			return null
	return Transform3D(Basis(Vector3.UP, spot[3]), Vector3(spot[0], maxf(0.0, spot[1]) + 0.12, spot[2]))


func _exit_tree() -> void:
	if world != null and hud != null and profile.has_car() and checkpoint() != OK:
		push_error("Could not save driving progress on exit.")


func register_car() -> void:
	if not profile.has_car() or profile.car().registered:
		return
	profile.car().registered = true
	if checkpoint() != OK:
		profile.car().registered = false
		hud.say("Could not save registration")
		return
	world.get_node("Car/Plates").show_plate(profile.car().plate, true)
	world.enable_fares()
	meet_fares()
	update_ledger("Registered  ·  %s. You are a taxi driver now." % profile.car().plate.replace("|", " "))


func credit_fare(amount: int) -> void:
	var fares := world.get_node("TaxiFares")
	profile.finish_ride(amount - fares.tip, fares.tip, fares.stars, fares.jobs[fares.offer].metres / 1000.0)
	update_ledger("" if checkpoint() == OK else "Could not save the fare")


func _unhandled_input(event: InputEvent) -> void:
	if world == null:
		if showroom.visible and event.is_action_pressed(&"ui_cancel"):
			leave_showroom()
			get_viewport().set_input_as_handled()
		return
	if hud == null or not hud.visible:
		return
	if event.is_action_pressed(&"fare_accept") and hud.act():
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"radio_next"):
		radio.turn_dial()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"sound_desk") and desk != null:
		if desk.visible:
			desk.close()
		else:
			desk.show()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"career_repay") and testing.is_empty():
		phone.open_at("Bank")
		get_viewport().set_input_as_handled()


func update_ledger(notice := "") -> void:
	if hud == null:
		return
	hud.set_money(profile.balance, profile.daily_payment(), profile.owes())
	if not notice.is_empty():
		hud.say(notice)
