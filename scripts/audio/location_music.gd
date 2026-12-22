class_name LocationMusic
extends AudioStreamPlayer
## Plays one looping track for the current location. Each location can get its own
## sound later. Floor 1 is the scrapyard. The lounge and main menu stay silent.

const FLOOR_1: String = "floor_1"
const SCRAPYARD_LOOP: AudioStream = preload("res://assets/audio/scrapyard-loop.ogg")

var current_location: String = ""


func _ready() -> void:
	bus = "Master"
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


func stop_music() -> void:
	current_location = ""
	if playing:
		stop()
	stream = null
