extends Object
## Small fittings laid over the pedestal model: collars, vents, bolts, side panels and a ring round the emitter.
## The trim takes the colour of the floor's hatch.

const Toon := preload("res://scripts/render/test_toon.gd")
const Hatch := preload("res://scripts/render/test_hatch.gd")
const SLOTS: Array[String] = ["gunlight", "metal", "ink", "trim", "cyan"]
const LIGHT := 0
const METAL := 1
const INK := 2
const TRIM := 3
const GLOW := 4

static var _mesh: ArrayMesh
static var _paints: Dictionary = {}

static func build(biome: String, tones: Dictionary, brighten: float) -> MeshInstance3D:
	if _mesh == null:
		_mesh = _make()
	var look := biome if Hatch.has_look(biome) else "forge"
	if not _paints.has(look):
		var palette := tones.duplicate()
		var trim := Color(Hatch.look_of(look)[2])
		if look == "forge":
			trim = trim.lightened(0.3)
		var key := "trim_" + look
		palette[key] = [0.45, 0.7, 0.9, 1.05].map(func(k: float) -> String: return (trim * k).to_html(false))
		var keys: Array[String] = []
		for slot in SLOTS:
			keys.append(key if slot == "trim" else slot)
		_paints[look] = Toon.many(keys, brighten, 0.006, palette)
	var mesh := MeshInstance3D.new()
	mesh.mesh = _mesh
	mesh.layers = Toon.DRAW_LAYER
	mesh.set_surface_override_material(0, _paints[look])
	return mesh

static func _make() -> ArrayMesh:
	var tools: Array[SurfaceTool] = []
	for i in SLOTS.size():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools.append(st)
	# Collars where the column meets the foot and the head.
	for y in [0.185, 1.215]:
		_box(tools, Vector3(0, y, 0), Vector3(0.42, 0.07, 0.42), LIGHT)
		_box(tools, Vector3(0, y + (0.045 if y < 1.0 else -0.045), 0), Vector3(0.37, 0.025, 0.37), INK)
	_box(tools, Vector3(0, 0.27, 0), Vector3(0.36, 0.03, 0.36), TRIM)
	# Ring and corner studs round the emitter.
	for s in [-1.0, 1.0]:
		_box(tools, Vector3(0, 1.414, s * 0.135), Vector3(0.3, 0.01, 0.03), INK)
		_box(tools, Vector3(s * 0.135, 1.414, 0), Vector3(0.03, 0.01, 0.24), INK)
		for k in [-1.0, 1.0]:
			_box(tools, Vector3(s * 0.185, 1.418, k * 0.185), Vector3(0.035, 0.018, 0.035), TRIM)
			# Foot clamps.
			_box(tools, Vector3(s * 0.255, 0.165, k * 0.255), Vector3(0.08, 0.03, 0.08), INK)
			_box(tools, Vector3(s * 0.255, 0.185, k * 0.255), Vector3(0.045, 0.02, 0.045), TRIM)
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		var face := func(x: float, y: float, z: float, w: float, h: float, d: float, slot: int) -> void:
			_box(tools, turn * Vector3(x, y, z), Vector3(w, h, d), slot, turn)
		# Foot: a dark band, a trim plate and bolts.
		face.call(0.0, 0.02, 0.36, 0.7, 0.04, 0.012, INK)
		face.call(0.0, 0.075, 0.36, 0.3, 0.05, 0.012, INK)
		face.call(0.0, 0.075, 0.364, 0.26, 0.026, 0.012, TRIM)
		for k in [-1.0, 1.0]:
			face.call(k * 0.26, 0.075, 0.362, 0.035, 0.035, 0.016, LIGHT)
			face.call(k * 0.2, 1.3, 0.282, 0.035, 0.035, 0.016, LIGHT)
		# Head: a thin running light in a dark slot.
		face.call(0.0, 1.3, 0.28, 0.26, 0.045, 0.012, INK)
		face.call(0.0, 1.3, 0.284, 0.2, 0.018, 0.012, GLOW)
		# Vents under the head.
		for i in 3:
			face.call(0.0, 1.085 + i * 0.026, 0.171, 0.16, 0.014, 0.01, INK)
		if side % 2 == 0:
			# Brackets across the light bar, and studs at the ends of its channel.
			for y in [0.655, 0.745]:
				face.call(0.0, y, 0.21, 0.1, 0.018, 0.012, INK)
			for y in [0.45, 0.95]:
				face.call(0.0, y, 0.196, 0.1, 0.025, 0.012, LIGHT)
				face.call(0.0, y + (0.05 if y < 0.7 else -0.05), 0.196, 0.1, 0.025, 0.012, LIGHT)
		else:
			# Service panel on the plain sides, with a conduit beside it.
			face.call(-0.03, 0.7, 0.172, 0.17, 0.5, 0.014, INK)
			face.call(-0.03, 0.7, 0.178, 0.14, 0.47, 0.014, METAL)
			face.call(-0.03, 0.86, 0.186, 0.09, 0.03, 0.01, TRIM)
			for i in 3:
				face.call(-0.03, 0.55 + i * 0.05, 0.186, 0.09, 0.022, 0.01, INK)
			face.call(-0.03, 0.76, 0.186, 0.035, 0.035, 0.012, GLOW)
			face.call(0.115, 0.7, 0.185, 0.04, 0.82, 0.04, LIGHT)
			for y in [0.5, 0.9]:
				face.call(0.115, y, 0.188, 0.06, 0.035, 0.05, INK)
	var mesh := ArrayMesh.new()
	for st in tools:
		st.commit(mesh)
	return Toon.Join.join(mesh, "plinth", func(_k: String, s: int) -> Array: return [0, s != GLOW, float(s) + 0.25])

static func _box(tools: Array[SurfaceTool], at: Vector3, size: Vector3, slot: int, turn: Basis = Basis()) -> void:
	var st := tools[slot]
	var h := size * 0.5
	for axis in 3:
		for s in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = s
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := n.cross(u)
			var c := n * h
			var a := u * h
			var b := v * h
			st.set_normal(turn * n)
			for p in [c - a - b, c - a + b, c + a + b, c - a - b, c + a + b, c + a - b]:
				st.add_vertex(at + turn * p)
