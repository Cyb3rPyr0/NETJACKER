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
