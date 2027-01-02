extends Node3D
## Lasting effects of installed robot parts: the burn aura and the mark on the last enemy.
## Also the shove, used on demand against nearby enemies. Spider legs turn it into a damaging stab.

const Fx := preload("res://scripts/render/foes/foe_fx.gd")
const Pulse := preload("res://scripts/render/test_pulse.gd")
const Spider := preload("res://scripts/render/robot/spider_legs.gd")
const Shot := preload("res://scripts/render/weapons/arsenal_shot.gd")
const K := preload("res://scripts/render/weapons/arsenal_kit.gd")
const SNACK_REACH := 7.0
const SNACK_EVERY := 1.6
## Helpful snacks turn up less often.
const SNACK_BAG: Array[String] = ["soda", "soda", "crisps", "crisps", "bar", "bar", "gum", "gum", "ice", "ice", "energy", "donut"]
const FIRE := Color(1.0, 0.45, 0.1)
const HUNT := Color(1.0, 0.15, 0.6)
const QUAKE := Color(1.0, 0.75, 0.25)
const BURN_REACH := 2.6
const BURN_EVERY := 1.0
const QUAKE_REACH := 2.8
const STAB := Color(0.3, 0.85, 1.0)
const STAB_REACH := 2.3
const STAB_EVERY := 0.8
## Shared by the shove and the stab. Carries an ordinary enemy about 1.3 metres.
const PUSH := 330.0
const SHOVE := Color(0.85, 0.9, 1.0)
## How far past touching distance the shove reaches.
const SHOVE_REACH := 0.6
const SHOVE_EVERY := 1.5
const SHOVE_WIND := 0.06

var burn := 0.0
var hunt := false
var _gear: Dictionary = {}
var _lamp: OmniLight3D
var _wait := 0.0
var _time := 0.0
var _aura: MeshInstance3D
var _mark: Node3D
var stab := 0.0
var snacks := 0.0
var _snack_wait := 0.0
## The snack about to leave the dispenser, its target and the wait for the flap.
var _snack := ""
var _snack_foe: Node3D
var _snack_way := Vector3.BACK
var _snack_left := -1.0
var _stab_wait := 0.0
var _stab_left := -1.0
var _stab_foe: Node3D
## Times a shove or stab has started. The tutorial watches this.
var shove_count := 0

func set_effects(effects: Dictionary) -> void:
	burn = float(effects.get("burn", 0.0))
	hunt = bool(effects.get("hunt", false))
	_gear = effects
	if burn > 0.0 and _aura == null:
		_aura = _ring(self, BURN_REACH, FIRE, 0.97, 0.3)
		(_aura.material_override as ShaderMaterial).set_shader_parameter("gaps", 16.0)
	if _aura != null:
		_aura.visible = burn > 0.0
	if hunt and _mark == null:
		_mark = Node3D.new()
		_mark.top_level = true
		add_child(_mark)
		var arrow := Fx.bit(_mark, "cone", Vector3(0.7, 0.9, 0.7), HUNT, Vector3(0, 2.8, 0))
		arrow.rotation.x = PI
		var paint := (arrow.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		paint.no_depth_test = true
		paint.render_priority = 10
		arrow.material_override = paint
		_ring(_mark, 1.0, HUNT, 0.82, 1.0)
	if _mark != null:
		_mark.visible = false
	snacks = float(effects.get("snacks", 0.0))
	if effects.is_empty():
		_snack_wait = 0.0
	if snacks <= 0.0:
		_snack_left = -1.0
	var was := stab
	stab = float(effects.get("stab", 0.0))
	if stab != was or effects.is_empty():
		_stab_left = -1.0
		_stab_foe = null
		_stab_wait = 0.0

func quake(host: Node, damage: float) -> void:
	Fx.Sfx.cue(host, "quake", -5.0)
	var wave := Pulse.new()
	host.add_child(wave)
	wave.global_position = global_position
	wave.execute({"damage": damage, "radius": QUAKE_REACH, "knockback": 260.0, "colour": QUAKE})

func _ring(parent: Node, reach: float, c: Color, inner: float, fade: float) -> MeshInstance3D:
	var ring := Fx.mark(parent, 2, Vector2(reach, reach), c)
	var paint := ring.material_override as ShaderMaterial
	paint.set_shader_parameter("inner", inner)
	paint.set_shader_parameter("fill", 1.0)
	paint.set_shader_parameter("live", 1.0)
	paint.set_shader_parameter("fade", fade)
	return ring

func _physics_process(delta: float) -> void:
	_time += delta
	var host := get_parent() as Node3D
	var alive: Array[Node3D] = []
	var foes: Variant = host.get_parent().get("_enemies")
	for node in (foes if foes is Array else get_tree().get_nodes_in_group("enemy")):
		if is_instance_valid(node) and float(node.get("health")) > 0.0:
			alive.append(node)
	var off: bool = host.get("dead") == true
	if _aura != null and burn > 0.0:
		_aura.visible = not off and not alive.is_empty()
		_wait -= delta
		if _aura.visible and _wait <= 0.0:
			_wait = BURN_EVERY
			for foe in alive:
				var gap := Fx.flat(foe.global_position - host.global_position).length()
				if gap <= BURN_REACH + float(foe.get_meta("reach", 0.0)) and foe.has_method("take_damage"):
					Fx.sparks(host.get_parent(), foe.global_position + Vector3.UP * 0.8, FIRE, Vector3.UP)
					foe.call("take_damage", burn, Vector2.ZERO, 0.0)
					Fx.Sfx.cue(host, "burn", -8.0, 1.0, 0.1, 0.5)
	if _lamp == null and bool(_gear.get("lantern", false)):
		_lamp = OmniLight3D.new()
		_lamp.light_color = Color(1.0, 0.92, 0.7)
		_lamp.light_energy = 1.4
		_lamp.omni_range = 7.0
		_lamp.shadow_enabled = false
		add_child(_lamp)
	if _lamp != null:
		_lamp.visible = bool(_gear.get("lantern", false)) and not off
	if bool(_gear.get("traffic", false)) and not off:
		for foe in alive:
			var gap := Fx.flat(foe.global_position - host.global_position).length()
			if gap <= 4.5:
				var status: Node = load("res://scripts/render/weapons/arsenal_kit.gd").status(foe)
				if status != null:
					status.call("slow", 0.86, 0.25)
	if bool(_gear.get("radar", false)) or bool(_gear.get("spot", false)):
		var mark_all: bool = bool(_gear.get("radar", false))
		var nearest: Node3D = null
		var best := INF
		for foe in alive:
			var gap := Fx.flat(foe.global_position - host.global_position).length()
			if gap < best:
				best = gap
				nearest = foe
			if mark_all:
				foe.set_meta("part_mark", true)
		if nearest != null and bool(_gear.get("spot", false)):
			nearest.set_meta("part_mark", true)
	if _mark != null and hunt:
		if not _mark.visible and not off and alive.size() == 1:
			Fx.Sfx.cue(host, "mark", -8.0, 1.0, 0.0, 1.0)
		_mark.visible = not off and alive.size() == 1
		if _mark.visible:
			_mark.global_position = Fx.flat(alive[0].global_position) + Vector3.UP * 0.03
			_mark.get_child(0).position.y = 2.8 + sin(_time * 6.0) * 0.2
	if snacks > 0.0:
		_update_snacks(delta, host, alive, off)
		# Spider legs keep their own stab.
		if stab <= 0.0:
			return
	_update_stab(delta, host, alive, off)

## The vending machine throws a random snack in place of the shove.
func _update_snacks(delta: float, host: Node3D, alive: Array[Node3D], off: bool) -> void:
	_snack_wait -= delta
	if _snack_left >= 0.0:
		_snack_left -= delta
		if off:
			_snack_left = -1.0
		elif _snack_left < 0.0:
			_launch_snack(host)
		return
	if off or _snack_wait > 0.0 or host.get("invulnerable") == true:
		return
	var best: Node3D = null
	var near := SNACK_REACH
	for foe in alive:
		if not K.alive(foe) or foe.get("shielded") == true:
			continue
		var gap := K.off(host.global_position, foe.global_position).length() - K.size(foe)
		if gap < near and K.wall(host, host.global_position, foe.global_position).is_empty():
			near = gap
			best = foe
	if best == null:
		return
	_snack_wait = SNACK_EVERY
	_snack_way = K.off(host.global_position, best.global_position).normalized()
	_snack = SNACK_BAG.pick_random()
	if _snack == "donut" and not host.call("can_heal"):
		_snack = "soda"
	_snack_foe = best
	_snack_left = host.get_node("Body").call("open_dispenser", K.v2(_snack_way), Shot.SNACKS[_snack][1])
	Fx.Sfx.cue(host, "hatch-open", -12.0, 1.6, 0.08, 0.2)

func _launch_snack(host: Node3D) -> void:
	var foe: Node3D = _snack_foe if K.alive(_snack_foe) else null
	_snack_foe = null
	var d := _snack_way
	if foe != null:
		d = K.off(host.global_position, foe.global_position).normalized()
	var from: Vector3 = host.get_node("Body").call("dispense", K.v2(d))
	if foe != null:
		d = K.off(from, foe.global_position).normalized()
	var power := snacks * float(host.get("gun_damage_mult")) * float(host.get("melee_mult"))
	var room := host.get_parent()
	Shot.fire(room, "snack", from, d, {"snack": _snack, "target": foe, "owner_body": host,
		"speed": 24.0, "reach": SNACK_REACH + 5.0, "damage": power, "radius": 0.3, "lift": from.y - K.FLY})
	var c: Color = Shot.SNACKS[_snack][1]
	var out := from + d * 0.25
	Fx.flash(room, out, c, 2.6, 0.2)
	Fx.blast(room, out, c, 1.3, 0.2)
	Fx.spray(room, out, c, 10, 11.0, d * 1.5, 0.4)
	for i in 3:
		Fx.puff(room, out, d.rotated(Vector3.UP, (i - 1) * 0.9) * 3.0 + Vector3.UP * 0.5, c.lerp(Color(0.8, 0.8, 0.85), 0.6), 0.6, 0.4, 0.55)
	Fx.cut(room, out, out + d * 2.2, c, 1.0, 0.14, Fx.STREAK)
	Fx.jolt(host, 0.05)
	Fx.Sfx.cue(host, "vend", -7.0, 1.0, 0.08, 0.2)
	Fx.Sfx.cue(host, "lob", -10.0, 1.1, 0.08, 0.2)

func _update_stab(delta: float, host: Node3D, alive: Array[Node3D], off: bool) -> void:
	_stab_wait -= delta
	var stabs := stab > 0.0
	var legs = host.get_node("Body").get("spider") if stabs else null
	if off or host.get("invulnerable") == true:
		_stab_left = -1.0
		_stab_foe = null
		return
	if _stab_left >= 0.0:
		if not is_instance_valid(_stab_foe) or float(_stab_foe.get("health")) <= 0.0:
			_stab_left = -1.0
			return
		var point := _stab_point(host, _stab_foe)
		if legs != null:
			legs.aim_stab(point)
		_stab_left -= delta
		if _stab_left < 0.0:
			var dir := Fx.flat(_stab_foe.global_position - host.global_position).normalized()
			var way := Vector2(dir.x, dir.z)
			var foe := _stab_foe
			_stab_foe = null
			if stabs:
				if legs == null:
					Fx.cut(host.get_parent(), host.global_position + Vector3.UP * 0.8, point, STAB, 0.5, 0.15, Fx.STREAK)
				Fx.sparks(host.get_parent(), point, STAB, -dir)
				Fx.flash(host.get_parent(), point, STAB, 1.1, 0.12)
				Fx.Sfx.cue(host, "hit-blade", -7.0, 1.25, 0.1, 0.1)
				var power := stab * float(host.get("gun_damage_mult")) * float(host.get("melee_mult"))
				foe.call("take_damage", power, way, 0.0)
			else:
				Fx.flash(host.get_parent(), point, SHOVE, 1.0, 0.12)
				Fx.puff(host.get_parent(), Fx.flat(point) + Vector3.UP * 0.4, dir * 3.0, Fx.DUST, 0.7, 0.35, 0.6)
				Fx.Sfx.cue(host, "shove", -9.0, 1.1, 0.1, 0.1)
				var worn: Dictionary = host.get("parts") as Dictionary
				if float(worn.get("shove_hit", 0.0)) > 0.0 and is_instance_valid(foe):
					foe.call("take_damage", float(worn.shove_hit), way, 0.0)
			if is_instance_valid(foe) and foe.has_method("knock"):
				var worn_push: Dictionary = host.get("parts") as Dictionary
				var push := PUSH * float(worn_push.get("speaker", 1.0))
				var dir_push := -way if worn_push.has("grapple") else way
				foe.call("knock", dir_push, push)
		return
	if _stab_wait > 0.0:
		return
	if not Input.is_action_just_pressed("shove"):
		return
	var best: Node3D = null
	var near := INF
	for foe in alive:
		if foe.get("hidden") == true or not foe.has_method("take_damage"):
			continue
		var gap := Fx.flat(foe.global_position - host.global_position).length()
		var reach := STAB_REACH + float(foe.get_meta("reach", 0.0)) + Fx.bulk(host)
		if not stabs:
			# A shove is wasted on what cannot be moved, and thieves still get their chance.
			if not foe.has_method("give") or float(foe.call("give")) <= 0.0 or foe.get("touch") == 0:
				continue
			reach = float(foe.call("touch_reach")) + SHOVE_REACH
		if gap <= reach and gap - reach < near and Fx.wall(host, host.global_position, foe.global_position).is_empty():
			near = gap - reach
			best = foe
	if stabs:
		if best == null:
			return
		if legs != null and not legs.stab(_stab_point(host, best)):
			return
		_stab_wait = STAB_EVERY
		_stab_left = Spider.RAISE + Spider.THRUST
		Fx.Sfx.cue(host, "swing-katana", -12.0, 1.4, 0.1, 0.1)
		_stab_foe = best
		shove_count += 1
		return
	var aim: Vector2 = host.get("aim_direction")
	var to := Vector3(aim.x, 0.0, aim.y)
	if best != null:
		to = Fx.flat(best.global_position - host.global_position)
	if to.length() < 0.05:
		to = Vector3.RIGHT
	host.get_node("Body").call("jab", Vector2(to.x, to.z).normalized())
	Fx.slash(host.get_parent(), host.global_position, to.normalized(), SHOVE, clampf(to.length(), 1.2, 2.2), 0.7, 0.2, false)
	_stab_wait = SHOVE_EVERY
	_stab_left = SHOVE_WIND
	Fx.Sfx.cue(host, "swing-fist", -13.0, 0.9, 0.1, 0.2)
	_stab_foe = best
	shove_count += 1
	if best == null:
		_stab_left = -1.0

## The near side of the foe's body.
func _stab_point(host: Node3D, foe: Node3D) -> Vector3:
	var to := Fx.flat(foe.global_position - host.global_position)
	var bulk := 0.25 + float(foe.get_meta("reach", 0.0))
	return Fx.flat(host.global_position) + to.normalized() * maxf(to.length() - bulk, 0.6) + Vector3.UP * 0.75
