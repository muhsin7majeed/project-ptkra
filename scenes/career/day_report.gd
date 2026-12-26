extends PanelContainer

# Each morning the bank collects, and this shows how the day went.
const Hud := preload("res://scenes/career/driving_hud.gd")
const Style := preload("res://scenes/career/style.gd")
const Bank := preload("res://scenes/career/bank.gd")
const SHOWN := 14.0

var left := 0.0
var column := VBoxContainer.new()


func _ready() -> void:
	name = "DayReport"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Style.box(Color(Style.DARK, 0.78), 22.0, 14.0, 4))
	column.add_theme_constant_override("separation", -1)
	add_child(column)
	hide()


func present(report: Dictionary) -> void:
	for old in column.get_children():
		old.free()
	line("Day %d" % report.day, "", 30, Style.AMBER)
	line("%d rides" % report.rides, Hud.rupees(report.fares + report.tips))
	if report.tips > 0:
		line("of which tips", Hud.rupees(report.tips), 18, Style.SOFT)
	if report.fuel > 0:
		line("Petrol", "-" + Hud.rupees(report.fuel))
	if report.payments > 0:
		line("Loan payment", "-" + Hud.rupees(report.payments))
	if report.missed > 0:
		line("Missed payment", Hud.rupees(report.missed), 21, Style.WARN)
		line("Late fee added to the loan", Hud.rupees(report.fee), 18, Style.SOFT)
	if report.after != report.score:
		line("Credit score %d" % report.after, "%+d" % (report.after - report.score), 18, Style.SOFT)
	left = SHOWN
	show()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN


func line(text: String, value := "", size_px := 21, colour := Style.WHITE) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	var name_label: Label = Style.text("", size_px, colour)
	name_label.text = text
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var amount: Label = Style.text("", size_px, colour)
	amount.text = value
	row.add_child(amount)
	column.add_child(row)


func _process(delta: float) -> void:
	if visible:
		left -= delta
		modulate.a = clampf(left, 0.0, 1.0)
		visible = left > 0.0
