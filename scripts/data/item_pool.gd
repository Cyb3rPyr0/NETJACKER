class_name ItemPool
extends Resource
## One shared pool of weapons and cybernetics. The choice room draws two items from this list.
## Cybernetic files in data/cybernetics/ are included automatically when they exist.

const WEAPONS_DIR: String = "res://data/weapons"
const CYBERNETICS_DIR: String = "res://data/cybernetics"
const CHIPS_DIR: String = "res://data/chips"
const PARTS_DIR: String = "res://data/parts"
## Share of picks that are robot parts, so they turn up often enough to see.
const PART_SHARE: float = 0.45
## Share of the remaining picks that are weapons. The rest are chips and cybernetics.
const WEAPON_SHARE: float = 0.65

@export var weapons: Array[WeaponData] = []
## Extra cybernetics to offer, on top of any files found in data/cybernetics/.
@export var cybernetics: Array[Resource] = []
## When true, every .tres in data/cybernetics/ is added to the pool if that folder exists.
@export var include_folder_cybernetics: bool = true


## Every item that can appear in a choice pair.
func list_items() -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for weapon: WeaponData in all_weapons():
		if weapon == null:
			continue
		items.append({
			"kind": "weapon",
			"display_name": weapon.display_name,
			"description": _weapon_text(weapon),
			"data": weapon,
		})
	for chip: Resource in _load_dir(CHIPS_DIR) + _load_dir(PARTS_DIR):
		if chip == null:
			continue
		items.append({
			"kind": "chip",
			"display_name": str(chip.get("display_name")),
			"description": str(chip.get("description")),
			"data": chip,
		})
	for cyber: Resource in _all_cybernetics():
		if cyber == null:
			continue
		var title: String = str(cyber.get("display_name"))
		if title.is_empty():
			title = "Cybernetic"
		var detail: String = str(cyber.get("description"))
		if detail.is_empty():
			detail = str(cyber.get("buff_text"))
		items.append({
			"kind": "cybernetic",
			"display_name": title,
			"description": detail,
			"data": cyber,
		})
	return items


## Returns up to `count` different items. Safe when the pool is empty or has one entry.
func pick_choices(count: int, rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var items: Array[Dictionary] = list_items()
	# Gear equipped once in a run never drops again. Gear on offer elsewhere waits if there is enough else.
	var run: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Run")
	if run != null:
		var fresh: Array[Dictionary] = []
		var unseen: Array[Dictionary] = []
		for item in items:
			var data: Resource = item.get("data")
			if run.was_equipped(data):
				continue
			fresh.append(item)
			if not run.offered.has(data.resource_path):
				unseen.append(item)
		items = unseen if unseen.size() >= count else fresh
	_shuffle(items, rng)
	var parts: Array[Dictionary] = []
	var arms: Array[Dictionary] = []
	var others: Array[Dictionary] = []
	for item in items:
		if item.data is ChipData and (item.data as ChipData).part_slot != "":
			parts.append(item)
		elif item.kind == "weapon":
			arms.append(item)
		else:
			others.append(item)
	var take: int = mini(maxi(count, 0), items.size())
	var choices: Array[Dictionary] = []
	for i: int in take:
		var from: Array[Dictionary] = arms if others.is_empty() or (not arms.is_empty() and rng.randf() < WEAPON_SHARE) else others
		if from.is_empty() or (not parts.is_empty() and rng.randf() < PART_SHARE):
			from = parts
		choices.append(from.pop_back())
	return choices


## One robot part not yet installed, other than `skip`. Null when none is left.
func pick_part(rng: RandomNumberGenerator, skip: Resource = null) -> Resource:
	var run: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Run")
	var fresh: Array[Resource] = []
	for part: Resource in _load_dir(PARTS_DIR):
		if part != skip and (run == null or not run.has_chip(str(part.get("id")))):
			fresh.append(part)
	if run != null:
		var unseen: Array[Resource] = fresh.filter(func(part: Resource) -> bool: return not run.offered.has(part.resource_path))
		if not unseen.is_empty():
			fresh = unseen
	return fresh[rng.randi_range(0, fresh.size() - 1)] if not fresh.is_empty() else null


func _weapon_text(weapon: WeaponData) -> String:
	if weapon == null:
		return ""
	if weapon.brief:
		return weapon.description
	if bool(weapon.get("melee")):
		return "Melee swing. Damage %s." % String.num(weapon.damage, 2)
	var damage: String = String.num(weapon.damage, 2)
	if weapon.pellets > 1:
		damage += " x %d" % weapon.pellets
	return "Damage %s. Fires every %.2fs." % [damage, weapon.fire_interval]


## Listed weapons plus every file in data/weapons/, so a new weapon is in the drop and the armoury.
func all_weapons() -> Array[WeaponData]:
	var found: Array[WeaponData] = []
	var seen: Dictionary = {}
	for weapon: WeaponData in weapons:
		_add_weapon(found, seen, weapon)
	for weapon: Resource in _load_dir(WEAPONS_DIR):
		_add_weapon(found, seen, weapon as WeaponData)
	return found


func _add_weapon(found: Array[WeaponData], seen: Dictionary, weapon: WeaponData) -> void:
	if weapon == null:
		return
	var key: String = weapon.resource_path
	if key.is_empty() or seen.has(key):
		return
	seen[key] = true
	found.append(weapon)


func _all_cybernetics() -> Array[Resource]:
	var found: Array[Resource] = []
	var seen: Dictionary = {}
	for cyber: Resource in cybernetics:
		_add_cybernetic(found, seen, cyber)
	if include_folder_cybernetics:
		for cyber: Resource in _load_folder():
			_add_cybernetic(found, seen, cyber)
	return found


func _add_cybernetic(found: Array[Resource], seen: Dictionary, cyber: Resource) -> void:
	if cyber == null:
		return
	var key: String = cyber.resource_path
	if key.is_empty():
		key = str(cyber.get_instance_id())
	if seen.has(key):
		return
	seen[key] = true
	found.append(cyber)


func _load_folder() -> Array[Resource]:
	return _load_dir(CYBERNETICS_DIR)


func _load_dir(path: String) -> Array[Resource]:
	var loaded: Array[Resource] = []
	# Exported builds rename these files, so ask the loader for the original names.
	for file_name: String in ResourceLoader.list_directory(path):
		if file_name.ends_with(".tres"):
			var res: Resource = load(path.path_join(file_name))
			if res != null:
				loaded.append(res)
	return loaded


func _shuffle(items: Array[Dictionary], rng: RandomNumberGenerator) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: Dictionary = items[i]
		items[i] = items[j]
		items[j] = swap
