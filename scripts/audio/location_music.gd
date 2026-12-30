class_name LocationMusic
extends AudioStreamPlayer
## Plays looping music. Each floor has a calm track and a fight track, and the lounge has its own.
## Changes crossfade. The main menu stays silent.

const FLOOR_1: String = "floor_1"
const SCRAPYARD_LOOP: AudioStream = preload("res://assets/audio/scrapyard-loop.ogg")
const DIR := "res://assets/audio/music/%s.ogg"
const FALLBACK := "forge"
const SILENT := -60.0

var current_location: String = ""
## Name of the track now playing, such as "forge-calm".
var track: String = ""
## Loudness of a track at full fade.
var level: float = 0.0

var _old: AudioStreamPlayer
var _fade: Tween
## Where each calm track was left, so it carries on after a fight.
var _left: Dictionary = {}


func _ready() -> void:
	bus = "Master"
	level = volume_db
	_old = AudioStreamPlayer.new()
	_old.bus = "Master"
	add_child(_old)
	stop_music()


func play_location(location_id: String) -> void:
	current_location = location_id
	if location_id != FLOOR_1:
		stop_music()
		return
	var loop: AudioStream = SCRAPYARD_LOOP
	if loop is AudioStreamOggVorbis:
		(loop as AudioStreamOggVorbis).loop = true
	if stream != loop:
		stream = loop
	if not playing:
		play()


func play_floor(biome: String, fight: bool = false) -> void:
	var id := biome if ResourceLoader.exists(DIR % (biome + "-calm")) else FALLBACK
	current_location = id
	play_track(id + ("-fight" if fight else "-calm"), 0.6 if fight else 1.8)


func play_lounge() -> void:
	current_location = "lounge"
	_left.clear()
	play_track("lounge", 1.5)


func play_track(id: String, fade: float = 1.0) -> void:
	if id == track and playing:
		return
	var path := DIR % id
	if not ResourceLoader.exists(path):
		push_warning("No music named " + id)
		return
	var loop := load(path) as AudioStreamOggVorbis
	loop.loop = true
	_hand_over()
	track = id
	stream = loop
	volume_db = SILENT
	play(float(_left.get(id, 0.0)))
	_crossfade(fade, true)


## Lets the music die away.
func fade_out(fade: float = 1.5) -> void:
	current_location = ""
	if track == "":
		return
	_hand_over()
	_crossfade(fade, false)


func _hand_over() -> void:
	if _fade != null:
		_fade.kill()
	_old.stop()
	_old.stream = null
	if track != "" and playing:
		if not track.ends_with("-fight"):
			_left[track] = get_playback_position()
		_old.stream = stream
		_old.volume_db = volume_db
		_old.play(get_playback_position())
	stop()
	stream = null
	track = ""


func _crossfade(fade: float, incoming: bool) -> void:
	var from := db_to_linear(_old.volume_db) if _old.playing else 0.0
	var to := db_to_linear(level)
	_fade = create_tween()
	_fade.tween_method(func(k: float) -> void:
		if incoming:
			volume_db = maxf(linear_to_db(to * sqrt(k)), SILENT)
		_old.volume_db = maxf(linear_to_db(from * sqrt(1.0 - k)), SILENT), 0.0, 1.0, fade)
	_fade.tween_callback(func() -> void:
		_old.stop()
		_old.stream = null)


func stop_music() -> void:
	current_location = ""
	track = ""
	_left.clear()
	if _fade != null:
		_fade.kill()
	if _old != null:
		_old.stop()
		_old.stream = null
	if playing:
		stop()
	stream = null
