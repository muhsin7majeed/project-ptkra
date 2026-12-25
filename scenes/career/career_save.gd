extends RefCounted

const STARTING_DEBT := 600
const START_SECONDS := 17.0 * 3600.0
const CAR := "kiri86"

var seconds := START_SECONDS
var path: String
var registered := false
var balance := 0
var debt := 0


func _init(save_path: String) -> void:
	path = save_path


func restore() -> Error:
	var file := ConfigFile.new()
	var result := file.load(path)
	if result != OK:
		return result
	var registration: Variant = file.get_value("career", "registered", null)
	var cash: Variant = file.get_value("career", "balance", null)
	var loan: Variant = file.get_value("career", "debt", null)
	if file.get_value("career", "car", "") != CAR or not registration is bool or not cash is int or not loan is int or cash < 0 or loan < 0:
		return ERR_FILE_CORRUPT
	var time: Variant = file.get_value("career", "seconds", START_SECONDS)
	if not (time is float or time is int) or not is_finite(time) or time < 0 or time >= 86400:
		return ERR_FILE_CORRUPT
	seconds = time
	registered = registration
	balance = cash
	debt = loan
	return OK


func store(registration: bool, cash: int, loan: int) -> Error:
	var file := ConfigFile.new()
	file.set_value("career", "car", CAR)
	file.set_value("career", "seconds", seconds)
	file.set_value("career", "registered", registration)
	file.set_value("career", "balance", cash)
	file.set_value("career", "debt", loan)
	var result := file.save(path + ".tmp")
	if result != OK:
		return result
	result = DirAccess.rename_absolute(path + ".tmp", path)
	if result == OK:
		registered = registration
		balance = cash
		debt = loan
	return result
