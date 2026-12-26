extends Node

# The car radio: a few stations of free music, always on from the title screen to
# the road unless the player switches it off. Theeram Calm is where it starts.
signal tuned(station: String, track: String)

const Style := preload("res://scenes/career/style.gd")
const Mix := preload("res://scenes/career/sound_mix.gd")
const Settings := preload("res://scenes/career/settings.gd")
const FOLDER := "res://assets/audio/radio/"
const USUAL := -9.0
const TURN := 0.9 # Seconds to fade between tracks.

static var only: Node

var stations: Array = []
var station := "calm"
var spots := {} # Which track each station plays next.
var player := AudioStreamPlayer.new()
var leaving := AudioStreamPlayer.new()
var hiss := AudioStreamPlayer.new()
var quiet := 0.0 # Lowered under speech, in decibels.
var level := 0.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	name = "Radio"
	process_mode = Node.PROCESS_MODE_ALWAYS
	only = self
	Settings.bus(&"Music")
	stations = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "stations.json"))
	for each in [player, leaving, hiss]:
		each.bus = &"Music"
		add_child(each)
	hiss.stream = load("res://assets/audio/radio/tuning.ogg")
	hiss.volume_db = -24.0
	player.finished.connect(play_next)
	rng.randomize()
	for each: Dictionary in stations:
		spots[each.id] = rng.randi() % each.tracks.size()
	station = Settings.values.station
	if station != "off":
		play_next()


func find(id: String) -> Dictionary:
	for each: Dictionary in stations:
		if each.id == id:
			return each
	return {}


# Round the dial: every station, then off.
func turn_dial() -> void:
	var ids: Array = stations.map(func(each: Dictionary) -> String: return each.id)
	ids.append("off")
	tune(ids[(ids.find(station) + 1) % ids.size()])


func tune(id: String) -> void:
	if id == station:
		return
	station = id
	Settings.change("station", id, get_tree())
	if DisplayServer.get_name() != "headless":
		hiss.play(rng.randf_range(0.0, 0.4))
	if id == "off":
		swap(null)
		tuned.emit("Radio off", "")
	else:
		play_next()


func play_next() -> void:
	var now := find(station)
	if now.is_empty():
		return
	var track: Dictionary = now.tracks[spots[station]]
	spots[station] = (spots[station] + 1) % now.tracks.size()
	var file: String = FOLDER + track.file
	var ready := ResourceLoader.load_threaded_get_status(file) == ResourceLoader.THREAD_LOAD_LOADED
	swap(ResourceLoader.load_threaded_get(file) if ready else load(file))
	# The song after this one loads in the background, so the change costs no frame.
	if now.tracks.size() > 1 and DisplayServer.get_name() != "headless":
		ResourceLoader.load_threaded_request(FOLDER + now.tracks[spots[station]].file)
	tuned.emit(now.name, "%s, %s" % [track.title, track.artist])


func swap(stream: AudioStream) -> void:
	if player.playing:
		var old := player
		player = leaving
		leaving = old
		if leaving.finished.is_connected(play_next):
			leaving.finished.disconnect(play_next)
		if not player.finished.is_connected(play_next):
			player.finished.connect(play_next)
	player.stream = stream
	level = 0.0
	if stream != null and DisplayServer.get_name() != "headless":
		player.volume_db = -60.0
		player.play()


func _process(delta: float) -> void:
	level = move_toward(level, 1.0, delta / TURN)
	quiet = move_toward(quiet, 0.0, delta * 9.0)
	var loud := USUAL + quiet if Mix.solo == "" else -80.0 # The desk plays one sound alone.
	player.volume_db = loud + linear_to_db(maxf(level, 0.001))
	if leaving.playing:
		leaving.volume_db = loud + linear_to_db(maxf(1.0 - level, 0.001))
		if level >= 1.0:
			leaving.stop()


# Someone is talking: the driver turns it down.
func hush() -> void:
	quiet = maxf(quiet - 9.0, -12.0)


func _exit_tree() -> void:
	if only == self:
		only = null
