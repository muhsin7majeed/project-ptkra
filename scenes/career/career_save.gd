extends RefCounted

const START_SECONDS := 17.0 * 3600.0
const Cars := preload("res://scenes/career/cars.gd")

var seconds := START_SECONDS
var path: String
var registered := false
var balance := 0
var debt := 0
var car: String = Cars.FIRST
var owned: Array[String] = [Cars.FIRST]


func _init(save_path: String) -> void:
	path = save_path


func restore() -> Error:
	var file := ConfigFile.new()
	var result := file.load(path)
	if result != OK:
		return result
	if not file.has_section_key("career", "registered"):
		return ERR_FILE_CORRUPT
	var registration: Variant = file.get_value("career", "registered", null)
	var cash: Variant = file.get_value("career", "balance", null)
	var loan: Variant = file.get_value("career", "debt", null)
	var driving: Variant = file.get_value("career", "car", "")
	# Saves from before the garage own only the car they name.
	var garage: Variant = file.get_value("career", "owned", [driving])
	if not garage is Array or not driving in garage or not garage.all(func(id: Variant) -> bool: return id is String and Cars.LIST.has(id)):
		return ERR_FILE_CORRUPT
	if not registration is bool or not cash is int or not loan is int or cash < 0 or loan < 0:
		return ERR_FILE_CORRUPT
	var time: Variant = file.get_value("career", "seconds", START_SECONDS)
	if not (time is float or time is int) or not is_finite(time) or time < 0 or time >= 86400:
		return ERR_FILE_CORRUPT
	seconds = time
	registered = registration
	balance = cash
	debt = loan
	car = driving
	owned.assign(garage)
	return OK


func store(registration: bool, cash: int, loan: int) -> Error:
	var file := ConfigFile.new()
	file.set_value("career", "car", car)
	file.set_value("career", "owned", owned)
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
