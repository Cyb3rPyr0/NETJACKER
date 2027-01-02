extends "res://scripts/render/foes/foe.gd"
## Themed bosses. Each has two phases; the second starts at half health.

const BOSSES: Dictionary = {
	"forge-titan": {"title": "CRUCIBLE TITAN", "hp": 55, "speed": 2.6, "r": 1.8, "move": "chase", "near": 4.0, "cool": 1.1,
		"p1": ["hammer", "ladle", "sweep"], "p2": ["eruption", "roll", "hammer", "sweep", "ladle"], "rage": "THE CRUCIBLE OPENS"},
	"market-kingpin": {"title": "KINGPIN", "hp": 55, "speed": 2.4, "r": 1.8, "move": "keep", "near": 6.0, "cool": 1.1,
		"p1": ["signs", "crane", "crates"], "p2": ["sign_dash", "ricochet", "vendors", "signs", "crates"], "rage": "KINGPIN SHEDS HIS STALLS"},
	"vault-mainframe": {"title": "MAINFRAME", "hp": 50, "speed": 0.0, "r": 1.8, "move": "still", "near": 3.0, "cool": 1.0,
		"p1": ["firewall", "data", "shield"], "p2": ["hunt", "decoys", "overload", "data", "hunt"], "rage": "MAINFRAME BREAKS FREE"},
	"vault-decoy": {"model": "vault-mainframe", "hp": 3, "speed": 3.0, "r": 1.2, "move": "keep", "near": 6.0, "cool": 1.6, "minion": true, "decoy": true,
		"p1": ["decoy"], "p2": ["decoy"]},
	"clinic-chief": {"title": "CHIEF SURGEON", "hp": 55, "speed": 3.0, "r": 1.6, "move": "keep", "near": 5.0, "cool": 1.0,
		"p1": ["cross", "syringes", "scan"], "p2": ["defib", "mend", "cross", "syringes", "scan"], "rage": "EMERGENCY SURGERY"},
	"undercity-leviathan": {"title": "SLUICE LEVIATHAN", "hp": 55, "speed": 0.0, "r": 1.7, "move": "still", "cool": 0.8,
		"p1": ["erupt", "coil", "flood"], "p2": ["suction", "brood", "erupt", "coil", "flood"], "rage": "THE LEVIATHAN'S ARMOUR BREAKS"},
	"transit-juggernaut": {"title": "JUGGERNAUT", "hp": 55, "speed": 6.0, "r": 1.7, "move": "still", "cool": 1.0,
		"p1": ["cargo", "ram", "missiles", "ram", "missiles"], "p2": ["deck", "stomp", "steam", "deck", "missiles"], "rage": "JUGGERNAUT BOARDS THE TRAIN"},
	"casino-house": {"title": "THE HOUSE", "hp": 55, "speed": 2.4, "r": 1.7, "move": "keep", "near": 7.0, "cool": 1.0, "fly": true,
		"p1": ["wheel"], "p2": ["double", "jackpot", "bets", "double"], "rage": "THE WHEEL OVERLOADS"},
	"station-overseer": {"title": "OVERSEER", "hp": 60, "speed": 2.2, "r": 2.0, "move": "chase", "near": 5.0, "cool": 1.1,
		"p1": ["orbital", "legs", "homing"], "p2": ["flip", "cross_laser", "mines", "orbital", "homing"], "rage": "OVERSEER TAKES FLIGHT"},
	"dojo-shogun": {"title": "SHOGUN", "hp": 60, "speed": 3.4, "r": 1.4, "move": "chase", "near": 3.5, "cool": 0.9,
		"p1": ["combo", "iaido", "stance"], "p2": ["crescent", "leap", "echo", "combo", "iaido"], "rage": "THE SECOND BLADE"},
	"plant-heap": {"title": "LINE HEAP", "hp": 60, "speed": 2.8, "r": 2.0, "move": "chase", "near": 4.5, "cool": 1.0,
		"p1": ["rivets", "press", "weld"], "p2": ["chorus", "grab", "heap_stomp", "rivets", "press", "weld"], "rage": "EVERY HEAD COMES ONLINE"},
}
const Clinic := preload("res://scripts/render/foes/clinic_fx.gd")
const WATER := Color(0.2, 0.55, 0.6)

var phase := 1
var title := ""
var _bag: Array = []
var _turning := false
var _nodes: Array = []
var _bars: Array = []
var _bubble: Node3D
var _stance := false
var _parried := false
var _channel := -1.0
var _mended := 0
var _props: Array = []
var _outside := false
var _edge := -7.0
var _span := 20.0
var _orbit := 0.0
var _smoulder := 0.0

func setup(what: String) -> void:
	id = what
	d = BOSSES[what].duplicate()
	d["heavy"] = true
	d["turn"] = 5.0
	d["moves"] = []
	title = d.get("title", "")
	_apply()

func _ready() -> void:
	super._ready()
	cool = 1.5
	if d.get("decoy", false):
		_rig.phase(2)
		_rig.scale = Vector3.ONE * 0.7
		_base_tint = Color(colour, 0.35)
		_rig.tint = _base_tint
		cool = 0.8
		if is_in_group("boss"):
			remove_from_group("boss")
		return
	add_to_group("boss")
	grand = true
	if id == "transit-juggernaut":
		var b := Fx.bounds(host)
		_edge = b.position.y
		_span = b.end.x - 3.0
		_outside = true
		touch = 0
		free_move = true
		_rig.position.z = -2.6
		(_shape.shape as CylinderShape3D).radius = 2.2
	if id == "undercity-leviathan":
		free_move = true
		collision_mask = 0
	if id == "casino-house":
		d.turn = 3.0

## Takes its opening place and faces the player before the fight starts.
func settle() -> void:
	if _outside:
		global_position = Vector3(global_position.x, 0, _edge + 0.6)
		face(Vector3.BACK)
	else:
		look()
	_rig.face = Vector2(aim.x, aim.z)
	_rig.snap()
	_follow_trail()

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if health <= 0.0 or d.get("decoy", false):
		return
	_wear_phase()
	var cam := get_viewport().get_camera_3d()
	if cam != null and cam.has_method("watch"):
		cam.watch(global_position)

## Light wear before the half-health turn. The health bar stays.
func _wear_phase() -> void:
	if d.get("decoy", false) or phase != 1:
		if _rig.has_method("wear_look"):
			_rig.wear_look(0.0)
		return
	var left := clampf(health / maxf(max_health, 1.0), 0.0, 1.0)
	var worn := 0.0
	if left < 0.78:
		worn = clampf((0.78 - left) / 0.28, 0.0, 1.0)
	_rig.wear_look(worn)

## Holds an open pose for the punish window, then settles.
func recover(t: float) -> void:
	_rig.recover = 1.0
	_rig.charge = 0.0
	await wait(t)
	_rig.recover = 0.0

## Steps away from the player while adds appear. Still bosses move for this beat.
func step_back(t := 0.35) -> void:
	var away := -toward()
	if away.length() < 0.05:
		away = -aim if aim.length() > 0.05 else Vector3.BACK
	away = away.normalized()
	var from := global_position
	var to := Fx.keep(host, global_position, global_position + away * 2.6, radius)
	var left := t
	while left > 0.0:
		left -= await tick
		var k := clampf(1.0 - left / t, 0.0, 1.0)
		global_position = from.lerp(to, k)
		global_position.y = 0.0

func _think(delta: float) -> void:
	_tend()
	if phase == 2 and not hidden:
		_smoulder -= delta
		if _smoulder <= 0.0:
			_smoulder = 0.12 if Graphics.full_effects else 0.25
			var at: Vector3 = _rig.global_position + Fx.way(randf() * TAU) * radius * 0.8 + Vector3.UP * randf_range(1.0, 3.0)
			Fx.mote(host, at, Vector3.UP * 3.0, colour, 0.7, 0.35)
			if randf() < 0.15:
				Fx.spray(host, at, colour, 4, 7.0)
	if id == "undercity-leviathan" and not hidden:
		for s in _segs:
			if s.visible and Fx.flat(s.global_position - player.global_position).length() < 1.1 + Fx.bulk(player) and s.global_position.y > 0.5:
				Fx.hurt(player, 1, s.global_position.direction_to(player.global_position), self)
	if busy or player.dead:
		return
	if _turning:
		_turn()
		return
	if _outside:
		global_position = Vector3(move_toward(global_position.x, clampf(player.global_position.x, -_span, _span), speed * delta), 0, _edge + 0.6)
		face(Vector3.BACK)
	cool -= delta
	if cool > 0.0:
		return
	if _bag.is_empty():
		_bag = (d.p1 if phase == 1 else d.p2).duplicate()
		if _last != "" or id != "transit-juggernaut":
			_bag.shuffle()
			if _bag.size() > 1 and _bag[0] == _last:
				_bag.push_back(_bag.pop_front())
	var m: String = _bag.pop_front()
	if (m == "shield" and not _nodes.is_empty()) or (m in ["vendors", "brood"] and allies().size() > 2) or (m == "mend" and _mended >= 2):
		m = d.p1[0] if phase == 1 else d.p2[0]
	_run(m, {})

func _on_hurt(amount: float) -> void:
	if _channel >= 0.0:
		_channel += amount / tough
	if phase == 1 and not _turning and not d.get("decoy", false) and health <= max_health * 0.5:
		health = max_health * 0.5
		_turning = true
		shielded = true

func _turn() -> void:
	busy = true
	walking = false
	move = Vector3.ZERO
	_turning = false
	phase = 2
	_bag.clear()
	say(d.rage)
	Fx.Sfx.cue(host, "boss-rage", -3.0, 1.0, 0.0)
	_clear_nodes()
	_rig.charge = 1.0
	var heart: Vector3 = _rig.global_position + Vector3.UP * 2.5
	for i in 6:
		var w := Fx.way(i * 2.4)
		Fx.blast(host, heart + w * radius + Vector3.UP * randf_range(-1.0, 1.0), colour, 3.0, 0.3)
		Fx.spray(host, heart + w * radius, colour, 8, 10.0, w)
		Fx.gather(host, heart, colour, 6.0, 6)
		Fx.jolt(self, 0.1)
		Fx.sound(host, "boss-pop", false, -11.0)
		await wait(0.15)
	_rig.charge = 0.0
	_rig.recover = 0.0
	_rig.wear_look(0.0)
	_rig.phase(2)
	thump(0.3)
	if id == "clinic-chief":
		Clinic.arcs(host, heart, 8.0, 10)
		Clinic.burst(host, heart, Clinic.CROSS, Clinic.RED, 10.0, 0.8)
		Clinic.shock(host, heart, Clinic.RED, 10.0, 0.7)
		Clinic.bits(host, heart, Clinic.RED, 20, 16.0, Fx.Bits.PLUS, 0.8, 1.0)
	Fx.flash(host, heart, colour, 14.0, 0.35)
	Fx.blast(host, heart, colour, 9.0, 0.5)
	Fx.column(host, heart, colour, 7.0, 14.0, 0.7)
	Fx.shock(host, heart, colour, 9.0, 0.6)
	Fx.shock(host, heart, colour, 6.0, 0.5, {"delay": 0.15})
	Fx.spray(host, heart, colour, 40, 18.0)
	Fx.chunks(host, heart, Color(0.4, 0.4, 0.44), 16, 9.0, 0.5)
	Fx.dust(host, heart, 4.0, 12, Fx.DUST, 2.0)
	wave(global_position, 8.0, 12.0, {"harmless": true})
	if dist() < 7.0:
		throw(toward(), 900.0)
	d.cool *= 0.75
	speed *= 1.3
	match id:
		"market-kingpin":
			speed = 4.2
		"vault-mainframe":
			d.move = "chase"
			speed = 3.6
		"station-overseer":
			speed = 3.6
			d.move = "keep"
			d.near = 6.0
			_rig.floats = true
			create_tween().tween_property(_rig, "position:y", 0.6, 0.6)
		"casino-house":
			_rig.whirl = 3.0
		"plant-heap":
			_rig.whirl = 2.6
			speed = 3.4
		"undercity-leviathan":
			for i in range(6, _segs.size()):
				_segs[i].visible = false
		"transit-juggernaut":
			_clear_props()
			var from := global_position
			var to := Vector3(clampf(global_position.x, -_span + 2, _span - 2), 0, 0)
			zone(to, aim, {"radius": 3.0, "warn": 0.8, "live": 0.2})
			var t := 0.0
			while t < 1.0:
				t = minf(t + (await tick) / 0.8, 1.0)
				global_position = from.lerp(to, t)
				_rig.position = Vector3(0, sin(t * PI) * 5.0, -2.6 * (1.0 - t))
			(_shape.shape as CylinderShape3D).radius = radius
			_outside = false
			touch = 1
			free_move = false
			d.move = "chase"
			d.near = 4.0
			speed = 3.2
			thump(0.3)
	await wait(0.6)
	shielded = false
	walking = true
	busy = false
	cool = 0.5

func die() -> void:
	if not d.get("decoy", false):
		_clear_nodes()
		_clear_props()
		for a in allies():
			if a.get("minion") == true:
				a.die()
		Fx.clear(get_tree())
		_finale()
	else:
		Fx.chunks(host, global_position + Vector3.UP * 1.5, colour, 12, 6.0)
		Fx.sound(host, "warp", false, -10.0)
		Fx.flash(host, global_position + Vector3.UP * 1.5, colour, 5.0, 0.25)
	super.die()

## A chain of blasts as the boss goes down.
func _finale() -> void:
	var heart: Vector3 = _rig.global_position + Vector3.UP * 2.0
	for i in 8:
		var at := heart + Fx.way(i * 2.4) * radius * randf_range(0.5, 1.2) + Vector3.UP * randf_range(-1.2, 1.5)
		Fx.blast(host, at, colour if i % 2 else Color(1.0, 0.6, 0.2), randf_range(3.0, 4.5), 0.35, {"delay": i * 0.07})
	var last := {"delay": 0.55}
	if id == "clinic-chief":
		Clinic.burst(host, heart, Clinic.CROSS, Clinic.RED, 12.0, 0.9, Clinic.CYAN, 0.55)
		Clinic.shock(host, heart, Clinic.RED, 13.0, 0.8, Clinic.CYAN, 0.55)
	Fx.blast(host, heart, colour, 9.0, 0.6, last)
	Fx.flash(host, heart, colour, 16.0, 0.4, last)
	Fx.column(host, heart, colour, 5.0, 14.0, 0.8, last)
	Fx.shock(host, heart, colour, 12.0, 0.7, last)
	Fx.shock(host, heart, colour, 8.0, 0.6, {"delay": 0.7})
	Fx.scorch(host, heart, colour, 5.0, 6.0, last)
	Fx.spray(host, heart, colour, 40, 16.0)
	Fx.chunks(host, heart, Color(0.4, 0.4, 0.44), 20, 10.0, 0.55)
	Fx.dust(host, heart, 4.0, 14, Fx.SMOKE, 2.4)
	Fx.jolt(self, 0.4)

func _on_block(dir: Vector2) -> void:
	var from := -Vector3(dir.x, 0, dir.y).normalized()
	var at := global_position + from * (radius + 0.5) + Vector3.UP * 1.2
	if _stance:
		_parried = true
		Fx.Sfx.cue(host, "block", -4.0, 0.8)
		Fx.flash(host, at, Color(0.6, 0.85, 1.0), 7.0, 0.3)
		Fx.cut(host, at - from.cross(Vector3.UP) * 3.0 + Vector3.UP, at + from.cross(Vector3.UP) * 3.0 - Vector3.UP, Color(0.6, 0.85, 1.0), 2.0)
		Fx.spray(host, at, colour, 20, 14.0, from)
	elif _age - _puffed > 0.12:
		_puffed = _age
		Fx.flash(host, at, colour, 2.5, 0.15)
		Fx.spray(host, at, colour, 5, 9.0, from)

func _blocks(dir: Vector2) -> bool:
	return _stance and Vector3(dir.x, 0, dir.y).normalized().dot(aim) < -0.3

# --- shared ---

func glide(to: Vector3, t: float, hop := 0.0) -> void:
	var from := global_position
	var base: float = _rig.position.y
	var k := 0.0
	if hop > 0.0:
		Fx.sound(host, "leap", false, -7.0)
	elif hidden:
		Fx.sound(host, "dig-long", false, -10.0, 0.3, 0.8)
	while k < 1.0:
		k = minf(k + (await tick) / t, 1.0)
		global_position = from.lerp(to, k)
		_rig.position.y = base + sin(k * PI) * hop
		_rig.speed = 6.0
		var way := Fx.flat(to - from)
		if way.length() / t > 8.0 or hidden:
			wake(way.normalized())

func charge_at(way: Vector3, length: float, spd: float, t := 0.8, o: Dictionary = {}) -> void:
	face(way)
	length = maxf(Fx.reach(self, global_position, way, length, true) - radius * 0.5, 2.0)
	tell(way, length + radius, radius * 2.0, t)
	await wind(t, false)
	var opts := {"bore": true}
	opts.merge(o, true)
	Fx.shock(host, global_position, colour, radius + 2.0, 0.3)
	Fx.dust(host, global_position, radius * 1.5, 8, Fx.DUST, 1.5)
	await rush(way, length, spd, opts)

func rain(n: int, r: float, o: Dictionary, gap := 0.15, spread := 6.0) -> void:
	for i in n:
		var at: Vector3 = player.global_position if i % 3 == 0 else player.global_position + Fx.way(randf() * TAU) * randf_range(1.5, spread)
		var z := {"radius": r, "warn": 1.0, "live": 0.25, "drop": "blob"}
		z.merge(o, true)
		zone(Fx.keep(host, player.global_position, at, 0.5), aim, z)
		await wait(gap)

func lane(at: Vector3, way: Vector3, length: float, width: float, t: float, o: Dictionary = {}):
	var z := {"shape": Zone.LANE, "length": length, "width": width, "warn": t, "live": 0.3, "owner_foe": self}
	if Fx.flat(at - global_position).length() < 0.1:
		z["start"] = radius
	z.merge(o, true)
	return zone(at, way, z)

func arena() -> Rect2:
	return Fx.bounds(host)

func mid() -> Vector3:
	var c := arena().get_center()
	return Vector3(c.x, 0, c.y)

func _clear_props() -> void:
	for p in _props:
		if is_instance_valid(p):
			p.queue_free()
	_props.clear()

func _clear_nodes() -> void:
	for n in _nodes:
		if is_instance_valid(n) and n.health > 0.0:
			n.die()
	_nodes.clear()
	for b in _bars:
		b.queue_free()
	_bars.clear()
	if _bubble != null:
		Fx.chunks(host, global_position + Vector3.UP * 2.5, colour, 20, 9.0, 0.4)
		Fx.shock(host, global_position, colour, 6.0, 0.4)
		Fx.flash(host, global_position + Vector3.UP * 2.5, colour, 9.0, 0.3)
		_bubble.queue_free()
		Fx.Sfx.cue(host, "shield-break", -4.0, 0.7)
		_bubble = null
		shielded = _turning

func _tend() -> void:
	if _bubble == null:
		return
	var alive := 0
	for i in _nodes.size():
		var n = _nodes[i]
		if is_instance_valid(n) and n.health > 0.0:
			alive += 1
			stretch(_bars[i], global_position + Vector3.UP * 2.5, n.global_position + Vector3.UP * 2.0)
		else:
			_bars[i].visible = false
	if alive == 0:
		_clear_nodes()
		say("SHIELD DOWN")
		Fx.Sfx.cue(host, "shield-break", -5.0, 0.8)
		thump(0.15)

# --- Crucible Titan ---

func a_hammer(_o: Dictionary) -> void:
	for n in (2 if phase == 2 else 1):
		var way := look()
		var at := global_position + way * 3.2
		zone(at, way, {"radius": 2.8, "warn": 0.8, "live": 0.2, "damage": 1, "owner_foe": self})
		for i in 5:
			var w := way.rotated(Vector3.UP, (i - 2) * 0.45)
			lane(at, w, 13.0, 1.0, 1.05, {"live": 0.5, "churn": 1.0, "glow": 0.8, "look": "quake"})
		await wind(0.8, false)
		thump(0.25)
		await recover(0.7)

func a_ladle(_o: Dictionary) -> void:
	await wind(0.6)
	for i in 4:
		var at: Vector3 = player.global_position + (Vector3.ZERO if i == 0 else Fx.way(i * 1.6) * 3.5)
		zone(Fx.keep(host, player.global_position, at), aim, {"radius": 1.6, "warn": 1.0, "live": 3.5, "churn": 1.0, "once": false, "glow": 0.85, "drop": "blob", "lob_from": global_position + Vector3.UP * 3.0})
		await wait(0.2)
	await recover(0.6)

func a_sweep(_o: Dictionary) -> void:
	zone(global_position, aim, {"radius": 5.0, "warn": 0.9, "live": 0.1, "harmless": true, "follow": self})
	await wind(0.9)
	zone(global_position, aim, {"radius": 4.8, "warn": 0.0, "live": 1.8, "follow": self, "glow": 0.5, "once": false, "style": 6})
	var left := 1.8
	while left > 0.0:
		var dt: float = await tick
		left -= dt
		_rig.twirl += dt * 14.0
		move = toward() * 3.0
	_rig.twirl = 0.0
	move = Vector3.ZERO
	await recover(0.6)

func a_eruption(_o: Dictionary) -> void:
	await wind(0.8)
	thump(0.2)
	var vent := global_position + Vector3.UP * 4.0
	Fx.blast(host, vent, colour, 7.0, 0.5)
	Fx.column(host, global_position, colour, 5.0, 14.0, 0.8)
	Fx.spray(host, vent, colour, 40, 16.0, Vector3.UP, 4.0)
	Fx.chunks(host, vent, colour, 16, 8.0, 0.45)
	Fx.dust(host, global_position, 3.0, 10, Fx.SMOKE, 2.0)
	await rain(14, 1.5, {"live": 0.6, "churn": 1.0, "glow": 0.8}, 0.14)
	await recover(0.8)

func a_roll(_o: Dictionary) -> void:
	for i in 2:
		await charge_at(look(), 18.0, 16.0, 0.75, {"trail": 2.5, "dmg": 1})
		thump(0.15)
		await wait(0.3)
	await recover(0.5)

# --- Kingpin ---

func a_signs(_o: Dictionary) -> void:
	await wind(0.6)
	for i in 3:
		var w := look().rotated(Vector3.UP, (i - 1) * 0.5)
		shoot(w, {"look": "sign", "radius": 0.8, "speed": 12.0, "back_after": 0.9, "thrower": self, "life": 4.0})
		await wait(0.35)
	await recover(1.4)

func a_crane(_o: Dictionary) -> void:
	var way := look()
	var l := minf(dist() + 3.0, 16.0)
	lane(global_position, way, l, 1.8, 0.8, {"harmless": true})
	await wind(0.8, false)
	var claw := Node3D.new()
	add_child(claw)
	claw.rotation.y = Fx.yaw(way)
	Fx.bit(claw, "box", Vector3(1.3, 0.7, 0.8), Color("e0a030"), Vector3.ZERO, false)
	Fx.bit(claw, "box", Vector3(1.36, 0.2, 0.86), colour)
	for s in [-1.0, 1.0]:
		Fx.bit(claw, "box", Vector3(0.25, 0.3, 1.1), Color("c8c0a0"), Vector3(s * 0.75, 0, 0.7), false).rotation.y = s * 0.4
		Fx.bit(claw, "box", Vector3(0.22, 0.26, 0.7), colour, Vector3(s * 0.75, 0, 1.4)).rotation.y = -s * 0.7
	Fx.glow(claw, Fx.HALO, colour, 4.0)
	var cable := bar(colour, 0.14)
	Fx.sound(host, "chain", false, -7.0)
	var top := global_position + Vector3.UP * 4.0
	var reach := 0.0
	var caught := false
	while reach < l:
		reach += 28.0 * (await tick)
		var p := global_position + way * reach
		claw.global_position = p + Vector3.UP
		stretch(cable, top, p + Vector3.UP)
		Fx.mote(host, p + Vector3.UP, -way * 10.0, colour, 0.25, 0.14, Fx.Bits.SPARK)
		if Fx.flat(player.global_position - p).length() < 1.3 + Fx.bulk(player) and not Fx.guarded(player):
			caught = true
			break
	Fx.flash(host, claw.global_position, colour, 4.0, 0.2)
	Fx.sound(host, "grab", false, -7.0)
	if caught:
		var left := 0.7
		while left > 0.0 and dist() > radius + 1.0:
			left -= await tick
			var pull := -toward() * 14.0
			player.shove(Vector2(pull.x, pull.z))
			player.slow(0.0)
			claw.global_position = player.global_position + Vector3.UP * 1.5
			stretch(cable, top, claw.global_position)
		Fx.hurt(player, 1, toward(), self)
		Fx.blast(host, player.global_position + Vector3.UP, colour, 4.0, 0.3)
		Fx.spray(host, player.global_position + Vector3.UP, colour, 14, 12.0, toward())
		throw(toward(), 1000.0)
		thump(0.15)
	claw.queue_free()
	cable.queue_free()
	await recover(0.6)

func a_crates(_o: Dictionary) -> void:
	await wind(0.5)
	await rain(9, 1.5, {"drop": "crate", "warn": 1.1}, 0.18, 7.0)
	await recover(0.8)

func a_sign_dash(_o: Dictionary) -> void:
	_clear_props()
	var spots: Array[Vector3] = []
	var turn := randf() * TAU
	for i in 3:
		var p := Fx.keep(host, player.global_position, player.global_position + Fx.way(turn + i * TAU / 3) * 7.0, 2.5)
		spots.append(p)
		var s := Node3D.new()
		Fx.add(host, s, p)
		Fx.bit(s, "box", Vector3(0.2, 3, 0.2), Color("2a2838"), Vector3.UP * 1.5, false)
		var neon: Color = colour if i % 2 == 0 else Color("30e0ff")
		Fx.bit(s, "box", Vector3(2.0, 1.0, 0.2), neon, Vector3.UP * 3.0)
		Fx.bit(s, "box", Vector3(1.7, 0.7, 0.24), Color("2a2838"), Vector3.UP * 3.0, false)
		for k in 3:
			Fx.bit(s, "box", Vector3(0.3, 0.4 - (k % 2) * 0.15, 0.28), neon.lerp(Color.WHITE, 0.5), Vector3((k - 1) * 0.5, 3.0, 0))
		Fx.glow(s, Fx.HALO, neon, 5.0, Vector3.UP * 3.0)
		Fx.wave(s, Fx.POOL, neon, 3.0, Vector3(0, 0.1, 0), true)
		Fx.column(host, p, neon, 3.0, 8.0)
		_props.append(s)
		Fx.sound(host, "summon", true, -10.0, 0.3)
	await wind(0.4)
	for p in spots:
		var way := Fx.flat(p - global_position)
		if way.length() < 1.0:
			continue
		face(way)
		tell(aim, way.length() + 1.0, 3.0, 0.5)
		await wind(0.5, false)
		var from := global_position
		var k := 0.0
		var t := way.length() / 24.0
		Fx.sound(host, "boss-rush", false, -7.0)
		while k < 1.0:
			k = minf(k + (await tick) / t, 1.0)
			global_position = from.lerp(p, k)
			wake(aim)
			hit_near(radius + 0.6)
		Fx.cut(host, from + Vector3.UP * 1.5, p + Vector3.UP * 1.5, colour, 3.0, 0.4, Fx.STREAK)
		Fx.blast(host, p + Vector3.UP * 2.0, colour, 5.0, 0.3)
		Fx.spray(host, p + Vector3.UP * 2.0, Color("30e0ff"), 14, 12.0)
		ring(8, {"speed": 6.0, "life": 2.0})
	_clear_props()
	await recover(0.5)

func a_ricochet(_o: Dictionary) -> void:
	await wind(0.6)
	for i in 3:
		fan(look(), 5, 1.4, {"speed": 9.0, "bounce": 3, "life": 5.0, "colour": Color("30e0ff") if i % 2 else colour})
		_rig.kick()
		await wait(0.5)
	await recover(0.6)

func a_vendors(_o: Dictionary) -> void:
	await wind(0.6)
	for s in [-1.0, 1.0]:
		summon("market-vendor", global_position + aim.rotated(Vector3.UP, s * 1.5) * 3.5)
	await step_back()
	await recover(0.4)

# --- Mainframe ---

func a_firewall(_o: Dictionary) -> void:
	await wind(0.5)
	var b := arena()
	var fire := Color(1.0, 0.45, 0.15)
	for n in 2:
		var along_x := randf() < 0.5
		var way := Vector3.RIGHT if along_x else Vector3.BACK
		if randf() < 0.5:
			way = -way
		var across := Vector3(way.z, 0, way.x).abs()
		var half := (b.size.y if along_x else b.size.x) * 0.5
		var run := (b.size.x if along_x else b.size.y)
		var gap := clampf((player.global_position - mid()).dot(across) + randf_range(-6, 6), -half + 6, half - 6)
		var start := mid() - way * (run * 0.5 - 1.0)
		for seg in [[-half, gap - 2.2], [gap + 2.2, half]]:
			var l: float = seg[1] - seg[0]
			if l > 0.5:
				lane(start + across * seg[0], across, l, 0.9, 1.0, {"live": run / 7.0, "drift": way * 7.0, "beam": 0.8, "colour": fire, "look": "wall", "style": 3})
		await wait(2.2)
	await recover(1.0)

func a_data(_o: Dictionary) -> void:
	await wind(0.4)
	for i in 6:
		zone(player.global_position, Vector3.BACK, {"shape": Zone.SQUARE, "radius": 1.3, "warn": 0.8, "live": 0.25, "drop": "pillar", "style": 3})
		await wait(0.35)
	await recover(0.6)

func a_shield(_o: Dictionary) -> void:
	await wind(0.6)
	say("DESTROY THE RACKS")
	for i in 3:
		var p := Fx.spot(host, global_position, 6.0, 9.0)
		_nodes.append(summon("vault-node", p))
		_bars.append(bar(colour, 0.12))
	_bubble = Fx.drawn(self, "orb", Fx.paint(Fx.WAVE, Fx.SHIELD, colour), Vector3.ONE * 7.0, Vector3.UP * 1.5)
	Fx.shock(host, global_position, colour, 5.0, 0.5)
	shielded = true
	Fx.Sfx.cue(host, "shield-up", -5.0, 0.7)
	await step_back()
	await recover(0.6)

func a_hunt(_o: Dictionary) -> void:
	for i in 2:
		await charge_at(look(), dist() + 3.0, 20.0, 0.6)
		await wait(0.25)
	await recover(0.5)

func a_decoys(_o: Dictionary) -> void:
	await wind(0.5)
	var spots: Array[Vector3] = []
	var turn := randf() * TAU
	for i in 3:
		spots.append(Fx.keep(host, player.global_position, player.global_position + Fx.way(turn + i * TAU / 3) * 7.0, 2.5))
	spots.shuffle()
	Fx.flash(host, global_position + Vector3.UP * 2, colour, 8.0, 0.3)
	Fx.chunks(host, global_position + Vector3.UP * 2, colour, 14, 7.0)
	for p in spots:
		Fx.cut(host, global_position + Vector3.UP * 2, p + Vector3.UP * 2, colour, 2.0, 0.3, Fx.BOLT)
	global_position = spots[0]
	Fx.sound(host, "warp", false, -7.0)
	Fx.column(host, global_position, colour, 4.0, 8.0, 0.5)
	Fx.shock(host, global_position, colour, 3.0, 0.4)
	for i in [1, 2]:
		summon("vault-decoy", spots[i])
	await step_back()
	await recover(0.6)

func a_decoy(_o: Dictionary) -> void:
	await wind(0.5)
	fan(look(), 3, 0.5, {"look": "bit", "speed": 7.0})
	if _age > 9.0:
		die()

func a_overload(_o: Dictionary) -> void:
	await wind(0.5)
	var c := Vector3(snappedf(player.global_position.x, 3.0), 0, snappedf(player.global_position.z, 3.0))
	for n in 2:
		for x in range(-4, 5):
			for z in range(-4, 5):
				var p := c + Vector3(x * 3.0, 0, z * 3.0)
				if (x + z + n) % 2 == 0 and Fx.inside(host, p, 0.5):
					zone(p, Vector3.BACK, {"shape": Zone.SQUARE, "radius": 1.4, "warn": 1.1, "live": 0.4, "churn": 2.0, "owner_foe": self, "style": 3})
		await wait(1.5)
	await recover(0.6)

# --- Chief Surgeon ---

## Gathers power at the muzzle while the boss winds up.
func _scrub_in(t: float, c: Color, c2 := Clinic.CYAN, track := true) -> void:
	var orb := Clinic.glow(self, Clinic.CHARGE, c, 0.1, Vector3.ZERO, c2)
	Fx.sound(host, "boss-wind", false, -11.0, 0.4, clampf(0.8 / t, 0.6, 1.6))
	var left := t
	while left > 0.0:
		if track:
			look()
		_rig.charge = 1.0 - left / t
		orb.position = muzzle() - global_position
		orb.scale = Vector3.ONE * (0.8 + 1.6 * _rig.charge)
		if Graphics.full_effects or randf() < 0.5:
			Fx.gather(host, muzzle(), c, 3.5, 1)
		left -= await tick
	await hold_tell()
	_rig.charge = 0.0
	_rig.kick()
	orb.queue_free()
	Clinic.burst(host, muzzle(), Clinic.GLINT, c, 5.0, 0.25, c2)

func _twist(side: float) -> void:
	var tw: Tween = _rig.create_tween()
	_rig.twirl = -0.8 * side
	tw.tween_property(_rig, "twirl", 0.8 * side, 0.15)
	tw.tween_property(_rig, "twirl", 0.0, 0.2)

func a_cross(_o: Dictionary) -> void:
	for n in (3 if phase == 2 else 2):
		look()
		var c: Vector3 = Fx.flat(player.global_position)
		var base := Fx.yaw(aim) + PI / 4 * (n % 2)
		var held := Node3D.new()
		add_child(held)
		var blades: Array = []
		for i in 2:
			var w := Fx.way(base + i * PI / 2)
			lane(c - w * 9.0, w, 18.0, 1.3, 0.75, {"live": 0.2, "beam": 0.8, "look": "scalpel"})
			# A blade rises beside the surgeon, then flies to the start of its cut.
			var b := Node3D.new()
			held.add_child(b)
			b.top_level = true
			Clinic.Kit.make(b, "scalpel", Clinic.RED, 1.1).rotation.z = 0.3
			var link := Clinic.beam(held, Clinic.GUIDE, Clinic.RED, 0.5)
			link.top_level = true
			var side := aim.cross(Vector3.UP) * (2.8 if i == 0 else -2.8)
			blades.append([b, link, global_position + side + Vector3.UP * 3.5, c - w * 9.0 + Vector3.UP * 1.1, Fx.yaw(w)])
		var mark := Node3D.new()
		held.add_child(mark)
		mark.top_level = true
		mark.global_position = c
		Clinic.disc(mark, Clinic.RETICLE, Clinic.RED, 1.2, 0.13)
		Fx.sound(host, "boss-wind", false, -11.0, 0.4)
		var k := 0.0
		while k < 1.0:
			k = minf(k + (await tick) / 0.75, 1.0)
			_rig.charge = k
			mark.rotation.y += 0.08
			mark.scale = Vector3.ONE * lerpf(1.8, 1.0, k)
			for s: Array in blades:
				var fly := smoothstep(0.35, 0.85, k)
				var from: Vector3 = s[2] - Vector3.UP * 2.0 * (1.0 - minf(k * 3.0, 1.0))
				var b: Node3D = s[0]
				b.global_position = from.lerp(s[3], fly) + Vector3.UP * sin(fly * PI) * 2.5
				b.rotation = Vector3(lerpf(-1.2, 0.0, fly), s[4] + (1.0 - fly) * TAU, 0)
				b.scale = Vector3.ONE * maxf(minf(k * 4.0, 1.0), 0.01)
				Fx.lay(s[1], muzzle(), b.global_position, 0.5)
		await hold_tell()
		held.queue_free()
		_rig.charge = 0.0
		_rig.kick()
		_twist(1.0 if n % 2 == 0 else -1.0)
		Fx.slash(host, global_position, aim, Clinic.RED, 3.6, 1.2, 0.25, false)
		Clinic.burst(host, c + Vector3.UP, Clinic.CROSS, Clinic.RED, 3.6, 0.4, Clinic.CYAN, 0.06)
		Clinic.shock(host, c, Clinic.RED, 5.0, 0.45, Clinic.CYAN, 0.06)
		Fx.jolt(self, 0.1)
		await wait(0.3)
	await recover(0.4)

func a_syringes(_o: Dictionary) -> void:
	# Syringes fan out around the surgeon before each volley.
	var rack := Node3D.new()
	add_child(rack)
	var darts: Array[Node3D] = []
	for i in 8:
		var s := Node3D.new()
		rack.add_child(s)
		Clinic.Kit.make(s, "needle", Clinic.VIOLET, 2.0)
		darts.append(s)
	var pose := func(k: float, n: int) -> void:
		for i in darts.size():
			var s := darts[i]
			s.visible = i < n
			var a := Fx.yaw(aim) + (float(i) / (n - 1) - 0.5) * 2.6
			s.position = Fx.way(a) * (radius + 0.8 + 1.2 * k) + Vector3.UP * (1.2 + 1.2 * k)
			s.rotation = Vector3(lerpf(-1.3, 0.35, k), a, k * 6.0)
			s.scale = Vector3.ONE * maxf(minf(k * 2.0, 1.0), 0.01)
	pose.call(0.0, 7)
	var grow := rack.create_tween()
	grow.tween_method(func(k): pose.call(k, 7), 0.0, 1.0, 0.6)
	await _scrub_in(0.6, Clinic.VIOLET)
	grow.kill()
	for i in 3:
		fan(look(), 7 + i % 2, 1.3, {"look": "syringe", "speed": 10.0, "slow": 0.7, "colour": Clinic.VIOLET})
		_rig.kick()
		var at := global_position + aim * (radius + 0.5) + Vector3.UP
		Clinic.burst(host, at, Clinic.GLINT, Clinic.VIOLET, 4.5, 0.25)
		Clinic.shock(host, global_position, Clinic.VIOLET, 4.0, 0.35)
		for j in 5:
			var w := aim.rotated(Vector3.UP, (j - 2) * 0.3)
			Fx.puff(host, at + w, w * 5.0, Color(0.75, 0.6, 0.95), 1.0, 0.4, 0.7)
			Fx.spray(host, at + w, Clinic.VIOLET, 2, 12.0, w * 2.0)
		pose.call(0.0, 7)
		var left := 0.45
		while left > 0.0:
			left -= await tick
			if i < 2:
				pose.call(clampf(1.0 - left / 0.45, 0.0, 1.0), 7 + (i + 1) % 2)
	rack.queue_free()
	await recover(0.4)

func a_scan(_o: Dictionary) -> void:
	var eye := Vector3.UP * 4.0
	var b := Clinic.beam(self, Clinic.FAN, Clinic.RED, 3.6)
	b.top_level = true
	var core := Clinic.beam(self, Clinic.GUIDE, Clinic.RED, 0.6)
	core.top_level = true
	var lens := Clinic.glow(self, Clinic.CHARGE, Clinic.RED, 2.2, eye)
	var dot := Node3D.new()
	add_child(dot)
	dot.top_level = true
	Clinic.disc(dot, Clinic.RETICLE, Clinic.RED, 1.3, 0.14)
	var left := 1.2
	var marks: Array[Vector3] = []
	while left > 0.0:
		var dt: float = await tick
		left -= dt
		look()
		_rig.charge = 0.5
		var from := global_position + eye
		var to: Vector3 = player.global_position + Vector3.UP * 0.2
		Fx.lay(b, from, to, 1.15)
		Fx.lay(core, from, to, 0.42)
		dot.global_position = Fx.flat(player.global_position)
		dot.rotation.y += dt * 4.0
		if marks.size() < int((1.2 - left) / 0.4) + 1 and marks.size() < 3:
			marks.append(player.global_position)
			Fx.sound(host, "lock-on", false, -10.0, 0.3)
			_rig.kick()
			Clinic.burst(host, from, Clinic.GLINT, Clinic.RED, 4.0, 0.25)
			Clinic.shock(host, to, Clinic.RED, 2.6, 0.35)
			zone(player.global_position, aim, {"radius": 1.8, "warn": 1.2, "live": 0.3, "drop": "saw", "look": "saw"})
	_rig.charge = 0.0
	b.queue_free()
	core.queue_free()
	lens.queue_free()
	dot.queue_free()
	await recover(1.3)

func a_defib(_o: Dictionary) -> void:
	zone(global_position, aim, {"radius": 3.0, "warn": 0.8, "live": 0.2, "owner_foe": self, "look": "defib"})
	# Two paddles charge up on either side and slam down with each shock.
	var rig := Node3D.new()
	add_child(rig)
	var pads: Array = []
	for s in [-1.0, 1.0]:
		var p := Node3D.new()
		rig.add_child(p)
		Clinic.Kit.make(p, "paddle", Clinic.GOLD, 1.3)
		var cable := Clinic.beam(rig, Clinic.INFUSE, Clinic.BLUE, 0.9)
		cable.top_level = true
		pads.append([p, cable, s])
	var place := func(h: float, size: float, tilt: float) -> void:
		var side := aim.cross(Vector3.UP)
		for s: Array in pads:
			var p: Node3D = s[0]
			var sx: float = s[2]
			p.position = side * sx * 3.0 + aim * 0.8 + Vector3.UP * h
			p.rotation = Vector3(0, Fx.yaw(aim), 0)
			p.rotate_object_local(Vector3.BACK, sx * tilt)
			p.scale = Vector3.ONE * maxf(size, 0.01)
			Fx.lay(s[1], global_position + Vector3.UP * 3.0 + side * sx, p.global_position + Vector3.UP * 1.1, 0.9)
	place.call(3.5, 0.0, 0.8)
	var up := rig.create_tween()
	up.tween_method(func(k): place.call(3.5, k, 0.8), 0.0, 1.0, 0.3)
	var spark := [0.0]
	var zap := func(dt: float) -> void:
		spark[0] -= dt
		if spark[0] <= 0.0:
			spark[0] = 0.12
			Clinic.bolt(host, pads[0][0].global_position, pads[1][0].global_position, 1.6, 0.12)
	var k := 0.0
	Fx.sound(host, "boss-wind", false, -11.0, 0.4)
	while k < 0.8:
		var dt: float = await tick
		k += dt
		look()
		_rig.charge = k / 0.8
		if k > 0.3:
			place.call(3.5 + (k - 0.3) * 2.0, 1.0, 0.8 * (1.0 - (k - 0.3) / 0.5))
			zap.call(dt)
		Fx.gather(host, pads[randi() % 2][0].global_position, Clinic.BLUE, 2.5, 1)
	await hold_tell()
	up.kill()
	_rig.charge = 0.0
	for i in 3:
		_rig.kick()
		place.call(0.3, 1.0, 0.0)
		wave(global_position, 16.0, 8.0, {"thick": 0.7, "gaps": 4.0, "look": "defib"})
		Clinic.arcs(host, global_position + Vector3.UP * 3.5, 5.5, 6)
		Clinic.burst(host, global_position + Vector3.UP * 3.5, Clinic.CROSS, Clinic.BLUE, 4.0, 0.4, Clinic.GOLD)
		for s: Array in pads:
			var at: Vector3 = s[0].global_position
			Clinic.burst(host, at + Vector3.UP * 0.5, Clinic.GLINT, Clinic.BLUE, 4.5, 0.3, Clinic.GOLD)
			Fx.spray(host, at, Clinic.GOLD, 10, 11.0)
			Clinic.shock(host, at, Clinic.BLUE, 2.5, 0.3, Clinic.GOLD)
		thump(0.12)
		var left := 0.8
		while left > 0.0:
			var dt: float = await tick
			left -= dt
			var t := 1.0 - left / 0.8
			if i < 2:
				place.call(lerpf(0.3, 4.2, smoothstep(0.15, 0.8, t)), 1.0, 0.0)
				_rig.charge = smoothstep(0.3, 1.0, t)
				if t > 0.5:
					zap.call(dt)
			else:
				place.call(lerpf(0.3, 3.0, t), 1.0 - smoothstep(0.4, 1.0, t), 0.0)
		_rig.charge = 0.0
	rig.queue_free()
	await recover(0.4)

func a_mend(_o: Dictionary) -> void:
	_mended += 1
	say("INTERRUPT THE HEAL")
	_channel = 0.0
	var green: Color = Clinic.GREEN
	_rig.tint = Color(green, 0.3)
	var z = zone(global_position, aim, {"radius": 3.5, "warn": 4.0, "live": 0.1, "harmless": true, "colour": green, "owner_foe": self, "look": "mend"})
	var Combat := preload("res://scripts/render/combat_mesh.gd")
	var aura := Combat.drawn(Combat.ring_wall(), Combat.solid(green, green.lerp(Color.WHITE, 0.55)))
	aura.scale = Vector3(3.3, 3.0, 3.3)
	z.add_child(aura)
	var drips: Array = []
	for i in 3:
		var can := Node3D.new()
		z.add_child(can)
		Clinic.Kit.make(can, "drip", green, 1.3)
		var line := Clinic.beam(z, Clinic.INFUSE, green, 1.0)
		line.top_level = true
		drips.append([can, line])
	Clinic.shock(host, global_position, green, 5.0, 0.5)
	var left := 4.0
	var beat := 0.0
	var pulse := 0.0
	var hum := Fx.sound(self, "channel", false, -8.0)
	if hum != null:
		hum.process_mode = Node.PROCESS_MODE_INHERIT
	while left > 0.0 and _channel < 6.0:
		var dt: float = await tick
		left -= dt
		beat -= dt
		pulse -= dt
		var gone := 4.0 - left
		for i in drips.size():
			var can: Node3D = drips[i][0]
			var a := gone * 1.5 + i * TAU / 3
			can.position = Fx.way(a) * 3.6 + Vector3.UP * (3.2 + sin(gone * 3.0 + i) * 0.4)
			can.rotation.y = -a
			can.scale = Vector3.ONE * maxf(minf(gone * 3.0, 1.0), 0.01)
			Fx.lay(drips[i][1], can.global_position - Vector3.UP * 1.0, global_position + Vector3.UP * 2.5, 1.0)
		z._paint.set_shader_parameter("hurt", clampf(_channel / 6.0, 0.0, 1.0))
		if beat <= 0.0:
			beat = 0.12
			var at := global_position + Fx.way(randf() * TAU) * randf_range(1.5, 3.4) + Vector3.UP * 0.3
			Fx.mote(host, at, Vector3.UP * randf_range(2.5, 4.5), green, 1.0, randf_range(0.5, 0.8), Fx.Bits.PLUS)
			Fx.gather(host, global_position + Vector3.UP * 2.5, green, 5.0, 2)
		if pulse <= 0.0:
			pulse = 0.8
			Clinic.shock(host, global_position, green, 4.5, 0.6)
		_rig.charge = 1.0 - left / 4.0
	_rig.charge = 0.0
	_rig.tint = _base_tint
	var heart := global_position + Vector3.UP * 2.5
	var stopped := _channel >= 6.0
	if is_instance_valid(z):
		for s: Array in drips:
			var at: Vector3 = s[0].global_position
			if stopped:
				Fx.chunks(host, at, green, 8, 7.0, 0.35)
				Fx.chunks(host, at, Color(0.9, 0.92, 0.95), 5, 6.0, 0.3)
				Clinic.burst(host, at, Clinic.GLINT, Clinic.RED, 3.5, 0.3)
		z.queue_free()
	if is_instance_valid(hum):
		hum.queue_free()
	_channel = -1.0
	if stopped:
		say("INTERRUPTED")
		Fx.Sfx.cue(host, "shield-break", -5.0, 0.8)
		thump(0.15)
		_rig.kick()
		Clinic.burst(host, heart, Clinic.GLINT, Clinic.RED, 7.0, 0.4, Clinic.GOLD)
		Clinic.shock(host, global_position, Clinic.RED, 6.0, 0.5, Clinic.GOLD)
		Fx.chunks(host, heart, green, 14, 8.0, 0.4)
		Fx.spray(host, heart, Clinic.GOLD, 24, 13.0)
		Fx.puff(host, heart, Vector3.UP * 2.0, Fx.SMOKE, 2.0, 0.8)
		await recover(1.5)
	else:
		heal(max_health * 0.15)
		_rig.kick()
		Fx.column(host, global_position, green, 7.0, 12.0, 0.7)
		Clinic.burst(host, heart + Vector3.UP * 1.5, Clinic.CROSS, green, 6.0, 0.8)
		Clinic.shock(host, global_position, green, 7.0, 0.6)
		Clinic.shock(host, global_position, green, 5.0, 0.6, Clinic.CYAN, 0.15)
		Clinic.bits(host, heart, green, 20, 12.0, Fx.Bits.PLUS, 0.8, 1.0)

# --- Sluice Leviathan ---

func _dive() -> void:
	if hidden:
		return
	Fx.shock(host, global_position, WATER, 4.0, 0.5)
	Fx.spray(host, global_position + Vector3.UP * 0.3, WATER.lerp(Color.WHITE, 0.3), 20, 10.0, Vector3.ZERO, 3.0)
	Fx.dust(host, global_position, 2.5, 8, Fx.DUST, 1.6)
	await sink(true, 0.4, 4.0)
	hide_body(true)

func _rise(at: Vector3, way: Vector3) -> void:
	global_position = at
	face(way)
	_rig.face = Vector2(aim.x, aim.z)
	_rig.snap()
	_trail.clear()
	for i in 90:
		var a := i * 0.05
		_trail.append(at - aim.rotated(Vector3.UP, a) * 5.0 + aim * 5.0 if i > 0 else at)
	hide_body(false)
	thump(0.25)
	Fx.scorch(host, at, colour, 3.5, 3.0)
	await sink(false, 0.3, 4.0)

func a_erupt(_o: Dictionary) -> void:
	for i in (3 if phase == 2 else 2):
		await _dive()
		var mound = zone(global_position, aim, {"radius": 1.8, "warn": 0.0, "live": 2.0, "harmless": true, "follow": self, "colour": Color("8a6a48")})
		await glide(Fx.keep(host, mid(), player.global_position, 2.5), 0.8)
		mound.queue_free()
		var at: Vector3 = Fx.keep(host, mid(), player.global_position, 2.5)
		zone(at, aim, {"radius": 3.0, "warn": 0.9, "live": 0.25, "damage": 1, "owner_foe": self, "look": "splash", "colour": WATER})
		await wait(0.9)
		await _rise(at, toward() if dist() > 0.5 else aim)
		ring(8, {"speed": 5.5, "life": 2.5}, randf())
		await wait(0.7)
	await recover(0.8)

func _orbit_at(a: float) -> Vector3:
	var b := arena()
	return mid() + Vector3(cos(a) * (b.size.x * 0.5 - 6.0), 0, sin(a) * (b.size.y * 0.5 - 4.5))

func a_coil(_o: Dictionary) -> void:
	await _dive()
	var off := global_position - mid()
	_orbit = atan2(off.z, off.x)
	var start := _orbit_at(_orbit)
	zone(start, aim, {"radius": 2.5, "warn": 0.8, "live": 0.2, "owner_foe": self, "look": "splash", "colour": WATER})
	await wait(0.8)
	await _rise(start, _orbit_at(_orbit + 0.1) - start)
	var left := 5.0
	var spit := 0.5
	while left > 0.0:
		var dt: float = await tick
		left -= dt
		spit -= dt
		_orbit += dt * 0.75
		var p := _orbit_at(_orbit)
		face(p - global_position)
		global_position = p
		wake(aim)
		if spit <= 0.0:
			spit = 0.6 if phase == 2 else 0.8
			_rig.kick()
			fan(toward(), 3, 0.4, {"speed": 7.0, "radius": 0.28})
	await recover(0.5)

func a_flood(_o: Dictionary) -> void:
	await wind(0.6)
	var b := arena()
	for n in 2:
		var along_x := n == 0
		var way := Vector3.RIGHT if along_x else Vector3.BACK
		var across := Vector3(way.z, 0, way.x)
		var run := b.size.x if along_x else b.size.y
		var half := (b.size.y if along_x else b.size.x) * 0.5
		var shift := randf_range(0, 3)
		var k := -half + 2.0 + shift
		while k < half - 1.0:
			lane(mid() - way * run * 0.5 + across * k, way, run, 2.6, 1.2, {"live": 1.6, "churn": 2.0, "colour": WATER, "glow": 0.8, "once": false})
			k += 6.5
		await wait(1.3)
		thump(0.12)
		await recover(1.4)

func a_suction(_o: Dictionary) -> void:
	look()
	zone(global_position, aim, {"radius": 20.0, "warn": 0.6, "live": 3.0, "damage": 0, "push": -3.4, "glow": 0.15, "churn": -2.0, "owner_foe": self, "colour": WATER})
	zone(global_position, aim, {"radius": 3.5, "warn": 0.6, "live": 3.0, "once": false, "glow": 0.6, "owner_foe": self, "style": 6})
	await wind(0.6, false)
	_rig.charge = 1.0
	for i in 6:
		Fx.gather(host, muzzle(), WATER, 6.0, 8)
		await wait(0.5)
		shoot(toward().rotated(Vector3.UP, randf_range(-0.6, 0.6)), {"speed": 6.0, "radius": 0.28})
	_rig.charge = 0.0
	await recover(0.5)

func a_brood(_o: Dictionary) -> void:
	await wind(0.6)
	for i in 3:
		var s: Node3D = _segs[3 + i]
		summon("undercity-spawn", Fx.keep(host, global_position, s.global_position, 1.5))
	thump(0.15)
	await step_back()
	await recover(0.5)

# --- Juggernaut ---

func a_ram(_o: Dictionary) -> void:
	Fx.sound(host, "train-horn", false, -10.0)
	for i in 2:
		var x := clampf(player.global_position.x, -_span, _span)
		await glide(Vector3(x, 0, _edge + 0.6), 0.5)
		var depth := arena().size.y * 0.6
		lane(Vector3(x, 0, _edge), Vector3.BACK, depth, 5.0, 0.9, {"live": 0.3, "damage": 1})
		var tw := create_tween()
		tw.tween_property(_rig, "position:z", -4.5, 0.8)
		tw.tween_property(_rig, "position:z", 0.0, 0.12)
		tw.tween_property(_rig, "position:z", -2.6, 0.6)
		await wind(0.9, false)
		thump(0.35)
		Fx.impact(host, Vector3(x, 0, _edge + 2.5), colour, 3.5)
		fan(Vector3.BACK, 7, 2.2, {"speed": 7.0})
		await recover(0.7)

func a_missiles(_o: Dictionary) -> void:
	await wind(0.5, false)
	var b := arena()
	var way := Vector3.RIGHT if player.global_position.x > 0 else Vector3.LEFT
	var rows := 4
	var w := b.size.y / rows
	for n in 2:
		var safe := randi() % rows
		for r in rows:
			if r == safe:
				continue
			var at := Vector3(-way.x * (b.size.x * 0.5 - 0.5), 0, b.position.y + w * (r + 0.5))
			lane(at, way, b.size.x - 1.0, w * 0.8, 1.1, {"harmless": true})
			_later_missile(at, way, 1.1)
		await wait(2.0)
	await recover(0.5)

func _later_missile(at: Vector3, way: Vector3, t: float) -> void:
	await wait(t)
	shoot(way, {"look": "missile", "speed": 20.0, "radius": 0.9, "wide": 1.2, "life": 2.4}, at)
	Fx.blast(host, at + Vector3.UP, Color("ffb040"), 4.0, 0.3)

func a_cargo(_o: Dictionary) -> void:
	_clear_props()
	await wind(0.4, false)
	for i in 3:
		var p := Vector3(clampf(player.global_position.x + (i - 1) * 7.0, -_span, _span), 0, randf_range(-1.5, 3.0))
		lane(p - Vector3(0, 0, 1.5), Vector3.BACK, 3.0, 1.8, 1.0, {"drop": "container"})
		_land_cargo(p, i)
	await recover(1.3)

func _land_cargo(p: Vector3, which: int = 1) -> void:
	await wait(1.0)
	thump(0.15)
	var c := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 2.2, 3.0)
	s.shape = box
	s.position.y = 1.1
	c.add_child(s)
	var stem := "transit-cargo"
	if which == 0:
		stem = "transit-cargo-green"
	elif which == 2:
		stem = "transit-cargo-yellow"
	var look: Node3D = preload("res://scripts/render/test_prop_models.gd").later(stem)
	c.add_child(look)
	c.rotation.y = randf_range(-0.08, 0.08)
	Fx.add(host, c, p)
	_props.append(c)

func a_deck(_o: Dictionary) -> void:
	Fx.sound(host, "train-horn", false, -10.0)
	for i in 2:
		var z := clampf(player.global_position.z, -4.5, 4.5)
		await glide(Vector3(global_position.x, 0, z), 0.4)
		var way := Vector3.RIGHT if player.global_position.x > global_position.x else Vector3.LEFT
		if absf(player.global_position.x - global_position.x) < 6.0:
			way = Vector3.LEFT if global_position.x > 0 else Vector3.RIGHT
		await charge_at(way, 40.0, 22.0, 0.9, {"dmg": 1})
		thump(0.25)
		await recover(0.4)

func a_stomp(_o: Dictionary) -> void:
	for i in 3:
		await wind(0.6)
		thump(0.25)
		Fx.impact(host, global_position, colour, 3.0)
		wave(global_position, 14.0, 9.0, {"thick": 0.8, "gaps": 5.0})
		await wait(0.3)
	await recover(0.5)

func a_steam(_o: Dictionary) -> void:
	await wind(0.6)
	var steam := Color(0.85, 0.88, 0.9)
	zone(global_position, aim, {"radius": 4.5, "warn": 0.7, "live": 1.5, "churn": 1.5, "colour": steam, "owner_foe": self, "style": 0, "look": "steam"})
	for i in 6:
		var p := Fx.keep(host, player.global_position, player.global_position + Fx.way(i * TAU / 6) * 4.0, 1.0)
		var z = zone(p, aim, {"radius": 3.0, "warn": 0.5, "live": 5.0, "harmless": true, "colour": steam})
		for k in 5:
			var cloud := Fx.glow(z, Fx.CLOUD, steam, 5.5, Fx.way(k * 1.3) * 1.4 + Vector3.UP * (1.0 + k * 0.25), false, 0.0)
			var tw := cloud.create_tween()
			tw.tween_property(cloud.material_override, "shader_parameter/power", 0.95, 0.6)
			tw.tween_interval(4.0)
			tw.tween_property(cloud.material_override, "shader_parameter/power", 0.0, 0.8)
		Fx.rise(host, p, steam, 2.0, 6, 6.0, Fx.Bits.SPARK)
	await wait(1.2)
	for i in 3:
		fan(look(), 5, 1.0, {"speed": 7.0})
		await recover(0.8)

# --- The House ---

const GAMES := {"cards": Color("f4f0e8"), "dice": Color("ff4060"), "chips": Color("40e0a0")}

func _spin(n: int) -> Array:
	var picks := GAMES.keys()
	picks.shuffle()
	picks = picks.slice(0, n)
	var before: float = _rig.whirl
	_rig.whirl = 10.0
	_rig.charge = 1.0
	for i in 8:
		_rig.tint = Color(GAMES.values()[i % 3], 0.4)
		Fx.spray(host, global_position + Vector3.UP * 2.5, GAMES.values()[i % 3], 4, 9.0)
		Fx.Sfx.cue(host, "tick", -6.0, 1.0 + i * 0.05, 0.0, 0.03)
		await wait(0.08 + i * 0.02)
	_rig.whirl = before
	_rig.charge = 0.0
	_rig.tint = Color(GAMES[picks[0]], 0.25)
	Fx.sound(host, "ding", false, -8.0)
	Fx.flash(host, global_position + Vector3.UP * 3.0, GAMES[picks[0]], 8.0, 0.3)
	Fx.shock(host, global_position, GAMES[picks[0]], 5.0, 0.4)
	Fx.spray(host, global_position + Vector3.UP * 3.0, GAMES[picks[0]], 20, 12.0)
	await wait(0.4)
	_rig.tint = _base_tint
	return picks

func a_wheel(_o: Dictionary) -> void:
	var p := await _spin(1)
	await call("g_" + p[0])

func a_double(_o: Dictionary) -> void:
	var p := await _spin(2)
	call("g_" + p[1])
	await call("g_" + p[0])
	await recover(0.6)

func g_cards() -> void:
	for i in 4:
		fan(look(), 9 - i % 2, 1.6, {"look": "card", "speed": 9.0})
		_rig.kick()
		await wait(0.5)

func g_dice() -> void:
	for i in 4:
		shoot(toward().rotated(Vector3.UP, (i - 1.5) * 0.5), {"look": "dice", "radius": 0.8, "speed": 8.0, "bounce": 4, "life": 5.0, "pierce": true, "colour": GAMES.dice})
		await wait(0.45)

func g_chips() -> void:
	var turn := 0.0
	for i in 24:
		for k in 3:
			shoot(Fx.way(turn + k * TAU / 3), {"look": "chip", "speed": 6.5, "colour": GAMES.chips})
		turn += 0.28
		await wait(0.09)

func a_jackpot(_o: Dictionary) -> void:
	Fx.sound(host, "jackpot", false, -6.0)
	await wind(0.6)
	Fx.column(host, global_position, Color("ffc840"), 6.0, 14.0, 0.8)
	Fx.chunks(host, global_position + Vector3.UP * 3.0, Color("ffc840"), 30, 10.0, 0.4)
	Fx.spray(host, global_position + Vector3.UP * 3.0, Color("ffc840"), 30, 14.0)
	await rain(24, 1.2, {"drop": "coin", "colour": Color("ffc840"), "warn": 0.9}, 0.1, 8.0)
	await recover(0.6)

func a_bets(_o: Dictionary) -> void:
	await wind(0.5)
	var c: Vector3 = player.global_position
	for n in 3:
		for x in range(-3, 4):
			for z in range(-2, 3):
				if (x + z * 2 + n + 30) % 3 == 0:
					var p := c + Vector3(x * 3.2, 0, z * 3.2)
					if Fx.inside(host, p, 0.5):
						zone(p, Vector3.BACK, {"shape": Zone.SQUARE, "radius": 1.5, "warn": 1.0, "live": 0.3, "colour": Color("ff3040") if n % 2 == 0 else Color("ffc840"), "owner_foe": self})
		await wait(1.0)
		thump(0.1)
	await recover(0.4)

# --- Overseer ---

func a_orbital(_o: Dictionary) -> void:
	await wind(0.6)
	await rain(8, 2.0, {"drop": "pillar", "warn": 1.1, "live": 0.5}, 0.25, 7.0)
	await recover(0.8)

func a_legs(_o: Dictionary) -> void:
	for i in 2:
		look()
		var a := 1.3
		zone(global_position, aim, {"shape": Zone.CONE, "radius": 7.5, "arc": a, "warn": 0.8, "live": 0.25, "owner_foe": self})
		await wind(0.8, false)
		thump(0.25)
		var tw := create_tween()
		_rig.twirl = -1.0
		tw.tween_property(_rig, "twirl", 1.0, 0.25)
		tw.tween_property(_rig, "twirl", 0.0, 0.2)
		await wait(0.5)
	Fx.impact(host, global_position, colour, 3.0)
	wave(global_position, 10.0, 8.0, {"gaps": 4.0})
	await recover(0.4)

func a_homing(_o: Dictionary) -> void:
	await wind(0.6)
	for i in 6:
		var w := look().rotated(Vector3.UP, (1.4 if i % 2 else -1.4) + randf_range(-0.3, 0.3))
		shoot(w, {"look": "missile", "speed": 6.5, "home": 2.0, "home_for": 2.5, "life": 4.5, "radius": 0.25})
		await wait(0.25)
	await recover(0.8)

func a_flip(_o: Dictionary) -> void:
	var violet := Color(0.7, 0.4, 1.0)
	await wind(0.5)
	for i in 2:
		var pull := i == 0
		zone(global_position, aim, {"radius": 22.0, "warn": 0.5, "live": 2.0, "damage": 0, "push": -3.5 if pull else 3.5, "glow": 0.15, "churn": -2.0 if pull else 2.0, "colour": violet, "owner_foe": self})
		await wait(0.5)
		Fx.flash(host, _rig.global_position + Vector3.UP * 2.5, violet, 10.0, 0.3)
		Fx.shock(host, global_position, violet, 7.0, 0.5)
		for k in 3:
			ring(14, {"speed": 5.0, "colour": violet, "life": 3.5}, k * 0.22)
			await wait(0.65)
	await recover(0.5)

func a_cross_laser(_o: Dictionary) -> void:
	await glide(mid().lerp(global_position, 0.4), 0.6)
	var base := Fx.yaw(toward()) + PI / 4
	var turn := 0.55 * (1.0 if randf() < 0.5 else -1.0)
	for i in 4:
		lane(global_position, Fx.way(base + i * PI / 2), 22.0, 1.0, 1.1, {"live": 4.0, "spin": turn, "beam": 1.0, "once": false})
	await wind(1.1, false)
	_rig.whirl = 6.0
	thump(0.2)
	Fx.shock(host, global_position, colour, 8.0, 0.5)
	await wait(4.0)
	_rig.whirl = 1.0
	await recover(0.4)

func a_mines(_o: Dictionary) -> void:
	await wind(0.5)
	for i in 10:
		var p := Fx.keep(host, player.global_position, player.global_position + Fx.way(i * 2.4) * (2.0 + i * 0.6), 1.0)
		zone(p, aim, {"radius": 1.6, "warn": 2.0 + i * 0.15, "live": 0.25})
		zone(p, aim, {"radius": 0.5, "warn": 0.8, "live": 1.2 + i * 0.15, "harmless": true, "drop": "mine", "lob_from": global_position + Vector3.UP * 3.0})
	await recover(1.5)

# --- Shogun ---

func a_combo(_o: Dictionary) -> void:
	for i in 3:
		var way := look()
		if dist() > 3.5:
			await rush(way, minf(dist() - 3.0, 6.0), 18.0, {"bore": true})
		look()
		var last := i == 2
		zone(global_position, aim, {"shape": Zone.CONE, "radius": 6.0 if last else 5.0, "arc": 1.5 if last else 1.0, "warn": 0.7 if last else 0.55, "live": 0.15, "damage": 1 if last else 1, "owner_foe": self})
		await wind(0.6 if last else 0.45, false)
		if last:
			thump(0.2)
			Fx.dust(host, global_position + aim * 3.0, 2.5, 8, Fx.DUST, 1.4)
		await wait(0.2)
	await recover(0.7)

func _iaido_line() -> Array:
	var way := look()
	var l := maxf(Fx.reach(self, global_position, way, dist() + 7.0, true) - radius, 3.0)
	return [global_position, way, l]

func a_iaido(_o: Dictionary) -> void:
	var s := _iaido_line()
	lane(s[0], s[1], s[2] + 1.5, 2.4, 1.0, {"live": 0.25, "damage": 1, "beam": 1.0, "look": "cut"})
	_rig.tint = Color(colour, 0.3)
	await wind(1.0, false)
	_rig.tint = _base_tint
	await glide(s[0] + s[1] * s[2], 0.12)
	thump(0.15)
	await recover(0.8)

func a_echo(_o: Dictionary) -> void:
	var lines: Array = []
	for i in 3:
		var s := _iaido_line()
		lines.append(s)
		lane(s[0], s[1], s[2] + 1.5, 2.2, 0.7, {"live": 0.2, "beam": 1.0, "look": "cut"})
		await wind(0.7, false)
		await glide(s[0] + s[1] * s[2], 0.12)
		var ghost = Rig.build(id)
		ghost.phase(2)
		ghost.tint = Color(colour, 0.75)
		ghost.face = Vector2(s[1].x, s[1].z)
		Fx.add(host, ghost, s[0])
		sfx("ghost", -11.0, 0.3)
		Fx.flash(host, s[0] + Vector3.UP * 2.0, colour, 5.0, 0.25)
		Fx.rise(host, s[0], colour, 1.5, 8)
		s.append(ghost)
	for s in lines:
		lane(s[0], s[1], s[2] + 1.5, 2.2, 0.6, {"live": 0.2, "beam": 1.0, "colour": Color("40d0ff"), "look": "cut"})
		await wait(0.6)
		var g: Node3D = s[3]
		if is_instance_valid(g):
			g.kick()
			var tw := g.create_tween()
			tw.tween_property(g, "global_position", s[0] + s[1] * s[2], 0.12)
			tw.tween_interval(0.2)
			tw.tween_callback(func(): Fx.rise(host, g.global_position, Color("40d0ff"), 1.5, 10, 5.0))
			tw.tween_callback(g.queue_free)
	await recover(0.5)

func a_stance(_o: Dictionary) -> void:
	look()
	_stance = true
	_parried = false
	_rig.tint = Color(0.6, 0.85, 1.0, 0.35)
	_rig.charge = 0.6
	Fx.sound(host, "stance", false, -7.0)
	var guard := Fx.drawn(self, "orb", Fx.paint(Fx.WAVE, Fx.SHIELD, Color(0.6, 0.85, 1.0), true, 0.6), Vector3(5.5, 6.0, 5.5), Vector3.UP * 1.5)
	Fx.flash(host, muzzle(), Color(0.6, 0.85, 1.0), 4.0, 0.3)
	var left := 2.0
	while left > 0.0 and not _parried:
		left -= await tick
		if randf() < 0.15:
			Fx.rise(host, global_position, Color(0.6, 0.85, 1.0), 2.2, 1)
	guard.queue_free()
	_stance = false
	_rig.tint = _base_tint
	_rig.charge = 0.0
	if _parried:
		var way := look()
		var l := maxf(Fx.reach(self, global_position, way, dist() + 3.0, true) - radius, 2.0)
		lane(global_position, way, l + 1.5, 2.4, 0.5, {"live": 0.2, "damage": 1, "beam": 1.0, "look": "cut"})
		await wait(0.5)
		_rig.kick()
		await glide(global_position + way * l, 0.1)
	await recover(0.7)

func a_crescent(_o: Dictionary) -> void:
	for i in 3:
		await wind(0.45)
		var n := 3 if i == 2 else 1
		Fx.slash(host, global_position, look(), colour, 4.0, 1.1)
		fan(look(), n, 0.9, {"look": "wave", "wide": 1.8, "speed": 11.0, "pierce": true, "life": 2.5})
		await wait(0.2)
	await recover(0.4)

func a_leap(_o: Dictionary) -> void:
	await wind(0.4)
	var to: Vector3 = Fx.keep(host, mid(), player.global_position, 2.5)
	zone(to, aim, {"radius": 4.0, "warn": 0.9, "live": 0.2, "damage": 1, "owner_foe": self})
	collision_layer = 0
	Fx.dust(host, global_position, 2.5, 10, Fx.DUST, 1.5)
	Fx.shock(host, global_position, colour, 4.0, 0.3)
	await glide(to, 0.9, 7.0)
	collision_layer = 1
	_rig.kick()
	thump(0.35)
	wave(to, 13.0, 9.0, {"gaps": 4.0})
	await recover(0.8)

# --- Line Heap ---

func a_rivets(_o: Dictionary) -> void:
	await wind(0.55)
	sfx("foe-rivet", -8.0, 0.2)
	var n := 7 if phase == 2 else 5
	fan(look(), n, 1.1, {"look": "rivet", "radius": 0.35, "speed": 13.0, "life": 2.4})
	await wait(0.45)
	sfx("servo", -10.0, 0.2)
	fan(look(), n - 2, 0.7, {"look": "rivet", "radius": 0.32, "speed": 15.0, "life": 2.2})
	await recover(0.7)

func a_press(_o: Dictionary) -> void:
	for n in (2 if phase == 2 else 1):
		var way := look()
		var at := global_position + way * 3.4
		zone(at, way, {"radius": 2.6, "warn": 0.75, "live": 0.2, "damage": 1, "owner_foe": self})
		lane(at, way, 8.0, 1.4, 0.8, {"live": 0.35, "glow": 0.6})
		await wind(0.75, false)
		Fx.sound(host, "crusher-clang", false, -6.0, 0.2)
		thump(0.22)
		Fx.shock(host, at, colour, 3.2, 0.35)
		await wait(0.45)
	await recover(0.35)

func a_weld(_o: Dictionary) -> void:
	var way := look()
	lane(global_position, way, 12.0, 1.2, 0.7, {"harmless": true})
	await wind(0.7, true, 0.2)
	Fx.sound(host, "flame", false, -7.0, 0.15)
	Fx.sound(host, "beam", false, -9.0, 0.15)
	lane(global_position, aim, 12.0, 1.1, 0.0, {"live": 0.55, "glow": 0.85, "look": "beam"})
	Fx.cut(host, global_position + Vector3.UP * 2.0, global_position + aim * 12.0 + Vector3.UP * 0.4, colour, 1.4)
	await recover(0.7)

func a_chorus(_o: Dictionary) -> void:
	await wind(0.6)
	Fx.sound(host, "boss-wind", false, -8.0, 0.2)
	for i in 3:
		sfx("foe-rivet", -8.0, 0.15)
		ring(10, {"look": "rivet", "radius": 0.32, "speed": 9.0 + i, "life": 2.6}, i * 0.3)
		await wait(0.35)
	await recover(0.5)

func a_grab(_o: Dictionary) -> void:
	var way := look()
	var reach := minf(dist() + 2.5, 14.0)
	lane(global_position, way, reach, 1.6, 0.7, {"harmless": true})
	await wind(0.7, false)
	Fx.sound(host, "chain", false, -7.0)
	var claw := Node3D.new()
	add_child(claw)
	claw.rotation.y = Fx.yaw(way)
	Fx.bit(claw, "box", Vector3(1.1, 0.55, 0.7), Color("8e99a2"), Vector3.ZERO, false)
	Fx.bit(claw, "box", Vector3(1.16, 0.16, 0.76), colour)
	var cable := bar(colour, 0.12)
	var top := global_position + Vector3.UP * 3.2
	var gone := 0.0
	var caught := false
	while gone < reach:
		gone += 26.0 * (await tick)
		var p := global_position + way * gone
		claw.global_position = p + Vector3.UP
		stretch(cable, top, p + Vector3.UP)
		if Fx.flat(player.global_position - p).length() < 1.2 + Fx.bulk(player) and not Fx.guarded(player):
			caught = true
			break
	Fx.sound(host, "grab", false, -7.0)
	Fx.flash(host, claw.global_position, colour, 3.5, 0.2)
	if caught:
		var left := 0.65
		while left > 0.0 and dist() > radius + 1.0:
			left -= await tick
			var pull := -toward() * 13.0
			player.shove(Vector2(pull.x, pull.z))
			player.slow(0.0)
			claw.global_position = player.global_position + Vector3.UP * 1.4
			stretch(cable, top, claw.global_position)
		Fx.hurt(player, 1, toward(), self)
		throw(toward(), 900.0)
		thump(0.15)
	claw.queue_free()
	cable.queue_free()
	await recover(0.55)

func a_heap_stomp(_o: Dictionary) -> void:
	zone(global_position, aim, {"radius": 5.2, "warn": 0.8, "live": 0.15, "harmless": true, "follow": self})
	await wind(0.8, false)
	Fx.sound(host, "quake", false, -6.0, 0.15)
	thump(0.3)
	wave(global_position, 11.0, 8.0, {"gaps": 3.0})
	Fx.shock(host, global_position, colour, 5.5, 0.4)
	await recover(0.7)
