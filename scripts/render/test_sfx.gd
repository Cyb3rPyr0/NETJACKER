extends Object
## Short 3D-build sounds. Players use Master so Options volume applies.

const SHOT: AudioStream = preload("res://assets/audio/pistol-shot.ogg")
const RELOAD: AudioStream = preload("res://assets/audio/pistol-reload.ogg")
const DEATH: AudioStream = preload("res://assets/audio/death-powerdown.ogg")
const HIT: AudioStream = preload("res://assets/audio/hit.ogg")
const DOOR_OPEN: AudioStream = preload("res://assets/audio/door-open.ogg")
const DOOR_CLOSE: AudioStream = preload("res://assets/audio/door-close.ogg")
const DOOR_BANG: AudioStream = preload("res://assets/audio/door-bang.ogg")
const UNLOCK: AudioStream = preload("res://assets/audio/unlock.ogg")
const PICKUP: AudioStream = preload("res://assets/audio/pickup.ogg")
const MENU: AudioStream = preload("res://assets/audio/menu-press.ogg")

## Silenced while a floor loads.
static var muted := false

static func play(host: Node, stream: AudioStream, player_name: String = "Sfx") -> AudioStreamPlayer:
	if muted or host == null or stream == null or not host.is_inside_tree():
		return null
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.stream = stream
	player.bus = "Master"
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	return player

## Every named sound in assets/audio/sfx, loaded the first time it is asked for.
static var _named: Dictionary = {}
static var _heard: Dictionary = {}
static var _voices: int = 0
const MOST_VOICES := 18

static func named(id: String) -> AudioStream:
	if not _named.has(id):
		var path := "res://assets/audio/sfx/%s.ogg" % id
		_named[id] = load(path) if ResourceLoader.exists(path) else null
		if _named[id] == null:
			push_warning("No sound named " + id)
	return _named[id]

## Plays a named sound. The same one is not started twice within `gap` seconds,
## and `vary` shifts its pitch a little so repeats differ.
static func cue(host: Node, id: String, db: float = -6.0, pitch: float = 1.0, vary: float = 0.05, gap: float = 0.06) -> AudioStreamPlayer:
	if muted or host == null or not host.is_inside_tree():
		return null
	var now := Time.get_ticks_msec()
	if now - int(_heard.get(id, -100000)) < gap * 1000.0 or _voices >= MOST_VOICES:
		return null
	var stream := named(id)
	if stream == null:
		return null
	_heard[id] = now
	var player := AudioStreamPlayer.new()
	player.name = "Sfx_" + id
	player.stream = stream
	player.bus = "Master"
	player.volume_db = db
	player.pitch_scale = pitch * randf_range(1.0 - vary, 1.0 + vary)
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(player)
	_voices += 1
	player.tree_exiting.connect(func() -> void: _voices -= 1)
	player.finished.connect(player.queue_free)
	player.play()
	return player
