extends RefCounted
## The walkway from door to door on the later floors, planned before any furniture goes down.

const Guide := preload("res://scripts/render/env/env_guide.gd")
const MOST := 24

## Straight runs of the centre line, as [from, to].
static var runs: Array = []
static var half := 1.2
## Medallion where the runs meet, or where a lone run ends.
static var hub := Vector2.ZERO
static var hub_size := 0.0
## Open area of the same flooring.
static var plaza := Rect2()

static func clear() -> void:
	runs = []
	hub = Vector2.ZERO
	hub_size = 0.0
	plaza = Rect2()
	half = 0.0

static func active() -> bool:
	return not runs.is_empty() or hub_size > 0.0

static func plan(outline: PackedVector2Array, doors: Array, middle: Vector2, look: Dictionary, seed_value: int) -> void:
	clear()
	half = look.half
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 17 + 71
	Guide.wide = half
	Guide.plan(outline, doors, middle, [], [], rng)
	Guide.wide = 0.0
	var links: Dictionary = Guide.links
	# Carry each run on under the doorway.
	for door in doors:
		var at := Vector2i((door.position as Vector2).round())
		var out: Vector2i = door.dir
		if links.has(at):
			Guide._join(at, at + out)
			Guide._join(at + out, at + out * 2)
	_merge(links)
	var spot: Vector2i = Guide.hub_at
	var size: float = look.get("hub", 0.0)
	if size > 0.0 and not links.is_empty():
		var found := false
		if Guide.lone:
			found = true
		else:
			var low := INF
			for p in links:
				var bits: int = links[p]
				var ways := (bits & 1) + ((bits >> 1) & 1) + ((bits >> 2) & 1) + ((bits >> 3) & 1)
				if ways >= 3 and Vector2(p).distance_to(middle) < low:
					low = Vector2(p).distance_to(middle)
					spot = p
					found = true
			if not found and look.get("always", false):
				# Two doors joined straight through: the medallion sits on the run nearest the middle.
				for p in links:
					if Vector2(p).distance_to(middle) < low:
						low = Vector2(p).distance_to(middle)
						spot = p
						found = true
		if found:
			while size > half and (EnvShapes.wall_distance(outline, Vector2(spot)) < size + 0.4 or not Geometry2D.is_point_in_polygon(Vector2(spot), outline)):
				size -= 0.2
			if size > half:
				hub = Vector2(spot)
				hub_size = size
	Guide.clear()

## Straight runs from every door to a medallion in the middle of a special room.
static func spokes(doors: Array, look: Dictionary, size: float, stop: float = 0.0) -> void:
	clear()
	half = look.half
	hub = Vector2.ZERO
	hub_size = size
	for door in doors:
		var out := Vector2(door.dir)
		var at: Vector2 = door.position
		runs.append([at + out * 2.0, out * stop])

static func _merge(links: Dictionary) -> void:
	var keys: Array = links.keys()
	keys.sort()
	for way in [0, 2]:
		var step: Vector2i = Guide.WAYS[way]
		var bit: int = 1 << way
		var back: int = 1 << (way ^ 1)
		for p in keys:
			var bits: int = links[p]
			if bits & bit and not bits & back:
				var end: Vector2i = p
				while int(links.get(end, 0)) & bit:
					end += step
				if runs.size() < MOST:
					runs.append([Vector2(p), Vector2(end)])

## True when `area` comes within `spare` of the walkway.
static func touches(area: Rect2, spare: float = 0.0) -> bool:
	var grown := area.grow(spare)
	for run in runs:
		var r := Rect2(run[0], Vector2.ZERO).expand(run[1]).grow(half)
		if r.intersects(grown):
			return true
	if hub_size > 0.0:
		var near := hub.clamp(grown.position, grown.end)
		if near.distance_to(hub) < hub_size:
			return true
	return plaza.has_area() and plaza.intersects(grown)

static func paint(material: ShaderMaterial, look: Dictionary) -> void:
	var data := PackedVector4Array()
	for run in runs:
		data.append(Vector4(run[0].x, run[0].y, run[1].x, run[1].y))
	data.resize(MOST)
	material.set_shader_parameter("runs", data)
	material.set_shader_parameter("run_count", runs.size())
	material.set_shader_parameter("half_width", half)
	material.set_shader_parameter("rounding", look.get("round", 0.15))
	material.set_shader_parameter("repeat_len", look.get("repeat", 4.0))
	material.set_shader_parameter("hub", Vector4(hub.x, hub.y, hub_size, look.get("shape", 0.0)))
	material.set_shader_parameter("plaza", Vector4(plaza.get_center().x, plaza.get_center().y, plaza.size.x * 0.5, plaza.size.y * 0.5))
	material.set_shader_parameter("chase", look.get("chase", 0.0))
	material.set_shader_parameter("scroll", look.get("scroll", Vector2.ZERO))
