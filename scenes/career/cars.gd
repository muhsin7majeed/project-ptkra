extends RefCounted

# Speed, acceleration and braking were measured in game on a flat 1.9 km run.
const LIST := {
	"kiri86": {
		"name": "Kiri ’86", "kind": "Used coupe", "price": 600, "scene": "res://scenes/vehicle/kiri86.tscn",
		"top": 128, "sprint": 7.2, "stop": 14.3, "about": "Old, light and easy to place on narrow lanes.",
	},
	"hatchback": {
		"name": "Myna", "kind": "Compact hatchback", "price": 900, "scene": "res://scenes/vehicle/hatchback.tscn",
		"top": 116, "sprint": 7.6, "stop": 14.2, "about": "The shortest car. Best for village roads and tight bays.",
	},
	"sedan": {
		"name": "Heron", "kind": "Sedan", "price": 1500, "scene": "res://scenes/vehicle/sedan.tscn",
		"top": 141, "sprint": 6.3, "stop": 14.5, "about": "The quickest away from a stop, and settled on NH66.",
	},
	"suv": {
		"name": "Gaur", "kind": "Compact SUV", "price": 2200, "scene": "res://scenes/vehicle/suv.tscn",
		"top": 148, "sprint": 7.1, "stop": 16.4, "about": "High seat and the top speed, but it needs longer to stop.",
	},
}
const FIRST := "kiri86"
