class_name EnvShapes
extends RefCounted
## Room outlines in metres, seen from above with north at the top.
## Corners sit on the 2 m tile grid and slanted walls run at 45 degrees, so tiles are only ever cut in half.

const WIDE: Array = [[-16, -11], [16, -11], [16, 11], [-16, 11]]
const OUTLINES: Dictionary = {
	"wide": WIDE,
	"small": [[-9, -9], [9, -9], [9, 9], [-9, 9]],
	"block": [[-10, -8], [10, -8], [10, 8], [-10, 8]],
	"hall": [[-14, -6], [14, -6], [14, 6], [-14, 6]],
	"l": [[-12, -10], [4, -10], [4, 2], [12, 2], [12, 10], [-12, 10]],
	"t": [[-12, -10], [12, -10], [12, -2], [6, -2], [6, 10], [-6, 10], [-6, -2], [-12, -2]],
	"plus": [[-6, -12], [6, -12], [6, -6], [14, -6], [14, 6], [6, 6], [6, 12], [-6, 12], [-6, 6], [-14, 6], [-14, -6], [-6, -6]],
	"u": [[-12, -10], [-6, -10], [-6, 4], [6, 4], [6, -10], [12, -10], [12, 10], [-12, 10]],
	"alcove": [[-12, -8], [12, -8], [12, 4], [6, 4], [6, 10], [-6, 10], [-6, 4], [-12, 4]],
	"twin": [[-14, -8], [-2, -8], [-2, -4], [2, -4], [2, -8], [14, -8], [14, 8], [2, 8], [2, 4], [-2, 4], [-2, 8], [-14, 8]],
	"notch": [[-12, -10], [12, -10], [12, 10], [4, 10], [4, 4], [-4, 4], [-4, 10], [-12, 10]],
	# Slanted walls.
	"cut": [[-12, -8], [8, -8], [12, -4], [12, 8], [-12, 8]],
	"octagon": [[-8, -8], [8, -8], [12, -4], [12, 4], [8, 8], [-8, 8], [-12, 4], [-12, -4]],
	"wedge": [[-6, -10], [6, -10], [14, -2], [14, 8], [-14, 8], [-14, -2]],
	"funnel": [[-14, -8], [14, -8], [14, 2], [6, 10], [-6, 10], [-14, 2]],
	"slant": [[-14, -8], [6, -8], [14, 0], [14, 8], [-6, 8], [-14, 0]],
	"chevron": [[-14, -10], [-8, -10], [0, -2], [8, -10], [14, -10], [14, -4], [2, 8], [-2, 8], [-14, -4]],
	"hourglass": [[-12, -10], [12, -10], [12, -6], [6, 0], [12, 6], [12, 10], [-12, 10], [-12, 6], [-6, 0], [-12, -6]],
	"zigzag": [[-14, -10], [-2, -10], [4, -4], [14, -4], [14, 10], [2, 10], [-4, 4], [-14, 4]],
	"star": [[-4, -12], [4, -12], [4, -8], [8, -4], [14, -4], [14, 4], [8, 4], [4, 8], [4, 12], [-4, 12], [-4, 8], [-8, 4], [-14, 4], [-14, -4], [-8, -4], [-4, -8]],
	"bend": [[-12, -10], [2, -10], [2, -4], [6, 0], [12, 0], [12, 10], [-6, 10], [-12, 4]],
	"barge": [[-10, -6], [10, -6], [14, -2], [14, 2], [10, 6], [-10, 6], [-14, 2], [-14, -2]],
	# One room each. Fights never use these.
	"shop": [[-4, -7], [4, -7], [7, -4], [10, -4], [10, 4], [7, 7], [-7, 7], [-10, 4], [-10, -4], [-7, -4]],
	"item": [[-2, -10], [2, -10], [10, -2], [10, 2], [2, 10], [-2, 10], [-10, 2], [-10, -2]],
	"challenge": [[-10, -12], [10, -12], [14, -8], [14, 8], [10, 12], [-10, 12], [-14, 8], [-14, -8]],
	"cache": [[-2, -4], [2, -4], [4, -2], [4, 2], [2, 4], [-2, 4], [-4, 2], [-4, -2]],
	"malware": [[-9, -8], [9, -8], [9, 8], [-9, 8]],
	"boss": [
		[-4, -14], [4, -14], [4, -12], [10, -12], [16, -6], [16, -4], [18, -4], [18, 4], [16, 4], [16, 6], [10, 12], [4, 12],
		[4, 14], [-4, 14], [-4, 12], [-10, 12], [-16, 6], [-16, 4], [-18, 4], [-18, -4], [-16, -4], [-16, -6], [-10, -12], [-4, -12],
	],
}

## Each floor gives its special rooms shapes of their own. Door walls stay where the first outlines had them.
const THEMED: Dictionary = {
	"forge": {
		"challenge": [[-14, -8], [-10, -12], [10, -12], [14, -8], [14, 8], [10, 12], [-10, 12], [-14, 8]],
		"shop": [[-10, -7], [10, -7], [10, 7], [-10, 7]],
		"item": [[-8, -10], [8, -10], [10, -8], [10, 8], [8, 10], [-8, 10], [-10, 8], [-10, -8]],
		"boss": [[-14, -14], [14, -14], [18, -10], [18, 10], [14, 14], [-14, 14], [-18, 10], [-18, -10]],
	},
	"undercity": {
		"challenge": [[-14, -4], [-6, -12], [6, -12], [14, -4], [14, 4], [6, 12], [-6, 12], [-14, 4]],
		"shop": [[-6, -7], [6, -7], [10, -3], [10, 3], [6, 7], [-6, 7], [-10, 3], [-10, -3]],
		"item": [[-4, -10], [4, -10], [10, -4], [10, 4], [4, 10], [-4, 10], [-10, 4], [-10, -4]],
		"boss": [[-10, -14], [10, -14], [18, -6], [18, 6], [10, 14], [-10, 14], [-18, 6], [-18, -6]],
	},
	"clinic": {
		"challenge": [[-14, -6], [-10, -6], [-10, -10], [-6, -10], [-6, -12], [6, -12], [6, -10], [10, -10], [10, -6], [14, -6], [14, 6], [10, 6], [10, 10], [6, 10], [6, 12], [-6, 12], [-6, 10], [-10, 10], [-10, 6], [-14, 6]],
		"shop": [[-8, -7], [8, -7], [8, -5], [10, -5], [10, 5], [8, 5], [8, 7], [-8, 7], [-8, 5], [-10, 5], [-10, -5], [-8, -5]],
		"item": [[-4, -10], [4, -10], [4, -8], [8, -8], [8, -4], [10, -4], [10, 4], [8, 4], [8, 8], [4, 8], [4, 10], [-4, 10], [-4, 8], [-8, 8], [-8, 4], [-10, 4], [-10, -4], [-8, -4], [-8, -8], [-4, -8]],
		"boss": [[-8, -14], [8, -14], [8, -12], [14, -12], [14, -8], [18, -8], [18, 8], [14, 8], [14, 12], [8, 12], [8, 14], [-8, 14], [-8, 12], [-14, 12], [-14, 8], [-18, 8], [-18, -8], [-14, -8], [-14, -12], [-8, -12]],
	},
	"vault": {
		"challenge": [[-14, -8], [-10, -8], [-10, -12], [10, -12], [10, -8], [14, -8], [14, 8], [10, 8], [10, 12], [-10, 12], [-10, 8], [-14, 8]],
		"shop": [[-8, -7], [8, -7], [10, -5], [10, 5], [8, 7], [-8, 7], [-10, 5], [-10, -5]],
		"item": [[-6, -10], [6, -10], [6, -8], [8, -8], [8, -6], [10, -6], [10, 6], [8, 6], [8, 8], [6, 8], [6, 10], [-6, 10], [-6, 8], [-8, 8], [-8, 6], [-10, 6], [-10, -6], [-8, -6], [-8, -8], [-6, -8]],
		"boss": [[-14, -14], [14, -14], [14, -10], [18, -10], [18, 10], [14, 10], [14, 14], [-14, 14], [-14, 10], [-18, 10], [-18, -10], [-14, -10]],
	},
}

## Room kinds that always use their own outline and interior.
const SPECIAL: Array[String] = ["shop", "item", "boss", "cache", "challenge", "malware"]
const MIDDLE_GAP := 1.6
const MIDDLE_SEARCH_GAP := 2.4

static func outline(shape_name: String, biome: String = "forge") -> PackedVector2Array:
	var points := PackedVector2Array()
	var themed: Dictionary = THEMED.get(biome, {})
	if EnvPanels.Later.has(biome):
		themed = EnvPanels.Later.LOOKS[biome].SHAPES
	for corner in themed.get(shape_name, OUTLINES.get(shape_name, WIDE)):
		points.append(Vector2(corner[0], corner[1]))
	return points

static func wall_distance(points: PackedVector2Array, at: Vector2) -> float:
	var nearest: float = INF
	for i in points.size():
		nearest = minf(nearest, at.distance_to(Geometry2D.get_closest_point_to_segment(at, points[i], points[(i + 1) % points.size()])))
	return nearest

## Where walkways meet and rewards land. Some outlines bend around the centre, so it moves to open floor nearby.
static func middle(points: PackedVector2Array) -> Vector2:
	if Geometry2D.is_point_in_polygon(Vector2.ZERO, points) and wall_distance(points, Vector2.ZERO) >= MIDDLE_GAP:
		return Vector2.ZERO
	return _nearest_open(points, Vector2.ZERO, func(at: Vector2) -> bool: return wall_distance(points, at) >= MIDDLE_SEARCH_GAP)

## The quiet corner for the secret stash: north-west, beside a wall, clear of doors and walkways.
static func stash(points: PackedVector2Array, doors: Array, centre: Vector2) -> Vector2:
	var corner: Vector2 = points[0]
	for point in points:
		corner = corner.min(point)
	return _nearest_open(points, corner, func(at: Vector2) -> bool:
		var wall: float = wall_distance(points, at)
		if wall < 1.0 or wall > 1.9 or EnvFloor.on_path(at, doors, centre, 0.6):
			return false
		return doors.all(func(door: Dictionary) -> bool: return at.distance_to(door.position) > 3.2))

static func _nearest_open(points: PackedVector2Array, to: Vector2, fits: Callable) -> Vector2:
	var low: Vector2 = points[0]
	var high: Vector2 = points[0]
	for point in points:
		low = low.min(point)
		high = high.max(point)
	var spots: Array[Vector2] = []
	for x in range(ceili(low.x), floori(high.x) + 1):
		for y in range(ceili(low.y), floori(high.y) + 1):
			spots.append(Vector2(x, y))
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(to) < b.distance_squared_to(to))
	for spot in spots:
		if Geometry2D.is_point_in_polygon(spot, points) and fits.call(spot):
			return spot
	return to
