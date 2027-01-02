extends Node
## Remembers volume, music, effects, mute, fullscreen, graphics and changed binds. Applied as soon as the game starts.

const PATH: String = "user://options.cfg"
const SECTION: String = "options"
## Only binds that differ from the project's own are kept, as "action.keys" or "action.pad".
const BINDS: String = "binds"

const Graphics := preload("res://scripts/autoload/graphics.gd")
const Art := preload("res://scripts/render/hud/hud_art.gd")

var graphics := Graphics.new()
var _fps: Label
var volume: float = 1.0
var music: float = 1.0
var sfx: float = 1.0
var muted: bool = false
var fullscreen: bool = false

## Web browsers keep audio locked until a click or key. Desktop ignores this.
var _web_audio_started := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Graphics.live = graphics
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fps = Art.label("", 16, Art.GOLD, true)
	_fps.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_fps.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fps.offset_top = 6
	layer.add_child(_fps)
	load_and_apply()
	apply_graphics()
	# Phones can be held either way, so the view grows with the screen.
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if OS.has_feature("web"):
		set_process_input(true)


func _input(event: InputEvent) -> void:
	_toggle_pbr_if_asked(event)
	if _web_audio_started or not OS.has_feature("web"):
		return
	var pressed := false
	if event is InputEventMouseButton:
		pressed = (event as InputEventMouseButton).pressed
	elif event is InputEventKey:
		var key := event as InputEventKey
		pressed = key.pressed and not key.echo
	elif event is InputEventScreenTouch:
		pressed = (event as InputEventScreenTouch).pressed
	elif event is InputEventJoypadButton:
		pressed = (event as InputEventJoypadButton).pressed
	if pressed:
		_start_web_audio()


## ] flips PBR for this session. Saved graphics and the default look stay as they are.
func _toggle_pbr_if_asked(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode != KEY_BRACKETRIGHT and key.keycode != KEY_BRACKETRIGHT:
		return
	graphics.values.pbr = not bool(graphics.values.get("pbr", false))
	apply_graphics()
	get_viewport().set_input_as_handled()


## Re-applies buses after the browser unlocks audio, and starts menu music if it is waiting.
func _start_web_audio() -> void:
	_web_audio_started = true
	apply()
	var music := get_tree().root.find_child("Music", true, false)
	if music != null and music.has_method("play_menu") and str(music.get("track")) == "":
		music.call("play_menu")


func _process(_delta: float) -> void:
	_fps.text = "%d FPS" % Engine.get_frames_per_second()


func apply_graphics() -> void:
	graphics.apply()
	_fps.visible = graphics.values.show_fps
	set_process(_fps.visible)


## Applies and saves a change made to `graphics`.
func graphics_changed() -> void:
	apply_graphics()
	save()


func load_and_apply() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		volume = clampf(float(cfg.get_value(SECTION, "volume", 1.0)), 0.0, 1.0)
		music = clampf(float(cfg.get_value(SECTION, "music", 1.0)), 0.0, 1.0)
		sfx = clampf(float(cfg.get_value(SECTION, "sfx", 1.0)), 0.0, 1.0)
		muted = bool(cfg.get_value(SECTION, "muted", false))
		fullscreen = bool(cfg.get_value(SECTION, "fullscreen", false))
		graphics.load_from(cfg)
		for action in KeyBinds.actions():
			for pad in [false, true]:
				var bind: InputEvent = KeyBinds.from_code(str(cfg.get_value(BINDS, _bind_name(action, pad), "")))
				if bind != null:
					KeyBinds.rebind(action, pad, bind)
	else:
		volume = 1.0
		music = 1.0
		sfx = 1.0
		muted = false
		fullscreen = false
	apply()


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "volume", volume)
	cfg.set_value(SECTION, "music", music)
	cfg.set_value(SECTION, "sfx", sfx)
	cfg.set_value(SECTION, "muted", muted)
	cfg.set_value(SECTION, "fullscreen", fullscreen)
	graphics.save_to(cfg)
	for action in KeyBinds.actions():
		for pad in [false, true]:
			var id: String = KeyBinds.code(KeyBinds.bound(action, pad))
			if id != KeyBinds.code(KeyBinds.usual(action, pad)):
				cfg.set_value(BINDS, _bind_name(action, pad), id)
	cfg.save(PATH)


func _bind_name(action: String, pad: bool) -> String:
	return "%s.%s" % [action, "pad" if pad else "keys"]


func apply() -> void:
	_ensure_buses()
	_set_bus("Master", volume)
	_set_bus("Music", music)
	_set_bus("Sfx", sfx)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), muted)
	var mode: int = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	apply()
	save()


func set_music(value: float) -> void:
	music = clampf(value, 0.0, 1.0)
	apply()
	save()


func set_sfx(value: float) -> void:
	sfx = clampf(value, 0.0, 1.0)
	apply()
	save()


func set_muted(on: bool) -> void:
	muted = on
	apply()
	save()


func _ensure_buses() -> void:
	for bus_name in ["Music", "Sfx"]:
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		# Append by count. add_bus() scrambles web sample buses and silences the browser build.
		var index: int = AudioServer.bus_count
		AudioServer.bus_count = index + 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")


func _set_bus(bus_name: String, level: float) -> void:
	var bus: int = AudioServer.get_bus_index(bus_name)
	if bus < 0:
		return
	AudioServer.set_bus_volume_db(bus, -80.0 if level <= 0.001 else linear_to_db(level))


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	apply()
	save()
