extends SceneTree

# Money, loans and the save file, without a world.
const Profile := preload("res://scenes/career/profile.gd")
const Bank := preload("res://scenes/career/bank.gd")
const Cars := preload("res://scenes/career/cars.gd")
const PATH := "user://ptkr-profile-check.cfg"
var failed := false


func _initialize() -> void:
	for extra in ["", ".old", ".tmp"]:
		DirAccess.remove_absolute(PATH + extra)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var me := Profile.new(PATH)
	check(me.restore() == ERR_FILE_NOT_FOUND and not me.has_car(), "A new career starts empty.")
	# The first car: affordable, but only with a loan, and only the small one.
	var price := Cars.price("ace")
	var deposit := Bank.least_deposit(price)
	check(deposit < me.balance and Bank.refusal(me, price, deposit) == "", "A new driver must be able to buy the first car.")
	check(Bank.refusal(me, Cars.price("kiri"), me.balance) != "", "The next car must wait.")
	check(Bank.refusal(me, price, 1000) != "" and Bank.refusal(me, price, 900000) != "", "Too little or too much deposit must be refused.")
	var offers := Bank.offers(price, 60000, me.score)
	check(offers[0].payment > offers[1].payment and offers[1].payment > offers[2].payment and offers[0].total < offers[2].total, "A longer loan costs less a day and more in all.")
	check(offers[1].payment > 4000 and offers[1].payment < 6000, "The usual payment should be near 5,000: %d." % offers[1].payment)
	check(Bank.offers(price, 200000, me.score)[1].rate < offers[1].rate and Bank.offers(price, 60000, 800)[1].rate < offers[1].rate, "Trust and deposits lower the rate.")
	me.driver = "Test Driver"
	me.buy("ace", 0, "yellow", 60000, offers[1], rng)
	check(me.balance == 15000 and me.owes() == offers[1].total and me.car().id == "ace" and not me.car().registered, "Buying went wrong.")
	# Steady days, then the second car.
	for turn in 3:
		for ride in 40:
			me.finish_ride(290, 20, 4.8, 1.3)
		var report := {}
		for hour in 24:
			var each: Dictionary = me.pass_time(300.0)
			if not each.is_empty():
				report = each
		check(not report.is_empty() and report.payments == offers[1].payment and report.missed == 0, "The bank must collect once a day.")
	check(me.day == 4 and me.score > 640 and me.rides == 120, "Steady work must build trust: %d on day %d." % [me.score, me.day])
	var second := Bank.least_deposit(price)
	check(me.balance >= second and Bank.refusal(me, price, second) == "", "Three steady days should earn a second car: %d saved, %d to borrow." % [me.balance, Bank.available(me)])
	# A bad day costs a fee and trust, never the car.
	var owed := me.owes()
	var before := me.score
	me.balance = 100
	me.settle()
	check(me.balance == 100 and me.owes() > owed and me.score < before and me.has_car(), "A missed payment must only cost a fee and trust.")
	me.balance = 900000
	me.buy("kiri", 2, "white", 700000, {}, rng)
	check(me.active == 1 and me.cars.size() == 2 and me.loans.size() == 1, "Cash buys leave no loan.")
	check(not me.sell(0), "A car worth less than its loan can't be sold.")
	me.repay(me.loans[0], 200000)
	me.car().km = 100.0
	check(me.store() == OK, "Could not save.")
	var again := Profile.new(PATH)
	check(again.restore() == OK, "Could not load.")
	# A career from before the portraits must still open.
	var older := ConfigFile.new()
	older.load(PATH)
	older.erase_section_key("career", "face")
	older.set_value("career", "colour", 3)
	older.save(PATH)
	var kept := Profile.new(PATH)
	check(kept.restore() == OK and kept.balance == me.balance and kept.face == 0, "A career from an earlier version must still open.")
	me.store()
	for key: String in Profile.KEPT:
		check(again.get(key) == me.get(key), "%s changed in the save." % key)
	check(again.sell(0) == (me.worth(0) >= me.loans[0].left), "Selling must follow the loan.")
	# Damage is refused, never guessed at.
	for bad: Array in [["balance", -5], ["cars", [{"id": "tractor"}]], ["cars", 4], ["seconds", "noon"], ["active", 9], ["loans", [{}]], ["format", 99]]:
		me.store()
		var file := ConfigFile.new()
		file.load(PATH)
		file.set_value("career", bad[0], bad[1])
		file.save(PATH)
		check(not Profile.new(PATH).restore() in [OK, ERR_FILE_NOT_FOUND], "A damaged %s was accepted." % bad[0])
	# Careers from before this format are kept, not deleted.
	var old := ConfigFile.new()
	for pair: Array in [["registered", true], ["balance", 300], ["debt", 0], ["car", "kiri86"]]:
		old.set_value("career", pair[0], pair[1])
	old.save(PATH)
	var fresh := Profile.new(PATH)
	check(fresh.restore() == ERR_FILE_NOT_FOUND and fresh.set_aside and FileAccess.file_exists(PATH + ".old") and not FileAccess.file_exists(PATH), "An old career must be set aside.")
	for extra in ["", ".old", ".tmp"]:
		DirAccess.remove_absolute(PATH + extra)
	if not failed:
		print("Profile passed: loans, trust, missed payments, sales and saves.")
	quit(int(failed))


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)
