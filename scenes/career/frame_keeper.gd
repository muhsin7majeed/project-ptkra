extends Node

# Laptops and phones slow down when they get hot. When frames start to come late
# this lowers the 3D picture's resolution a step, and brings it back once there is
# room again. The map, text and buttons stay sharp.
const Settings := preload("res://scenes/career/settings.gd")
const BUDGET := 1000.0 / 60.0
const WINDOW := 90 # Frames looked at together.
const LOWEST := 0.62

static var share := 1.0 # Of the resolution the player chose.

var times: Array[float] = []
var drawing: Array[float] = []
var last := 0
var good := 0
var patience := 6 # Good windows before trying more; doubles when that fails.
var raised := false


func _ready() -> void:
	name = "FrameKeeper"
	share = 1.0
	set_process(DisplayServer.get_name() != "headless")
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var passed := (now - last) / 1000.0
	last = now
	# Loading and switching windows are not slow driving.
	if passed > 120.0:
		times.clear()
		drawing.clear()
		return
	times.append(passed)
	drawing.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	if times.size() < WINDOW:
		return
	drawing.sort()
	var next := judge(times, drawing[drawing.size() * 3 / 4])
	times.clear()
	drawing.clear()
	if next != share:
		share = next
		Settings.apply_scale(get_tree())


# The share of full resolution to use from now on.
func judge(frames: Array[float], draw: float) -> float:
	var late := frames.filter(func(time: float) -> bool: return time > BUDGET * 1.4).size() / float(frames.size())
	if late > 0.05 and draw > BUDGET * 0.6:
		if raised:
			patience = mini(patience * 2, 60)
		raised = false
		good = 0
		return maxf(LOWEST, share - 0.1)
	good = good + 1 if late < 0.02 and draw < BUDGET * 0.55 else 0
	if good >= patience and share < 1.0:
		good = 0
		raised = true
		return minf(1.0, share + 0.1)
	return share


func _exit_tree() -> void:
	share = 1.0
