extends Object
## The grey crates, barrels and stash cabinets that stand in rooms.
## solid: collision size. crates: [centre, size, yaw in degrees] of every crate in the model.

const Toon := preload("res://scripts/render/test_toon.gd")
const BRIGHTEN: float = 1.5
const WOOD: Shader = preload("res://scripts/render/test_wood.gdshader")
const WOOD_KINDS: Array[String] = ["wood", "iron", "rope", "hollow", "stencil", "toxic", "glow"]

static var _woods: Dictionary = {}
const KIT: Shader = preload("res://scripts/render/test_kit.gdshader")
## Order matches the palette the models were built with.
const KIT_TONES: Dictionary = {
	"white": "b4bcbc", "grey": "707a80", "steel": "848e98", "dark": "3a424e", "black": "1a1d24",
	"teal": "3e7c7a", "red": "a8342e", "green": "3c7a4a", "yellow": "b8922e", "blue": "34507e",
	"cardboard": "9a7a52", "orange": "b05e2c", "glow_cyan": "35d6ff", "glow_green": "5cf07a",
	"glow_red": "ff4040", "glow_amber": "ffb030", "screen": "1c6c9a", "glass": "5a9aa8",
	"purple": "6a4a9a", "chrome": "aab4be",
	"iron": "55585a", "rust": "6e4630", "brass": "9a7a3a", "stone": "6e6252", "sewage": "2c4024", "verdigris": "56685a", "paintred": "7a3a2e",
	"cloth": "5f9cb0",
}
## Darker casing for the Server vault.
const VAULT_TONES: Dictionary = {"grey": "4a5466", "steel": "66728a", "dark": "2a303c", "white": "a0a8b4"}
## Sooty steel and worn safety paint for the Forge.
const FORGE_TONES: Dictionary = {"grey": "4c4c4e", "steel": "6c6c6e", "dark": "2e2e30", "black": "17171a", "white": "8c8c88", "orange": "74462c", "yellow": "9a7a2e", "glow_amber": "fba21c", "glow_red": "ff3a2a"}
## Cool steel and bright paint for the workshop.
const HUB_TONES: Dictionary = {"white": "aab2bc", "grey": "5e6878", "steel": "7c8696", "dark": "30364a", "black": "161822", "teal": "2c7c88", "red": "a8323a", "green": "3a7048", "yellow": "c09428", "blue": "34508c", "cardboard": "7e5c40", "orange": "c0602a", "glow_red": "ff3a9a", "glow_amber": "ffb030", "screen": "123a58", "purple": "5a3a86", "stone": "2a2e3a", "sewage": "4a5a34", "iron": "4a5058", "brass": "b08a3a"}
const Join := preload("res://scripts/render/mesh_join.gd")
static var _kits: Dictionary = {}
const Later := preload("res://scripts/render/env/themes/kit.gd")

const PROPS: Dictionary = {
	"boxes-a": {
		"model": preload("res://assets/models/props/boxes-a.glb"), "solid": Vector3(0.76, 0.8, 0.76), "health": 2.0,
		"crates": [[Vector3(0.0, 0.34, 0.0), Vector3(0.72, 0.64, 0.72), 0.0]],
	},
	"boxes-b": {
		"model": preload("res://assets/models/props/boxes-b.glb"), "solid": Vector3(0.82, 1.0, 0.68), "health": 3.0,
		"crates": [[Vector3(0.0, 0.28, 0.0), Vector3(0.78, 0.52, 0.64), 0.0], [Vector3(0.06, 0.78, 0.04), Vector3(0.58, 0.46, 0.50), 14.0]],
	},
	"boxes-c": {
		"model": preload("res://assets/models/props/boxes-c.glb"), "solid": Vector3(1.08, 0.9, 0.7), "health": 3.0,
		"crates": [[Vector3(0.34, 0.22, 0.08), Vector3(0.46, 0.40, 0.42), -22.0], [Vector3(-0.08, 0.68, -0.02), Vector3(0.40, 0.34, 0.36), 18.0], [Vector3(-0.16, 0.26, -0.04), Vector3(0.58, 0.48, 0.52), 0.0]],
	},
	"oil-barrel": {"model": preload("res://assets/models/props/oil-barrel.glb"), "solid": Vector3(0.62, 0.9, 0.62), "health": 2.0},
	"secret": {"model": preload("res://assets/models/props/cabinet.glb"), "solid": Vector3(0.9, 1.1, 0.54), "health": 3.0, "bits": ["grey", "dark", "yellow"]},
	"explosive-barrel": {"model": preload("res://assets/models/props/explosive-barrel.glb"), "solid": Vector3(0.7, 0.9, 0.7), "health": 2.0},
	"wood-crate": {
		"model": preload("res://assets/models/props/wood-crate.glb"), "solid": Vector3(0.8, 0.78, 0.8), "health": 2.0,
		"crates": [[Vector3(0.0, 0.4, 0.0), Vector3(0.8, 0.74, 0.8), 0.0]],
	},
	"wood-stack": {
		"model": preload("res://assets/models/props/wood-stack.glb"), "solid": Vector3(0.92, 1.03, 0.7), "health": 3.0,
		"crates": [[Vector3(0.0, 0.28, 0.0), Vector3(0.92, 0.56, 0.7), 0.0], [Vector3(0.08, 0.8, -0.03), Vector3(0.56, 0.46, 0.5), 14.0]],
	},
	"wood-pile": {
		"model": preload("res://assets/models/props/wood-pile.glb"), "solid": Vector3(1.15, 0.8, 0.8), "health": 3.0,
		"crates": [[Vector3(-0.24, 0.45, -0.06), Vector3(0.62, 0.6, 0.62), -6.0], [Vector3(0.33, 0.33, 0.12), Vector3(0.42, 0.36, 0.42), 12.0]],
	},
	"wood-tall": {
		"model": preload("res://assets/models/props/wood-tall.glb"), "solid": Vector3(0.7, 0.9, 0.7), "health": 2.0,
		"crates": [[Vector3(0.0, 0.45, 0.0), Vector3(0.7, 0.9, 0.7), 0.0]],
	},
	"clinic-case": {"model": preload("res://assets/models/props/clinic-case.glb"), "solid": Vector3(0.72, 0.6, 0.52), "health": 2.0, "bits": ["white", "red", "grey"]},
	"clinic-cases": {"model": preload("res://assets/models/props/clinic-cases.glb"), "solid": Vector3(0.88, 0.9, 0.62), "health": 3.0, "bits": ["white", "teal", "red"]},
	"clinic-cart": {"model": preload("res://assets/models/props/clinic-cart.glb"), "solid": Vector3(0.85, 0.95, 0.55), "health": 2.0, "bits": ["white", "steel", "blue", "red"]},
	"clinic-bin": {"model": preload("res://assets/models/props/clinic-bin.glb"), "solid": Vector3(0.55, 0.85, 0.55), "health": 2.0, "bits": ["yellow", "red", "dark"]},
	"clinic-monitor": {"model": preload("res://assets/models/props/clinic-monitor.glb"), "solid": Vector3(0.55, 1.3, 0.5), "health": 2.0, "bits": ["white", "black", "steel"]},
	"clinic-box": {"model": preload("res://assets/models/props/clinic-box.glb"), "solid": Vector3(0.8, 0.7, 0.7), "health": 2.0, "bits": ["cardboard", "white", "red"]},
	"clinic-boxes": {"model": preload("res://assets/models/props/clinic-boxes.glb"), "solid": Vector3(0.95, 1.1, 0.8), "health": 3.0, "bits": ["cardboard", "white", "teal"]},
	"clinic-totes": {"model": preload("res://assets/models/props/clinic-totes.glb"), "solid": Vector3(0.9, 1.15, 0.7), "health": 3.0, "bits": ["white", "blue", "teal"]},
	"clinic-cold": {"model": preload("res://assets/models/props/clinic-cold.glb"), "solid": Vector3(1.1, 0.8, 0.8), "health": 3.0, "bits": ["white", "blue", "grey"]},
	"clinic-oxygen": {"model": preload("res://assets/models/props/clinic-oxygen.glb"), "solid": Vector3(0.7, 1.2, 0.5), "health": 2.0, "bits": ["green", "white", "red"], "blast": true},
	"vault-case": {"model": preload("res://assets/models/props/vault-case.glb"), "solid": Vector3(0.82, 0.6, 0.58), "health": 2.0, "bits": ["blue", "black", "steel"]},
	"vault-cases": {"model": preload("res://assets/models/props/vault-cases.glb"), "solid": Vector3(0.92, 0.92, 0.62), "health": 3.0, "bits": ["grey", "blue", "black"]},
	"vault-ups": {"model": preload("res://assets/models/props/vault-ups.glb"), "solid": Vector3(0.52, 0.88, 0.72), "health": 2.0, "bits": ["dark", "grey", "yellow"]},
	"vault-cart": {"model": preload("res://assets/models/props/vault-cart.glb"), "solid": Vector3(0.92, 0.9, 0.62), "health": 2.0, "bits": ["steel", "grey", "dark"]},
	"vault-boxes": {"model": preload("res://assets/models/props/vault-boxes.glb"), "solid": Vector3(0.95, 1.0, 0.8), "health": 3.0, "bits": ["cardboard", "white", "blue"]},
	"vault-blades": {"model": preload("res://assets/models/props/vault-blades.glb"), "solid": Vector3(0.95, 0.88, 0.8), "health": 3.0, "bits": ["steel", "dark", "yellow"]},
	"vault-flight": {"model": preload("res://assets/models/props/vault-flight.glb"), "solid": Vector3(1.12, 0.82, 0.78), "health": 3.0, "bits": ["dark", "chrome", "steel"]},
	"vault-battery": {"model": preload("res://assets/models/props/vault-battery.glb"), "solid": Vector3(1.0, 0.98, 0.7), "health": 3.0, "bits": ["blue", "steel", "dark"]},
	"vault-drives": {"model": preload("res://assets/models/props/vault-drives.glb"), "solid": Vector3(0.92, 0.65, 0.72), "health": 2.0, "bits": ["teal", "grey", "chrome"]},
	"vault-extinguisher": {"model": preload("res://assets/models/props/vault-extinguisher.glb"), "solid": Vector3(0.5, 1.05, 0.45), "health": 2.0, "bits": ["red", "black", "white"], "blast": true},
	"vault-extinguisher-wall": {"model": preload("res://assets/models/props/vault-extinguisher-wall.glb"), "solid": Vector3(0.6, 1.0, 0.4), "health": 2.0, "bits": ["red", "black", "white"], "blast": true, "lift": 0.5},
	"forge-cargo": {"model": preload("res://assets/models/props/forge-cargo.glb"), "solid": Vector3(1.2, 0.78, 0.75), "health": 3.0, "bits": ["grey", "dark", "yellow"]},
	"forge-drums": {"model": preload("res://assets/models/props/forge-drums.glb"), "solid": Vector3(1.2, 0.94, 0.7), "health": 3.0, "bits": ["grey", "orange", "dark"]},
	"forge-scrap": {"model": preload("res://assets/models/props/forge-scrap.glb"), "solid": Vector3(1.15, 0.75, 0.8), "health": 3.0, "bits": ["orange", "steel", "grey"]},
	"forge-toolbox": {"model": preload("res://assets/models/props/forge-toolbox.glb"), "solid": Vector3(1.0, 1.0, 0.58), "health": 2.0, "bits": ["orange", "dark", "steel"]},
	"forge-ingots": {"model": preload("res://assets/models/props/forge-ingots.glb"), "solid": Vector3(1.0, 0.66, 0.86), "health": 3.0, "bits": ["steel", "grey", "dark"]},
	"forge-coil": {"model": preload("res://assets/models/props/forge-coil.glb"), "solid": Vector3(1.0, 1.1, 0.9), "health": 3.0, "bits": ["steel", "dark", "yellow"]},
	"forge-gas": {"model": preload("res://assets/models/props/forge-gas.glb"), "solid": Vector3(1.0, 1.3, 0.6), "health": 3.0, "bits": ["paintred", "verdigris", "orange"]},
	"forge-welder": {"model": preload("res://assets/models/props/forge-welder.glb"), "solid": Vector3(0.85, 1.0, 0.75), "health": 2.0, "bits": ["orange", "dark", "black"]},
	"forge-beams": {"model": preload("res://assets/models/props/forge-beams.glb"), "solid": Vector3(1.7, 0.58, 0.8), "health": 3.0, "bits": ["grey", "rust", "steel"]},
	"forge-generator": {"model": preload("res://assets/models/props/forge-generator.glb"), "solid": Vector3(1.2, 0.85, 0.75), "health": 3.0, "bits": ["orange", "dark", "grey"]},
	"toxic-barrel": {"model": preload("res://assets/models/props/toxic-barrel.glb"), "solid": Vector3(0.66, 0.96, 0.66), "health": 2.0},
	"cache-locker": {"model": preload("res://assets/models/props/cache-locker.glb"), "solid": Vector3(0.96, 1.26, 0.75), "health": 3.0, "bits": ["steel", "dark", "yellow"]},
}

static func has(kind: String) -> bool:
	return PROPS.has(kind) or Later.PROPS.has(kind)

static func info(kind: String) -> Dictionary:
	return PROPS[kind] if PROPS.has(kind) else Later.PROPS.get(kind, {})

## A tiny floor piece in the colours of its floor. No collision is added here.
static func clutter(stem: String, biome: String) -> Node3D:
	if Later.FLOORS.has(biome):
		return later(stem)
	var model: Node3D = Join.scene("res://assets/models/props/%s.glb" % stem).instantiate() as Node3D
	paint_kit(model, biome == "vault", biome == "forge")
	return model

## A model of one of the later floors, in that floor's colours.
static func later(stem: String) -> Node3D:
	if stem.begins_with("plant-"):
		return preload("res://scripts/render/env/plant_kit.gd").prop(stem)
	var model: Node3D = preload("res://scripts/render/mesh_join.gd").scene("res://assets/models/props/%s.glb" % stem).instantiate() as Node3D
	var floor_id: String = Later.floor_of(stem)
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.layers = Toon.DRAW_LAYER
		var joined: String = Join.kit(mesh)
		if joined != "":
			mesh.set_surface_override_material(0, _kit(joined, false, false, false, floor_id))
			continue
		for i in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(i, _kit(mesh.mesh.surface_get_material(i).resource_name, false, false, false, floor_id))
	preload("res://scripts/render/env/env_mover.gd").attach(model)
	if stem == "casino-wheel":
		_wheel_face(model)
	preload("res://scripts/render/env/screen_detail.gd").attach(model, stem)
	return model


## Swap the broken prize face for a roulette wheel. The stand and pointer stay.
static func _wheel_face(model: Node3D) -> void:
	var roll := model.find_child("roll", true, false) as MeshInstance3D
	if roll == null:
		return
	var paint := roll.get_surface_override_material(0)
	roll.mesh = preload("res://scripts/render/env/casino_wheel_mesh.gd").mesh()
	if paint != null:
		roll.set_surface_override_material(0, paint)

static func build(kind: String) -> Node3D:
	if Later.PROPS.has(kind):
		return later(kind)
	if kind == "cache-locker":
		return _cache_locker()
	var model: Node3D = (PROPS[kind]["model"] as PackedScene).instantiate() as Node3D
	if PROPS[kind].has("bits"):
		paint_kit(model, kind.begins_with("vault"), kind.begins_with("forge"))
		preload("res://scripts/render/env/screen_detail.gd").attach(model, kind)
		return model
	if kind.begins_with("wood") or kind == "toxic-barrel":
		for node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			mesh.layers = Toon.DRAW_LAYER
			mesh.mesh = Join.join(mesh.mesh, "wood", func(key: String, _s: int) -> Array:
				return [maxi(WOOD_KINDS.find(key), 0), not key in ["hollow", "stencil", "glow"], -1.0])
			mesh.set_surface_override_material(0, _wood("many", false))
		return model
	paint_kit(model, false, true)
	return model

## Cache rooms sit on every floor, so the locker takes that floor's kit colours.
static func _cache_locker() -> Node3D:
	var model: Node3D = Join.scene("res://assets/models/props/cache-locker.glb").instantiate() as Node3D
	var biome: String = EnvInterior.biome
	if Later.FLOORS.has(biome) or Later.HOMES.has(biome):
		for node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			mesh.layers = Toon.DRAW_LAYER
			var joined: String = Join.kit(mesh)
			if joined != "":
				mesh.set_surface_override_material(0, _kit(joined, false, false, false, biome))
				continue
			for i in mesh.mesh.get_surface_count():
				mesh.set_surface_override_material(i, _kit(mesh.mesh.surface_get_material(i).resource_name, false, false, false, biome))
		preload("res://scripts/render/env/screen_detail.gd").attach(model, "cache-locker")
		return model
	paint_kit(model, biome == "vault", biome == "forge")
	preload("res://scripts/render/env/screen_detail.gd").attach(model, "cache-locker")
	return model

static func hub(stem: String) -> Node3D:
	var model: Node3D = Join.scene("res://assets/models/props/hub-%s.glb" % stem).instantiate() as Node3D
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.layers = Toon.DRAW_LAYER
		var joined: String = Join.kit(mesh)
		if joined != "":
			mesh.set_surface_override_material(0, _kit(joined, false, false, true))
			continue
		for i in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(i, _kit(mesh.mesh.surface_get_material(i).resource_name, false, false, true))
	preload("res://scripts/render/env/screen_detail.gd").attach(model, "hub-%s" % stem)
	return model

static func paint_kit(model: Node3D, vault: bool = false, forge: bool = false) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.layers = Toon.DRAW_LAYER
		var joined: String = Join.kit(mesh)
		if joined != "":
			mesh.set_surface_override_material(0, _kit(joined, vault, forge))
			continue
		for i in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(i, _kit(mesh.mesh.surface_get_material(i).resource_name, vault, forge))
	preload("res://scripts/render/env/screen_detail.gd").attach(model)

static func _kit(key: String, vault: bool = false, forge: bool = false, home: bool = false, later_id: String = "") -> ShaderMaterial:
	var id: String = key + str(vault) + str(forge) + str(home) + later_id
	if not _kits.has(id):
		var tones := PackedColorArray()
		for name in KIT_TONES:
			var swap: Dictionary = HUB_TONES if home else FORGE_TONES if forge else (VAULT_TONES if vault else {})
			if later_id != "":
				swap = Later.FLOORS.get(later_id, Later.HOMES.get(later_id)).TONES
			tones.append(Color(str(swap.get(name, KIT_TONES[name]))))
		var material := ShaderMaterial.new()
		material.shader = KIT
		material.set_shader_parameter("palette", tones)
		material.set_shader_parameter("pick", KIT_TONES.keys().find(key))
		if home:
			material.set_shader_parameter("clean", true)
		if later_id != "":
			material.set_shader_parameter("clean", Later.FLOORS.get(later_id, Later.HOMES.get(later_id)).LOOK.get("clean", true))
		if key != "kitglow":
			var outline := ShaderMaterial.new()
			outline.shader = Toon.OUTLINE
			outline.set_shader_parameter("width", 0.008 if key == "kit" else 0.01)
			material.next_pass = outline
		_kits[id] = material
	return _kits[id]

static func _wood(key: String, loose: bool) -> ShaderMaterial:
	var id: String = key + str(loose)
	if not _woods.has(id):
		var material := ShaderMaterial.new()
		material.shader = WOOD
		material.set_shader_parameter("kind", -1 if key == "many" else maxi(WOOD_KINDS.find(key), 0))
		material.set_shader_parameter("loose", loose)
		if key != "hollow" and key != "stencil" and key != "glow":
			var outline := ShaderMaterial.new()
			outline.shader = Toon.OUTLINE
			outline.set_shader_parameter("width", 0.01 if loose else 0.006)
			material.next_pass = outline
		_woods[id] = material
	return _woods[id]

## A loose grey piece for when a prop breaks.
static func piece(mesh: Mesh, paint: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.layers = Toon.DRAW_LAYER
	if paint.begins_with("forgekit-"):
		part.material_override = _kit(paint.trim_prefix("forgekit-"), false, true)
		return part
	if paint.begins_with("later:"):
		var bits := paint.split(":")
		part.material_override = _kit(bits[2], false, false, false, bits[1])
		return part
	if paint.begins_with("kit-"):
		part.material_override = _kit(paint.trim_prefix("kit-"))
		return part
	if paint.begins_with("plank"):
		part.material_override = _wood(paint.trim_prefix("plank-") if paint != "plank" else "wood", true)
		return part
	part.material_override = Toon.single(paint, BRIGHTEN, 0.014, Toon.GREYS)
	return part
