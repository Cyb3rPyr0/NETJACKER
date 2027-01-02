extends SceneTree
## Reusable NETJACKER still capture. Run from the repo root:
## xvfb-run -a godot --path . --display-driver x11 --rendering-method gl_compatibility --audio-driver Dummy -s res://scripts/capture/screen_capture.gd

func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	var runner: Node = load("res://scripts/capture/screen_capture_runner.gd").new()
	root.add_child(runner)
