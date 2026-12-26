extends Control

# The big map, with the open requests beside it. The game waits while it is up.
const Hud := preload("res://scenes/career/driving_hud.gd")
const Style := preload("res://scenes/career/style.gd")
const Stops := preload("res://scenes/world/career_stops.gd")
const PICKUP := Color("ffc93c")
const DROPOFF := Color("5fe0b7")
const BELOW := ["Thottappally Lane", "Thottappally NH66", "Kumarakodi Road", "Kumarakodi West", "Thyveedu Junction", "Kanakaalipalam", "Kaduvankulangara", "Karakkadu"]
const BESIDE := ["Karuvatta"]

var world: Node3D
var fares: Node
var chart := Control.new()
var list := VBoxContainer.new()
var title: Label = Style.text("", 46, Style.WHITE, 700, 75)
var hint: Label = Style.text("", 19, Style.SOFT, 400)
var close := Button.new()
var cancel := Button.new()
var rows: Array[Button] = []
var shown := -1 # The request whose route is drawn.
var approach := PackedVector2Array()
var trip_line := PackedVector2Array()
var zoom := 1.0
var pan := Vector2.ZERO
var land := Rect2()


func setup(owner_world: Node3D) -> void:
	name = "MapScreen"
	world = owner_world
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("12131a")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 26)
	add_child(margin)
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 24)
	margin.add_child(halves)
	var side_panel := VBoxContainer.new()
	side_panel.custom_minimum_size.x = 372.0
	side_panel.add_theme_constant_override("separation", 10)
	halves.add_child(side_panel)
	side_panel.add_child(title)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side_panel.add_child(hint)
	list.add_theme_constant_override("separation", 10)
	side_panel.add_child(list)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_panel.add_child(gap)
	for item: Array in [[cancel, "Cancel this trip", cancel_trip], [close, "Back to driving" if Style.on_phone() else "Back to driving  (M)", toggle]]:
		var button: Button = item[0]
		button.text = item[1]
		Style.dress(button, false, 21)
		button.pressed.connect(item[2])
		side_panel.add_child(button)
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	frame.add_theme_stylebox_override("panel", Style.box(Color("5d7f58"), 0.0, 0.0, 6))
	halves.add_child(frame)
	frame.add_child(chart)
	# Thumbs have no wheel to turn.
	var glasses := VBoxContainer.new()
	glasses.add_theme_constant_override("separation", 8)
	Style.place(glasses, Rect2(1, 0, 0, 0), Rect2(-94, 40, 56, 0))
	add_child(glasses)
	for pair: Array in [["plus-bold", 1.4], ["minus-bold", 1.0 / 1.4]]:
		var glass := Button.new()
		glass.icon = Style.icon(pair[0])
		glass.focus_mode = Control.FOCUS_NONE
		Style.dress(glass, false, 15)
		glass.custom_minimum_size = Vector2(56, 52)
		glass.expand_icon = true
		glass.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glass.pressed.connect(magnify.bind(pair[1]))
		glasses.add_child(glass)
	chart.draw.connect(draw_chart)
	chart.gui_input.connect(move_chart)
	var ring: PackedVector2Array = world.road_map().roads[0]
	land = Rect2(ring[0], Vector2.ZERO)
	for point in ring:
		land = land.expand(point)
	land = land.grow(110.0)
	hide()


func _input(event: InputEvent) -> void:
	# While nobody is driving, these keys may be typing a name.
	if not visible and not (get_parent() as Control).visible:
		return
	if event.is_action_pressed(&"open_map") or (visible and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"game_pause"))):
		if not visible and get_tree().paused:
			return
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	visible = not visible
	get_tree().paused = visible
	preload("res://scenes/career/menu_sounds.gd").tell("open" if visible else "back")
	if visible:
		Style.arrive(self, Vector2.ZERO, 0.22)
		zoom = 1.0
		pan = Vector2.ZERO
		fill()


func _exit_tree() -> void:
	if visible:
		get_tree().paused = false


func fill() -> void:
	fares = world.get_node_or_null("TaxiFares")
	for row in rows:
		row.queue_free()
	rows.clear()
	shown = -1
	approach = PackedVector2Array()
	trip_line = PackedVector2Array()
	cancel.visible = fares != null and fares.accepted and fares.trip.stage != 2
	if fares == null and not world.needs_registration:
		title.text = "Map"
		hint.text = ""
	elif fares == null:
		title.text = "Register your taxi"
		hint.text = "Drive to the marked bay to register. Passengers will ask for rides after that."
		approach = way(car_spot(), world.registration_bay.origin)
	elif fares.accepted:
		var job: Dictionary = fares.jobs[fares.offer]
		title.text = "Your trip  %s" % Hud.rupees(job.fare)
		hint.text = "%s  →  %s\n%s" % [Stops.LIST[job.from].name, Stops.LIST[job.to].name, Hud.distance(job.metres)]
		show_job(fares.offer)
	else:
		title.text = "Looking for work"
		hint.text = "People wait at the named stops. Drive past and their request appears. Night and rain pay more."
		if not fares.has_app():
			hint.text += "\nThe Vazhi ride app opens after %d rides with a rating of %.1f." % [fares.APP_RIDES, fares.APP_RATING]
		for i: int in fares.jobs.size():
			var job: Dictionary = fares.jobs[i]
			# Only what the driver could know: calls, and people already in sight.
			if job.kind == "street" and fares.gap_to(job) > fares.SHOWN:
				continue
			var row := Button.new()
			Style.dress(row, false, 19)
			row.alignment = HORIZONTAL_ALIGNMENT_LEFT
			row.add_theme_font_override("font", Style.font(500))
			for state: String in ["normal", "hover", "pressed"]:
				row.add_theme_stylebox_override(state, Style.box(Color(Style.WHITE, 0.07 if state == "normal" else 0.14), 14.0, 9.0))
			row.text = "%s   %s\nto %s\n%s trip  ·  pickup %s away" % [Hud.rupees(job.fare), Stops.LIST[job.from].name, Stops.LIST[job.to].name, Hud.distance(job.metres), Hud.distance(Hud.Minimap.measure(way(car_spot(), fares.bays[job.from].origin)))]
			row.focus_entered.connect(show_job.bind(i))
			row.mouse_entered.connect(row.grab_focus)
			row.pressed.connect(take.bind(i))
			list.add_child(row)
			rows.append(row)
	if rows.is_empty():
		close.grab_focus()
	else:
		rows[0].grab_focus()
	chart.queue_redraw()


func show_job(index: int) -> void:
	shown = index
	var job: Dictionary = fares.jobs[index]
	var riding: bool = fares.accepted and fares.trip.stage == 1
	trip_line = way(car_spot() if riding else fares.bays[job.from].origin, fares.bays[job.to].origin)
	approach = PackedVector2Array() if riding else way(car_spot(), fares.bays[job.from].origin)
	chart.queue_redraw()


func take(index: int) -> void:
	fares.accept_offer(index)
	toggle()


func cancel_trip() -> void:
	fares.switch_offer()
	fill()


func car_spot() -> Vector3:
	return world.get_node("Car").global_position


func way(from: Vector3, to: Vector3) -> PackedVector2Array:
	return world.road_map().path(Vector2(from.x, from.z), Vector2(to.x, to.z))


func view() -> Transform2D:
	var scale_by := minf(chart.size.x / land.size.x, chart.size.y / land.size.y) * zoom
	return Transform2D(0.0, Vector2.ONE * scale_by, 0.0, chart.size * 0.5 + pan) * Transform2D(0.0, -land.get_center())


func move_chart(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
		pan += event.relative
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		magnify(1.18 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.18, event.position)
	else:
		return
	settle()


# Keeps the point under the pointer where it is.
func magnify(by: float, at := Vector2.INF) -> void:
	var before := zoom
	zoom = clampf(zoom * by, 1.0, 6.0)
	var from := (at if at != Vector2.INF else chart.size * 0.5) - chart.size * 0.5
	pan = from - (from - pan) * zoom / before
	settle()


func settle() -> void:
	var room := chart.size * 0.5 * zoom
	pan = pan.clamp(-room, room)
	chart.queue_redraw()


func draw_chart() -> void:
	var map: RefCounted = world.road_map()
	var place := view()
	var per_metre := place.get_scale().x
	var font := get_theme_default_font()
	chart.draw_set_transform_matrix(place)
	# Sea to the west of the shore.
	var sea := PackedVector2Array()
	for z in range(int(land.position.y) - 1500, int(land.end.y) + 1500, 20):
		sea.append(Vector2(world.layout.shore_x(z), z))
	sea.append(Vector2(land.position.x - 3000.0, land.end.y + 1500.0))
	sea.append(Vector2(land.position.x - 3000.0, land.position.y - 1500.0))
	chart.draw_colored_polygon(sea, Color("4c8193"))
	for water: PackedVector2Array in map.waters:
		chart.draw_colored_polygon(water, Color("4c8193"))
	for line: PackedVector2Array in map.closed_roads:
		chart.draw_polyline(line, Color("8f9a83"), 3.0 / per_metre)
	for line: PackedVector2Array in map.lanes:
		chart.draw_polyline(line, Color("c5bf9f"), 1.7 / per_metre, true)
	for line: PackedVector2Array in map.roads:
		chart.draw_polyline(line, Color("39423f"), 7.0 / per_metre, true)
	for line: PackedVector2Array in map.roads:
		chart.draw_polyline(line, Color("f1ecd9"), 4.6 / per_metre, true)
	for part: Array in [[approach, PICKUP], [trip_line, DROPOFF]]:
		if part[0].size() > 1:
			chart.draw_polyline(part[0], Color("1c2628"), 8.0 / per_metre, true)
			chart.draw_polyline(part[0], part[1], 5.0 / per_metre, true)
	chart.draw_set_transform_matrix(Transform2D.IDENTITY)
	write(font, place * Vector2(world.layout.shore_x(950.0) - 70.0, 950.0), "Arabian Sea", Color("cfe3ea"), 15, true)
	write(font, place * river_middle(), "Pallanayaar", Color("cfe3ea"), 14, true)
	var busy := {}
	if fares != null and shown >= 0:
		busy = {fares.jobs[shown].from: PICKUP, fares.jobs[shown].to: DROPOFF}
	for i in Stops.LIST.size():
		var bay: Vector3 = world.career_bays[i].origin
		var spot := place * Vector2(bay.x, bay.z)
		var color: Color = busy.get(i, Color("f4f1e6"))
		var radius := 9.0 if busy.has(i) else 4.5
		chart.draw_circle(spot, radius + 2.0, Color("1c2628"), true, -1.0, true)
		chart.draw_circle(spot, radius, color, true, -1.0, true)
		var label: String = Stops.LIST[i].name
		var beside := label in BESIDE
		write(font, spot + (Vector2(-14, 24) if beside else Vector2(0, 27.0 if label in BELOW else -14.0)), label, color, 20 if busy.has(i) else 15, not beside)
	for mark: Array in world.get_node("Places").marks():
		var at := place * Vector2(mark[0].x, mark[0].z)
		chart.draw_rect(Rect2(at - Vector2(9, 9), Vector2(18, 18)), Color("1c2628"))
		chart.draw_rect(Rect2(at - Vector2(7, 7), Vector2(14, 14)), mark[2])
		write(font, at + Vector2(0, 5), mark[1], Color.WHITE, 12, true)
	if fares == null and world.needs_registration:
		var bay: Vector3 = world.registration_bay.origin
		chart.draw_circle(place * Vector2(bay.x, bay.z), 9.0, PICKUP, true, -1.0, true)
	var pose: Transform3D = world.get_node("Car").global_transform
	var here := place * Vector2(pose.origin.x, pose.origin.z)
	var ahead := Vector2(pose.basis.z.x, pose.basis.z.z).normalized()
	var side := ahead.orthogonal()
	chart.draw_colored_polygon([here + ahead * 16.0, here + side * 11.0 - ahead * 11.0, here - ahead * 5.0, here - side * 11.0 - ahead * 11.0], Color("1c2628"))
	chart.draw_colored_polygon([here + ahead * 12.0, here + side * 7.5 - ahead * 8.0, here - ahead * 3.0, here - side * 7.5 - ahead * 8.0], Color.WHITE)
	write(font, Vector2(chart.size.x - 96.0, chart.size.y - 14.0), "© OpenStreetMap contributors", Color("e6ecdd"), 11, true)


# A point on the river about halfway down the map, for its name.
func river_middle() -> Vector2:
	var total := Vector2.ZERO
	var count := 0
	for point: Vector2 in world.layout.river:
		if absf(point.y - 380.0) < 60.0:
			total += point
			count += 1
	return total / maxi(count, 1)


func write(font: Font, at: Vector2, text: String, color: Color, height: int, middle: bool) -> void:
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	var from := at - Vector2(wide * 0.5 if middle else 0.0, 0.0)
	from.x = clampf(from.x, 6.0, maxf(6.0, chart.size.x - wide - 6.0))
	chart.draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, 6, Color("1c2628d0"))
	chart.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)
