extends RefCounted
## Finding and hitting targets for the wider arsenal.

const Fx := preload("res://scripts/render/foes/foe_fx.gd")
const Status := preload("res://scripts/render/weapons/foe_status.gd")
const Scale := preload("res://scripts/render/world_scale.gd")
const FLY := 0.7
## Low enough to meet short props.
const LOW := 0.3
const PARTY: Array[Color] = [Color(1.0, 0.3, 0.7), Color(1.0, 0.85, 0.2), Color(0.2, 0.85, 1.0), Color(0.5, 1.0, 0.3), Color(0.7, 0.4, 1.0)]

static func alive(n) -> bool:
	if not is_instance_valid(n) or not n is Node3D or n.is_queued_for_deletion() or not n.has_method("take_damage"):
		return false
	var hp = n.get("health")
	return (hp == null or float(hp) > 0.0) and n.get("hidden") != true

static func foes(from: Node) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n in from.get_tree().get_nodes_in_group("enemy"):
		if alive(n):
			out.append(n)
	return out

static func props(from: Node) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n in from.get_tree().get_nodes_in_group("breakable"):
		if alive(n):
			out.append(n)
	return out

static func size(n: Node) -> float:
	var r = n.get("radius")
	return float(r) if r != null else 0.55 + float(n.get_meta("reach", 0.0))

static func off(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(b.x - a.x, 0.0, b.z - a.z)

static func v2(d: Vector3) -> Vector2:
	return Vector2(d.x, d.z)

static func v3(d: Vector2) -> Vector3:
	return Vector3(d.x, 0.0, d.y)

static func up(at: Vector3, h := FLY) -> Vector3:
	return Vector3(at.x, h, at.z)

static func tough(n: Node) -> bool:
	return n.get("grand") == true or n.is_in_group("boss") or (n.get("d") is Dictionary and n.d.get("chief", false))

## Hurts a target. True when this hit killed it.
static func hit(n: Node3D, amount: float, d: Vector3, push := 0.0) -> bool:
	if not alive(n):
		return false
	n.call("take_damage", amount, v2(d).normalized(), push)
	if n.is_in_group("enemy"):
		preload("res://scripts/render/hit_feel.gd").struck(n.get_parent(), n, n.get_tree().get_first_node_in_group("player"), d, amount, push >= 80.0)
	if not is_instance_valid(n):
		return true
	var hp = n.get("health")
	return hp != null and float(hp) <= 0.0

static func shove(n: Node3D, d: Vector3, push: float) -> void:
	if alive(n) and n.has_method("knock"):
		n.call("knock", v2(d).normalized(), push)

static func gives(n: Node) -> bool:
	return n.has_method("give") and float(n.call("give")) > 0.0

static func status(n: Node) -> Node3D:
	return Status.of(n) if alive(n) else null

static func facing(n: Node3D) -> Vector3:
	var a = n.get("aim")
	if a is Vector3:
		return a
	var f = n.get("_face")
	return v3(f) if f is Vector2 else Vector3.ZERO

## The first wall, prop or enemy barrier along a line.
static func wall(from: Node3D, a: Vector3, b: Vector3, mask := 17) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(up(a, LOW), up(b, LOW), mask, Fx._bodies(from))
	return from.get_world_3d().direct_space_state.intersect_ray(q)

static func reach(from: Node3D, a: Vector3, d: Vector3, most: float, mask := 17) -> float:
	var w := wall(from, a, a + d * most, mask)
	return most if w.is_empty() else off(a, w.position).length()

## Everything along a line of half width `w`, nearest first.
static func along(list: Array[Node3D], a: Vector3, d: Vector3, length: float, w: float) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n in list:
		var o := off(a, n.global_position)
		var r := size(n)
		var t := o.dot(d)
		if t < -r or t > length + r:
			continue
		if (o - d * clampf(t, 0.0, length)).length() <= w + r:
			out.append(n)
	out.sort_custom(func(x, y): return off(a, x.global_position).dot(d) < off(a, y.global_position).dot(d))
	return out

static func near(list: Array[Node3D], a: Vector3, r: float) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n in list:
		if alive(n) and off(a, n.global_position).length() <= r + size(n):
			out.append(n)
	return out

## Everything within `r` and `half` radians of `d`.
static func cone(list: Array[Node3D], a: Vector3, d: Vector3, r: float, half: float) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n in list:
		var o := off(a, n.global_position)
		var s := size(n)
		var l := o.length()
		if l > r + s * 0.8:
			continue
		if l < s + 0.3 or half >= PI or d.angle_to(o) <= half + atan2(s, l) * 0.7:
			out.append(n)
	return out

static func nearest(list: Array[Node3D], a: Vector3, r: float, skip: Array = []) -> Node3D:
	var best: Node3D = null
	for n in list:
		if n in skip or not alive(n):
			continue
		var l := off(a, n.global_position).length() - size(n)
		if l < r:
			r = l
			best = n
	return best

## The enemy closest to the aim line.
static func aimed(list: Array[Node3D], a: Vector3, d: Vector3, r: float, half: float) -> Node3D:
	var best: Node3D = null
	var score := INF
	for n in cone(list, a, d, r, half):
		var o := off(a, n.global_position)
		var s := (d.angle_to(o) if o.length() > 0.1 else 0.0) * 6.0 + o.length() * 0.3
		if s < score:
			score = s
			best = n
	return best

static func blast(host: Node3D, from: Node3D, at: Vector3, r: float, amount: float, push: float, c := Color(1.0, 0.55, 0.15)) -> void:
	for n in near(foes(from), at, r):
		var o := off(at, n.global_position)
		var k := lerpf(1.0, 0.6, clampf((o.length() - size(n)) / r, 0.0, 1.0))
		hit(n, amount * k, o if o.length() > 0.05 else Vector3.FORWARD, push)
	for n in near(props(from), at, r):
		hit(n, amount, off(at, n.global_position))
	pop_shots(from, at, r, c)
	Fx.blast(host, up(at, 0.8), c, r * 1.9, 0.4)
	Fx.shock(host, at, c, r * 1.15, 0.4)
	Fx.scorch(host, at, c, r * 0.9)
	Fx.spray(host, up(at, 0.5), c, 14, 11.0)
	Fx.dust(host, at, r * 0.8, 7, Fx.SMOKE, 1.3)
	Fx.chunks(host, up(at, 0.4), Color(0.3, 0.28, 0.28), 6, 6.0, 0.25)
	Fx.Sfx.cue(host, "blast-small" if r < 3.0 else "explode", -5.0, 1.0 if r < 3.0 else 1.2, 0.08, 0.08)
	Fx.jolt(from, 0.06 + r * 0.025)

## Destroys enemy bullets near a point.
static func pop_shots(from: Node, at: Vector3, r: float, c: Color, d := Vector3.ZERO, half := PI) -> int:
	var n := 0
	for s in from.get_tree().get_nodes_in_group("enemy_shot"):
		if s.is_queued_for_deletion():
			continue
		var o := off(at, s.global_position)
		if o.length() > r or (half < PI and o.length() > 0.2 and d.angle_to(o) > half):
			continue
		pop(s, c)
		n += 1
	return n

static func pop(s: Node3D, c: Color) -> void:
	Fx.sparks(s.get_parent(), s.global_position, c, Vector3.UP)
	Fx.Sfx.cue(s.get_parent(), "shot-pop", -8.0, 1.0, 0.1)
	s.remove_from_group("enemy_shot")
	s.queue_free()

static func confetti(host: Node, at: Vector3, n: int, d := Vector3.ZERO, speed := 8.0) -> void:
	var p = Fx.Bits.pool(host)
	for i in Fx.Bits.count(n):
		var v := (Fx.way(randf() * TAU) * (0.35 if d != Vector3.ZERO else 1.0) + d).normalized() * speed * randf_range(0.5, 1.3) + Vector3.UP * randf_range(1.0, 6.0)
		p.emit(Fx.Bits.CHUNK, at, v, randf_range(0.6, 1.1), randf_range(0.12, 0.22), PARTY[i % PARTY.size()], 7.0, 2.5)
