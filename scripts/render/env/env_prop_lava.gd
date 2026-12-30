extends RefCounted
## Animated lava that sits in Forge props. Spots are in each model's own space.

const Lava := preload("res://scripts/render/env/env_lava.gd")
const Graphics := preload("res://scripts/autoload/graphics.gd")
const LOOK := {"speed": 0.25, "scale": 2.2, "glow": 0.8, "crust": 0.64}
## ["pool", at, radius, bubbles, embers, rise], ["trough", at, half, flow, bubbles, embers, rise],
## ["fall", from, to, width, turn] or ["embers", at, count, rise, spread].
const SPOTS: Dictionary = {
	"sewer-firebarrel": [
		["embers", Vector3(0.0, 1.37, 0.0), 14, 1.6, 0.25],
	],
	"forge-furnace": [
		["embers", Vector3(-0.6, 3.21, -0.5), 8, 1.3, 0.12],
		["embers", Vector3(0.6, 3.21, -0.5), 8, 1.3, 0.12],
		["fall", Vector3(0.0, 1.55, 0.6), Vector3(0.0, 0.85, 0.6), 0.84, 0.0],
		["fall", Vector3(0.0, 0.78, 0.5), Vector3(0.0, 0.74, 0.8), 0.28, 0.0],
		["fall", Vector3(0.0, 0.74, 0.8), Vector3(0.0, 0.55, 0.86), 0.24, 0.0],
		["trough", Vector3(0.0, 0.56, 0.82), Vector2(0.67, 0.17), Vector2(1.0, 0.0), 6, 10, 1.0],
	],
	"forge-press": [
		["embers", Vector3(0.0, 0.86, 0.0), 8, 0.5, 0.35],
	],
	"boss-pillar": [
		["pool", Vector3(0.0, 2.55, 0.0), 0.5, 6, 12, 1.4],
	],
	"boss-reactor": [
		["trough", Vector3(0.0, 0.41, 0.47), Vector2(0.84, 0.09), Vector2(1.0, 0.0), 5, 10, 1.2],
		["embers", Vector3(0.0, 2.6, -0.15), 10, 1.0, 0.4],
	],
	"shop-counter-50": [
		["trough", Vector3(-1.8, 0.94, 0.0), Vector2(0.54, 0.3), Vector2(1.0, 0.0), 5, 8, 1.0],
		["trough", Vector3(-0.6, 0.94, 0.0), Vector2(0.54, 0.3), Vector2(1.0, 0.0), 5, 8, 1.0],
		["trough", Vector3(0.6, 0.94, 0.0), Vector2(0.54, 0.3), Vector2(1.0, 0.0), 5, 8, 1.0],
		["trough", Vector3(1.8, 0.94, 0.0), Vector2(0.54, 0.3), Vector2(1.0, 0.0), 5, 8, 1.0],
	],
	"forge-ladle": [
		["pool", Vector3(0.0, 1.52, 0.0), 0.47, 8, 16, 1.4],
		["trough", Vector3(0.0, 0.325, 0.4), Vector2(0.12, 0.11), Vector2(1.0, 0.0), 2, 5, 0.7],
		["trough", Vector3(0.4, 0.325, 0.4), Vector2(0.12, 0.11), Vector2(1.0, 0.0), 2, 5, 0.7],
		["fall", Vector3(0.0, 1.63, 0.48), Vector3(0.0, 1.588, 0.76), 0.18, 0.0],
		["fall", Vector3(0.0, 0.52, 0.4), Vector3(0.0, 0.32, 0.4), 0.08, 0.0],
	],
	"forge-shop-heap": [
		["embers", Vector3(-0.3, 2.3, -0.25), 8, 1.3, 0.084],
		["fall", Vector3(0.0, 1.18, 0.32), Vector3(0.0, 0.72, 0.32), 0.58, 0.0],
		["trough", Vector3(0.0, 0.42, 0.38), Vector2(0.44, 0.1), Vector2(1.0, 0.0), 4, 8, 0.9],
	],
	"forge-boss-gate": [
		["fall", Vector3(0.0, 2.18, 0.4), Vector3(0.0, 0.92, 0.4), 1.86, 0.0],
		["fall", Vector3(0.0, 0.82, 0.5), Vector3(0.0, 0.5, 0.5), 0.3, 0.0],
		["trough", Vector3(0.0, 0.51, 0.45), Vector2(1.23, 0.13), Vector2(1.0, 0.0), 7, 14, 1.3],
		["embers", Vector3(0.0, 3.15, -0.05), 12, 1.2, 0.5],
	],
}

static var _made: Dictionary = {}

static func add(model: Node3D, stem: String) -> void:
	if not SPOTS.has(stem):
		return
	if not _made.has(stem):
		_made[stem] = _build(SPOTS[stem])
	var root := Node3D.new()
	root.name = "Lava"
	for part: Array in _made[stem]:
		var drawn := MeshInstance3D.new()
		drawn.mesh = part[0]
		drawn.material_override = part[1]
		drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part.size() > 2:
			drawn.custom_aabb = part[2]
			Graphics.follow(drawn, Graphics.EFFECTS_GROUP)
		root.add_child(drawn)
	model.add_child(root)

static func _build(spots: Array) -> Array:
	var lava := Lava.new(spots.size())
	for s: Array in spots:
		match s[0]:
			"pool":
				lava.pool(s[1], s[2], s[3], s[4], s[5])
			"trough":
				lava.trough(s[1], s[2], s[3], s[4], s[5], s[6])
			"fall":
				lava.fall(s[1], s[2], s[3], s[4])
			"embers":
				for i in int(s[2]):
					var p := Vector2.from_angle(lava._rng.randf() * TAU) * float(s[4]) * sqrt(lava._rng.randf())
					lava.ember((s[1] as Vector3) + Vector3(p.x, 0, p.y), float(s[3]) * lava._rng.randf_range(0.6, 1.2))
	var made := lava.finish("prop", LOOK)
	var parts: Array = []
	for drawn: MeshInstance3D in made.get_children():
		var part: Array = [drawn.mesh, drawn.material_override]
		if drawn.is_in_group(Graphics.EFFECTS_GROUP):
			part.append(drawn.custom_aabb)
		parts.append(part)
	made.free()
	return parts
