extends Node3D
## A short-lived drawn effect. Plays its shader from start to end, then frees itself.

var life := 0.4
var delay := 0.0
var grow := Vector2.ONE
var fade := false
var _age := 0.0
var _paint: ShaderMaterial
var _mesh: MeshInstance3D
var _base := Vector3.ONE

func setup(m: MeshInstance3D, t: float) -> void:
	_mesh = m
	_paint = m.material_override
	_base = m.scale
	life = t
	_mesh.visible = delay <= 0.0

func _process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		return
	_mesh.visible = true
	_age += delta
	var t := _age / life
	if t >= 1.0:
		queue_free()
		return
	if _paint != null:
		_paint.set_shader_parameter("age", t)
		if fade:
			_paint.set_shader_parameter("power", 1.0 - t)
			if _paint.shader != null and str(_paint.shader.resource_path).contains("combat_"):
				_paint.set_shader_parameter("fade", 1.0 - t)
	if grow != Vector2.ONE:
		_mesh.scale = _base * lerpf(grow.x, grow.y, 1.0 - (1.0 - t) * (1.0 - t))
