extends Control

# The driver's phone: the bank, and later the people and the ride app.
signal repaid

const Hud := preload("res://scenes/career/driving_hud.gd")
const Style := preload("res://scenes/career/style.gd")
const Bank := preload("res://scenes/career/bank.gd")
const Cars := preload("res://scenes/career/cars.gd")
const PAGES := ["Bank", "People", "Work"]

var profile: RefCounted
var world: Node3D
var page := "Bank"
var tabs := HBoxContainer.new()
var body := VBoxContainer.new()
var close := Button.new()
var handset: Control


func _ready() -> void:
	name = "Phone"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(Style.DARK, 0.5)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	# A handset held up in front of the road.
	var case := PanelContainer.new()
	var look := Style.box(Color("12131a"), 26.0, 20.0, 34)
	look.set_border_width_all(7)
	look.border_color = Color("2a2b33")
	case.add_theme_stylebox_override("panel", look)
	Style.place(case, Rect2(0.5, 0, 0, 1), Rect2(-265, 26, 530, -52))
	add_child(case)
	handset = case
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	case.add_child(column)
	tabs.add_theme_constant_override("separation", 6)
	column.add_child(tabs)
	for label: String in PAGES:
		var tab := Button.new()
		tab.name = label
		tab.text = label
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(turn_to.bind(label))
		tabs.add_child(tab)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 3)
	scroll.add_child(body)
	close.text = "Put away" if Style.on_phone() else "Put away  (Tab)"
	Style.dress(close, false, 21)
	close.pressed.connect(toggle)
	column.add_child(close)
	hide()


func setup(owner_profile: RefCounted, owner_world: Node3D) -> void:
	profile = owner_profile
	world = owner_world


func _input(event: InputEvent) -> void:
	# While nobody is driving, these keys may be typing a name.
	if not visible and not (get_parent() as Control).visible:
		return
	if event.is_action_pressed(&"open_phone") or (visible and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"game_pause"))):
		if not visible and (get_tree().paused or not world.can_process()):
			return
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	visible = not visible
	get_tree().paused = visible
	preload("res://scenes/career/menu_sounds.gd").tell("open" if visible else "back")
	if visible:
		Style.arrive(handset, Vector2(0, 70), 0.28)
		turn_to(page)
		close.grab_focus()


func open_at(label: String) -> void:
	page = label
	if visible:
		turn_to(label)
	else:
		toggle()


func _exit_tree() -> void:
	if visible:
		get_tree().paused = false


func turn_to(label: String) -> void:
	page = label
	for tab: Button in tabs.get_children():
		Style.segment(tab, tab.name == label)
	for old in body.get_children():
		body.remove_child(old)
		old.queue_free()
	match label:
		"Bank": show_bank()
		"People": show_people()
		"Work": show_work()


func say(text: String, size_px := 20, colour := Style.WHITE, weight := 450) -> Label:
	var line := Style.text(text, size_px, colour, weight)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(line)
	return line


# A face with a name and a line about them.
func person_row(id: String, name_: String, about: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	body.add_child(row)
	row.add_child(Style.face(id, 74.0))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", -4)
	row.add_child(words)
	words.add_child(Style.text(name_, 26, Style.WHITE, 650))
	var small := Style.text(about, 18, Style.SOFT, 400)
	small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(small)


func show_bank() -> void:
	say("Theeram Bank", 21, Style.AMBER, 600)
	say(Hud.rupees(profile.balance), 52, Style.WHITE, 700)
	Style.fact(body, "Credit score", "%d, %s" % [profile.score, Bank.words(profile.score).to_lower()])
	Style.fact(body, "You can borrow", Hud.rupees(Bank.available(profile)))
	Style.space(body, 4)
	say("Pay on time, clear loans and earn good ratings to raise both.", 18, Style.SOFT, 400)
	if profile.loans.is_empty():
		Style.space(body, 8)
		say("No loans. Everything you earn is yours.")
	for loan: Dictionary in profile.loans:
		Style.space(body, 10)
		say(loan.name, 24, Style.WHITE, 650)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size.y = 6.0
		bar.max_value = loan.payment * loan.days
		bar.value = loan.payment * loan.days - loan.left
		bar.add_theme_stylebox_override("background", Style.box(Color(Style.WHITE, 0.16), 0.0, 0.0, 3))
		bar.add_theme_stylebox_override("fill", Style.box(Style.AMBER, 0.0, 0.0, 3))
		body.add_child(bar)
		say("%s left of %s" % [Hud.rupees(loan.left), Hud.rupees(loan.payment * loan.days)], 20)
		say("%s every morning at 6  ·  %d paid, %d missed" % [Hud.rupees(mini(loan.payment, loan.left)), loan.paid, loan.missed], 18, Style.SOFT, 400)
		Style.space(body, 4)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		body.add_child(row)
		for amount: int in [5000, 25000, loan.left]:
			var pay := Style.button(row, "Pay all" if amount == loan.left else "Pay %s" % Hud.rupees(amount), pay_off.bind(loan, amount), false, 18)
			pay.disabled = profile.balance < mini(amount, loan.left)
			pay.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func pay_off(loan: Dictionary, amount: int) -> void:
	profile.repay(loan, amount)
	repaid.emit()
	turn_to("Bank")


func show_people() -> void:
	const People := preload("res://scenes/world/people.gd")
	say("People", 21, Style.AMBER, 600)
	var met := 0
	for person in People.REGULARS:
		var done: int = profile.people.get(person.id, 0)
		if done == 0:
			continue
		met += 1
		Style.space(body, 6)
		person_row(person.id, person.name, "%s  ·  %d of %d rides" % [person.about, mini(done, person.story.size()), person.story.size()])
		say("“%s”" % person.story[mini(done, person.story.size()) - 1][1], 19)
		Style.space(body, 4)
		Style.line(body)
	if met < People.REGULARS.size():
		Style.space(body, 6)
		say("%d more people around here may ask for your number." % (People.REGULARS.size() - met) if met > 0 else "Nobody has your number yet. Drive well, and some passengers will ask for it.", 19, Style.SOFT, 400)


func show_work() -> void:
	person_row("driver_%02d" % (posmod(profile.face, 12) + 1), profile.driver, profile.licence)
	Style.space(body, 8)
	Style.fact(body, "Rating", "%.1f stars" % profile.rating if profile.rides > 0 else "No rides yet")
	Style.fact(body, "Rides", str(profile.rides))
	Style.fact(body, "Today", "%d rides, %s" % [profile.today.rides, Hud.rupees(profile.today.fares + profile.today.tips)])
	Style.fact(body, "Driven", "%d km" % int(profile.distance))
	Style.space(body, 12)
	say("Next", 21, Style.AMBER, 600)
	for goal in goals():
		say(goal, 20)
		Style.space(body, 5)


# What to aim for now. Never more than three.
func goals() -> Array[String]:
	const Fares := preload("res://scenes/world/career_fares.gd")
	const People := preload("res://scenes/world/people.gd")
	var result: Array[String] = []
	if profile.has_car() and not profile.car().registered:
		result.append("Register your car in Thottappally.")
	if profile.rides < Fares.APP_RIDES or profile.rating < Fares.APP_RATING:
		result.append("Reach %d rides and a %.1f rating to join the Vazhi ride app." % [Fares.APP_RIDES, Fares.APP_RATING])
	var uncle: int = profile.people.get("raghavan", 0)
	if profile.rides >= Fares.APP_RIDES and uncle < 4:
		result.append("Keep driving. Someone from your family has heard about you.")
	if profile.cars.size() == 1:
		var more: int = Bank.available(profile)
		result.append("Save for a second car." + (" The bank will lend %s more today." % Hud.rupees(more) if more > 0 else ""))
	elif uncle >= 4:
		result.append("Your uncle is ready to talk about the stand. That road opens in a later version.")
	if result.is_empty():
		result.append("Clear your loans, or just enjoy the road.")
	return result.slice(0, 3)
