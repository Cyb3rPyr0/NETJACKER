class_name AbilityController
extends Node
## Rechargeable main ability. The player ticks this from its own physics process so
## room-fade freezes (player physics off) also block ability input.
## Cybernetics change cooldown, radius and damage through AbilityController.apply_cybernetics.

signal ability_changed(progress: float, ready: bool, display_name: String)

const DEFAULT_ABILITY: AbilityData = preload("res://data/abilities/cyber_pulse.tres")

@export var ability: AbilityData = DEFAULT_ABILITY

var _player: Node2D
var _charge: float = 0.0
var _ready_to_fire: bool = true
var _cooldown_mult: float = 1.0
var _radius_mult: float = 1.0
var _damage_mult: float = 1.0
var _active: AbilityData


func _ready() -> void:
	_active = ability if ability != null else DEFAULT_ABILITY
	reset()


func bind(player: Node2D) -> void:
	_player = player
	reset()


## Restores a full charge. Called on player revive.
func reset() -> void:
	_charge = get_cooldown()
	_ready_to_fire = true
	emit_state()


func apply_cybernetics(cybernetics: Array) -> void:
	_cooldown_mult = 1.0
	_radius_mult = 1.0
	_damage_mult = 1.0
	_active = ability if ability != null else DEFAULT_ABILITY
	for item: Variant in cybernetics:
		var data: Object = item as Object
		if data == null:
			continue
		_cooldown_mult *= float(data.get("ability_cooldown_multiplier"))
		_radius_mult *= float(data.get("ability_radius_multiplier"))
		_damage_mult *= float(data.get("ability_damage_multiplier"))
		var override: Variant = data.get("ability_override")
		if override is AbilityData:
			_active = override as AbilityData
	_cooldown_mult = maxf(_cooldown_mult, 0.15)
	_radius_mult = maxf(_radius_mult, 0.25)
	_damage_mult = maxf(_damage_mult, 0.25)
	if _ready_to_fire:
		_charge = get_cooldown()
	else:
		_charge = minf(_charge, get_cooldown())
	emit_state()


func tick(delta: float) -> void:
	if _ready_to_fire:
		return
	_charge = minf(_charge + delta, get_cooldown())
	if _charge >= get_cooldown():
		_ready_to_fire = true
	emit_state()


func try_activate() -> bool:
	if _player == null or not _ready_to_fire:
		return false
	if _active == null:
		_active = DEFAULT_ABILITY
	var params: Dictionary = {
		"damage": get_damage(),
		"radius": get_radius(),
		"knockback": _active.knockback,
	}
	if _active.effect_scene != null:
		var effect: Node2D = _active.effect_scene.instantiate() as Node2D
		var world: Node = get_tree().current_scene
		if world == null:
			world = _player.get_parent()
		if effect != null and world != null:
			world.add_child(effect)
			effect.global_position = _player.global_position
			if effect.has_method("execute"):
				effect.call("execute", params)
			elif effect.has_method("queue_free"):
				effect.queue_free()
	_ready_to_fire = false
	_charge = 0.0
	emit_state()
	return true


func get_cooldown() -> float:
	var base: float = _active.cooldown if _active != null else DEFAULT_ABILITY.cooldown
	return maxf(base * _cooldown_mult, 0.2)


func get_radius() -> float:
	var base: float = _active.radius if _active != null else DEFAULT_ABILITY.radius
	return base * _radius_mult


func get_damage() -> float:
	var base: float = _active.damage if _active != null else DEFAULT_ABILITY.damage
	var attack_mult: float = 1.0
	if _player != null:
		var stats: Object = _player.get("stats") as Object
		if stats != null:
			attack_mult = float(stats.get("attack_multiplier"))
	return base * _damage_mult * attack_mult


func get_progress() -> float:
	if _ready_to_fire:
		return 1.0
	return clampf(_charge / get_cooldown(), 0.0, 1.0)


func is_ready() -> bool:
	return _ready_to_fire


func get_display_name() -> String:
	if _active != null:
		return _active.display_name
	return DEFAULT_ABILITY.display_name


func emit_state() -> void:
	ability_changed.emit(get_progress(), _ready_to_fire, get_display_name())
