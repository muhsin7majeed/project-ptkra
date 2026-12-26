extends Node

# Soft tones for menus: a tap when moving, a warm note for yes, a falling one for
# back, and a chime when a page opens. Finds every button by itself.
const SOUNDS := {
	"move": preload("res://assets/audio/ui/move.ogg"), "confirm": preload("res://assets/audio/ui/confirm.ogg"),
	"back": preload("res://assets/audio/ui/back.ogg"), "open": preload("res://assets/audio/ui/open.ogg"),
}
const LEVELS := {"move": -17.0, "confirm": -13.0, "back": -14.0, "open": -17.0}
const RETREATS := ["Back", "Close", "Cancel", "Resume", "Not now", "Decline"]

static var only: Node

var players := {}
var quiet_until := 0
var said: Array[String] = []


func _ready() -> void:
	name = "MenuSounds"
	process_mode = Node.PROCESS_MODE_ALWAYS
	only = self
	preload("res://scenes/career/settings.gd").bus(&"Menu")
	for sound: String in SOUNDS:
		var player := AudioStreamPlayer.new()
		player.stream = SOUNDS[sound]
		player.bus = &"Menu"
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
	players[sound].volume_db = LEVELS[sound]
	players[sound].pitch_scale = randf_range(0.98, 1.02) if sound == "move" else 1.0
	players[sound].play()


func _exit_tree() -> void:
	if only == self:
		only = null
