extends RefCounted

# The player's career: who they are, their money, cars, loans and reputation.
# Everything that must survive quitting lives here, and nothing else is saved.
const Cars := preload("res://scenes/career/cars.gd")
const Bank := preload("res://scenes/career/bank.gd")
const FORMAT := 2
const START_SECONDS := 7.5 * 3600.0
const SAVINGS := 75000
const PAYDAY := 6 # Loans are collected at this hour.
const EARLIEST := -1

var path: String
var driver := "" # Empty until the licence is signed.
var licence := ""
var face := 0 # Which licence photo.
var seconds := START_SECONDS
var day := 1
var balance := SAVINGS
var score := Bank.START_SCORE
var rating := 0.0
var rides := 0
var distance := 0.0 # Kilometres driven.
var cars: Array[Dictionary] = []
var active := 0
var loans: Array[Dictionary] = []
var people := {} # Regulars met: id to rides taken.
var notes := {} # One-off things already done or shown.
var today := new_day()
var set_aside := false # An older save was found and kept beside this one.


func _init(save_path: String) -> void:
	path = save_path


static func new_day() -> Dictionary:
	return {"rides": 0, "fares": 0, "tips": 0, "fuel": 0, "other": 0, "km": 0.0}


func has_car() -> bool:
	return not cars.is_empty()


func car() -> Dictionary:
	return cars[active] if has_car() else {}


func owes() -> int:
	var total := 0
	for loan in loans:
		total += loan.left
	return total


func daily_payment() -> int:
	var total := 0
	for loan in loans:
		total += mini(loan.payment, loan.left)
	return total


# Adds a car and, when an offer is given, the loan for the rest of its price.
func buy(id: String, version: int, paint: String, deposit: int, offer: Dictionary, rng: RandomNumberGenerator) -> void:
	var plates := preload("res://scenes/vehicle/car_plates.gd")
	cars.append({"id": id, "version": version, "colour": paint, "plate": plates.new_number(rng), "registered": false, "fuel": Cars.LIST[id].tank * 0.25, "km": 0.0, "paid": Cars.price(id, version)})
	active = cars.size() - 1
	balance -= deposit
	if not offer.is_empty() and offer.amount > 0:
		loans.append({"car": cars[active].plate, "name": Cars.full_name(id, version), "amount": offer.amount, "left": offer.total, "payment": offer.payment, "days": offer.days, "paid": 0, "missed": 0})


func loan_for(plate: String) -> Dictionary:
	for loan in loans:
		if loan.car == plate:
			return loan
	return {}


# What a dealer pays today, before its loan is cleared.
func worth(index: int) -> int:
	var owned := cars[index]
	return roundi(owned.paid * maxf(0.35, 0.78 - owned.km / 4000.0) / 1000.0) * 1000


# The loan is cleared first. A car can't be sold for less than is owed on it.
func sell(index: int) -> bool:
	var loan := loan_for(cars[index].plate)
	var owed: int = loan.get("left", 0)
	if cars.size() < 2 or worth(index) < owed or Cars.LIST[cars[index].id].has("story"):
		return false
	balance += worth(index) - owed
	loans.erase(loan)
	cars.remove_at(index)
	active = clampi(active - (1 if index < active else 0), 0, cars.size() - 1)
	return true


func repay(loan: Dictionary, amount: int) -> int:
	var paid := mini(mini(amount, balance), loan.left)
	balance -= paid
	loan.left -= paid
	if loan.left <= 0:
		loans.erase(loan)
		score = mini(Bank.TOP_SCORE, score + 15)
	return paid


# Moves the clock on. Returns a report each morning, when the bank collects.
func pass_time(real_seconds: float) -> Dictionary:
	var before := seconds
	seconds += real_seconds * 12.0
	var report := {}
	if before < PAYDAY * 3600.0 and seconds >= PAYDAY * 3600.0:
		report = settle()
	if seconds >= 86400.0:
		seconds -= 86400.0
		day += 1
	return report


func settle() -> Dictionary:
	var report := today.duplicate()
	report.merge({"day": day, "payments": 0, "missed": 0, "fee": 0, "score": score})
	for loan: Dictionary in loans.duplicate():
		var due := mini(loan.payment, loan.left)
		if balance >= due:
			balance -= due
			loan.left -= due
			loan.paid += 1
			report.payments += due
			score = mini(Bank.TOP_SCORE, score + 12)
			if loan.left <= 0:
				loans.erase(loan)
		else:
			# Nothing is taken away. The loan grows a little and trust falls.
			var fee := roundi(due * Bank.LATE_FEE / 10.0) * 10
			loan.left += fee
			loan.missed += 1
			report.missed += due
			report.fee += fee
			score = maxi(Bank.LOW_SCORE, score - 25)
	report.after = score
	today = new_day()
	return report


func finish_ride(fare: int, tip: int, stars: float, kilometres: float) -> void:
	balance += fare + tip
	today.rides += 1
	today.fares += fare
	today.tips += tip
	rides += 1
	rating = stars if rides == 1 else lerpf(rating, stars, maxf(1.0 / rides, 0.06))
	if rides % 10 == 0 and rating >= 4.3:
		score = mini(Bank.TOP_SCORE, score + 4)
	today.km += kilometres


func spend(amount: int, on: String) -> bool:
	if amount > balance:
		return false
	balance -= amount
	today[on] += amount
	return true


const KEPT := ["driver", "licence", "face", "seconds", "day", "balance", "score", "rating", "rides", "distance", "cars", "active", "loans", "people", "notes", "today"]

const NEWER := {"face": 0}


func store() -> Error:
	var file := ConfigFile.new()
	file.set_value("career", "format", FORMAT)
	for key: String in KEPT:
		file.set_value("career", key, get(key))
	var error := file.save(path + ".tmp")
	if error == OK:
		error = DirAccess.rename_absolute(path + ".tmp", path)
	return error


# A save from before the new career can't be carried over: prices, cars and
# loans all work differently. It is kept beside the new one.
func restore() -> Error:
	var file := ConfigFile.new()
	var error := file.load(path)
	if error != OK:
		return error
	var format: Variant = file.get_value("career", "format", 1)
	if format is int and format == 1 and file.has_section_key("career", "registered"):
		error = DirAccess.rename_absolute(path, path + ".old")
		set_aside = error == OK
		return ERR_FILE_NOT_FOUND if set_aside else error
	if not format is int or format != FORMAT:
		return ERR_FILE_UNRECOGNIZED
	var found := {}
	for key: String in KEPT:
		# Things added since the first saves of this format start at their usual value.
		var value: Variant = file.get_value("career", key, NEWER.get(key))
		if typeof(value) != typeof(get(key)):
			return ERR_FILE_CORRUPT
		found[key] = value
	if not sound(found):
		return ERR_FILE_CORRUPT
	for key: String in KEPT:
		if key in ["cars", "loans"]:
			get(key).assign(found[key])
		else:
			set(key, found[key])
	return OK


static func sound(found: Dictionary) -> bool:
	if not is_finite(found.seconds) or found.seconds < 0.0 or found.seconds >= 86400.0 or found.balance < 0 or found.day < 1:
		return false
	if found.active < 0 or found.active >= maxi(1, found.cars.size()):
		return false
	for owned: Variant in found.cars:
		if not owned is Dictionary or not owned.has_all(["id", "version", "colour", "plate", "registered", "fuel", "km", "paid"]):
			return false
		if not owned.id is String or not Cars.LIST.has(owned.id) or not Cars.COLOURS.has(owned.colour):
			return false
		if not owned.version is int or owned.version < 0 or owned.version >= Cars.VERSIONS.size() or not owned.fuel is float or not is_finite(owned.fuel):
			return false
	for loan: Variant in found.loans:
		if not loan is Dictionary or not loan.has_all(["car", "name", "left", "payment", "paid", "missed"]):
			return false
		if not loan.left is int or loan.left < 0 or not loan.payment is int or loan.payment <= 0:
			return false
	return true
