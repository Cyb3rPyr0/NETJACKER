extends Area3D
## Oil left by a broken barrel. Slows the player while they stand in it.

const SLICK: Texture2D = preload("res://assets/sprites/scrapyard/oil_slick.png")

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.9
	cylinder.height = 0.4
	shape.shape = cylinder
	shape.position = Vector3(0, 0.2, 0)
	add_child(shape)
	var sprite := Sprite3D.new()
	sprite.texture = load("res://assets/sprites/props/slick.png")
	sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sprite.rotation_degrees = Vector3(-90, 0, 0)
	sprite.pixel_size = 0.0062
	sprite.position = Vector3(0, 0.03, 0)
	sprite.shaded = true
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	add_child(sprite)

func _on_body_entered(body: Node) -> void:
	if body.has_method("add_oil"):
		body.call("add_oil")

func _on_body_exited(body: Node) -> void:
	if body.has_method("remove_oil"):
		body.call("remove_oil")
