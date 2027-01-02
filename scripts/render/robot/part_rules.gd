extends RefCounted
## Reads installed body-mod effects and applies the ones that are not plain stats.

const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const Kit := preload("res://scripts/render/weapons/arsenal_kit.gd")


static func bag(player: Node) -> Dictionary:
	if player == null:
		return {}
	var raw: Variant = player.get("parts")
	return raw if raw is Dictionary else {}


static func has(player: Node, key: String) -> bool:
	return bag(player).has(key)


static func num(player: Node, key: String, fallback: float = 0.0) -> float:
	return float(bag(player).get(key, fallback))


## Incoming hit after body-mod guards. Returns the damage that should land, or -1 to ignore the hit.
static func guard_hit(player: Node, amount: int, shooter: Node) -> int:
	if amount <= 0:
		return amount
	if has(player, "inflatable") and not bool(player.get("_inflatable_spent")):
		player.set("_inflatable_spent", true)
		return -1
	if has(player, "umbrella") and not bool(player.get("_umbrella_spent")) and shooter != null:
		player.set("_umbrella_spent", true)
		return -1
	if has(player, "oven") and shooter != null and _is_fire(shooter) and amount > 1:
		amount = maxi(1, int(ceil(float(amount) * 0.5)))
	if has(player, "hazard") and not bool(player.get("_hazard_spent")):
		player.set("_hazard_spent", true)
		amount = maxi(1, int(ceil(float(amount) * 0.5)))
	if has(player, "trauma") and not bool(player.get("_trauma_spent")):
		var health: int = int(player.get("health"))
		if health - amount <= 0:
			player.set("_trauma_spent", true)
			return maxi(health - 1, 0)
	return amount


static func knock_scale(player: Node) -> float:
	var scale := 1.0
	if has(player, "riot"):
		scale *= 0.45
	if has(player, "balloon"):
		scale *= 0.55
	if has(player, "weighted"):
		scale *= 0.5
	if has(player, "tank"):
		scale = 0.0
	return scale


static func shot_damage(player: Node, body: Node, damage: float) -> float:
	if body != null and bool(body.get("grand")) and has(player, "boss"):
		damage *= 1.25
	if bool(player.get("_quickdraw")):
		damage *= 1.15
		player.set("_quickdraw", false)
	if has(player, "antenna"):
		damage *= float(player.get("_antenna_damage"))
	return damage


static func after_shot(player: Node, body: Node) -> void:
	if body == null or not body.is_in_group("enemy"):
		return
	var status: Node = Kit.status(body)
	if has(player, "chill") and status != null and status.has_method("slow"):
		status.call("slow", 0.82, 0.7)
	if has(player, "shot_burn") and status != null and status.has_method("burn"):
		status.call("burn", 0.6, 1.2)


static func melee_burn(player: Node, body: Node) -> void:
	if not has(player, "melee_burn") or body == null:
		return
	var status: Node = Kit.status(body)
	if status != null and status.has_method("burn"):
		status.call("burn", 0.7, 1.4)


static func _is_fire(shooter: Node) -> bool:
	var label := str(shooter.name).to_lower()
	var gun := str(shooter.get("gun")).to_lower()
	return "fire" in label or "flame" in label or "burn" in label or "flame" in gun or "toast" in gun or gun == "flamethrower"
