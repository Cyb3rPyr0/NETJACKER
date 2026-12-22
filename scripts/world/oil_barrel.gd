class_name OilBarrel
extends Breakable
## Oil barrel. Shows an oil mark, and leaves a slick when it breaks.

const SLICK_SCENE: PackedScene = preload("res://scenes/world/oil_slick.tscn")


func _break() -> void:
	broken.emit()
	var parent: Node = get_parent()
	if parent != null:
		_spawn_debris(parent)
		drop_table.spawn(parent, global_position)
		var host: Node = parent.get_parent() if parent.get_parent() != null else parent
		var slick: Node2D = SLICK_SCENE.instantiate() as Node2D
		slick.name = "OilSlick"
		var host_2d: Node2D = host as Node2D
		slick.position = host_2d.to_local(global_position) if host_2d != null else global_position
		if slick.get_node_or_null("Shadow") == null:
			slick.add_child(ScrapyardLight.make_shadow(72.0, 36.0))
		var dressing: Node = host.get_node_or_null("Dressing")
		if dressing != null:
			dressing.add_child(slick)
		else:
			host.add_child(slick)
	queue_free()
