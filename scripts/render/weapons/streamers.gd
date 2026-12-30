extends Node3D
## Party streamers that burst out of an enemy finished by the confetti cannon.

const K := preload("res://scripts/render/weapons/arsenal_kit.gd")
const Fx := K.Fx
const LIFE := 1.6
const LINKS := 7

var _age := 0.0
var _strips: Array = []

static func burst(host: Node, at: Vector3) -> void:
	var s = load("res://scripts/render/weapons/streamers.gd").new()
	s.add_to_group(Fx.LEFTOVER)
	host.add_child(s)
	s.global_position = K.up(at, 0.0)
	K.confetti(host, K.up(at, 1.0), 40, Vector3.ZERO, 9.0)
	Fx.flash(host, K.up(at, 1.0), K.PARTY[0], 3.5, 0.25)
	Fx.shock(host, at, K.PARTY[1], 2.5, 0.35)
	Fx.Sfx.cue(host, "party-pop", -3.0, 1.2, 0.1, 0.1)
	Fx.Sfx.cue(host, "bonus", -10.0, 1.3, 0.1, 0.3)

func _ready() -> void:
	var n := 8 if Fx.Bits.Graphics.full_effects else 5
	for i in n:
		var c: Color = K.PARTY[i % K.PARTY.size()]
		var links: Array[MeshInstance3D] = []
		var path: Array[Vector3] = []
		for j in LINKS:
			links.append(Fx.bit(self, "box", Vector3(0.14, 0.03, 0.4), c, Vector3.UP))
			path.append(Vector3.UP)
		path.append(Vector3.UP)
		_strips.append({"links": links, "path": path, "v": Fx.way(i * TAU / n + randf() * 0.5) * randf_range(4.0, 7.0) + Vector3.UP * randf_range(6.0, 10.0), "phase": randf() * TAU})

func _process(delta: float) -> void:
	_age += delta
	if _age > LIFE:
		queue_free()
		return
	var fade := clampf((LIFE - _age) / 0.4, 0.01, 1.0)
	for s: Dictionary in _strips:
		var v: Vector3 = s.v
		v = v * exp(-2.2 * delta) + Vector3.DOWN * 9.0 * delta
		s.v = v
		var path: Array[Vector3] = s.path
		var wobble := Vector3(sin(_age * 14.0 + s.phase), 0.0, cos(_age * 11.0 + s.phase)) * 2.5
		path[0] += (v + wobble) * delta
		path[0].y = maxf(path[0].y, 0.06)
		for j in LINKS:
			var d := path[j + 1] - path[j]
			if d.length() > 0.3:
				path[j + 1] = path[j] + d.normalized() * 0.3
			path[j + 1].y = maxf(path[j + 1].y - 2.0 * delta, 0.06)
			d = path[j + 1] - path[j]
			var link: MeshInstance3D = s.links[j]
			if d.length() < 0.01:
				link.visible = false
				continue
			link.visible = true
			var b := Basis.looking_at(d, Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT)
			b = b * Basis(Vector3.BACK, _age * 8.0 + j * 0.7)
			link.transform = Transform3D(b.scaled_local(Vector3(0.16 * fade, 0.03, d.length() + 0.05)), (path[j] + path[j + 1]) * 0.5)
