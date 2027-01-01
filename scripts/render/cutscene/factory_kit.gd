extends "res://scripts/render/cutscene/cutscene_kit.gd"
## Walls and machinery of the robot factory. Everything faces +z.

const TALL := 6.4

static func mesh(id: String) -> ArrayMesh:
	var key := "f_" + id
	if not _made.has(key):
		var k = load("res://scripts/render/cutscene/factory_kit.gd").new()
		k.call("_" + id)
		_made[key] = k.commit()
	return _made[key]

static func make(parent: Node, id: String, where := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh(id)
	node.position = where
	node.layers = Toon.DRAW_LAYER
	parent.add_child(node)
	return node

# --- walls: 4 m wide, face at z 0 ---

func _shell() -> void:
	box(Vector3(0, TALL * 0.5, -0.3), Vector3(4.0, TALL, 0.6), GRIME, 0.0)
	box(Vector3(0, TALL + 0.1, -0.2), Vector3(4.0, 0.2, 1.0), DARK, 0.03)
	# Pillar on the left edge.
	box(Vector3(-2.0, TALL * 0.5, 0.15), Vector3(0.5, TALL, 0.5), GREY, 0.04)
	box(Vector3(-2.0, 0.4, 0.2), Vector3(0.7, 0.8, 0.7), DARK, 0.04)
	stripes(Vector3(-2.0, 0.5, 0.56), 0.5, 0.2)
	box(Vector3(-2.0, 2.6, 0.41), Vector3(0.14, 2.2, 0.03), BLACK, 0.0)
	box(Vector3(-2.0, 2.6, 0.43), Vector3(0.06, 1.6, 0.02), G_CYAN, 0.0)
	for y in [1.2, 4.0, 5.4]:
		box(Vector3(-2.0, y, 0.18), Vector3(0.6, 0.12, 0.58), STEEL, 0.02)
	# Pipes and a cable tray overhead.
	box(Vector3(0, 5.75, 0.35), Vector3(4.0, 0.1, 0.5), DARK, 0.02)
	for i in 3:
		cyl(Vector3(0, 5.86, 0.2 + i * 0.14), 0.05, 4.0, [BLACK, PAINT, BLUE][i], "x", 6)
	cyl(Vector3(0, 5.2, 0.3), 0.16, 4.0, STEEL, "x", 10)
	cyl(Vector3(0.8, 5.2, 0.3), 0.21, 0.14, DARK, "x", 10)
	cyl(Vector3(0, 4.85, 0.2), 0.07, 4.0, BRASS, "x", 8)
	box(Vector3(-0.8, 5.2, 0.3), Vector3(0.5, 0.36, 0.36), YELLOW, 0.02)

func _lamp(y := 4.4, slot := G_AMBER) -> void:
	box(Vector3(0, y, 0.3), Vector3(2.2, 0.22, 0.4), DARK, 0.03)
	box(Vector3(0, y - 0.12, 0.34), Vector3(1.9, 0.05, 0.28), slot, 0.0)
	box(Vector3(0, y, 0.51), Vector3(1.9, 0.08, 0.02), slot, 0.0)

func _wall() -> void:
	_shell()
	_lamp()
	for x in [-0.85, 0.85]:
		box(Vector3(x, 1.3, 0.06), Vector3(1.6, 2.0, 0.12), GREY, 0.03)
		box(Vector3(x, 3.3, 0.06), Vector3(1.6, 1.7, 0.12), WHITE, 0.03)
		box(Vector3(x, 2.75, 0.125), Vector3(1.5, 0.16, 0.02), TEAL, 0.0)
		bolts(Vector3(x, 2.15, 0.13), Vector2(1.3, 0), 4)
		bolts(Vector3(x, 0.45, 0.13), Vector2(1.3, 0), 4)
	vents(Vector3(-0.85, 3.5, 0.13), 1.0, 6)
	box(Vector3(0.85, 1.5, 0.25), Vector3(0.8, 1.0, 0.3), DARK, 0.04)
	box(Vector3(0.85, 1.65, 0.41), Vector3(0.5, 0.35, 0.02), SCREEN, 0.0)
	for i in 3:
		box(Vector3(0.68 + i * 0.17, 1.25, 0.41), Vector3(0.1, 0.1, 0.03), [G_GREEN, G_AMBER, G_RED][i], 0.0)
	cyl(Vector3(0.85, 3.3, 0.2), 0.05, 2.6, BLACK, "y", 6)
	cyl(Vector3(1.05, 3.3, 0.2), 0.04, 2.6, PAINT, "y", 6)
	box(Vector3(0, 0.15, 0.15), Vector3(4.0, 0.3, 0.3), DARK, 0.03)

## Two storage bays a frame stands in. Floors at 0.3, bays at x -0.85 and 0.85.
func _pods() -> void:
	_shell()
	box(Vector3(0, 0.15, 0.5), Vector3(3.5, 0.3, 1.0), DARK, 0.04)
	stripes(Vector3(0, 0.15, 1.01), 3.2, 0.16)
	box(Vector3(0, 3.1, 0.5), Vector3(3.5, 0.4, 1.0), WHITE, 0.05)
	box(Vector3(0, 3.1, 1.01), Vector3(3.0, 0.12, 0.02), TEAL, 0.0)
	for x in [-1.68, 0.0, 1.68]:
		box(Vector3(x, 1.6, 0.5), Vector3(0.16, 2.7, 1.0), GREY, 0.03)
	for x in [-0.85, 0.85]:
		box(Vector3(x, 1.6, 0.04), Vector3(1.5, 2.6, 0.08), BLACK, 0.0)
		for s in [-0.7, 0.7]:
			box(Vector3(x + s, 1.6, 0.12), Vector3(0.05, 2.3, 0.05), G_CYAN, 0.0)
		box(Vector3(x, 2.88, 0.5), Vector3(1.0, 0.04, 0.4), G_CYAN, 0.0)
		cyl(Vector3(x, 0.33, 0.5), 0.5, 0.06, STEEL, "y", 16)
		cyl(Vector3(x, 2.7, 0.4), 0.06, 0.4, CHROME, "y", 8)
		box(Vector3(x, 2.5, 0.4), Vector3(0.6, 0.08, 0.16), YELLOW, 0.02)
		box(Vector3(x + 0.5, 3.1, 1.03), Vector3(0.2, 0.08, 0.02), G_RED, 0.0)
	for i in 4:
		box(Vector3(-1.2 + i * 0.8, 3.9, 0.15), Vector3(0.7, 1.1, 0.3), GREY, 0.03)
		vents(Vector3(-1.2 + i * 0.8, 3.9, 0.31), 0.45, 5)

## Control booth window.
func _booth() -> void:
	_shell()
	box(Vector3(0, 1.0, 0.08), Vector3(3.5, 2.0, 0.16), GREY, 0.03)
	vents(Vector3(-0.9, 1.0, 0.17), 1.0, 7)
	vents(Vector3(0.9, 1.0, 0.17), 1.0, 7)
	box(Vector3(0, 3.2, 0.45), Vector3(3.5, 2.0, 0.9), WHITE, 0.06)
	box(Vector3(0, 2.15, 0.5), Vector3(3.6, 0.14, 1.1), DARK, 0.03)
	box(Vector3(0, 4.25, 0.5), Vector3(3.6, 0.14, 1.1), DARK, 0.03)
	box(Vector3(0, 3.3, 0.9), Vector3(3.1, 1.2, 0.04), BLACK, 0.0)
	for i in 3:
		var x := -1.02 + i * 1.02
		box(Vector3(x, 3.3, 0.92), Vector3(0.92, 1.05, 0.03), SCREEN, 0.0)
		for j in 4:
			box(Vector3(x - 0.15 + (j % 2) * 0.1, 3.6 - j * 0.18, 0.94), Vector3(0.4 - (j % 3) * 0.1, 0.05, 0.02), G_CYAN if (i + j) % 3 else G_AMBER, 0.0)
	for x in [-1.3, 1.3]:
		bar(Vector3(x, 1.4, 0.15), Vector3(x, 2.1, 0.9), 0.12, STEEL)
	box(Vector3(0, 2.5, 0.91), Vector3(3.0, 0.1, 0.02), TEAL, 0.0)

## Big shutter.
func _shutter() -> void:
	_shell()
	box(Vector3(0, 1.9, 0.05), Vector3(3.2, 3.8, 0.1), BLACK, 0.0)
	for i in 12:
		box(Vector3(0, 0.16 + i * 0.3, 0.14), Vector3(2.8, 0.27, 0.1), STEEL if i % 4 else GREY, 0.03)
	for x in [-1.55, 1.55]:
		box(Vector3(x, 1.9, 0.25), Vector3(0.3, 3.8, 0.5), YELLOW, 0.04)
		stripes(Vector3(x, 1.9, 0.51), 3.4, 0.2, Vector3(0, 0, PI / 2))
		cyl(Vector3(x, 4.1, 0.3), 0.12, 0.2, G_AMBER, "y", 8)
	box(Vector3(0, 3.95, 0.3), Vector3(3.4, 0.6, 0.6), DARK, 0.05)
	box(Vector3(0, 3.95, 0.61), Vector3(1.6, 0.3, 0.02), BLACK, 0.0)
	box(Vector3(0, 0.3, 0.22), Vector3(2.8, 0.2, 0.1), DARK, 0.02)
	stripes(Vector3(0, 0.3, 0.28), 2.6, 0.14)

## Sign board. The words go on at y 3.3, z 0.36.
func _board() -> void:
	_shell()
	box(Vector3(0, 1.0, 0.08), Vector3(3.5, 2.0, 0.16), GREY, 0.03)
	for x in [-1.1, 0.0, 1.1]:
		box(Vector3(x, 1.1, 0.2), Vector3(0.9, 1.4, 0.2), DARK, 0.03)
		box(Vector3(x, 1.5, 0.31), Vector3(0.6, 0.3, 0.02), SCREEN, 0.0)
		for i in 4:
			box(Vector3(x - 0.24 + i * 0.16, 1.1, 0.31), Vector3(0.08, 0.08, 0.02), G_GREEN if i < 3 else G_AMBER, 0.0)
		vents(Vector3(x, 0.7, 0.31), 0.6, 4)
	box(Vector3(0, 3.3, 0.2), Vector3(3.6, 1.9, 0.3), DARK, 0.05)
	box(Vector3(0, 3.3, 0.35), Vector3(3.3, 1.6, 0.03), BLACK, 0.0)
	box(Vector3(0, 4.15, 0.37), Vector3(3.3, 0.05, 0.02), G_CYAN, 0.0)
	box(Vector3(0, 2.45, 0.37), Vector3(3.3, 0.05, 0.02), G_CYAN, 0.0)

## Low wall on the camera side, 4 m wide.
func _low_wall() -> void:
	box(Vector3(0, 0.35, -0.3), Vector3(4.0, 0.7, 0.6), GREY, 0.04)
	box(Vector3(0, 0.75, -0.3), Vector3(4.0, 0.12, 0.75), DARK, 0.03)
	box(Vector3(-2.0, 0.5, -0.3), Vector3(0.6, 1.0, 0.9), STEEL, 0.04)
	box(Vector3(0, 0.815, -0.3), Vector3(2.4, 0.02, 0.12), G_CYAN, 0.0)
	for x in [-1.0, 0.0, 1.0]:
		box(Vector3(x, 0.82, -0.55), Vector3(0.5, 0.03, 0.1), YELLOW, 0.0)

func _corner() -> void:
	var h := TALL + 0.3
	box(Vector3(0, h * 0.5, 0), Vector3(1.2, h, 1.2), DARK, 0.05)
	box(Vector3(0, 0.24, 0), Vector3(1.42, 0.48, 1.42), GREY, 0.04)
	box(Vector3(0, h - 0.16, 0), Vector3(1.34, 0.2, 1.34), GREY, 0.03)
	for y in [1.35, 3.15, 5.05]:
		box(Vector3(0, y, 0), Vector3(1.28, 0.1, 1.28), STEEL, 0.02)
	# Same face on every side: plant corners keep one facing.
	for face in 4:
		var yaw := float(face) * PI * 0.5
		var turn := Vector3(0, yaw, 0)
		var n := Vector3(sin(yaw), 0, cos(yaw))
		stripes(n * 0.72 + Vector3(0, 0.28, 0), 1.15, 0.16, turn)
		box(n * 0.62 + Vector3(0, 3.2, 0), Vector3(0.12, 4.4, 0.04) if absf(n.z) > 0.5 else Vector3(0.04, 4.4, 0.12), BLACK, 0.0)
		box(n * 0.645 + Vector3(0, 3.2, 0), Vector3(0.05, 3.6, 0.02) if absf(n.z) > 0.5 else Vector3(0.02, 3.6, 0.05), G_CYAN, 0.0)
		bolts(n * 0.66 + Vector3(0, 1.35, 0), Vector2(0.9, 0), 3, "z" if absf(n.z) > 0.5 else "x")
		vents(n * 0.63 + Vector3(0, 4.35, 0), 0.42, 4, turn)
		box(n * 0.62 + Vector3(0.28, 5.7, 0) * (1.0 if absf(n.z) > 0.5 else 0.0) + Vector3(0, 5.7, 0.28) * (1.0 if absf(n.x) > 0.5 else 0.0), Vector3(0.1, 0.1, 0.04) if absf(n.z) > 0.5 else Vector3(0.04, 0.1, 0.1), G_AMBER, 0.0)

# --- machinery ---

## Shelving for spare parts. Shelves at 0.3, 1.1 and 1.9.
func _shelf() -> void:
	for x in [-1.2, 1.2]:
		for z in [-0.35, 0.35]:
			box(Vector3(x, 1.3, z), Vector3(0.08, 2.6, 0.08), BLUE, 0.015)
		bar(Vector3(x, 0.3, -0.35), Vector3(x, 1.9, 0.35), 0.04, STEEL)
	for y in [0.3, 1.1, 1.9]:
		box(Vector3(0, y - 0.04, 0), Vector3(2.4, 0.08, 0.75), GREY, 0.015)
		box(Vector3(0, y - 0.06, 0.38), Vector3(2.4, 0.1, 0.05), ORANGE, 0.01)
		box(Vector3(-0.8, y - 0.06, 0.41), Vector3(0.25, 0.06, 0.01), WHITE, 0.0)
	box(Vector3(0, 2.6, -0.35), Vector3(2.4, 0.08, 0.08), BLUE, 0.015)

func _crate() -> void:
	box(Vector3(0, 0.45, 0), Vector3(1.1, 0.9, 1.0), BLUE, 0.05)
	for x in [-0.52, 0.52]:
		for z in [-0.47, 0.47]:
			box(Vector3(x, 0.45, z), Vector3(0.14, 0.94, 0.14), DARK, 0.02)
	box(Vector3(0, 0.92, 0), Vector3(1.0, 0.06, 0.9), STEEL, 0.02)
	for i in 3:
		box(Vector3(-0.3 + i * 0.3, 0.96, 0), Vector3(0.08, 0.04, 0.7), DARK, 0.0)
	box(Vector3(0, 0.5, 0.51), Vector3(0.6, 0.4, 0.03), WHITE, 0.01)
	box(Vector3(-0.1, 0.58, 0.53), Vector3(0.3, 0.06, 0.01), BLACK, 0.0)
	box(Vector3(-0.15, 0.46, 0.53), Vector3(0.2, 0.05, 0.01), BLACK, 0.0)
	box(Vector3(0.18, 0.45, 0.53), Vector3(0.12, 0.12, 0.01), ORANGE, 0.0)
	box(Vector3(0.56, 0.5, 0), Vector3(0.03, 0.12, 0.5), BLACK, 0.0)

func _crate_small() -> void:
	box(Vector3(0, 0.3, 0), Vector3(0.8, 0.6, 0.65), WHITE, 0.04)
	box(Vector3(0, 0.45, 0), Vector3(0.84, 0.08, 0.69), DARK, 0.02)
	for x in [-0.25, 0.25]:
		box(Vector3(x, 0.42, 0.34), Vector3(0.1, 0.16, 0.04), YELLOW, 0.01)
	box(Vector3(0, 0.2, 0.33), Vector3(0.4, 0.08, 0.02), TEAL, 0.0)

## Open bin of scrap parts.
func _bin() -> void:
	box(Vector3(0, 0.25, 0), Vector3(1.8, 0.1, 1.1), DARK, 0.02)
	for z in [-0.55, 0.55]:
		box(Vector3(0, 0.55, z), Vector3(1.9, 0.7, 0.08), YELLOW, 0.02)
	for x in [-0.92, 0.92]:
		box(Vector3(x, 0.55, 0), Vector3(0.08, 0.7, 1.1), YELLOW, 0.02)
		for z in [-0.4, 0.4]:
			cyl(Vector3(x * 0.8, 0.1, z), 0.1, 0.08, BLACK, "x", 8)
	for i in 5:
		box(Vector3(-0.7 + i * 0.35, 0.55, 0.6), Vector3(0.06, 0.6, 0.04), DARK, 0.0)
	box(Vector3(0, 0.6, 0), Vector3(1.75, 0.1, 1.0), BLACK, 0.0)
	stripes(Vector3(0, 0.8, 0.625), 1.6, 0.1)

## Assembly bench. Top at 0.95.
func _bench() -> void:
	box(Vector3(0, 0.9, 0), Vector3(2.4, 0.1, 1.1), STEEL, 0.02)
	box(Vector3(0, 0.955, 0), Vector3(1.4, 0.01, 0.7), TEAL, 0.0)
	for x in [-1.1, 1.1]:
		for z in [-0.45, 0.45]:
			box(Vector3(x, 0.43, z), Vector3(0.1, 0.86, 0.1), DARK, 0.015)
	box(Vector3(0.7, 0.5, 0), Vector3(0.7, 0.7, 0.9), PAINT, 0.03)
	for i in 4:
		box(Vector3(0.7, 0.25 + i * 0.16, 0.46), Vector3(0.6, 0.12, 0.03), RED, 0.01)
		box(Vector3(0.7, 0.27 + i * 0.16, 0.48), Vector3(0.3, 0.03, 0.02), CHROME, 0.0)
	box(Vector3(-0.4, 0.2, 0), Vector3(1.4, 0.05, 0.9), DARK, 0.01)
	box(Vector3(-0.6, 0.38, 0), Vector3(0.6, 0.3, 0.5), BLUE, 0.02)
	# Tool board and screen.
	for x in [-1.1, 1.1]:
		box(Vector3(x, 1.5, -0.5), Vector3(0.08, 1.2, 0.08), DARK, 0.01)
	box(Vector3(0, 1.6, -0.52), Vector3(2.3, 0.8, 0.05), GREY, 0.01)
	box(Vector3(0, 2.12, -0.35), Vector3(2.4, 0.1, 0.45), DARK, 0.02)
	box(Vector3(0, 2.06, -0.3), Vector3(2.0, 0.03, 0.2), G_CYAN, 0.0)
	for i in 6:
		box(Vector3(-0.9 + i * 0.16, 1.6, -0.47), Vector3(0.05, 0.3 + (i % 3) * 0.08, 0.04), [CHROME, RED, YELLOW][i % 3], 0.0)
	box(Vector3(0.6, 1.6, -0.46), Vector3(0.8, 0.55, 0.06), BLACK, 0.01)
	box(Vector3(0.6, 1.6, -0.425), Vector3(0.7, 0.45, 0.01), SCREEN, 0.0)
	box(Vector3(0.5, 1.7, -0.415), Vector3(0.35, 0.04, 0.01), G_CYAN, 0.0)
	box(Vector3(0.55, 1.58, -0.415), Vector3(0.45, 0.04, 0.01), G_GREEN, 0.0)
	box(Vector3(-1.0, 1.05, 0.4), Vector3(0.2, 0.2, 0.25), BLUE, 0.02)

## Repair table a frame lies on, along x. Top at 0.8.
func _table() -> void:
	box(Vector3(0, 0.74, 0), Vector3(2.5, 0.12, 1.2), STEEL, 0.03)
	box(Vector3(0, 0.805, 0), Vector3(2.2, 0.02, 0.9), DARK, 0.0)
	box(Vector3(0, 0.4, 0), Vector3(0.7, 0.6, 0.6), GREY, 0.04)
	box(Vector3(0, 0.08, 0), Vector3(1.8, 0.16, 1.0), DARK, 0.03)
	for x in [-0.6, 0.6]:
		cyl(Vector3(x, 0.4, 0), 0.06, 0.6, CHROME, "y", 8)
		for z in [-0.62, 0.62]:
			box(Vector3(x, 0.8, z), Vector3(0.2, 0.2, 0.08), YELLOW, 0.02)
	box(Vector3(0, 0.74, 0.61), Vector3(2.2, 0.04, 0.02), G_CYAN, 0.0)

func _console() -> void:
	box(Vector3(0, 0.45, 0), Vector3(1.6, 0.9, 0.7), GREY, 0.04)
	box(Vector3(0, 1.0, 0.05), Vector3(1.7, 0.12, 0.8), DARK, 0.03, Vector3(0.3, 0, 0))
	for i in 6:
		box(Vector3(-0.6 + i * 0.16, 1.08, 0.15), Vector3(0.1, 0.04, 0.1), [G_GREEN, G_AMBER, G_CYAN][i % 3], 0.0, Vector3(0.3, 0, 0))
	cyl(Vector3(0.55, 1.1, 0.15), 0.09, 0.1, G_RED, "y", 10)
	box(Vector3(0, 1.6, -0.25), Vector3(1.6, 0.9, 0.14), DARK, 0.03)
	for x in [-0.38, 0.38]:
		box(Vector3(x, 1.6, -0.175), Vector3(0.68, 0.7, 0.02), SCREEN, 0.0)
		for i in 5:
			var h := 0.1 + ((i * 7 + int(x * 10 + 10)) % 5) * 0.08
			box(Vector3(x - 0.24 + i * 0.12, 1.32 + h * 0.5, -0.16), Vector3(0.07, h, 0.01), G_CYAN if x < 0 else G_AMBER, 0.0)
	vents(Vector3(0, 0.4, 0.36), 1.0, 5)
	box(Vector3(0, 0.05, 0), Vector3(1.7, 0.1, 0.8), BLACK, 0.02)

## Twin coolant tanks.
func _tanks() -> void:
	box(Vector3(0, 0.12, 0), Vector3(2.6, 0.24, 1.4), DARK, 0.04)
	for x in [-0.65, 0.65]:
		lathe(Vector3(x, 0.24, 0), [Vector2(0.45, 0), Vector2(0.55, 0.15), Vector2(0.55, 2.3), Vector2(0.4, 2.55), Vector2(0.15, 2.65)], WHITE, 16)
		for y in [0.7, 2.2]:
			cyl(Vector3(x, y, 0), 0.58, 0.14, TEAL, "y", 16)
		box(Vector3(x, 1.45, 0.55), Vector3(0.24, 1.1, 0.08), BLACK, 0.02)
		box(Vector3(x, 1.35 if x < 0 else 1.25, 0.595), Vector3(0.12, 0.8 if x < 0 else 0.6, 0.02), G_CYAN, 0.0)
		cyl(Vector3(x, 3.1, 0), 0.08, 0.5, STEEL, "y", 8)
	cyl(Vector3(0, 3.35, 0), 0.1, 1.5, STEEL, "x", 8)
	cyl(Vector3(0, 1.0, 0.3), 0.06, 0.6, BRASS, "x", 8)
	cyl(Vector3(0, 1.0, 0.42), 0.14, 0.04, RED, "z", 10)
	stripes(Vector3(0, 0.12, 0.71), 2.2, 0.14)

## Power stack.
func _reactor() -> void:
	lathe(Vector3.ZERO, [Vector2(1.0, 0), Vector2(1.0, 0.3), Vector2(0.8, 0.45), Vector2(0.8, 0.8)], DARK, 8)
	cyl(Vector3(0, 1.9, 0), 0.4, 2.2, G_CYAN, "y", 16)
	for i in 6:
		cyl(Vector3(0, 1.0 + i * 0.36, 0), 0.52, 0.1, BRASS, "y", 16)
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4.0
		box(Vector3(cos(a) * 0.7, 1.9, sin(a) * 0.7), Vector3(0.18, 2.3, 0.18), GREY, 0.03, Vector3(0, -a, 0))
	lathe(Vector3(0, 3.0, 0), [Vector2(0.85, 0), Vector2(0.85, 0.35), Vector2(0.5, 0.6), Vector2(0.2, 0.65)], GREY, 8)
	cyl(Vector3(0, 3.18, 0), 0.88, 0.1, YELLOW, "y", 8)
	cyl(Vector3(0, 4.6, 0), 0.12, 2.0, STEEL, "y", 8)
	box(Vector3(0, 0.6, 0.8), Vector3(0.5, 0.25, 0.1), BLACK, 0.02)
	box(Vector3(0, 0.6, 0.86), Vector3(0.36, 0.1, 0.02), G_GREEN, 0.0)

## Stamping press frame. The ram goes in separately.
func _press() -> void:
	box(Vector3(0, 0.45, 0), Vector3(2.4, 0.9, 1.6), DARK, 0.05)
	box(Vector3(0, 0.95, 0), Vector3(1.4, 0.12, 1.1), STEEL, 0.02)
	stripes(Vector3(0, 0.7, 0.81), 2.2, 0.2)
	for x in [-1.0, 1.0]:
		box(Vector3(x, 2.2, 0), Vector3(0.4, 2.8, 1.2), TEAL, 0.05)
		cyl(Vector3(x * 0.72, 2.1, 0), 0.07, 2.4, CHROME, "y", 8)
		box(Vector3(x, 2.0, 0.61), Vector3(0.1, 1.2, 0.02), G_AMBER, 0.0)
	box(Vector3(0, 3.8, 0), Vector3(2.6, 0.7, 1.4), TEAL, 0.06)
	cyl(Vector3(0, 4.5, 0), 0.4, 0.8, GREY, "y", 14)
	cyl(Vector3(0, 4.95, 0), 0.3, 0.12, DARK, "y", 14)
	cyl(Vector3(1.35, 3.8, 0), 0.45, 0.2, YELLOW, "x", 16)
	vents(Vector3(0, 3.8, 0.71), 1.4, 5)

## Press ram, origin at its face.
func _ram() -> void:
	box(Vector3(0, 0.25, 0), Vector3(1.5, 0.5, 1.0), GREY, 0.04)
	box(Vector3(0, 0.05, 0), Vector3(1.2, 0.14, 0.9), STEEL, 0.02)
	stripes(Vector3(0, 0.3, 0.51), 1.3, 0.2)
	cyl(Vector3(0, 1.2, 0), 0.18, 1.5, CHROME, "y", 10)

## Foot of a floor-mounted arm. Shoulder at 0.75.
func _arm_base() -> void:
	cyl(Vector3(0, 0.06, 0), 0.6, 0.12, DARK, "y", 8)
	lathe(Vector3(0, 0.12, 0), [Vector2(0.42, 0), Vector2(0.36, 0.4), Vector2(0.3, 0.45)], ORANGE, 12)
	cyl(Vector3(0, 0.6, 0), 0.32, 0.1, DARK, "y", 12)
	for i in 6:
		var a := TAU * i / 6.0
		cyl(Vector3(cos(a) * 0.5, 0.13, sin(a) * 0.5), 0.04, 0.04, CHROME, "y", 6)
	box(Vector3(0, 0.35, 0.4), Vector3(0.2, 0.1, 0.04), G_AMBER, 0.0)

## Safety railing, 2 m along x.
func _rail() -> void:
	for x in [-1.0, 1.0]:
		box(Vector3(x, 0.5, 0), Vector3(0.08, 1.0, 0.08), YELLOW, 0.015)
		box(Vector3(x, 0.03, 0), Vector3(0.22, 0.06, 0.22), DARK, 0.01)
	box(Vector3(0, 0.98, 0), Vector3(2.0, 0.07, 0.07), YELLOW, 0.015)
	box(Vector3(0, 0.55, 0), Vector3(2.0, 0.05, 0.05), YELLOW, 0.01)
	box(Vector3(0, 0.12, 0), Vector3(2.0, 0.14, 0.04), DARK, 0.0)

func _bollard() -> void:
	cyl(Vector3(0, 0.45, 0), 0.12, 0.9, YELLOW, "y", 10)
	cyl(Vector3(0, 0.65, 0), 0.125, 0.12, BLACK, "y", 10)
	cyl(Vector3(0, 0.04, 0), 0.2, 0.08, DARK, "y", 10)
	cyl(Vector3(0, 0.93, 0), 0.08, 0.06, G_AMBER, "y", 8)

## Stack of sheet metal on a pallet. Top at 0.7.
func _stack() -> void:
	for x in [-0.7, 0.0, 0.7]:
		box(Vector3(x, 0.07, 0), Vector3(0.15, 0.14, 1.2), CARD, 0.01)
	box(Vector3(0, 0.17, 0), Vector3(1.7, 0.06, 1.2), CARD, 0.01)
	for i in 6:
		box(Vector3((i % 2) * 0.04, 0.24 + i * 0.08, (i % 3) * 0.02), Vector3(1.5, 0.07, 1.0), STEEL if i % 2 else GREY, 0.01)
	for x in [-0.4, 0.4]:
		box(Vector3(x, 0.45, 0.01), Vector3(0.06, 0.5, 1.08), YELLOW, 0.0)

func _cart() -> void:
	box(Vector3(0, 0.55, 0), Vector3(1.0, 0.8, 0.6), RED, 0.03)
	box(Vector3(0, 0.98, 0), Vector3(1.06, 0.06, 0.66), DARK, 0.01)
	for i in 4:
		box(Vector3(0, 0.3 + i * 0.17, 0.31), Vector3(0.85, 0.13, 0.02), PAINT, 0.0)
		box(Vector3(0, 0.33 + i * 0.17, 0.33), Vector3(0.6, 0.03, 0.02), CHROME, 0.0)
	for x in [-0.4, 0.4]:
		for z in [-0.22, 0.22]:
			cyl(Vector3(x, 0.08, z), 0.08, 0.06, BLACK, "z", 8)
	box(Vector3(0.6, 0.85, 0), Vector3(0.05, 0.05, 0.5), CHROME, 0.0)
	box(Vector3(-0.2, 1.08, 0), Vector3(0.3, 0.14, 0.2), YELLOW, 0.02)

## Low block a frame sits against.
func _block() -> void:
	box(Vector3(0, 0.5, 0), Vector3(1.6, 1.0, 0.8), GREY, 0.05)
	box(Vector3(0, 1.03, 0), Vector3(1.7, 0.08, 0.9), DARK, 0.02)
	vents(Vector3(0.4, 0.55, 0.41), 0.5, 5)
	box(Vector3(-0.4, 0.7, 0.41), Vector3(0.4, 0.2, 0.02), SCREEN, 0.0)
	stripes(Vector3(0, 0.15, 0.41), 1.4, 0.14)

## Mouth the belt comes out of, opening toward +x.
func _tunnel() -> void:
	box(Vector3(-0.6, 1.5, -1.3), Vector3(2.4, 3.0, 0.4), GREY, 0.05)
	box(Vector3(-0.6, 1.5, 1.3), Vector3(2.4, 3.0, 0.4), GREY, 0.05)
	box(Vector3(-0.6, 3.2, 0), Vector3(2.6, 0.5, 3.2), DARK, 0.05)
	box(Vector3(-1.6, 1.5, 0), Vector3(0.2, 3.0, 2.4), BLACK, 0.0)
	for z in [-1.15, 1.15]:
		box(Vector3(0.65, 1.5, z), Vector3(0.2, 3.0, 0.3), YELLOW, 0.03)
		stripes(Vector3(0.76, 1.5, z), 2.8, 0.2, Vector3(0, PI / 2, PI / 2))
	for i in 7:
		box(Vector3(0.3, 1.95, -0.9 + i * 0.3), Vector3(0.03, 2.0, 0.26), GLASS, 0.0)
	box(Vector3(0.71, 3.2, 0), Vector3(0.03, 0.14, 2.0), G_AMBER, 0.0)
	vents(Vector3(-0.6, 1.6, 1.51), 1.4, 8)
	cyl(Vector3(-0.8, 3.7, 0.5), 0.3, 0.5, STEEL, "y", 12)
