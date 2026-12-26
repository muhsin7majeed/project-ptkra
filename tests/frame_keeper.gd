extends SceneTree

# The 3D resolution drops when frames come late because of drawing, never for
# other reasons, and comes back when there is room without going up and down.
const Keeper := preload("res://scenes/career/frame_keeper.gd")
var failed := false


func _initialize() -> void:
	var keeper := Keeper.new()
	Keeper.share = 1.0
	var smooth := frames(16.7, 0)
	var rough := frames(16.7, 12)
	check(keeper.judge(smooth, 9.0) == 1.0, "Smooth frames need no change.")
	check(keeper.judge(rough, 5.0) == 1.0, "Late frames that drawing didn't cause must not blur the picture.")
	Keeper.share = keeper.judge(rough, 14.0)
	check(is_equal_approx(Keeper.share, 0.9), "Late drawing must lower the resolution a step.")
	for i in 12:
		Keeper.share = keeper.judge(rough, 14.0)
	check(Keeper.share >= Keeper.LOWEST, "The picture must stay readable.")
	var before := Keeper.share
	var waited := 0
	while Keeper.share == before and waited < 50:
		Keeper.share = keeper.judge(smooth, 6.0)
		waited += 1
	check(waited >= 6 and Keeper.share > before, "Room to spare must bring the picture back, after a wait.")
	Keeper.share = keeper.judge(rough, 14.0)
	before = Keeper.share
	var again := 0
	while Keeper.share == before and again < 90:
		Keeper.share = keeper.judge(smooth, 6.0)
		again += 1
	check(again > waited, "After a failed try it must wait longer: %d then %d." % [waited, again])
	Keeper.share = 1.0
	keeper.free()
	if not failed:
		print("Frame keeper passed.")
	quit(int(failed))


func frames(usual: float, late: int) -> Array[float]:
	var result: Array[float] = []
	for i in Keeper.WINDOW:
		result.append(33.3 if i < late else usual)
	return result


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
