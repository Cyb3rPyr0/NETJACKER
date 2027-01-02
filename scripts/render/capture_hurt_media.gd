extends SceneTree

func _initialize() -> void:
	var mobile_vertical := false
	for arg in OS.get_cmdline_user_args():
		if arg == "mobile_vertical" or arg == "layout=mobile_vertical":
			mobile_vertical = true
	if mobile_vertical:
		DisplayServer.window_set_size(Vector2i(720, 1280))
	else:
		DisplayServer.window_set_size(Vector2i(1280, 720))
	var runner: Node = load("res://scripts/render/capture_hurt_media_runner.gd").new()
	runner.set_meta("mobile_vertical", mobile_vertical)
	root.add_child(runner)