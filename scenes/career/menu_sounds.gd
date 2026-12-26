extends Node

# Quiet sounds for menus: one for moving, one for yes, one for back and one when a
# page opens. Soft wood, the set the owner chose. Finds every button by itself.
const KINDS := ["move", "confirm", "back", "open"]
const LEVELS := {"move": -20.0, "confirm": -16.0, "back": -17.0, "open": -18.0}
const Settings := preload("res://scenes/career/settings.gd")
const Mix := preload("res://scenes/career/sound_mix.gd")
const RETREATS := ["Back", "Close", "Cancel", "Resume", "Not now", "Decline"]

static var only: Node

var players := {}
var quiet_until := 0
var said: Array[String] = []


func _ready() -> void:
	name = "MenuSounds"
	process_mode = Node.PROCESS_MODE_ALWAYS
	only = self
	Settings.bus(&"Menu")
	for sound: String in KINDS:
		var player := AudioStreamPlayer.new()
		player.bus = &"Menu"
		player.stream = load("res://assets/audio/ui/%s.ogg" % sound)
		player.max_polyphony = 3
		add_child(player)
		players[sound] = player
	get_tree().node_added.connect(listen)
	for button in get_tree().root.find_children("*", "BaseButton", true, false):
		listen(button)


func listen(node: Node) -> void:
	if not node is BaseButton or node.has_meta(&"silent") or node.has_meta(&"heard"):
		return
	node.set_meta(&"heard", true)
	node.focus_entered.connect(say.bind("move"))
	node.mouse_entered.connect(func() -> void:
		if not node.disabled and not node.has_focus():
			say("move"))
	node.pressed.connect(func() -> void:
		var retreat: bool = node is Button and RETREATS.any(func(word: String) -> bool: return node.text.begins_with(word))
		say("back" if retreat else "confirm"))


static func tell(sound: String) -> void:
	if is_instance_valid(only):
		only.say(sound)


func say(sound: String) -> void:
	var now := Time.get_ticks_msec()
	# A page that opens moves the focus too; one sound is enough.
	if sound == "move" and now < quiet_until:
		return
	quiet_until = now + (45 if sound == "move" else 160)
	said.append(sound)
	if said.size() > 12:
		said.pop_front()
	if DisplayServer.get_name() == "headless":
		return
	players[sound].volume_db = LEVELS[sound] + Mix.at("menus")
	players[sound].pitch_scale = randf_range(0.98, 1.02) if sound == "move" else 1.0
	players[sound].play()


func _exit_tree() -> void:
	if only == self:
		only = null
