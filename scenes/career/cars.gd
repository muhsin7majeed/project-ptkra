extends RefCounted

# Every car the player can own, from lowest to highest. Prices are on the road:
# they include registration, taxi permit and insurance. Speed, acceleration and
# braking are measured in game by tools/measure_cars.gd, on the base version.
#
# mileage: game kilometres per litre. The map is 0.365 of real size, so 5.9 here
# is 16 on a real road. comfort: adds to tips. rough: how
# much better it copes with bad roads, 0 to 1. seat and panel are offsets from the
# steering wheel, mirror is a place in the car. The dials lie over the ones
# printed on each model's own panel. engine: idle and red line, in rpm. Versions add to the base car.
const LIST := {
	"ace": {
		"maker": "Nila", "name": "Ace", "kind": "Small hatchback", "price": 520000, "model": "cars/ace11",
		"mass": 900.0, "torque": 0.54, "engine": {"idle": 830.0, "red": 5700.0}, "seat": Vector3(0, 0.27, 0), "mirror": Vector3(0, 1.27, 0.205), 
		"panel": {"at": Vector3(0, 0.062, 0.143), "tilt": 0.42, "screen": Vector2.ZERO,
			"dials": [["speed", 0.0, 0.006, 0.055], ["rpm", 0.104, -0.012, 0.04], ["fuel", -0.098, -0.008, 0.045]]},
		"mileage": 5.9, "tank": 30.0, "comfort": 0.0, "rough": 0.1, "colour": "yellow",
		"about": "Light, easy to park and the cheapest to run.",
		"top": 115, "sprint": 7.8, "stop": 14.1,
	},
	"kiri": {
		"maker": "Kiri", "name": "Zen", "kind": "Compact sedan", "price": 780000, "model": "cars/kiri10",
		"mass": 1080.0, "torque": 0.7, "engine": {"idle": 780.0, "red": 5400.0}, "seat": Vector3(0, 0.23, 0), "mirror": Vector3(0, 1.31, 0.42), 
		"panel": {"at": Vector3(0, 0.068, 0.142), "tilt": 0.35, "screen": Vector2(0.27, 0.092),
			"dials": [["speed", -0.03, 0.0, 0.042], ["rpm", 0.062, 0.0, 0.036], ["fuel", -0.102, -0.004, 0.024]]},
		"mileage": 5.2, "tank": 35.0, "comfort": 0.05, "rough": 0.1, "colour": "white",
		"about": "A quiet cabin that passengers like, so tips are better.",
		"top": 126, "sprint": 7.1, "stop": 14.3,
	},
	"urban": {
		"maker": "Nila", "name": "Urban", "kind": "Compact SUV", "price": 1090000, "model": "cars/urban10",
		"mass": 1300.0, "torque": 0.88, "engine": {"idle": 860.0, "red": 6000.0, "turbo": true}, "seat": Vector3(0, 0.23, 0), "mirror": Vector3(0, 1.35, 0.45), 
		"panel": {"at": Vector3(0, 0.068, 0.142), "tilt": 0.35, "screen": Vector2(0.27, 0.092),
			"dials": [["speed", -0.03, 0.0, 0.042], ["rpm", 0.062, 0.0, 0.036], ["fuel", -0.102, -0.004, 0.024]]},
		"mileage": 4.4, "tank": 42.0, "comfort": 0.05, "rough": 0.6, "colour": "orange",
		"about": "Sits high and shrugs off potholes and dirt lanes.",
		"top": 135, "sprint": 7.0, "stop": 14.8,
	},
	"eugene": {
		"maker": "Malabar", "name": "Eugene", "kind": "Jeep", "price": 1280000, "model": "cars/eugene65",
		"mass": 1420.0, "torque": 0.94, "engine": {"idle": 780.0, "red": 3500.0, "turbo": true}, "seat": Vector3(0, 0.25, -0.06), "mirror": Vector3(0, 1.495, 0.14), 
		"panel": {"at": Vector3(0, 0.05, 0.166), "tilt": 0.0, "screen": Vector2.ZERO,
			"dials": [["speed", -0.072, 0.0, 0.04], ["rpm", 0.043, 0.0, 0.04], ["fuel", 0.13, -0.014, 0.022]]},
		"mileage": 3.5, "tank": 45.0, "comfort": 0.0, "rough": 1.0, "colour": "mustard",
		"about": "Built for hills and broken roads. Thirsty, and loved by tourists.",
		"top": 137, "sprint": 7.2, "stop": 15.3,
	},
	"carter": {
		"maker": "Malabar", "name": "Carter", "kind": "Large sedan", "price": 1850000, "model": "cars/carter98",
		"mass": 1560.0, "torque": 1.24, "engine": {"idle": 740.0, "red": 5600.0, "turbo": true, "crackles": true}, "seat": Vector3(0, 0.215, 0), "mirror": Vector3(0, 1.27, 0.375), 
		"panel": {"at": Vector3(0, 0.083, 0.214), "tilt": 0.3, "screen": Vector2.ZERO,
			"dials": [["speed", 0.0, 0.006, 0.049], ["rpm", 0.086, -0.01, 0.036], ["fuel", -0.088, -0.008, 0.04]]},
		"mileage": 3.4, "tank": 55.0, "comfort": 0.12, "rough": 0.1, "colour": "black",
		"about": "The car people book for weddings and the airport.",
		"top": 151, "sprint": 5.9, "stop": 16.1,
	},
	"kiri86": {
		"maker": "Kiri", "name": "’86", "kind": "Your uncle’s coupe", "price": 0, "model": "kiri86/kiri86",
		"mass": 1040.0, "torque": 1.22, "engine": {"idle": 850.0, "red": 7300.0, "crackles": true}, "seat": Vector3(0, 0.27, 0), "mirror": Vector3(-0.04, 1.225, 0.53), 
		"panel": {"at": Vector3(0, 0.05, 0.218), "tilt": 0.0, "screen": Vector2.ZERO,
			"dials": [["speed", -0.05, 0.0, 0.045], ["rpm", 0.052, 0.0, 0.045], ["fuel", 0.135, -0.004, 0.028]]},
		"mileage": 3.8, "tank": 40.0, "comfort": 0.05, "rough": 0.1, "colour": "red", "story": true,
		"about": "The old stand’s first car, brought back to life. Nothing here is quicker.",
		"top": 158, "sprint": 4.8, "stop": 14.3,
	},
}
const FIRST := "ace"
# Version, share added to the price, engine, mileage and comfort, reversing camera.
const VERSIONS: Array[Dictionary] = [
	{"name": "Base", "price": 0.0, "torque": 1.0, "mileage": 1.0, "comfort": 0.0, "camera": false, "about": "Everything you need."},
	{"name": "Plus", "price": 0.12, "torque": 1.0, "mileage": 1.12, "comfort": 0.04, "camera": true, "about": "Air conditioning, a reversing camera and better mileage."},
	{"name": "Sport", "price": 0.24, "torque": 1.2, "mileage": 0.94, "comfort": 0.06, "camera": true, "about": "A stronger engine, a reversing camera and better seats."},
]
const COLOURS := {
	"white": Color("e9e9e4"), "silver": Color("a3a8ab"), "black": Color("17191c"), "red": Color("a51d18"),
	"yellow": Color("e2a51a"), "mustard": Color("b98a2f"), "orange": Color("cf5a17"), "blue": Color("1f5c99"), "green": Color("2c5a41"),
}
# Part of the on-road price that isn't the car itself.
const REGISTRATION := 45000


static func full_name(id: String, version := 0) -> String:
	var name: String = "%s %s" % [LIST[id].maker, LIST[id].name]
	return name if version == 0 else "%s %s" % [name, VERSIONS[version].name]


static func price(id: String, version := 0) -> int:
	return roundi(LIST[id].price * (1.0 + VERSIONS[version].price) / 1000.0) * 1000


static func for_sale() -> Array[String]:
	var result: Array[String] = []
	for id: String in LIST:
		if not LIST[id].has("story"):
			result.append(id)
	return result


static func mileage(id: String, version := 0) -> float:
	return LIST[id].mileage * VERSIONS[version].mileage


static func comfort(id: String, version := 0) -> float:
	return LIST[id].comfort + VERSIONS[version].comfort
