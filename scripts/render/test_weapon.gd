extends Node3D
## Test-room guns. A hand reload fills the magazine plus the chambered round.
## An empty reload fills the magazine only. Blades use no ammo.

signal ammo_changed(ammo: int, magazine_size: int)
signal reload_started(duration: float)
signal reload_finished
signal shot_fired
signal weapon_changed(display_name: String, weapon_id: String)

const Scale := preload("res://scripts/render/world_scale.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const ShotFx := preload("res://scripts/render/test_shot_fx.gd")
## The number row swaps the held weapon in debug builds, to look at each one.
const DEBUG_KEYS: Dictionary = {
	KEY_1: "pistol", KEY_2: "rifle", KEY_3: "mac10", KEY_4: "ak47", KEY_5: "shotgun", KEY_6: "katana",
	KEY_7: "revolver", KEY_8: "desert_eagle", KEY_9: "dual_pistols", KEY_0: "dual_mac10s",
	KEY_MINUS: "mp5", KEY_BACKSPACE: "beam_saber",
}
const PROJECTILE: PackedScene = preload("res://scenes/render/test_projectile.tscn")
const PISTOL: Resource = preload("res://data/weapons/pistol.tres")
const Slash := preload("res://scripts/render/test_slash.gd")
const HitFeel := preload("res://scripts/render/hit_feel.gd")
const Arsenal := preload("res://scripts/render/weapons/arsenal.gd")
## Sound, loudness and pitch of each weapon.
const SOUNDS: Dictionary = {
	"pistol": ["shot-pistol", -5.0, 1.0], "dual_pistols": ["shot-dual", -6.0, 1.0],
	"rifle": ["shot-rifle", -5.0, 1.0], "ak47": ["shot-ak", -6.0, 1.0],
	"mac10": ["shot-smg", -9.0, 1.0], "dual_mac10s": ["shot-dual-smg", -10.0, 1.0], "mp5": ["shot-mp5", -8.0, 1.0],
	"revolver": ["shot-revolver", -4.0, 1.0], "desert_eagle": ["shot-eagle", -4.0, 1.0],
	"shotgun": ["shot-shotgun", -3.0, 1.0],
	"katana": ["swing-katana", -6.0, 1.0], "beam_saber": ["swing-energy", -6.0, 1.0],
	"machete": ["swing-katana", -5.0, 0.9], "halberd": ["thrust-spear", -6.0, 1.0], "kunai": ["throw-chakram", -7.0, 1.15],
	"carbine": ["shot-rifle", -5.0, 1.05], "sawed_off": ["shot-shotgun", -3.0, 1.1],
}
const HITS: Dictionary = {"beam_saber": "hit-energy", "machete": "hit-blade", "halberd": "hit-spear"}
## Reload sounds of their own: rl-<name>-out as it starts and rl-<name>-in as it ends.
const RELOADS: Dictionary = {
	"railgun": "energy", "arc_caster": "energy", "plasma_cannon": "energy", "smart_smg": "energy",
	"grenade_launcher": "launcher", "rocket_launcher": "launcher", "harpoon_gun": "launcher",
	"flamethrower": "tank", "cryo_sprayer": "tank", "crossbow": "bow", "toaster": "toaster",
	"confetti_cannon": "party", "minigun": "minigun", "double_barrel": "break", "disc_launcher": "disc",
}
const HEAVY: Array[String] = ["rifle", "ak47", "mp5", "mac10", "dual_mac10s", "shotgun",
	"railgun", "minigun", "burst_rifle", "grenade_launcher", "rocket_launcher", "flamethrower", "disc_launcher", "plasma_cannon", "smart_smg", "cryo_sprayer"]
## Bullets fly at this height, where every enemy can be hit.
const FLIGHT_HEIGHT: float = 0.7
## A drawn bolt comes down from the barrel to the flight height over at least this many metres.
const SHORTEST_DESCENT: float = 5.0
## Held full-auto fire reaches its full extra spread over this many shots, and settles again in this many seconds.
const SPREAD_SHOTS: float = 5.0
const SPREAD_SETTLE: float = 0.45

var ammo: int = 0
var weapon: Resource = PISTOL

var _cooldown: float = 0.0
## 0 when settled, 1 when held full-auto fire has shaken the aim fully loose.
var _loose: float = 0.0
var _reloading: bool = false
var _reload_left: float = 0.0
var _reload_target: int = 0
var _reload_time: float = 1.0
var _arsenal: Arsenal

@onready var _player: CharacterBody3D = get_parent() as CharacterBody3D

func _ready() -> void:
	_arsenal = Arsenal.new()
	_arsenal.gun = self
	_arsenal.player = _player
	add_child(_arsenal)
	set_weapon(PISTOL)

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or not OS.is_debug_build() or bool(_player.get("dead")):
		return
	for action in KeyBinds.actions():
		if key.is_action(action):
			return
	if DEBUG_KEYS.has(key.physical_keycode):
		set_weapon(load("res://data/weapons/%s.tres" % DEBUG_KEYS[key.physical_keycode]))

func set_weapon(data: Resource, drop_previous: bool = false) -> void:
	if data == null:
		return
	var previous: Resource = weapon
	var changed: bool = previous != null and previous.resource_path != data.resource_path
	weapon = data
	Run.note_held(data)
	if _reloading:
		_reloading = false
		reload_finished.emit()
	ammo = int(weapon.get("magazine_size"))
	ammo_changed.emit(ammo, _capacity())
	weapon_changed.emit(str(weapon.get("display_name")), _weapon_id())
	if _player != null:
		_player.call("hold_weapon", _weapon_id())
	if _arsenal != null:
		_arsenal.equip(_weapon_id())
	if drop_previous:
		Sfx.cue(self, "equip", -8.0)
	if drop_previous and changed:
		var room: Node = _player.get_parent() if _player != null else null
		if room != null and room.has_method("drop_weapon"):
			room.call("drop_weapon", previous, _player.global_position)

func _uses_ammo() -> bool:
	return int(weapon.get("magazine_size")) > 0

func _magazine() -> int:
	var size: int = int(weapon.get("magazine_size"))
	if size <= 0:
		return 0
	if _player != null:
		size += int(_player.get("magazine_delta"))
	return maxi(size, 1)


func refresh_ammo_cap() -> void:
	ammo = mini(ammo, _capacity())
	ammo_changed.emit(ammo, _capacity())

func fill_magazine() -> bool:
	if ammo >= _capacity():
		return false
	var was_reloading: bool = _reloading
	_reloading = false
	_reload_left = 0.0
	ammo = _capacity()
	ammo_changed.emit(ammo, _capacity())
	if was_reloading:
		reload_finished.emit()
	return true

func _chamber() -> int:
	return int(weapon.get("chamber_bonus"))

func _capacity() -> int:
	return _magazine() + _chamber()

func _weapon_id() -> String:
	var path: String = weapon.resource_path
	return path.get_file().get_basename()

func _physics_process(delta: float) -> void:
	if bool(_player.get("dead")):
		return
	if float(_player.get("hitch")) > 0.0:
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _cooldown <= 0.0 or _reloading:
		_loose = maxf(_loose - delta / SPREAD_SETTLE, 0.0)
	if _reloading:
		_reload_left -= delta
		if _reload_left <= 0.0:
			_reloading = false
			ammo = _reload_target
			ammo_changed.emit(ammo, _capacity())
			reload_finished.emit()
			var done := "reload-heavy-in" if _weapon_id() in HEAVY else "reload-in"
			if RELOADS.has(_weapon_id()):
				done = "rl-%s-in" % RELOADS[_weapon_id()]
			Sfx.cue(self, done, -6.0)
		return
	if Input.is_action_just_pressed("reload"):
		_start_reload()
		if _reloading:
			return
	var firing: bool = bool(_player.call("wants_fire"))
	if _arsenal.id != "":
		_arsenal.trigger(delta, firing)
		return
	if firing and _cooldown <= 0.0:
		_fire()

func _fire() -> void:
	if ammo <= 0 and _uses_ammo():
		_start_reload()
		return
	var aim: Vector2 = _player.get("aim_direction") as Vector2
	if aim == Vector2.ZERO:
		aim = Vector2.RIGHT
	if bool(weapon.get("melee")):
		_swing(aim)
		return
	bullets(aim)

## Fires one round of plain bullets.
func bullets(aim: Vector2) -> void:
	var room: Node = _player.get_parent()
	var barrel: Vector3 = _player.call("aim_weapon", aim) as Vector3
	var start: Vector3 = _clear_start(barrel)
	var extra: float = float((_player.get("parts") as Dictionary).get("long", 0.0))
	if extra > 0.0:
		start += Vector3(aim.x, 0.0, aim.y).normalized() * extra
	var lift: float = barrel.y - start.y
	var to_aim: Vector3 = _to_aim_point(barrel, lift, aim)
	var line: Vector3 = to_aim.normalized()
	var damage_mult: float = float(_player.get("gun_damage_mult"))
	if int(_player.get("health")) <= 2:
		damage_mult *= 1.25
	var spread: float = deg_to_rad(float(weapon.get("spread_degrees")) + float(weapon.get("auto_spread_degrees")) * _loose) * float(_player.get("spread_mult"))
	if bool(_player.get("invulnerable")) and (_player.get("parts") as Dictionary).has("gyro"):
		spread = 0.0
	_loose = minf(_loose + 1.0 / SPREAD_SHOTS, 1.0)
	var pellets: int = maxi(int(weapon.get("pellets")), 1)
	for i in pellets:
		var shot: Area3D = PROJECTILE.instantiate() as Area3D
		shot.set("lift", lift)
		shot.set("gun", _weapon_id())
		shot.set("lift_fall", lift / _descent(to_aim.length()))
		if pellets > 1:
			shot.set("bolt_size", 0.75)
			shot.set("bolt_glow", 0.35)
		else:
			shot.set("bolt_size", clampf(0.78 + 0.2 * float(weapon.get("damage")), 0.8, 1.2))
		shot.set("direction", line.rotated(Vector3.UP, randf_range(-0.5, 0.5) * spread))
		shot.set("speed", float(weapon.get("bullet_speed")))
		shot.set("max_range", float(weapon.get("bullet_range")) * float((_player.get("parts") as Dictionary).get("range", 1.0)))
		shot.set("damage", float(weapon.get("damage")) * damage_mult * float(_player.get("_antenna_damage")))
		shot.set("homing", bool(_player.get("homing_shots")) or _weapon_id() == "smart_smg")
		shot.set("pierce", 1 if bool(_player.get("pierce_shots")) or _weapon_id() in ["nail_gun", "gauss_pistol"] else 0)
		shot.set("knockback", float(weapon.get("knockback")))
		room.add_child(shot)
		shot.global_position = start
	ammo -= 1
	_cooldown = float(weapon.get("fire_interval")) * float(_player.get("fire_interval_mult"))
	ammo_changed.emit(ammo, _capacity())
	_sound()
	ShotFx.muzzle(room, barrel, line, _weapon_id())
	shot_fired.emit()

## Flat line from the barrel to the point the bolt covers when it passes under the cursor.
## Straight ahead when the cursor is too close to the barrel.
func _to_aim_point(barrel: Vector3, lift: float, aim: Vector2) -> Vector3:
	var ahead := Vector3(aim.x, 0.0, aim.y).normalized()
	var line: Vector3 = ahead
	var height: float = FLIGHT_HEIGHT
	for _pass in 3:
		var offset: Vector2 = _player.call("cursor_offset", height)
		line = _player.global_position + Vector3(offset.x, 0.0, offset.y) - barrel
		line.y = 0.0
		if line.length() < 1.0 or line.normalized().dot(ahead) < 0.5:
			return ahead
		height = FLIGHT_HEIGHT + lift * (1.0 - line.length() / _descent(line.length()))
	return line

func _descent(distance: float) -> float:
	return maxf(distance, SHORTEST_DESCENT)

## The barrel tip, pulled back when a wall or enemy is already closer than the tip.
func _clear_start(barrel: Vector3) -> Vector3:
	var chest: Vector3 = _player.global_position + Vector3(0.0, FLIGHT_HEIGHT, 0.0)
	var tip := Vector3(barrel.x, chest.y, barrel.z)
	var ray := PhysicsRayQueryParameters3D.create(chest, tip, 1, [_player.get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return tip
	return (hit["position"] as Vector3).move_toward(chest, 0.05)

func _swing(aim: Vector2) -> void:
	var reach: float = Scale.metres(float(weapon.get("bullet_range"))) * float((_player.get("parts") as Dictionary).get("melee_reach", 1.0))
	var damage_mult: float = float(_player.get("gun_damage_mult")) * float(_player.get("melee_mult")) * float(_player.get("_antenna_damage"))
	var interval_mult: float = float(_player.get("fire_interval_mult"))
	if int(_player.get("health")) <= 2:
		damage_mult *= 1.25
	var damage: float = float(weapon.get("damage")) * damage_mult
	var knockback: float = float(weapon.get("knockback")) * float((_player.get("parts") as Dictionary).get("melee_knock", 1.0))
	for node in get_tree().get_nodes_in_group("enemy"):
		_swing_hit(node, aim, reach, damage, knockback)
	for node in get_tree().get_nodes_in_group("breakable"):
		_swing_hit(node, aim, reach, damage, knockback)
	if _uses_ammo():
		ammo -= 1
	_cooldown = float(weapon.get("fire_interval")) * interval_mult
	ammo_changed.emit(ammo, _capacity())
	var tint := Color(0, 0, 0, 0)
	if _weapon_id() == "beam_saber":
		tint = ShotFx.Paint.shot(Color("1fb8da"))
		tint.a = 1.0
	Slash.spawn(_player, aim, float(_player.call("swing_weapon", aim)), reach, tint)
	_sound()
	shot_fired.emit()

func _swing_hit(node: Node, aim: Vector2, reach: float, damage: float, knockback: float) -> void:
	var body := node as Node3D
	if body == null or not body.has_method("take_damage"):
		return
	var offset := Vector2(body.global_position.x - _player.global_position.x, body.global_position.z - _player.global_position.z)
	var bulk: float = body.get_meta("reach", 0.0)
	if offset.length() > reach + bulk or offset.length() < 0.01:
		return
	if offset.normalized().dot(aim) < 0.35 - bulk * 0.3:
		return
	body.call("take_damage", damage, aim, knockback)
	if (_player.get("parts") as Dictionary).has("jack"):
		body.call("take_damage", damage, aim, knockback * 0.4)
	if body.is_in_group("enemy"):
		HitFeel.struck(_player.get_parent(), body, _player, Vector3(aim.x, 0.0, aim.y), damage, true)
		load("res://scripts/render/robot/part_rules.gd").melee_burn(_player, body)
	if _weapon_id() == "frying_pan" and body.is_in_group("enemy"):
		var st: Node = load("res://scripts/render/weapons/arsenal_kit.gd").status(body)
		if st != null:
			st.stun(0.9, Color(0.75, 0.78, 0.82))
	Sfx.cue(self, HITS.get(_weapon_id(), "hit-blade"), -6.0, 1.0, 0.08)


func uses_ammo() -> bool:
	return _uses_ammo()

func can_reload() -> bool:
	return not _reloading and _uses_ammo() and ammo < _reload_fill()

## How far the current reload has come, from 0 to 1, or -1 when there is none.
func reload_progress() -> float:
	return clampf(1.0 - _reload_left / _reload_time, 0.0, 1.0) if _reloading else -1.0

func _reload_fill() -> int:
	return _magazine() if ammo <= 0 else _capacity()

func _start_reload() -> void:
	if not can_reload():
		return
	_reloading = true
	_reload_target = _reload_fill()
	var reload_mult: float = float((_player.get("parts") as Dictionary).get("reload", 1.0))
	if (_player.get("parts") as Dictionary).has("ribbon") and (_player.get("velocity") as Vector2).length() > 20.0:
		reload_mult *= float((_player.get("parts") as Dictionary).ribbon)
	_reload_left = float(weapon.get("reload_time")) * reload_mult
	_reload_time = maxf(_reload_left, 0.01)
	var id := _weapon_id()
	var out := "reload-heavy-out" if id in HEAVY else "reload-out"
	if RELOADS.has(id):
		out = "rl-%s-out" % RELOADS[id]
	elif id == "revolver":
		out = "reload-spin"
	elif id == "shotgun":
		out = "reload-shell"
	Sfx.cue(self, out, -6.0)
	if id == "banana" and ammo <= 0:
		var peel: Area3D = load("res://scripts/render/weapons/banana_peel.gd").new()
		var room: Node = _player.get_parent()
		room.add_child(peel)
		var aim: Vector2 = _player.get("aim_direction") as Vector2
		if aim == Vector2.ZERO:
			aim = Vector2.RIGHT
		var from: Vector3 = (_player as Node3D).global_position + Vector3(aim.x, 0.55, aim.y) * 0.35
		var to: Vector3 = (_player as Node3D).global_position + Vector3(aim.x, 0.0, aim.y) * 0.9
		peel.fling(from, to)
	reload_started.emit(_reload_left)

func _sound() -> void:
	if Arsenal.has(_weapon_id()):
		_arsenal._sound()
		return
	var s: Array = SOUNDS.get(_weapon_id(), SOUNDS["pistol"])
	Sfx.cue(self, s[0], s[1], s[2], 0.05, 0.03)
