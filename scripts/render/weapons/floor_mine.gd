extends Area3D
## Mine dropped by the mine layer. Arms, then bursts when an enemy steps near.

const Kit := preload("res://scripts/render/weapons/arsenal_kit.gd")
var damage := 2.6
var push := 80.0
var armed := false

func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.7
	shape.shape = ball
	shape.position.y = 0.15
	add_child(shape)
	var mesh := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.16
	disc.bottom_radius = 0.18
	disc.height = 0.08
	mesh.mesh = disc
	mesh.position.y = 0.04
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.22, 0.24)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.35, 0.12)
	mat.emission_energy_multiplier = 0.4
	mesh.material_override = mat
	mesh.name = "Body"
	add_child(mesh)
	body_entered.connect(_touch)
	get_tree().create_timer(0.45).timeout.connect(_arm)
	get_tree().create_timer(12.0).timeout.connect(_boom)

func _arm() -> void:
	armed = true
	var body := get_node_or_null("Body") as MeshInstance3D
	if body != null:
		(body.material_override as StandardMaterial3D).emission_energy_multiplier = 1.4

func _touch(body: Node) -> void:
	if armed and body.is_in_group("enemy"):
		_boom()

func _boom() -> void:
	if not is_inside_tree():
		return
	set_deferred("monitoring", false)
	var host := get_parent()
	Kit.Fx.flash(host, global_position + Vector3.UP * 0.3, Color(1.0, 0.45, 0.15), 2.4, 0.2)
	for n in Kit.near(Kit.foes(self), global_position, 1.3):
		Kit.hit(n, damage, Kit.off(global_position, n.global_position), push)
	queue_free()
