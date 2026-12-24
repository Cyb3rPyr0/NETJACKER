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
	health = 3.0 if prop_kind == "barrel" else 2.0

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
	var sprite := Sprite3D.new()
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = true
	sprite.pixel_size = 0.014
	sprite.position = Vector3(0, 0.45, 0)
	sprite.texture = BARREL if kind == "barrel" else CRATE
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
	if room != null and room.has_method("spawn_break_drop"):
		room.call("spawn_break_drop", at, always_scrap)
	queue_free()
