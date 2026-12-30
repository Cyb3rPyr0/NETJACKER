extends Control
## Hex badge that fills clockwise: a dodge charge, or the reload mark over the player.

const Art := preload("res://scripts/render/hud/hud_art.gd")

var value: float = 0.0:
	set(v):
		v = clampf(v, 0.0, 1.0)
		if v != value:
			value = v
			queue_redraw()
var _reload := false

func _init(size_px: float = 46.0, reload: bool = false) -> void:
	_reload = reload
	custom_minimum_size = Vector2(size_px, size_px)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## 0 is spent, 1 is ready, between is refreshing.
func show_charge(share: float) -> void:
	value = share

func _draw() -> void:
	var c := size * 0.5
	var r := size.x * 0.5 - 4.0
	var hex := PackedVector2Array()
	for i in 6:
		hex.append(c + Vector2.from_angle(-PI * 0.5 + i * TAU / 6.0) * r)
	var ready := value >= 1.0 and not _reload
	var color := Art.GOLD if _reload else Art.CYAN
	draw_colored_polygon(hex, color if ready else Color(Art.INK, 0.85))
	Art.ring(self, hex, Art.INK, 7.0)
	Art.ring(self, hex, color if ready else Color(Art.DIM, 0.4), 3.0)
	if not ready and value > 0.0:
		var run := value * 6.0
		var line := PackedVector2Array([hex[0]])
		for i in 6:
			if run <= i:
				break
			line.append(hex[i].lerp(hex[(i + 1) % 6], minf(run - i, 1.0)))
		draw_polyline(line, color, 3.5, true)
	var ink := Art.INK if ready else Color(color, 0.8 if value > 0.0 else 0.45)
	if _reload:
		Art.slab(self, Rect2(c + Vector2(-r * 0.22, -r * 0.5), Vector2(r * 0.44, r * 0.7)), ink, 0.0, 0.0)
		draw_rect(Rect2(c + Vector2(-r * 0.22, r * 0.32), Vector2(r * 0.44, r * 0.18)), ink)
	else:
		Art.chevron(self, c + Vector2(-r * 0.18, 0), r * 0.32, ink, 3.5)
		Art.chevron(self, c + Vector2(r * 0.24, 0), r * 0.32, ink, 3.5)
