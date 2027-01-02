extends Node
## Behaviour of the wider arsenal. test_weapon.gd hands over the trigger while one is held.

const K := preload("res://scripts/render/weapons/arsenal_kit.gd")
const Fx := K.Fx
const Shot := preload("res://scripts/render/weapons/arsenal_shot.gd")
const Slash := preload("res://scripts/render/test_slash.gd")
const Glow := preload("res://scripts/render/test_shot_fx.gd")
const Holds := preload("res://scripts/render/weapons/arsenal_holds.gd")

## Colour, sound, loudness and pitch.
const LOOKS := {
	"railgun": [Color(0.2, 0.8, 1.0), "rail-shot", -3.0, 1.0],
	"minigun": [Color(1.0, 0.75, 0.3), "shot-minigun", -8.0, 1.0],
	"double_barrel": [Color(1.0, 0.6, 0.25), "shot-double", -2.0, 1.0],
	"burst_rifle": [Color(0.2, 0.9, 0.75), "shot-burst", -6.0, 1.0],
	"grenade_launcher": [Color(1.0, 0.6, 0.2), "shot-grenade", -4.0, 1.0],
	"rocket_launcher": [Color(1.0, 0.5, 0.15), "shot-rocket", -4.0, 1.0],
	"flamethrower": [Color(1.0, 0.45, 0.1), "flame", -8.0, 1.0],
	"arc_caster": [Color(0.7, 0.45, 1.0), "shot-arc", -6.0, 1.0],
	"disc_launcher": [Color(1.0, 0.3, 0.3), "shot-disc", -6.0, 1.0],
	"cryo_sprayer": [Color(0.5, 0.85, 1.0), "cryo", -9.0, 1.0],
	"smart_smg": [Color(1.0, 0.3, 0.35), "shot-smart", -9.0, 1.0],
	"crossbow": [Color(0.6, 0.95, 0.3), "shot-crossbow", -4.0, 1.0],
	"plasma_cannon": [Color(1.0, 0.3, 0.85), "plasma", -5.0, 1.0],
	"harpoon_gun": [Color(0.2, 0.9, 0.8), "harpoon", -5.0, 1.0],
	"toaster": [Color(1.0, 0.5, 0.1), "toaster", -6.0, 1.0],
	"confetti_cannon": [Color(1.0, 0.4, 0.8), "party-pop", -4.0, 1.0],
	"twin_daggers": [Color(1.0, 0.3, 0.3), "swing-dagger", -9.0, 1.0],
	"shock_baton": [Color(0.35, 0.6, 1.0), "swing-baton", -7.0, 1.0],
	"rocket_hammer": [Color(1.0, 0.6, 0.15), "swing-hammer", -5.0, 1.0],
	"chainsaw": [Color(1.0, 0.6, 0.15), "chainsaw", -10.0, 1.0],
	"spear": [Color(0.2, 0.8, 1.0), "thrust-spear", -6.0, 1.0],
	"nunchaku": [Color(1.0, 0.8, 0.4), "swing-nunchaku", -8.0, 1.0],
	"monowire_whip": [Color(1.0, 0.3, 0.8), "whip", -5.0, 1.0],
	"power_fists": [Color(1.0, 0.75, 0.2), "swing-fist", -9.0, 1.0],
	"chakram": [Color(0.35, 0.95, 0.5), "throw-chakram", -6.0, 1.0],
	"riot_shield": [Color(0.3, 0.8, 1.0), "swing-shield", -6.0, 1.0],
	"rubber_chicken": [Color(1.0, 0.9, 0.3), "swing-chicken", -9.0, 1.0],
	"tesla_rifle": [Color(0.55, 0.75, 1.0), "shot-arc", -6.0, 1.05],
	"mine_layer": [Color(1.0, 0.4, 0.15), "shot-grenade", -5.0, 0.9],
	"gauss_pistol": [Color(0.45, 0.75, 1.0), "shot-rifle", -4.0, 1.1],
	"ion_cannon": [Color(0.35, 0.55, 1.0), "plasma", -5.0, 0.85],
	"emp_launcher": [Color(0.3, 0.9, 0.85), "shot-grenade", -4.0, 1.05],
	"glue_sprayer": [Color(0.75, 0.85, 0.2), "cryo", -9.0, 1.0],
	"taser": [Color(0.4, 0.7, 1.0), "shot-arc", -6.0, 1.15],
}
const HITS: Dictionary = {"spear": "hit-spear", "nunchaku": "hit-nunchaku", "monowire_whip": "hit-whip"}
const LOOPS: Array[String] = ["flamethrower", "cryo_sprayer", "chainsaw", "glue_sprayer"]
const CHARGE := 0.7
const SPIN_UP := 0.6
const COMBO_MOST := 6

var gun: Node3D
var player: CharacterBody3D
var id := ""
var _charge := 0.0
var _charging := false
var _spin := 0.0
var _spun := false
var _burst := 0
var _burst_wait := 0.0
var _combo := 0
var _combo_left := 0.0
var _thrown: Node3D
var _orb: MeshInstance3D
var _guard := 0.0
var _guard_way := Vector3.FORWARD

static func has(what: String) -> bool:
	return LOOKS.has(what)

func equip(what: String) -> void:
	_reset()
	id = what if has(what) else ""
	set_physics_process(id != "")

func _reset() -> void:
	_charge = 0.0
	_charging = false
	_spin = 0.0
	_spun = false
	_burst = 0
	_combo = 0
	_guard = 0.0
	_thrown = null
	_drop_orb()
	if player != null:
		player.set("weapon_pace", 1.0)

func _drop_orb() -> void:
	if is_instance_valid(_orb):
		_orb.queue_free()
	_orb = null

func _body() -> Node3D:
	return player.get_node("Body")

func _host() -> Node3D:
	return player.get_parent()

func _data() -> WeaponData:
	return gun.weapon

func _aim() -> Vector2:
	var a: Vector2 = player.aim_direction
	return a if a != Vector2.ZERO else Vector2.RIGHT

func _power() -> float:
	var k: float = player.gun_damage_mult
	if _data().melee:
		k *= player.melee_mult
	return k * (1.25 if player.health <= 2 else 1.0)

func _colour() -> Color:
	return LOOKS[id][0] if id == "confetti_cannon" else Glow.Paint.shot(LOOKS[id][0])

func _sound() -> void:
	var l: Array = LOOKS[id]
	Fx.Sfx.cue(gun, l[1], l[2], l[3], 0.05, 0.22 if id in LOOPS else 0.03)

func _held_model() -> Node3D:
	return _body().held()

func _physics_process(delta: float) -> void:
	if player.dead:
		_reset()
		return
	if float(player.get("hitch")) > 0.0:
		return
	_combo_left -= delta
	if _combo_left <= 0.0:
		_combo = 0
	match id:
		"minigun":
			var m := _held_model()
			var sp := m.find_child("spin", true, false) as Node3D if m != null else null
			if sp != null:
				sp.rotation.z += delta * 40.0 * _spin
			if not bool(player.call("wants_fire")) or gun._reloading:
				if _spun:
					_spun = false
					Fx.Sfx.cue(gun, "spin-down", -10.0, 1.0, 0.0, 0.5)
				_spin = maxf(_spin - delta * 1.5, 0.0)
			player.set("weapon_pace", lerpf(1.0, 0.6, _spin))
		"monowire_whip":
			var m := _held_model()
			var sp := m.find_child("spin", true, false) as Node3D if m != null else null
			if sp != null:
				sp.scale.z = move_toward(sp.scale.z, 1.0, delta * 18.0)
		"chakram":
			var m := _held_model()
			if m != null:
				m.visible = not is_instance_valid(_thrown)
		"riot_shield":
			_guard -= delta
			# The shield stays raised toward the aim.
			var way := _guard_way if _guard > 0.0 else K.v3(_aim())
			if not player.invulnerable:
				_body().guard(K.v2(way))
			_block(way)

func _block(way: Vector3) -> void:
	var at := player.global_position
	for s in get_tree().get_nodes_in_group("enemy_shot"):
		if s.is_queued_for_deletion():
			continue
		var o := K.off(at, s.global_position)
		if o.length() > 1.5 + Fx.bulk(player) or (o.length() > 0.1 and way.angle_to(o) > 1.15):
			continue
		var d = s.get("dir")
		if d == null:
			d = s.get("direction")
		if d is Vector3 and (d as Vector3).dot(way) > 0.2:
			continue
		Fx.flash(_host(), s.global_position, _colour(), 1.8, 0.15)
		Fx.Sfx.cue(_host(), "block-shield", -7.0, 1.1, 0.1, 0.1)
		K.pop(s, _colour())

## Called every physics frame the weapon is not reloading.
func trigger(delta: float, held: bool) -> void:
	if _burst > 0:
		_burst_wait -= delta
		if _burst_wait <= 0.0:
			_burst -= 1
			_burst_wait = 0.07
			if gun.ammo > 0:
				gun.bullets(_aim())
		return
	var ready: bool = gun._cooldown <= 0.0
	match id:
		"railgun", "gauss_pistol":
			if not _charging:
				if held and ready:
					if gun.ammo <= 0:
						gun._start_reload()
						return
					_charging = true
					_charge = 0.0
					Fx.Sfx.cue(gun, "rail-charge", -8.0, 1.0, 0.0)
				return
			# Once started the charge always finishes, so a tap works too.
			_charge += delta / (CHARGE * clampf(player.fire_interval_mult, 0.5, 1.5))
			var tip: Vector3 = _body().steady_weapon(_aim())
			if not is_instance_valid(_orb):
				_orb = Fx.glow(player, Fx.ORB, _colour(), 0.1)
				_orb.top_level = true
			_orb.global_position = tip
			_orb.scale = Vector3.ONE * (0.3 + 1.4 * _charge)
			Fx.gather(_host(), tip, _colour(), 1.2, 1)
			if _charge >= 1.0:
				_charging = false
				_drop_orb()
				fire()
		"minigun":
			if not held:
				return
			if gun.ammo <= 0:
				gun._start_reload()
				return
			if _spin <= 0.05:
				Fx.Sfx.cue(gun, "spin-up", -9.0, 1.0, 0.0, 0.5)
			_spin = minf(_spin + delta / SPIN_UP, 1.0)
			if _spin < 0.5:
				_body().steady_weapon(_aim())
			elif ready:
				_spun = true
				fire()
				gun._cooldown /= _spin
		_:
			if held and ready:
				if id == "chakram" and is_instance_valid(_thrown):
					return
				if gun.ammo <= 0 and gun.uses_ammo():
					gun._start_reload()
					return
				fire()

func fire() -> void:
	var w := _data()
	var aim := _aim()
	match id:
		"minigun", "smart_smg", "confetti_cannon", "gauss_pistol":
			gun.bullets(aim)
			return
		"double_barrel":
			gun.bullets(aim)
			player.set("_knockback", -aim * 520.0)
			Fx.jolt(player, 0.12)
			Fx.dust(_host(), player.global_position, 1.0, 5)
			return
		"burst_rifle":
			gun.bullets(aim)
			_burst = 2
			_burst_wait = 0.07
			return
	var dmg := w.damage * _power()
	var reach := K.Scale.metres(w.bullet_range)
	if w.melee:
		_melee(aim, K.v3(aim).normalized(), dmg, reach)
	else:
		var tip: Vector3 = player.aim_weapon(aim)
		var start: Vector3 = gun._clear_start(tip)
		var line: Vector3 = gun._to_aim_point(tip, tip.y - start.y, aim)
		_shoot(tip, start, line.normalized(), line.length(), dmg, reach)
		gun.ammo -= 1
	gun._cooldown = w.fire_interval * player.fire_interval_mult
	if id == "railgun" or id == "gauss_pistol":
		gun._cooldown = maxf(gun._cooldown - CHARGE, 0.2)
	gun.ammo_changed.emit(gun.ammo, gun._capacity())
	_sound()
	gun.shot_fired.emit()

func _launch(kind: String, tip: Vector3, start: Vector3, d: Vector3, dmg: float, reach: float, o := {}) -> Node3D:
	var w := _data()
	var all := {"speed": K.Scale.metres(w.bullet_speed), "reach": reach, "damage": dmg, "push": w.knockback,
		"owner_body": player, "lift": tip.y - K.FLY, "homing": player.homing_shots, "pierce": 1 if player.pierce_shots else 0}
	all.merge(o, true)
	return Shot.fire(_host(), kind, start, d, all)

func _shoot(tip: Vector3, start: Vector3, d: Vector3, far: float, dmg: float, reach: float) -> void:
	var host := _host()
	var c := _colour()
	match id:
		"railgun":
			var w := K.wall(player, start, start + d * reach)
			var l := reach if w.is_empty() else K.off(start, w.position).length()
			if not w.is_empty() and (w.collider as Node).has_method("take_damage"):
				w.collider.call("take_damage", dmg, K.v2(d), 0.0)
			for n in K.along(K.foes(player), start, d, l, 0.35):
				Fx.flash(host, K.up(n.global_position, 0.9), c, 3.0, 0.25)
				Fx.spray(host, K.up(n.global_position, 0.9), c, 10, 12.0, d)
				K.hit(n, dmg, d, _data().knockback)
			var end := K.up(start + d * l, tip.y)
			Fx.cut(host, tip, end, c, 2.2, 0.45, Fx.LASER)
			Fx.cut(host, tip, end, Color.WHITE, 0.8, 0.2, Fx.STREAK)
			Fx.scorch_lane(host, start, d, l, 0.8, c, 1.2)
			Fx.flash(host, tip, c, 3.5, 0.25)
			Fx.flash(host, end, c, 3.0, 0.25)
			Fx.spray(host, end, c, 12, 10.0, -d)
			Fx.jolt(player, 0.1)
		"grenade_launcher":
			var goal := _lob_goal(d, far, reach)
			var way := K.off(start, goal)
			_launch("grenade", tip, start, way if way.length() > 0.1 else d, dmg, reach, {"goal": goal, "blast": 2.8})
			Fx.puff(host, tip, d * 2.0, Color(0.6, 0.6, 0.62), 0.7, 0.5)
			Fx.flash(host, tip, c, 1.6, 0.12)
		"rocket_launcher":
			_launch("rocket", tip, start, d, dmg, reach, {"blast": 3.8, "radius": 0.3})
			Fx.flash(host, tip, c, 2.5, 0.2)
			for i in 4:
				Fx.puff(host, tip - d * 1.4, -d * 4.0 + Fx.way(randf() * TAU) * 1.5, Color(0.6, 0.6, 0.62), 0.9, 0.7)
			Fx.jolt(player, 0.06)
		"flamethrower", "cryo_sprayer", "glue_sprayer":
			_spray(tip, d, dmg, reach)
		"arc_caster":
			_arc(tip, start, d, dmg, reach)
		"disc_launcher":
			_launch("disc", tip, start, d, dmg, reach, {"bounces": 4, "radius": 0.4})
			Fx.flash(host, tip, c, 1.4, 0.1)
		"crossbow":
			_launch("bolt", tip, start, d, dmg, reach)
		"plasma_cannon":
			_launch("plasma", tip, start, d, dmg, reach, {"blast": 3.6, "radius": 0.4})
			Fx.flash(host, tip, c, 3.0, 0.2)
			Fx.jolt(player, 0.05)
		"harpoon_gun":
			_launch("harpoon", tip, start, d, dmg, reach, {"radius": 0.3})
			Fx.puff(host, tip, d * 2.0, Color(0.7, 0.7, 0.72), 0.5, 0.4)
		"toaster":
			_launch("toast", tip, start, d, dmg, reach, {"radius": 0.3})
			Fx.flash(host, tip, c, 1.4, 0.12)
		"tesla_rifle":
			_arc(tip, start, d, dmg, reach)
		"ion_cannon":
			_launch("ion", tip, start, d, dmg, reach, {"radius": 0.28})
			Fx.flash(host, tip, c, 2.2, 0.16)
		"emp_launcher":
			var goal := _lob_goal(d, far, reach)
			var way := K.off(start, goal)
			_launch("emp", tip, start, way if way.length() > 0.1 else d, dmg, reach, {"goal": goal, "blast": 2.6, "stun": 1.1})
			Fx.flash(host, tip, c, 1.6, 0.12)
		"taser":
			_taser(tip, start, d, dmg, reach)
		"glue_sprayer":
			_spray(tip, d, dmg, reach)
		"mine_layer":
			var mine: Area3D = load("res://scripts/render/weapons/floor_mine.gd").new()
			mine.set("damage", dmg)
			mine.set("push", _data().knockback)
			host.add_child(mine)
			var drop := start + d * 1.4
			drop.y = 0.0
			mine.global_position = drop
			Fx.flash(host, tip, c, 1.2, 0.1)

## Where a grenade lands: at the cursor, or on the enemy ahead when aiming by touch.
func _lob_goal(d: Vector3, far: float, reach: float) -> Vector3:
	var at := player.global_position
	var way := K.v3(_aim())
	var dist := (player.cursor_offset(0.0) as Vector2).length()
	if player.touch_aim != Vector2.ZERO:
		var t := K.aimed(K.foes(player), at, way, reach, 0.35)
		if t != null:
			return t.global_position
		dist = 7.0
	elif dist < 0.5:
		dist = far
	var goal := at + way * clampf(dist, 1.5, reach)
	# Over props, but never out of the room.
	for i in 30:
		if Fx.inside(_host(), goal, 0.6):
			break
		goal = goal.move_toward(at, 0.5)
	return goal

func _spray(tip: Vector3, d: Vector3, dmg: float, reach: float) -> void:
	var host := _host()
	var fire_ := id == "flamethrower"
	var c := _colour()
	var at := player.global_position
	var l := maxf(K.reach(player, at, d, reach) , 0.8)
	var p = Fx.Bits.pool(host)
	var full: bool = Fx.Bits.Graphics.full_effects
	var dyed := Glow.Paint.dyed()
	var mist := Color(c.lightened(0.5), 0.7) if dyed else Color(0.75, 0.92, 1.0, 0.7)
	for i in (5 if full else 3):
		var v := d.rotated(Vector3.UP, randf_range(-0.22, 0.22)) * randf_range(0.8, 1.1) * l * 3.0 + Vector3.UP * randf_range(-0.8, 0.6)
		if fire_:
			var col := Color(1.0, 0.85, 0.35) if i == 0 else (c if i < 3 else Color(0.95, 0.25, 0.05))
			if dyed:
				col = c.lightened(0.45) if i == 0 else (c if i < 3 else c.darkened(0.25))
			p.emit(Fx.Bits.MOTE if i == 0 else Fx.Bits.PUFF, tip, v, randf_range(0.35, 0.5), randf_range(0.8, 1.3), col, -1.5, 2.2)
		else:
			p.emit(Fx.Bits.PUFF if i % 2 == 0 else Fx.Bits.MOTE, tip, v, randf_range(0.4, 0.55), randf_range(0.7, 1.1), mist if i % 2 == 0 else c, 0.5, 2.2)
	p.emit(Fx.Bits.SPARK, tip, d.rotated(Vector3.UP, randf_range(-0.3, 0.3)) * 14.0, 0.3, 0.08, c.lightened(0.5), 2.0, 2.0)
	for n in K.cone(K.foes(player), at, d, reach, 0.3):
		var o := K.off(at, n.global_position)
		if o.length() - K.size(n) > l + 0.3 and not K.wall(player, at, n.global_position).is_empty():
			continue
		if K.hit(n, dmg, d, 0.0):
			continue
		var s = K.status(n)
		if s == null:
			continue
		if fire_:
			s.burn(dmg * 3.0, 3.0)
		elif id == "glue_sprayer":
			s.slow(0.45, 1.4, c)
		else:
			s.cool(0.14)
	for n in K.cone(K.props(player), at, d, minf(reach, l + 0.8), 0.25):
		K.hit(n, dmg, d)

func _taser(tip: Vector3, start: Vector3, d: Vector3, dmg: float, reach: float) -> void:
	var host := _host()
	var c := _colour()
	var hit: Node3D = null
	for n in K.along(K.foes(player), start, d, reach, 0.4):
		if K.wall(player, start, n.global_position).is_empty():
			hit = n
			break
	var end := start + d * reach
	if hit != null:
		end = hit.global_position
		K.hit(hit, dmg, d, _data().knockback)
		var s = K.status(hit)
		if s != null:
			s.stun(1.0, c)
	Fx.cut(host, tip, K.up(end, tip.y), c, 1.4, 0.18, Fx.BOLT, false)
	Fx.flash(host, tip, c, 1.6, 0.12)
	Fx.sparks(host, K.up(end, 0.8), c, -d)

func _arc(tip: Vector3, start: Vector3, d: Vector3, dmg: float, reach: float) -> void:
	var host := _host()
	var c := _colour()
	var all := K.foes(player)
	var first: Node3D = null
	for n in K.along(all, start, d, reach, 0.5):
		if K.wall(player, start, n.global_position).is_empty():
			first = n
			break
	if first == null:
		first = K.aimed(all, start, d, reach, 0.4)
		if first != null and not K.wall(player, start, first.global_position).is_empty():
			first = null
	Fx.flash(host, tip, c, 2.0, 0.15)
	if first == null:
		var w := K.wall(player, start, start + d * reach)
		var end := start + d * reach
		if not w.is_empty():
			end = w.position
			if (w.collider as Node).has_method("take_damage"):
				w.collider.call("take_damage", dmg, K.v2(d), 0.0)
		Fx.cut(host, tip, K.up(end, tip.y), c, 1.6, 0.2, Fx.BOLT, false)
		Fx.sparks(host, K.up(end), c, -d)
		return
	var done: Array = []
	var from := tip
	var n := first
	var power := dmg
	for i in 5:
		var to := K.up(n.global_position, 0.9)
		done.append(n)
		Fx.cut(host, from, to, c, 1.8 - i * 0.2, 0.25, Fx.BOLT, false)
		if i == 1:
			Fx.Sfx.cue(host, "plasma-zap", -10.0, 0.9, 0.1, 0.2)
		Fx.flash(host, to, c, 2.2, 0.18)
		Fx.sparks(host, to, c, to - from)
		K.hit(n, power, K.off(from, to), _data().knockback)
		power *= 0.85
		from = to
		n = K.nearest(all, to, 6.0, done)
		if n == null:
			break

func _melee(aim: Vector2, d: Vector3, dmg: float, reach: float) -> void:
	var host := _host()
	var c := _colour()
	var at := player.global_position
	var push := _data().knockback
	var foes := K.foes(player)
	var props := K.props(player)
	if id == "chakram":
		var tip: Vector3 = player.aim_weapon(aim)
		_thrown = _launch("chakram", tip, gun._clear_start(tip), d, dmg, reach, {"speed": 20.0, "radius": 0.5})
		return
	if id == "chainsaw":
		var tip: Vector3 = player.aim_weapon(aim)
		var l := K.reach(player, at, d, reach, 1)
		for n in K.along(foes, at, d, reach, 0.45):
			Fx.spray(host, K.up(n.global_position, 1.0), c, 5, 9.0, -d)
			K.hit(n, dmg, d, push)
			Fx.Sfx.cue(host, "saw", -10.0, 1.2, 0.1, 0.3)
		if l < reach:
			for n in K.along(props, at, d, reach, 0.3):
				K.hit(n, dmg, d)
			Fx.spray(host, tip, c, 3, 7.0, -d)
		return
	var side: float = player.swing_weapon(aim)
	var hit_any := false
	var targets: Array[Node3D] = []
	var half := 1.1
	match id:
		"twin_daggers", "power_fists", "riot_shield":
			half = 0.7
			targets = K.cone(foes, at, d, reach, half)
			var o := d.cross(Vector3.UP) * 0.25 * side
			Fx.cut(host, K.up(at + d * 0.4 + o, 1.1), K.up(at + d * (reach + 0.3) + o * 0.3, 1.1), c, 1.6 if id == "riot_shield" else 0.9, 0.15, Fx.STREAK)
			if id == "riot_shield":
				_guard = 0.5
				_guard_way = d
				Fx.slash(host, at, d, c, reach + 0.4, 0.7, 0.2, false)
				K.pop_shots(player, at, reach + 0.5, c, d, 1.0)
		"spear":
			targets = K.along(foes, at, d, reach, 0.4)
			Fx.cut(host, K.up(at + d * 0.8, 1.1), K.up(at + d * (reach + 0.4), 1.1), c, 1.3, 0.2, Fx.STREAK)
			Fx.flash(host, K.up(at + d * reach, 1.1), c, 1.5, 0.12)
		"nunchaku":
			half = PI
			targets = K.near(foes, at, reach - 0.3)
			Slash.spawn(player, aim, 1.0, reach, c, PI * 0.95, 0.9)
		"monowire_whip":
			half = 0.9
			targets = K.cone(foes, at, d, reach, half)
			Slash.spawn(player, aim, side, reach, c, half, reach - 0.7)
			Fx.cut(host, K.up(at + d * 0.5, 1.1), K.up(at + d * reach, 1.1), c, 0.7, 0.15, Fx.STREAK)
			Fx.flash(host, K.up(at + d * reach, 1.1), c, 2.0, 0.12)
			K.pop_shots(player, at, reach + 0.3, c, d, half + 0.15)
			var m := _held_model()
			var sp := m.find_child("spin", true, false) as Node3D if m != null else null
			if sp != null:
				sp.scale.z = 6.0
		"rocket_hammer":
			half = 0.9
			var spot := at + d * minf(reach * 0.8, maxf(K.reach(player, at, d, reach, 1) - 0.2, 0.5))
			var r := 3.4
			for n in K.near(foes, spot, r):
				var o := K.off(spot, n.global_position)
				var close := o.length() < 1.5 + K.size(n) or n in K.cone(foes, at, d, reach, half)
				K.hit(n, dmg if close else dmg * 0.5, K.off(at, n.global_position), push)
				K.shove(n, K.off(at, n.global_position), push)
			for n in K.near(props, spot, r):
				K.hit(n, dmg, d)
			Fx.blast(host, K.up(spot, 0.6), c, r * 1.3, 0.3)
			Fx.shock(host, spot, c, r, 0.4)
			Fx.scorch(host, spot, c, r * 0.7)
			Fx.spray(host, K.up(spot, 0.3), c, 14, 10.0)
			Fx.dust(host, spot, r * 0.7, 6)
			Fx.chunks(host, K.up(spot, 0.3), Color(0.35, 0.33, 0.33), 7, 6.0, 0.3)
			Fx.sound(host, "slam", false, -6.0, 0.12, 1.0)
			Fx.shock(host, spot, c.lightened(0.4) if Glow.Paint.dyed() else Color(1.0, 0.85, 0.5), r * 1.3, 0.5, {"delay": 0.08})
			Fx.Sfx.cue(host, "shockwave", -6.0)
			Fx.jolt(player, 0.14)
			return
		_:
			targets = K.cone(foes, at, d, reach, half)
			Slash.spawn(player, aim, side, reach, c)
	for n in targets:
		hit_any = true
		var o := K.off(at, n.global_position)
		var way := o.normalized() if id == "nunchaku" and o.length() > 0.05 else d
		var spot := K.up(n.global_position, 1.0) - way * K.size(n) * 0.6
		match id:
			"twin_daggers":
				var back := K.facing(n).dot(way) > 0.4
				K.hit(n, dmg * (3.0 if back else 1.0), way, push)
				Fx.sparks(host, spot, c, way)
				if back:
					Fx.flash(host, spot, c, 3.0, 0.2)
					Fx.spray(host, spot, c, 12, 10.0)
					Fx.Sfx.cue(host, "hit-backstab", -6.0, 1.0, 0.05, 0.15)
				else:
					Fx.Sfx.cue(host, "hit-dagger", -8.0, 1.0, 0.1)
			"shock_baton":
				Fx.sparks(host, spot, c, way)
				Fx.cut(host, spot + Vector3.UP * 1.2, spot - Vector3.UP * 0.8, c, 1.2, 0.2, Fx.BOLT, false)
				Fx.Sfx.cue(host, "hit-baton", -7.0, 1.0, 0.08)
				if not K.hit(n, dmg, way, push) and K.status(n) != null:
					K.status(n).stun(0.8, c)
			"power_fists":
				var k := 1.0 + 0.25 * _combo
				K.hit(n, dmg * k, way, push)
				if _combo >= COMBO_MOST:
					K.shove(n, way, 500.0)
					Fx.shock(host, spot, c, 1.8, 0.25)
					Fx.jolt(player, 0.06)
					Fx.Sfx.cue(host, "hit-finisher", -4.0)
				Fx.flash(host, spot, c, 1.2 + _combo * 0.4, 0.15)
				Fx.spray(host, spot, c, 3 + _combo * 2, 8.0, way)
				Fx.Sfx.cue(host, "punch", -6.0, 1.1 - _combo * 0.05, 0.05)
			"riot_shield":
				K.hit(n, dmg, way, 0.0)
				K.shove(n, way, push)
				Fx.flash(host, spot, c, 2.2, 0.15)
				Fx.Sfx.cue(host, "hit-shield", -6.0)
			"rubber_chicken":
				K.hit(n, dmg, way, 0.0)
				K.shove(n, way, push)
				Fx.chunks(host, spot, Color(1.0, 1.0, 0.95), 8, 5.0, 0.18)
				Fx.flash(host, spot, c, 2.0, 0.15)
				Fx.Sfx.cue(host, "squeak", -5.0, 1.0, 0.15, 0.15)
			_:
				K.hit(n, dmg, way, push)
				Fx.sparks(host, spot, c, way)
				Fx.Sfx.cue(host, HITS.get(id, "hit-blade"), -8.0, 1.0, 0.1)
	var struck := K.along(props, at, d, reach, 0.4) if id == "spear" else K.cone(props, at, d, reach, half)
	for n in struck:
		K.hit(n, dmg, d, push)
		if id == "rubber_chicken":
			Fx.Sfx.cue(host, "squeak", -7.0, 1.0, 0.15, 0.15)
	if id == "rubber_chicken" and not hit_any and struck.is_empty():
		Fx.Sfx.cue(host, "squeak", -14.0, 1.3, 0.15, 0.3)
	if id == "power_fists":
		if hit_any:
			_combo = 0 if _combo >= COMBO_MOST else _combo + 1
			_combo_left = 1.5
		else:
			_combo = 0
