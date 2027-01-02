extends CharacterBody3D
## Test-room player. Dodge and health match the 2D player. Walk speed is 270.
## Drawing and clips live in test_player_body.gd.

signal dodge_charges_changed(charges: int)
signal dodge_refresh_changed(progress: float, charges: int, max_charges: int)
signal health_changed(health: int, max_health: int)
signal died
signal ability_changed(progress: float, ready: bool)
signal shield_changed(active: bool)

const Scale := preload("res://scripts/render/world_scale.gd")
const BASE_SPEED: float = 270.0
const ACCELERATION: float = 2200.0
const FRICTION: float = 2600.0
const DODGE_DURATION: float = 0.2
const DODGE_SPEED: float = 620.0
const MAX_HEALTH: int = 6
const DODGE_COUNT: int = 1
const DODGE_REFRESH: float = 3.0
const OIL_SLOW: float = 0.5
const PULSE_COOLDOWN: float = 6.0
const PULSE_DAMAGE: float = 2.0
const PULSE_RADIUS: float = 100.0
const PULSE_KNOCKBACK: float = 160.0
const PulseScript := preload("res://scripts/render/test_pulse.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const FloorGlow := preload("res://scripts/render/test_floor_glow.gd")
const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const PartRules := preload("res://scripts/render/robot/part_rules.gd")
const PartFx := preload("res://scripts/render/robot/part_fx.gd")
const Weapon := preload("res://scripts/render/test_weapon.gd")
const KNOCKBACK_SPEED: float = 280.0
const KNOCKBACK_DECAY: float = 1400.0
const HIT_INVULNERABLE_TIME: float = 1.0
## Slowest pace, in m/s, at which a doorway draws the player out.
const GUIDE_PACE: float = 3.0
const HIT_FLASH_TIME: float = 2.0 / 60.0
const GHOST_TINT: Color = Color(0.55, 0.85, 1.45)
const HitFeel := preload("res://scripts/render/hit_feel.gd")
## How much larger the body is drawn while it has extra bulk.
const BULK_SIZE: float = 1.25

var aim_direction: Vector2 = Vector2.RIGHT
## Aim set by the touch controls. Zero leaves the aim to the cursor.
var touch_aim: Vector2 = Vector2.ZERO
## True while the right stick owns aim, including after it is released until the mouse moves.
var _pad_aiming: bool = false
var _mouse_seen: Vector2 = Vector2.INF
var health: int = MAX_HEALTH
var max_health: int = MAX_HEALTH
var gun_damage_mult: float = 1.0
var homing_shots: bool = false
var pierce_shots: bool = false
var shop_discount: float = 0.0
var shielded: bool = false
var kill_heal_every: int = 0
## Effects of every installed robot part.
var parts: Dictionary = {}
var melee_mult: float = 1.0
var spread_mult: float = 1.0
var magnet_reach: float = 0.0
## Extra metres out to which enemy attacks reach the body.
var bulk: float = 0.0
var _part_fx: PartFx
var _kill_heal_count: int = 0
var _dodge_hits: Dictionary = {}
var fire_interval_mult: float = 1.0
var magazine_delta: int = 0
var _speed_mult: float = 1.0
## Slowing from a heavy weapon in use, and a brief burst of speed from a snack.
var weapon_pace: float = 1.0
var _inflatable_spent := false
var _umbrella_spent := false
var _hazard_spent := false
var _trauma_spent := false
var _quickdraw := false
var _antenna_speed := 1.0
var _antenna_damage := 1.0
var _antenna_fire := 1.0
var _reverse_left := 0.0
var _room_ids: Dictionary = {}
var _rush: float = 1.0
var _rush_left: float = 0.0
var _dodge_refresh_mult: float = 1.0
var _pulse_chip_mult: float = 1.0
var _chain_pulse: bool = false
var _burst_form: String = ""
var _duration_mult: float = 1.0
var _burst_safe_left: float = 0.0
var dodge_charges: int = DODGE_COUNT
var dodge_max: int = DODGE_COUNT
var invulnerable: bool = false
var hit_invulnerable: bool = false
var dead: bool = false
## Seconds left of a heavy-hit freeze. Sparks and the camera keep moving.
var hitch: float = 0.0
## Nothing hurts in the lounge.
var safe: bool = false
var ability_ready: bool = true

var _oil_count: int = 0
var _slow: float = 1.0
var _slow_left: float = 0.0
var _shove: Vector2 = Vector2.ZERO
## One frame of steering into an open doorway, in m/s: the way out and the pull toward its middle.
var _guide_out: Vector2 = Vector2.ZERO
var _guide_pull: Vector2 = Vector2.ZERO
var _ability_charge: float = PULSE_COOLDOWN
var _cooldown_mult: float = 1.0
var _radius_mult: float = 1.0
var _damage_mult: float = 1.0
## Ability multipliers from cybernetics alone, so a replaced body part can be taken back off.
var _cyber_cooldown: float = 1.0
var _cyber_radius: float = 1.0
var _cyber_damage: float = 1.0
## Body parts that have already given their heart or shield this run.
var _part_gifts: Dictionary = {}

var _move_velocity: Vector2 = Vector2.ZERO
var _knockback: Vector2 = Vector2.ZERO
var _hit_invuln_left: float = 0.0
var _hit_flash_left: float = 0.0
var _hit_flash_until: int = -1
var _dodge_time_left: float = 0.0
var _dodge_direction: Vector2 = Vector2.ZERO
var _stride: float = 0.0
var _beat: float = 0.0
var _refresh_progress: float = 0.0
var _camera: Camera3D

@onready var _body: Node3D = $Body
var _floor_glow: Node3D
var _fire_left: float = 0.0
const FIRE_TIME: float = 0.12
## A touch aim has a direction only, so it points this many metres ahead.
const TOUCH_AIM_REACH: float = 8.0

func _ready() -> void:
	add_to_group("player")
	# Everything happens on one flat plane. Resting on the floor's collider could snag the body for good.
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var ground := get_parent().get_node_or_null("Floor") as PhysicsBody3D
	if ground != null:
		add_collision_exception_with(ground)
	_floor_glow = FloorGlow.new()
	add_child(_floor_glow)
	_part_fx = PartFx.new()
	add_child(_part_fx)
	_part_fx.set_effects(parts)
	_camera = get_viewport().get_camera_3d()
	var weapon: Node = get_node_or_null("Weapon")
	if weapon != null:
		weapon.shot_fired.connect(_on_shot_fired)
	health_changed.emit(health, max_health)
	dodge_charges_changed.emit(dodge_charges)

func _physics_process(delta: float) -> void:
	if dead:
		velocity = Vector3.ZERO
		_body.animate(delta, Vector2.ZERO, false)
		return
	if hitch > 0.0:
		hitch = maxf(hitch - delta, 0.0)
		if hit_invulnerable:
			_hit_invuln_left -= delta
			if _hit_invuln_left <= 0.0:
				hit_invulnerable = false
		if _hit_flash_until >= 0:
			var on := Engine.get_process_frames() <= _hit_flash_until
			_body.set_flash(on)
			if not on:
				_hit_flash_until = -1
				_hit_flash_left = 0.0
				_paint_body(GHOST_TINT if _burst_safe_left > 0.0 else Color.WHITE)
		_slide_knockback(delta)
		return
	_update_dodge_refresh(delta)
	_update_ability(delta)
	_update_aim()
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if Input.is_action_just_pressed("dodge"):
		_try_dodge(input_dir)
	if Input.is_action_just_pressed("ability"):
		_try_pulse()
	if _burst_safe_left > 0.0:
		_burst_safe_left -= delta
		if _burst_safe_left <= 0.0 and _hit_flash_until < 0:
			_paint_body(Color.WHITE)

	if hit_invulnerable:
		_hit_invuln_left -= delta
		if _hit_invuln_left <= 0.0:
			hit_invulnerable = false
	if _hit_flash_until >= 0:
		var on := Engine.get_process_frames() <= _hit_flash_until
		_body.set_flash(on)
		if not on:
			_hit_flash_until = -1
			_hit_flash_left = 0.0
			_paint_body(GHOST_TINT if _burst_safe_left > 0.0 else Color.WHITE)
	elif _burst_safe_left > 0.0:
		_paint_body(GHOST_TINT)
	_fire_left = maxf(_fire_left - delta, 0.0)
	_rush_left -= delta
	if _rush_left <= 0.0:
		_rush = 1.0
	_slow_left -= delta
	if _slow_left <= 0.0:
		_slow = 1.0

	if invulnerable:
		_dodge_time_left -= delta
		_move_velocity = _dodge_direction * DODGE_SPEED * float(parts.get("glide", 1.0))
		_trail_step()
		_knockback = Vector2.ZERO
		_dodge_strike()
		if _dodge_time_left <= 0.0:
			invulnerable = false
			if parts.has("shockwave"):
				_part_fx.quake(get_parent(), float(parts.shockwave))
			if parts.has("tap"):
				_part_fx.quake(get_parent(), float(parts.tap))
			if parts.has("reverse"):
				_reverse_left = 0.7
			if parts.has("quickdraw"):
				_quickdraw = true
	else:
		if parts.has("brace"):
			weapon_pace = 1.0
		var pace_mult: float = _speed_mult * _antenna_speed * (1.18 if _reverse_left > 0.0 else 1.0)
		var target: Vector2 = input_dir * BASE_SPEED * pace_mult * weapon_pace * _rush * minf(_oil_multiplier(), _slow)
		var rate: float = ACCELERATION if input_dir != Vector2.ZERO else (FRICTION * (1.8 if parts.has("cleats") else 1.0))
		if parts.has("crab") and input_dir != Vector2.ZERO:
			_move_velocity = target
		_reverse_left = maxf(_reverse_left - delta, 0.0)
		_move_velocity = _move_velocity.move_toward(target, rate * delta)

	_knockback = _knockback.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)
	var drift: Vector2 = Vector2.ZERO if invulnerable else _shove * Scale.PIXELS_PER_METRE
	_shove = Vector2.ZERO
	var pushed: Vector2 = _move_velocity + _knockback + drift
	var walk: Vector2 = pushed / Scale.PIXELS_PER_METRE
	if _guide_out != Vector2.ZERO:
		# Inside a doorway's pull, the sideways part of a diagonal push gives way to the pull.
		walk = _guide_out * maxf(walk.dot(_guide_out), GUIDE_PACE) + _guide_pull
	velocity = Vector3(walk.x, 0.0, walk.y)
	move_and_slide()
	global_position.y = 0.0
	if _guide_out == Vector2.ZERO:
		_move_velocity = Vector2(velocity.x, velocity.z) * Scale.PIXELS_PER_METRE - _knockback - drift
	_guide_out = Vector2.ZERO

	_update_body(delta)

func _slide_knockback(delta: float) -> void:
	_knockback = _knockback.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)
	var walk: Vector2 = _knockback / Scale.PIXELS_PER_METRE
	velocity = Vector3(walk.x, 0.0, walk.y)
	move_and_slide()
	global_position.y = 0.0

func _update_body(delta: float) -> void:
	var moved: Vector3 = get_real_velocity()
	var travel: Vector2 = Vector2(moved.x, moved.z) - _knockback / Scale.PIXELS_PER_METRE
	if _fire_left > 0.0 and travel.length() < 0.1:
		_body.face(aim_direction)
	_body.track_aim(aim_direction)
	_body.animate(delta, travel, invulnerable)
	if not invulnerable and travel.length() > 1.0:
		_stride += travel.length() * delta
		if _stride > 1.7:
			_stride = 0.0
			Sfx.cue(self, "squelch" if _oil_count > 0 else "step", -10.0 if _oil_count > 0 else -9.0, 1.0, 0.12)
	if health <= 2 and health > 0:
		_beat -= delta
		if _beat <= 0.0:
			_beat = 1.4
			if get_tree().get_first_node_in_group("enemy") != null:
				Sfx.cue(self, "low-health", -8.0, 1.0, 0.0)
	_floor_glow.rotation.y = _body.rotation.y

func repaint() -> void:
	_body.repaint()
	_floor_glow.repaint()

func hold_weapon(weapon_id: String) -> void:
	if _body == null:
		return
	_body.equip(weapon_id)

## Raises the weapon toward `aim` and returns the barrel tip in the world.
func aim_weapon(aim: Vector2) -> Vector3:
	return _body.aim_weapon(aim)

func swing_weapon(aim: Vector2) -> float:
	return _body.swing_weapon(aim)

## Extra half hearts on each enemy hit, set by the floor. Fractions carry over to the next hit.
var foe_extra: float = 0.0
var _foe_owed: float = 0.0

func foe_hit(amount: int) -> int:
	if foe_extra <= 0.0 or dead or safe or invulnerable or hit_invulnerable or burst_safe() or shielded or amount <= 0:
		return amount
	_foe_owed += foe_extra
	var more: int = floori(_foe_owed)
	_foe_owed -= more
	return amount + more

func burst_safe() -> bool:
	return _burst_safe_left > 0.0

## Brief hurt pause. Physics stays on so knockback can move the body.
func hurt_pause(time: float) -> void:
	hitch = maxf(hitch, time)

func take_damage(amount: int, from_direction: Vector2 = Vector2.ZERO, _knockback_strength: float = 0.0, shooter: Node = null) -> void:
	if dead or safe or invulnerable or hit_invulnerable or burst_safe() or amount <= 0:
		return
	amount = PartRules.guard_hit(self, amount, shooter)
	if amount < 0:
		hit_invulnerable = true
		_hit_invuln_left = 0.35
		Sfx.cue(self, "shield-break", -6.0)
		return
	if amount <= 0:
		return
	if shielded:
		shielded = false
		shield_changed.emit(false)
		hit_invulnerable = true
		_hit_invuln_left = 0.4
		Sfx.cue(self, "shield-break", -3.0)
		return
	Run.stats.add("damage", mini(amount, health))
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	if health <= 0:
		dead = true
		invulnerable = true
		_body.set_flash(false)
		_paint_body(Color.WHITE)
		_body.die()
		Sfx.play(self, Sfx.DEATH, "DeathSfx")
		died.emit()
		return
	if from_direction != Vector2.ZERO and not parts.has("steady"):
		_knockback = from_direction.normalized() * KNOCKBACK_SPEED * PartRules.knock_scale(self)
	hit_invulnerable = true
	_hit_invuln_left = HIT_INVULNERABLE_TIME + float(parts.get("grace", 0.0))
	_hit_flash_left = HIT_FLASH_TIME
	_hit_flash_until = Engine.get_process_frames() + 1
	_body.set_flash(true)
	Sfx.cue(self, "hurt", -2.0)
	_beat = 0.8
	HitFeel.player_hurt(self, from_direction, amount, shooter)

func end_hit_flash() -> void:
	_hit_flash_until = -1
	_hit_flash_left = 0.0
	if _body != null:
		_body.set_flash(false)
		_paint_body(GHOST_TINT if _burst_safe_left > 0.0 else Color.WHITE)

func _on_shot_fired() -> void:
	Run.stats.add("shots")
	_fire_left = FIRE_TIME

func _paint_body(color: Color) -> void:
	_body.set_tint(color)

func _update_aim() -> void:
	var stick: Vector2 = pad_aim()
	if touch_aim == Vector2.ZERO and stick != Vector2.ZERO:
		_pad_aiming = true
		_mouse_seen = get_viewport().get_mouse_position()
		aim_direction = stick.normalized()
		return
	if touch_aim == Vector2.ZERO and _pad_holds_aim():
		return
	var flat: Vector2 = cursor_offset(Weapon.FLIGHT_HEIGHT)
	if flat.length() > 0.05:
		aim_direction = flat.normalized()

## Right-stick aim, or zero inside the deadzone.
func pad_aim() -> Vector2:
	return Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")

## Mouse, R2, or a deflected right stick. Stick fire does not need R2.
func wants_fire() -> bool:
	return Input.is_action_pressed("shoot") or pad_aim() != Vector2.ZERO

## Keep the last stick aim until the mouse moves.
func _pad_holds_aim() -> bool:
	var mouse: Vector2 = get_viewport().get_mouse_position()
	if not _pad_aiming:
		_mouse_seen = mouse
		return false
	if _mouse_seen != Vector2.INF and mouse.distance_squared_to(_mouse_seen) > 4.0:
		_pad_aiming = false
		_mouse_seen = mouse
		return false
	_mouse_seen = mouse
	return true

## Where the cursor points at `height` above the floor, measured from the player. Zero when it points nowhere.
func cursor_offset(height: float) -> Vector2:
	if touch_aim != Vector2.ZERO:
		return touch_aim * TOUCH_AIM_REACH
	if _pad_aiming:
		return aim_direction * TOUCH_AIM_REACH
	if _camera == null:
		_camera = get_viewport().get_camera_3d()
	if _camera == null:
		return Vector2.ZERO
	var mouse: Vector2 = get_viewport().get_mouse_position()
	var origin: Vector3 = _camera.project_ray_origin(mouse)
	var ray: Vector3 = _camera.project_ray_normal(mouse)
	if absf(ray.y) < 0.0001:
		return Vector2.ZERO
	var distance: float = (global_position.y + height - origin.y) / ray.y
	if distance <= 0.0:
		return Vector2.ZERO
	var point: Vector3 = origin + ray * distance
	return Vector2(point.x - global_position.x, point.z - global_position.z)

func _dodge_strike() -> void:
	for node in get_tree().get_nodes_in_group("enemy"):
		var body := node as Node3D
		if body == null or _dodge_hits.has(body):
			continue
		var dist: float = Vector2(body.global_position.x - global_position.x, body.global_position.z - global_position.z).length()
		if dist > 1.15 + float(body.get_meta("reach", 0.0)) or not body.has_method("take_damage"):
			continue
		_dodge_hits[body] = true
		Sfx.cue(self, "ram", -8.0, 1.0, 0.1, 0.1)
		body.call("take_damage", 1.0 + float(parts.get("ram", 0.0)), _dodge_direction, 40.0)


func _try_dodge(input_dir: Vector2) -> void:
	if invulnerable or dodge_charges <= 0:
		if not invulnerable:
			Sfx.cue(self, "not-ready", -10.0, 1.0, 0.0, 0.4)
		return
	_dodge_hits.clear()
	_dodge_direction = input_dir if input_dir != Vector2.ZERO else aim_direction
	if _dodge_direction == Vector2.ZERO:
		return
	_dodge_direction = _dodge_direction.normalized()
	_dodge_time_left = DODGE_DURATION
	Run.stats.add("dodges")
	invulnerable = true
	_body.start_dash(_dodge_direction)
	Sfx.cue(self, "dodge", -6.0)
	dodge_charges -= 1
	_refresh_progress = 0.0
	dodge_charges_changed.emit(dodge_charges)
	dodge_refresh_changed.emit(_refresh_progress, dodge_charges, dodge_max)

func _update_dodge_refresh(delta: float) -> void:
	if dodge_charges >= dodge_max:
		_refresh_progress = 0.0
		return
	_refresh_progress = minf(_refresh_progress + delta / (DODGE_REFRESH * _dodge_refresh_mult), 1.0)
	if _refresh_progress >= 1.0:
		dodge_charges += 1
		Sfx.cue(self, "dodge-ready", -8.0, 1.0, 0.0)
		_refresh_progress = 0.0
		dodge_charges_changed.emit(dodge_charges)
	dodge_refresh_changed.emit(_refresh_progress, dodge_charges, dodge_max)

func can_heal() -> bool:
	return not dead and health < max_health

func heal(amount: int) -> void:
	if dead or amount <= 0:
		return
	health = mini(health + amount, max_health)
	Sfx.cue(self, "heal", -5.0, 1.0, 0.02, 0.2)
	health_changed.emit(health, max_health)

func revive() -> void:
	max_health = MAX_HEALTH
	health = max_health
	gun_damage_mult = 1.0
	homing_shots = false
	pierce_shots = false
	shop_discount = 0.0
	shielded = false
	kill_heal_every = 0
	_kill_heal_count = 0
	_dodge_hits.clear()
	fire_interval_mult = 1.0
	magazine_delta = 0
	_speed_mult = 1.0
	_dodge_refresh_mult = 1.0
	_pulse_chip_mult = 1.0
	_chain_pulse = false
	_burst_form = ""
	_duration_mult = 1.0
	_burst_safe_left = 0.0
	dead = false
	_inflatable_spent = false
	_trauma_spent = false
	_hazard_spent = false
	_umbrella_spent = false
	_quickdraw = false
	_antenna_speed = 1.0
	_antenna_damage = 1.0
	_antenna_fire = 1.0
	invulnerable = false
	hit_invulnerable = false
	_hit_invuln_left = 0.0
	_hit_flash_left = 0.0
	_hit_flash_until = -1
	_body.set_flash(false)
	_knockback = Vector2.ZERO
	_move_velocity = Vector2.ZERO
	_dodge_time_left = 0.0
	_refresh_progress = 0.0
	_oil_count = 0
	_slow = 1.0
	_rush = 1.0
	_rush_left = 0.0
	_shove = Vector2.ZERO
	dodge_max = DODGE_COUNT
	dodge_charges = dodge_max
	_body.reset()
	parts = {}
	_read_parts()
	for slot in Parts.SLOTS:
		_body.fit_part(slot, "")
	_cooldown_mult = 1.0
	_radius_mult = 1.0
	_damage_mult = 1.0
	_cyber_cooldown = 1.0
	_cyber_radius = 1.0
	_cyber_damage = 1.0
	_part_gifts = {}
	ability_ready = true
	_ability_charge = PULSE_COOLDOWN
	_paint_body(Color.WHITE)
	health_changed.emit(health, max_health)
	shield_changed.emit(false)
	dodge_charges_changed.emit(dodge_charges)
	ability_changed.emit(1.0, true)

## Enemy effects: a brief slow, a steady push for one frame in m/s, and a hard throw in px/s.
func slow(mult: float, time: float = 0.15) -> void:
	if parts.has("steady"):
		return
	if time > 0.5 and _slow_left <= 0.0:
		Sfx.cue(self, "slowed", -8.0, 1.0, 0.05, 1.0)
	_slow = minf(_slow, mult) if _slow_left > 0.0 else mult
	_slow_left = maxf(_slow_left, time)

func rush(mult: float, time: float) -> void:
	Sfx.cue(self, "speed-up", -8.0, 1.0, 0.03, 0.5)
	_rush = mult
	_rush_left = time

## Steers the next step out through a doorway, in m/s.
func guide(out: Vector2, pull: Vector2) -> void:
	_guide_out = out
	_guide_pull = pull

func shove(push: Vector2) -> void:
	if parts.has("steady"):
		return
	_shove = (_shove + push).limit_length(12.0)

func fling(push: Vector2) -> void:
	if parts.has("steady"):
		return
	_knockback = push
	Sfx.cue(self, "flung", -6.0, 1.0, 0.05, 0.3)

func add_oil() -> void:
	_oil_count += 1
	Sfx.cue(self, "squelch", -6.0, 0.9, 0.1, 0.3)

func remove_oil() -> void:
	_oil_count = maxi(_oil_count - 1, 0)

func equip_chip(data: Resource) -> void:
	if data == null or Run.has_chip(str(data.get("id"))):
		return
	var slot: String = str(data.get("part_slot"))
	if slot != "":
		for owned: Resource in Run.chips.duplicate():
			if owned != null and str(owned.get("part_slot")) == slot:
				Run.drop_chip(owned)
	Run.add_chip(data)
	_rebuild_chips()
	if slot != "":
		Sfx.cue(self, "install", -6.0)
		var effects: Dictionary = Parts.info(slot, str(data.get("id"))).get("effects", {})
		var gift: String = str(data.get("id"))
		if effects.has("heart") and not _part_gifts.has(gift):
			_part_gifts[gift] = true
			add_heart_container()
		if effects.has("half_heart") and not _part_gifts.has(gift):
			_part_gifts[gift] = true
			add_half_heart()
		if effects.has("floor_shield"):
			grant_shield()
	var weapon: Node = get_node_or_null("Weapon")
	if weapon != null and weapon.has_method("refresh_ammo_cap"):
		weapon.call("refresh_ammo_cap")


## Chip bonuses come only from the chips still held. One body mod per slot.
func _rebuild_chips() -> void:
	_speed_mult = 1.0
	_dodge_refresh_mult = 1.0
	gun_damage_mult = 1.0
	fire_interval_mult = 1.0
	homing_shots = false
	pierce_shots = false
	shop_discount = 0.0
	magazine_delta = 0
	_pulse_chip_mult = 1.0
	kill_heal_every = 0
	var bonus := 0
	parts = {}
	var pulse := 1.0
	for chip: Resource in Run.chips:
		if chip == null:
			continue
		_speed_mult *= float(chip.get("speed_multiplier"))
		_dodge_refresh_mult *= float(chip.get("dodge_refresh_multiplier"))
		gun_damage_mult *= float(chip.get("gun_damage_multiplier"))
		fire_interval_mult *= float(chip.get("fire_interval_multiplier"))
		homing_shots = homing_shots or bool(chip.get("homing"))
		pierce_shots = pierce_shots or bool(chip.get("pierce"))
		shop_discount = maxf(shop_discount, float(chip.get("shop_discount")))
		bonus += int(chip.get("dodge_bonus"))
		magazine_delta += int(chip.get("magazine_delta"))
		_pulse_chip_mult *= float(chip.get("pulse_cooldown_multiplier"))
		var heal_every: int = int(chip.get("kill_heal_every"))
		if heal_every > 0:
			kill_heal_every = heal_every if kill_heal_every <= 0 else mini(kill_heal_every, heal_every)
		var slot: String = str(chip.get("part_slot"))
		if slot == "":
			continue
		var effects: Dictionary = Parts.info(slot, str(chip.get("id"))).get("effects", {})
		for key: String in effects:
			if key in ["spread", "range", "reload", "melee", "glide", "reach", "melee_reach", "melee_knock", "speaker", "pulse"]:
				parts[key] = float(parts.get(key, 1.0)) * float(effects[key])
			elif key in ["ram", "shove_hit", "grace"]:
				parts[key] = float(parts.get(key, 0.0)) + float(effects[key])
			else:
				parts[key] = effects[key]
		pulse *= float(effects.get("pulse", 1.0))
	var grown: int = DODGE_COUNT + bonus
	if grown > dodge_max:
		dodge_charges += grown - dodge_max
	dodge_max = grown
	dodge_charges = mini(dodge_charges, dodge_max)
	dodge_charges_changed.emit(dodge_charges)
	_damage_mult = maxf(_cyber_damage * pulse, 0.25)
	_radius_mult = _cyber_radius * float(parts.get("reach", 1.0))
	fire_interval_mult *= _antenna_fire
	_read_parts()
	var worn: Dictionary = Parts.worn(Run.chips)
	for slot: String in Parts.SLOTS:
		_body.fit_part(slot, str(worn.get(slot, "")))


func _read_parts() -> void:
	melee_mult = float(parts.get("melee", 1.0))
	spread_mult = float(parts.get("spread", 1.0))
	magnet_reach = float(parts.get("magnet", 0.0))
	bulk = float(parts.get("bulk", 0.0))
	_body.scale = Vector3.ONE * (BULK_SIZE if bulk > 0.0 else 1.0)
	_part_fx.set_effects(parts)

## Called on arriving at each later floor.
func next_floor() -> void:
	reset_floor_parts()
	if parts.has("floor_shield"):
		grant_shield()

func add_heart_container() -> bool:
	return _add_heart(2)


func add_half_heart() -> bool:
	if not can_add_heart():
		return false
	max_health += 1
	health = mini(health + 1, max_health)
	Sfx.cue(self, "heart-up", -4.0, 1.0, 0.0, 0.3)
	health_changed.emit(health, max_health)
	return true


## Called when the player walks into a room.
func enter_part_room(fresh: bool) -> void:
	_hazard_spent = false
	_umbrella_spent = false
	_antenna_speed = 1.0
	_antenna_damage = 1.0
	_antenna_fire = 1.0
	if parts.has("antenna"):
		match Run.rng.randi_range(0, 2):
			0:
				_antenna_speed = 1.08
			1:
				_antenna_damage = 1.08
			_:
				_antenna_fire = 0.92
		_rebuild_chips()
	if fresh and parts.has("crown"):
		var room: Node = get_parent()
		if room != null and room.has_method("_spawn_pickup"):
			room.call("_spawn_pickup", global_position, "scrap", 1)
		else:
			Run.scrap += 1


func reset_floor_parts() -> void:
	_trauma_spent = false


func _trail_step() -> void:
	if not parts.has("ember") and not parts.has("ice"):
		return
	for node in get_tree().get_nodes_in_group("enemy"):
		var body := node as Node3D
		if body == null:
			continue
		var gap := Vector2(body.global_position.x - global_position.x, body.global_position.z - global_position.z).length()
		if gap > 1.3:
			continue
		var status: Node = load("res://scripts/render/weapons/arsenal_kit.gd").status(body)
		if status == null:
			continue
		if parts.has("ember"):
			status.call("burn", 0.5, 0.8)
		if parts.has("ice"):
			status.call("slow", 0.7, 0.8)


## Drops current health and the heart slot itself. Healing cannot restore the lost slot.
func lose_heart_slot() -> bool:
	if dead or max_health <= 2:
		return false
	max_health -= 2
	health = mini(health - 2, max_health)
	if health <= 0:
		health = 0
		dead = true
		invulnerable = true
		health_changed.emit(health, max_health)
		died.emit()
		return true
	Sfx.cue(self, "curse", -4.0, 0.9, 0.0, 0.2)
	health_changed.emit(health, max_health)
	return true

## Adds one empty heart, then heals a single half heart.
func add_health_module() -> bool:
	return _add_heart(1)

func can_add_heart() -> bool:
	return not dead

func _add_heart(healed: int) -> bool:
	if not can_add_heart():
		return false
	max_health += 2
	health = mini(health + healed, max_health)
	Sfx.cue(self, "heart-up", -4.0, 1.0, 0.0, 0.3)
	health_changed.emit(health, max_health)
	return true


func grant_shield() -> bool:
	if dead or shielded:
		return false
	shielded = true
	Sfx.cue(self, "shield-up", -6.0, 1.0, 0.0, 0.3)
	shield_changed.emit(true)
	return true

func fill_magazine() -> bool:
	if dead:
		return false
	var weapon: Node = get_node_or_null("Weapon")
	if weapon == null or not weapon.has_method("fill_magazine"):
		return false
	return bool(weapon.call("fill_magazine"))

func note_kill() -> void:
	if dead or kill_heal_every <= 0:
		return
	_kill_heal_count += 1
	if _kill_heal_count < kill_heal_every:
		return
	_kill_heal_count = 0
	heal(1)

func equip_cybernetic(data: Resource) -> void:
	if data == null:
		return
	if bool(data.get("chain_pulse")):
		_chain_pulse = true
	var form: String = str(data.get("ability_form"))
	if form != "" and form != "<null>":
		_burst_form = form
	_cyber_cooldown = maxf(_cyber_cooldown * float(data.get("ability_cooldown_multiplier")), 0.15)
	_cyber_radius = maxf(_cyber_radius * float(data.get("ability_radius_multiplier")), 0.25)
	_cyber_damage = maxf(_cyber_damage * float(data.get("ability_damage_multiplier")), 0.25)
	var lasting: Variant = data.get("ability_duration_multiplier")
	if lasting != null:
		_duration_mult = maxf(_duration_mult * float(lasting), 0.25)
	_cooldown_mult = _cyber_cooldown
	_radius_mult = _cyber_radius
	_rebuild_chips()
	if ability_ready:
		_ability_charge = _ability_cooldown()
	ability_changed.emit(1.0 if ability_ready else _ability_charge / _ability_cooldown(), ability_ready)

func _oil_multiplier() -> float:
	return OIL_SLOW if _oil_count > 0 and not parts.has("steady") and not parts.has("hover") else 1.0

func _ability_cooldown() -> float:
	return maxf(PULSE_COOLDOWN * _cooldown_mult * _pulse_chip_mult, 0.2)

func _update_ability(delta: float) -> void:
	if ability_ready:
		return
	_ability_charge = minf(_ability_charge + delta, _ability_cooldown())
	if _ability_charge >= _ability_cooldown():
		ability_ready = true
		Sfx.cue(self, "pulse-ready", -8.0, 1.0, 0.0)
	ability_changed.emit(_ability_charge / _ability_cooldown(), ability_ready)

func _try_pulse() -> void:
	if not ability_ready or dead:
		if not dead:
			Sfx.cue(self, "not-ready", -10.0, 1.0, 0.0, 0.4)
		return
	ability_ready = false
	Run.stats.add("pulses")
	Sfx.cue(self, "pulse", -3.0)
	_ability_charge = 0.0
	var power: float = PULSE_DAMAGE * _damage_mult
	var reach: float = Scale.metres(PULSE_RADIUS * _radius_mult)
	if _burst_form == "ghost":
		_burst_safe_left = 1.4 * _duration_mult
		_paint_body(GHOST_TINT)
		Sfx.cue(self, "shield-up", -4.0, 1.0, 0.0, 0.3)
	elif _burst_form in ["laser", "freeze", "pull", "mine"]:
		var burst: Node3D = load("res://scripts/render/test_burst.gd").new() as Node3D
		get_parent().add_child(burst)
		burst.global_position = global_position
		var span: float = 0.45
		if _burst_form == "freeze":
			span = 1.6
		elif _burst_form == "mine":
			span = 1.1
		burst.call("execute", {
			"form": _burst_form,
			"damage": power,
			"radius": reach,
			"duration": span * _duration_mult,
			"aim": aim_direction,
		})
	else:
		var pulse: Node3D = PulseScript.new() as Node3D
		get_parent().add_child(pulse)
		pulse.global_position = global_position
		pulse.call("execute", {
			"damage": power,
			"radius": reach,
			"knockback": PULSE_KNOCKBACK,
			"chain": _chain_pulse,
			"duration": 0.28 * _duration_mult,
		})
	ability_changed.emit(0.0, false)
