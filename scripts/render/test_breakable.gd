extends StaticBody3D
## Breakable crate, barrel, or scrap crate. Bullets and the pulse can destroy it.

const CRATE: Texture2D = preload("res://assets/sprites/scrapyard/scrap_crate.png")
const BARREL: Texture2D = preload("res://assets/sprites/scrapyard/oil_barrel.png")
const DROPS: DropTable = preload("res://data/drops/breakable_basic.tres")

signal smashed(at: Vector3, oil: bool)

var kind: String = "crate"
var health: float = 2.0
var always_scrap: bool = false
var prop_id: String = ""

func setup(prop_kind: String, id: String) -> void:
	kind = prop_kind
	prop_id = id
	always_scrap = prop_kind == "scrap"
	health = 3.0 if prop_kind == "barrel" or prop_kind == "secret" else 2.0

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("breakable")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.7, 0.8, 0.7)
	shape.shape = box
	shape.position = Vector3(0, 0.4, 0)
	add_child(shape)
	var Prop := preload("res://scripts/render/test_prop_sprite.gd")
	var sprite_name: String = "crate"
	var pixel: float = 0.0105
	if kind == "barrel":
		sprite_name = "barrel"
		pixel = 0.0122
	elif kind == "secret":
		sprite_name = "cabinet"
		pixel = 0.0123
	elif kind == "mimic":
		sprite_name = "crate"
		pixel = 0.0105
	var sprite: Sprite3D = Prop.make(sprite_name, pixel, 0.85)
	add_child(sprite)

func take_damage(amount: float, _dir: Vector2 = Vector2.ZERO, _knockback: float = 0.0) -> void:
	if health <= 0.0:
		return
	health -= amount
	if health > 0.0:
		return
	health = 0.0
	var at: Vector3 = global_position
	var oil: bool = kind == "barrel"
	smashed.emit(at, oil)
	var room: Node = get_parent()
	if kind == "mimic":
		if room != null and room.has_method("reveal_mimic"):
			room.call("reveal_mimic", at)
	elif kind == "secret":
		if room != null and room.has_method("spawn_secret_loot"):
			room.call("spawn_secret_loot", at)
	elif room != null and room.has_method("spawn_break_drop"):
		room.call("spawn_break_drop", at, always_scrap)
	if oil and room != null and room.has_method("barrel_blast"):
		room.call("barrel_blast", at)
	queue_free()
