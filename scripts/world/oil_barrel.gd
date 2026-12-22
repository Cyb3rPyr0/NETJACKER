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
		slick.name = "OilSlickBreak"
		var host_2d: Node2D = host as Node2D
		var desired: Vector2 = host_2d.to_local(global_position) if host_2d != null else global_position
		slick.position = _clear_slick_spot(host, desired)
		if slick.get_node_or_null("Shadow") == null:
			slick.add_child(ScrapyardLight.make_shadow(72.0, 36.0))
		var dressing: Node = host.get_node_or_null("Dressing")
		if dressing != null:
			dressing.add_child(slick)
		else:
			host.add_child(slick)
	queue_free()


func _clear_slick_spot(host: Node, desired: Vector2) -> Vector2:
	var size: Vector2 = Vector2(118, 96)
	if not _slick_hits_item(host, desired, size):
		return desired
	for radius: int in range(20, 220, 16):
		for step: int in 16:
			var angle: float = float(step) * TAU / 16.0
			var spot: Vector2 = desired + Vector2(cos(angle), sin(angle)) * float(radius)
			if spot.x < 90.0 or spot.y < 90.0 or spot.x > 1060.0 or spot.y > 614.0:
				continue
			if not _slick_hits_item(host, spot, size):
				return spot
	return desired


func _slick_hits_item(host: Node, spot: Vector2, size: Vector2) -> bool:
	var rect: Rect2 = Rect2(spot - size * 0.5, size)
	for group_name: String in ["Obstacles", "Breakables"]:
		var group: Node = host.get_node_or_null(group_name)
		if group == null:
			continue
		for child: Node in group.get_children():
			if child == self or not (child is Node2D):
				continue
			var item: Node2D = child as Node2D
			var item_size: Vector2 = Vector2(64, 64)
			var prop: ScrapProp = item as ScrapProp
			if prop != null:
				item_size = prop.collision_size
			if rect.intersects(Rect2(item.position - item_size * 0.5, item_size).grow(6.0)):
				return true
	var dressing: Node = host.get_node_or_null("Dressing")
	if dressing != null:
		for child: Node in dressing.get_children():
			if str(child.name).begins_with("OilSlick") and child is Node2D:
				var other: Node2D = child as Node2D
				if rect.intersects(Rect2(other.position - size * 0.5, size)):
					return true
	return false
