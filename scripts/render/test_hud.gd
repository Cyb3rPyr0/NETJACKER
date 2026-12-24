extends CanvasLayer
## Small readout for the test room. Not the full game HUD.

@onready var _label: Label = $Label

var _ammo: int = 0
var _mag: int = 7
var _dodge: int = 1
var _health: int = 6

func bind(player: Node, weapon: Node) -> void:
	player.health_changed.connect(_on_health)
	player.dodge_charges_changed.connect(_on_dodge)
	weapon.ammo_changed.connect(_on_ammo)
	_health = int(player.get("health"))
	_dodge = int(player.get("dodge_charges"))
	_ammo = int(weapon.get("ammo"))
	_refresh()

func _on_health(health: int, _max_health: int) -> void:
	_health = health
	_refresh()

func _on_dodge(charges: int) -> void:
	_dodge = charges
	_refresh()

func _on_ammo(ammo: int, magazine_size: int) -> void:
	_ammo = ammo
	_mag = magazine_size
	_refresh()

func _refresh() -> void:
	_label.text = "HP %d   DODGE %d   AMMO %d/%d" % [_health, _dodge, _ammo, _mag]
