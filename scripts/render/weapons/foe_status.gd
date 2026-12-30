extends Node3D
## What the player's weapons leave on an enemy: burning, chill, freezing and stuns.
## Lives on the enemy only while something is in effect. Bosses shrug most of it off.

const Fx := preload("res://scripts/render/foes/foe_fx.gd")
const NAME := "Status"
const FIRE := Color(1.0, 0.45, 0.1)
const ICE := Color(0.5, 0.85, 1.0)
const ZAP := Color(0.4, 0.65, 1.0)
const BURN_EVERY := 0.5
## After a freeze or stun wears off, the enemy resists another for this long.
const THAW := 1.5
const SHRUG := 0.6

var foe: CharacterBody3D
var tough := false
var burn_left := 0.0
var burn_power := 0.0
var _burn_tick := BURN_EVERY
var chill := 0.0
var _chill_left := 0.0
var hold_left := 0.0
var _hold_colour := ZAP
var frozen := false
var _immune := 0.0
var _slow_left := 0.0
var _slow := 1.0
var _slow_colour := ICE
var _puff := 0.0
var _tint := Color(0, 0, 0, 0)
var _ice: Node3D
var _rig: Node3D

static func of(target: Node) -> Node3D:
	if not target is CharacterBody3D or target.get("drag") == null:
		return null
	var s := target.get_node_or_null(NAME)
	if s == null or s.is_queued_for_deletion():
		if s != null:
			s.name = "Gone"
		s = load("res://scripts/render/weapons/foe_status.gd").new()
		s.name = NAME
		s.foe = target
		target.add_child(s)
	return s

func _ready() -> void:
	tough = foe.get("grand") == true or foe.is_in_group("boss") or (foe.get("d") is Dictionary and foe.d.get("chief", false))
	var r = foe.get("_rig")
	if r is Node3D:
		_rig = r

func _size() -> float:
	var r = foe.get("radius")
	return float(r) if r != null else 0.6

## `power` is damage per second.
func burn(power: float, time: float) -> void:
	if burn_left <= 0.0:
		Fx.Sfx.cue(foe.get_parent(), "ignite", -11.0, 1.0, 0.1, 0.4)
	burn_power = maxf(burn_power if burn_left > 0.0 else 0.0, power)
	burn_left = maxf(burn_left, time)

func stun(time: float, c := ZAP) -> void:
	if tough:
		slow(0.8, time, c)
		return
	if _immune > 0.0 or frozen:
		return
	if hold_left <= 0.0:
		Fx.Sfx.cue(foe.get_parent(), "stun", -11.0, 1.0, 0.1, 0.3)
	hold_left = maxf(hold_left, time)
	_hold_colour = c

## Holds an enemy in place whatever it shrugged off lately, for pins and pulls.
func pin(time: float, c := Color.WHITE) -> void:
	if tough:
		return
	hold_left = maxf(hold_left, time)
	_hold_colour = c

func slow(mult: float, time: float, c := ICE) -> void:
	if tough:
		mult = maxf(mult, 0.8)
	_slow = minf(_slow, mult) if _slow_left > 0.0 else mult
	_slow_left = maxf(_slow_left, time)
	_slow_colour = c

## Builds up chill. At 1 the enemy freezes.
func cool(amount: float) -> void:
	if frozen:
		return
	_chill_left = 1.5
	if tough or _immune > 0.0:
		chill = minf(chill + amount, 0.6)
		return
	chill += amount
	if chill >= 1.0:
		freeze(2.0)

func freeze(time: float) -> void:
	if tough:
		slow(0.8, time)
		return
	frozen = true
	chill = 1.0
	hold_left = time
	_hold_colour = ICE
	burn_left = 0.0
	var r := _size() + 0.25
	if _ice == null:
		_ice = Node3D.new()
		add_child(_ice)
		Fx.bit(_ice, "box", Vector3(r * 1.7, 1.5, r * 1.7), Color(ICE, 0.35), Vector3.UP * 0.75)
		for i in 5:
			var a := i * TAU / 5.0
			var spike := Fx.bit(_ice, "cone", Vector3(0.35, 1.1 + 0.3 * (i % 2), 0.35), Color(0.75, 0.95, 1.0, 0.8), Fx.way(a) * r * 0.8 + Vector3.UP * 0.5)
			spike.rotation = Vector3(cos(a) * 0.4, 0, -sin(a) * 0.4)
	var host := foe.get_parent()
	Fx.Sfx.cue(host, "freeze", -7.0, 1.0, 0.1, 0.15)
	Fx.flash(host, global_position + Vector3.UP, ICE, 2.5, 0.2)

func _thaw() -> void:
	if frozen:
		frozen = false
		chill = 0.0
		_immune = THAW
		Fx.Sfx.cue(foe.get_parent(), "shatter-ice", -9.0, 1.0, 0.1, 0.2)
		if _ice != null:
			_ice.queue_free()
			_ice = null
		Fx.chunks(foe.get_parent(), global_position + Vector3.UP * 0.8, ICE, 8, 4.0, 0.22)
	else:
		_immune = SHRUG

func _physics_process(delta: float) -> void:
	var hp = foe.get("health")
	if hp == null or float(hp) <= 0.0:
		_end()
		return
	var host := foe.get_parent()
	var r := _size()
	_immune -= delta
	if burn_left > 0.0:
		burn_left -= delta
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = BURN_EVERY
			foe.call("take_damage", burn_power * BURN_EVERY, Vector2.ZERO, 0.0)
			if not is_instance_valid(foe) or float(foe.get("health")) <= 0.0:
				_end()
				return
	if hold_left > 0.0:
		hold_left -= delta
		if hold_left <= 0.0:
			_thaw()
	_slow_left -= delta
	if not frozen:
		_chill_left -= delta
		if _chill_left <= 0.0:
			chill = maxf(chill - delta * 0.5, 0.0)
	var drag := 1.0
	var tint := Color(0, 0, 0, 0)
	var puff := Color(0, 0, 0, 0)
	if burn_left > 0.0:
		tint = Color(FIRE, 0.3)
		puff = FIRE
	if chill > 0.0:
		drag = lerpf(1.0, 0.45, chill)
		if tough:
			drag = maxf(drag, 0.8)
		tint = Color(ICE, 0.15 + 0.3 * chill)
		puff = ICE
	if _slow_left > 0.0:
		drag = minf(drag, _slow)
		tint = Color(_slow_colour, 0.3)
		puff = _slow_colour
	if hold_left > 0.0:
		drag = 0.0
		tint = Color(_hold_colour, 0.55 if frozen else 0.4)
		puff = _hold_colour
	foe.set("drag", drag)
	_paint(tint)
	_puff -= delta
	if puff.a > 0.0 and _puff <= 0.0 and foe.get("hidden") != true:
		_puff = 0.08 if Fx.Bits.Graphics.full_effects else 0.16
		var at := global_position + Fx.way(randf() * TAU) * r * 0.7 + Vector3.UP * randf_range(0.5, 1.3 + r * 0.5)
		if puff == FIRE:
			Fx.mote(host, at, Vector3.UP * 2.5, FIRE if randf() < 0.6 else Color(1.0, 0.8, 0.3), 0.45, 0.5)
		elif hold_left > 0.0 and not frozen:
			Fx.mote(host, at + Vector3.UP * 0.5, Fx.way(randf() * TAU) * 5.0, puff, 0.15, 0.1, Fx.Bits.SPARK)
		else:
			Fx.mote(host, at, Vector3.DOWN * 0.8, puff, 0.5, 0.25)
	if puff.a == 0.0 and _immune <= 0.0:
		_end()

func _paint(c: Color) -> void:
	if _rig == null or not is_instance_valid(_rig) or tough:
		return
	var now: Color = _rig.get("tint")
	if c == _tint and (c.a == 0.0 or now == c):
		return
	if c.a > 0.0:
		if now.a == 0.0 or now == _tint:
			_rig.set("tint", c)
			_tint = c
	else:
		if now == _tint:
			var base = foe.get("_base_tint")
			_rig.set("tint", base if base != null else Color(0, 0, 0, 0))
		_tint = c

func _end() -> void:
	if is_instance_valid(foe):
		foe.set("drag", 1.0)
		_paint(Color(0, 0, 0, 0))
	set_physics_process(false)
	queue_free()

## For the older enemies, whose movement runs on whole frames. True skips this frame.
static func skips(body: CharacterBody3D, key: String, delta: float) -> bool:
	var k: float = body.get("drag")
	if k >= 1.0:
		return false
	var owed: float = float(body.get_meta("owed", 0.0)) + k
	if owed >= 1.0:
		body.set_meta("owed", owed - 1.0)
		return false
	body.set_meta("owed", owed)
	var push: Vector3 = body.get(key)
	if push != Vector3.ZERO:
		body.move_and_collide(push * delta)
		body.set(key, push.move_toward(Vector3.ZERO, 20.0 * delta))
	return true
