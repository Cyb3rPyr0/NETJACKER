extends Node3D
## Runs a challenge room. Its trigger stands in the middle until used, then sinks into the floor
## and three waves of enemies arrive one after another.

const Look := preload("res://scripts/render/env/env_challenge.gd")
const Props := preload("res://scripts/render/test_prop_models.gd")
const FoeData := preload("res://scripts/render/foes/foe_data.gd")
const Fx := preload("res://scripts/render/foes/foe_fx.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")

const WAVES := 3
## Extra enemy budget for each wave.
const EXTRA: Array[float] = [-1.0, 0.0, 1.5]
## Seconds the floor marks show before each wave lands.
const WARN := 1.3
const FIRST_WARN := 1.8
const HEALTH_CHANCE := 0.4
const SCRAP_CHANCE := 0.6
const REACH := 2.3

var host: Node3D
var biome := "forge"
var wave := 0
var running := false
var _look: Dictionary
var _colour := Color.WHITE
var _rng := RandomNumberGenerator.new()
var _holder: Node3D
var _lift: Node3D
var _act: Node3D
var _rest := Vector3.ZERO
var _body: StaticBody3D
var _ring: ShaderMaterial
var _hatch: Node3D
var _time := 0.0
var _used := -1.0
var _wait := -1.0
var _warn := WARN
var _coming: Array[String] = []
var _spots: Array[Vector3] = []
var _marks: Array[Node3D] = []
var _motes := 0.0

func setup(room: Node3D, floor_id: String, hatch: Node3D, seed_value: int) -> void:
	host = room
	biome = floor_id
	_hatch = hatch
	_look = Look.of(biome)
	_colour = _look.colour
	_rng.seed = seed_value + 303
	_holder = Node3D.new()
	add_child(_holder)
	_lift = Node3D.new()
	_holder.add_child(_lift)
	var stem := "%s-trigger" % ("sewer" if biome == "undercity" else biome)
	var model: Node3D
	if Props.Later.FLOORS.has(biome):
		model = Props.later(stem)
	else:
		model = preload("res://scripts/render/mesh_join.gd").scene("res://assets/models/props/%s.glb" % stem).instantiate() as Node3D
		Props.paint_kit(model, biome == "vault", biome == "forge")
	_lift.add_child(model)
	_act = model.find_child("act", true, false) as Node3D
	if _act != null:
		_rest = _act.position
	_body = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var post := CylinderShape3D.new()
	post.radius = 0.5
	post.height = 1.8
	shape.shape = post
	shape.position.y = 0.9
	_body.add_child(shape)
	add_child(_body)
	_ring = Fx.mark(self, 2, Vector2(1.5, 1.5), _colour).material_override
	_ring.set_shader_parameter("inner", 0.86)
	_ring.set_shader_parameter("fill", 1.0)

func verb() -> String:
	return _look.verb

func title() -> String:
	return _look.name

func prompt() -> String:
	return "%s\nSurvive %d waves of enemies to win an item." % [_look.use, WAVES]

func start() -> void:
	if running:
		return
	running = true
	_used = 0.0
	_ring.set_shader_parameter("fade", 0.0)
	Sfx.cue(host, _look.sound, -5.0, 0.5 if _look.act == "swing" else 1.0, 0.0)
	Sfx.later(host, 0.35, "challenge-start", -5.0)
	Fx.shock(host, global_position, _colour, 6.0, 0.6)
	Fx.flash(host, global_position + Vector3.UP * 1.4, _colour, 3.0, 0.3)
	Fx.jolt(host, 0.12)
	_hatch.call("lower", _lift, null, 0.7, true)
	_next(FIRST_WARN)

## Called while the room is locked and no enemy is left. True once the last wave is beaten.
func step(delta: float) -> bool:
	if _wait >= 0.0:
		_wait -= delta
		var t := clampf(1.0 - _wait / _warn, 0.0, 1.0)
		for m in _marks:
			((m.get_child(0) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("fill", t)
		if _wait < 0.0:
			_land()
		return false
	_drop_spoils()
	if wave >= WAVES:
		running = false
		Fx.column(host, global_position, _colour, 2.4, 8.0, 0.8)
		Fx.shock(host, global_position, _colour, 6.0, 0.7)
		Fx.rise(host, global_position, _colour, 2.0, 14)
		return true
	Fx.clear(get_tree())
	Sfx.cue(host, "bonus", -7.0)
	_next(WARN)
	return false

func _next(warn: float) -> void:
	wave += 1
	_warn = warn
	_wait = warn
	host.call("_flash", "FINAL WAVE" if wave == WAVES else "WAVE %d/%d" % [wave, WAVES])
	host.set("_prompt_left", warn + 0.4)
	if wave > 1:
		Sfx.later(host, 0.25, "miniboss-intro" if wave == WAVES else "fight-start", -7.0)
	_coming = FoeData.pick(biome, _rng, EXTRA[wave - 1] + FoeData.budget_extra(host.call("_depth")))
	_spots.clear()
	var taken: Array[Vector3] = []
	var pack := Vector3.INF
	for id in _coming:
		var at: Vector3
		if FoeData.FOES.get(id, {}).has("pack"):
			if pack == Vector3.INF:
				pack = host.call("_wave_spot", _rng, taken)
				_mark(pack, 1.6)
			at = pack + Vector3(_rng.randf_range(-0.8, 0.8), 0, _rng.randf_range(-0.8, 0.8))
		else:
			at = host.call("_wave_spot", _rng, taken)
			_mark(at, maxf(1.0, float(FoeData.FOES.get(id, {}).get("r", 0.6)) + 0.5))
		_spots.append(at)

func _mark(at: Vector3, r: float) -> void:
	var m := Node3D.new()
	add_child(m)
	m.global_position = at
	Fx.mark(m, 0, Vector2(r, r), _colour)
	_marks.append(m)

func _land() -> void:
	for m in _marks:
		Fx.column(host, m.global_position, _colour, 2.0, 6.0, 0.45)
		Fx.shock(host, m.global_position, _colour, 2.0, 0.4)
		Fx.rise(host, m.global_position, _colour, 1.0, 6)
		m.queue_free()
	_marks.clear()
	if is_instance_valid(_body):
		_body.queue_free()
	Sfx.cue(host, "summon", -6.0, 0.9)
	Sfx.cue(host, "warp", -9.0)
	host.call("_spawn_wave", _coming, _spots, wave == WAVES)

## Each beaten wave may leave health, scrap or both.
func _drop_spoils() -> void:
	var turn := wave * 2.1
	if Run.rng.randf() < HEALTH_CHANCE:
		host.call("_spawn_pickup", global_position + Fx.way(turn) * 2.6, "health", 2 if Run.rng.randf() < 0.25 else 1)
	if Run.rng.randf() < SCRAP_CHANCE:
		host.call("_spawn_pickup", global_position + Fx.way(turn + 0.6) * 2.8, "scrap", Run.rng.randi_range(2, 4))

func _process(delta: float) -> void:
	_time += delta
	_motes -= delta
	if _motes <= 0.0:
		_motes = 0.12
		for m in _marks:
			Fx.rise(host, m.global_position, _colour, 0.8, 1, 3.0)
		if not running:
			Fx.rise(host, global_position, _colour, 1.3, 1, 1.6)
	if not running and _used < 0.0:
		_ring.set_shader_parameter("fade", 0.55 + 0.35 * sin(_time * 3.0))
	if _used >= 0.0:
		_used += delta
		if _used > 1.2 and is_instance_valid(_body):
			_body.queue_free()
	if not is_instance_valid(_act):
		return
	var idle := _used < 0.0
	match str(_look.act):
		"pull":
			_act.rotation.x = 0.0 if idle else 1.3 * smoothstep(0.0, 0.3, _used)
		"press":
			_act.position.y = _rest.y + (0.012 * sin(_time * 4.0) if idle else -0.06 * smoothstep(0.0, 0.12, _used))
		"swing":
			_act.rotation.x = 0.03 * sin(_time * 1.5) if idle else 0.45 * sin(_used * 11.0) * exp(-_used * 1.8)
		"spin":
			var floats := biome != "undercity"
			if floats or not idle:
				_act.rotation.y += delta * (1.2 if idle else 12.0)
			if floats:
				_act.position.y = _rest.y + 0.04 * sin(_time * 2.5)
