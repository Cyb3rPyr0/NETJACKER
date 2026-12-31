extends RefCounted
## HUD colours, type and the shapes every screen is drawn with.

const FONT: FontFile = preload("res://assets/fonts/ui.ttf")
const FONT_BOLD: FontFile = preload("res://assets/fonts/ui_bold.ttf")
const FONT_SLANT: FontFile = preload("res://assets/fonts/ui_slant.ttf")
const LOGO: Texture2D = preload("res://assets/ui/netjacker_title.png")
const CYAN := Color(0.16, 0.9, 1.0)
const DIM := Color(0.62, 0.72, 0.84)
## The logo's magenta, lifted a little so small text reads.
const PINK := Color(1.0, 0.16, 0.6)
const GOLD := Color(1.0, 0.78, 0.24)
const PALE := Color(0.93, 0.95, 1.0)
const INK := Color(0.02, 0.015, 0.05)
const SHADE := Color(0.03, 0.025, 0.07)
## How far slanted shapes lean, across per unit up.
const LEAN := 0.35

const HEARTS: Array[Texture2D] = [
	preload("res://assets/ui/hud/heart_empty.png"),
	preload("res://assets/ui/hud/heart_half.png"),
	preload("res://assets/ui/hud/heart_full.png"),
]
const SCRAP: Texture2D = preload("res://assets/ui/hud/scrap.png")
const DATA: Texture2D = preload("res://assets/ui/hud/data.png")
const NETCOIN: Texture2D = preload("res://assets/ui/hud/netcoin.png")
const MINT := Color(0.3, 0.95, 0.6)
const VIOLET := Color(0.78, 0.58, 1.0)
const KEY: Texture2D = preload("res://assets/ui/hud/key.png")

static func label(text: String, size: int, color: Color, bold: bool = false) -> Label:
	var made := Label.new()
	made.text = text
	made.add_theme_font_override("font", FONT_BOLD if bold else FONT)
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", color)
	outline(made)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made

## Leaning heavy type for headings and big numbers.
static func slant(text: String, size: int, color: Color = PALE) -> Label:
	var made := label(text, size, color, true)
	made.add_theme_font_override("font", FONT_SLANT)
	return made

## Page heading: big leaning type with a hard magenta shadow and slashes either side.
static func title(text: String, size: int = 44, color: Color = PALE) -> Label:
	var made := slant(text, size, color)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.custom_minimum_size.y = size * 1.35
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	shadow(made, maxf(size * 0.07, 2.0))
	made.draw.connect(func() -> void:
		var half: float = FONT_SLANT.get_string_size(made.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5
		var h: float = size * 0.42
		var y: float = made.size.y * 0.5 - h * 0.5
		var mid: float = made.size.x * 0.5
		slashes(made, Vector2(mid - half - h * 2.03 - 16.0, y), h, 3, PINK)
		slashes(made, Vector2(mid + half + 14.0, y), h, 3, CYAN))
	return made

static func shadow(text: Control, by: float, color: Color = PINK) -> void:
	text.add_theme_color_override("font_shadow_color", color)
	text.add_theme_constant_override("shadow_offset_x", roundi(by))
	text.add_theme_constant_override("shadow_offset_y", roundi(by))
	text.add_theme_constant_override("shadow_outline_size", 7)

## Small section heading with a magenta tick and a line running out to the right.
static func section(text: String, size: int = 17, color: Color = CYAN) -> Label:
	var made := slant(text, size, color)
	made.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var pad := padding(0, 0, 0)
	pad.content_margin_left = size * 0.9
	made.add_theme_stylebox_override("normal", pad)
	made.draw.connect(func() -> void:
		var h: float = size * 0.62
		var y: float = made.size.y - size * 0.6 - h * 0.5
		slab(made, Rect2(0, y, size * 0.55, h), PINK)
		var from: float = size * 0.9 + FONT_SLANT.get_string_size(made.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 10.0
		if made.size.x - from > 12.0:
			fade(made, Vector2(from, y + h * 0.5), Vector2(made.size.x - from, 2.0), Color(color, 0.7)))
	return made

## A faint line under a row of figures.
static func ruled(row: Control) -> Control:
	row.draw.connect(func() -> void: row.draw_rect(Rect2(0, row.size.y - 1.0, row.size.x, 1.0), Color(DIM, 0.16)))
	return row

static func icon(texture: Texture2D, size: float) -> TextureRect:
	var made := TextureRect.new()
	made.texture = texture
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	made.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	made.custom_minimum_size = Vector2(size, size)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made

static func padding(sides: float, top: float, bottom: float) -> StyleBoxEmpty:
	var box := StyleBoxEmpty.new()
	box.content_margin_left = sides
	box.content_margin_right = sides
	box.content_margin_top = top
	box.content_margin_bottom = bottom
	return box

## Dark rim that keeps text readable straight on the picture. Only the two left HUD readouts have a panel behind them.
static func outline(text: Control) -> void:
	text.add_theme_color_override("font_outline_color", INK)
	text.add_theme_constant_override("outline_size", 7)

## Invisible container with some space around its content.
static func group(sides: float = 0.0, top: float = 0.0, bottom: float = 0.0) -> PanelContainer:
	var made := PanelContainer.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_theme_stylebox_override("panel", padding(sides, top, bottom))
	return made

## See-through black backing for a HUD readout: a box with its top right corner cut off.
## `bleed` runs it out to the left edge of the screen.
static func backing(item: CanvasItem, rect: Rect2, by: float, bleed: float = 0.0) -> void:
	var a := rect.position - Vector2(bleed, 0)
	var b := rect.end
	var c1 := Vector2(b.x - by, a.y)
	var c2 := Vector2(b.x, a.y + by)
	item.draw_colored_polygon(PackedVector2Array([a, c1, c2, b, Vector2(a.x, b.y)]), Color(0, 0, 0, 0.5))
	item.draw_polyline(PackedVector2Array([a, c1, c2, b, Vector2(a.x, b.y)]), Color(PALE, 0.14), 1.5, true)
	item.draw_line(c1, c2, Color(CYAN, 0.8), 2.5, true)
	var off := Vector2(5, -5)
	item.draw_line(c1.lerp(c2, 0.2) + off, c1.lerp(c2, 0.6) + off, Color(PINK, 0.85), 2.5, true)

## Corners of a box leaning right, inside `rect`.
static func leaning(rect: Rect2, lean: float = -1.0) -> PackedVector2Array:
	var by: float = minf(rect.size.y * LEAN if lean < 0.0 else lean, rect.size.x * 0.5)
	return PackedVector2Array([rect.position + Vector2(by, 0), Vector2(rect.end.x, rect.position.y), rect.end - Vector2(by, 0), Vector2(rect.position.x, rect.end.y)])

## Corners of a box with its top left and bottom right corners cut off.
static func cut(rect: Rect2, by: float) -> PackedVector2Array:
	var a := rect.position
	var b := rect.end
	return PackedVector2Array([a + Vector2(by, 0), Vector2(b.x, a.y), Vector2(b.x, b.y - by), Vector2(b.x - by, b.y), Vector2(a.x, b.y), a + Vector2(0, by)])

static func slab(item: CanvasItem, rect: Rect2, color: Color, rim: float = 0.0, lean: float = -1.0) -> void:
	if rect.size.x < 1.0 or rect.size.y < 1.0:
		return
	var shape := leaning(rect, lean)
	if rim > 0.0:
		var by: float = minf(rect.size.y * LEAN if lean < 0.0 else lean, rect.size.x * 0.5)
		item.draw_colored_polygon(leaning(rect.grow(rim), by + rim * 2.0 * by / rect.size.y), Color(INK, color.a))
	item.draw_colored_polygon(shape, color)

static func ring(item: CanvasItem, shape: PackedVector2Array, color: Color, width: float = 2.0) -> void:
	var loop := shape.duplicate()
	loop.append(shape[0])
	loop.append(shape[1])
	item.draw_polyline(loop, color, width, true)

## A row of short leaning strokes.
static func slashes(item: CanvasItem, at: Vector2, h: float, count: int, color: Color, rim: float = 0.0) -> void:
	var w: float = maxf(h * 0.75, 4.0)
	for i in count:
		slab(item, Rect2(at + Vector2(i * w * 0.85, 0), Vector2(w, h)), Color(color, color.a * (1.0 - i * 0.8 / maxf(count, 3.6))), rim, w * 0.5)

## A strip that fades out to the right, or to the left when `size.x` is negative.
static func fade(item: CanvasItem, from: Vector2, size: Vector2, color: Color) -> void:
	var clear := Color(color, 0.0)
	item.draw_polygon(PackedVector2Array([from, from + Vector2(size.x, 0), from + size, from + Vector2(0, size.y)]), PackedColorArray([color, clear, clear, color]))

## Open corners around `rect`.
static func brackets(item: CanvasItem, rect: Rect2, arm: float, color: Color, width: float = 2.0) -> void:
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var at := rect.position + rect.size * c
		var way := Vector2.ONE - c * 2.0
		item.draw_polyline(PackedVector2Array([at + Vector2(way.x * arm, 0), at, at + Vector2(0, way.y * arm)]), color, width)

## A chevron pointing right, or left with a negative `size`.
static func chevron(item: CanvasItem, at: Vector2, size: float, color: Color, width: float = 3.0) -> void:
	var h := absf(size)
	item.draw_polyline(PackedVector2Array([at + Vector2(-size * 0.5, -h), at + Vector2(size * 0.5, 0), at + Vector2(-size * 0.5, h)]), color, width, true)

## Buttons are plain text. The one in focus or under the mouse lights up between open marks.
## `mark` is "sides", "left" for a left-aligned menu, "under" for a small value, or "" for none.
static func bare_button(button: Button, font: FontFile, size: int, color: Color, lit: Color, mark: String = "sides") -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.mouse_entered.connect(func() -> void:
		if not button.disabled and not button.has_focus():
			preload("res://scripts/render/test_sfx.gd").cue(button, "ui-hover", -8.0, 1.0, 0.03, 0.05))
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", size)
	outline(button)
	button.add_theme_color_override("font_color", color)
	for state in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, lit)
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		var pad := padding(30.0 if mark == "sides" else 12.0, 4.0, 4.0)
		if mark == "left":
			pad.content_margin_left = size * 1.5
		button.add_theme_stylebox_override(state, pad)
	if mark == "":
		return
	button.focus_entered.connect(func() -> void:
		button.set_meta("lit_at", Time.get_ticks_msec())
		var sweep := button.create_tween()
		sweep.tween_method(func(_x: float) -> void: button.queue_redraw(), 0.0, 1.0, 0.2))
	button.draw.connect(func() -> void: _mark(button, font, mark))

static func _mark(button: Button, font: FontFile, mark: String) -> void:
	if button.disabled or not (button.has_focus() or button.is_hovered()):
		return
	var k := 1.0 - pow(1.0 - clampf((Time.get_ticks_msec() - int(button.get_meta("lit_at", 0))) / 180.0, 0.0, 1.0), 3.0)
	var px: int = button.get_theme_font_size("font_size")
	var wide: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var mid := button.size * 0.5
	var h: float = px * 0.8
	match mark:
		"left":
			var left: float = px * 1.5
			fade(button, Vector2(6, mid.y - h * 0.85), Vector2((wide + left + 90.0) * k, h * 1.7), Color(PINK, 0.38))
			slab(button, Rect2(2, mid.y - h * 0.85, 16, h * 1.7), PINK, 0.0, 8.0)
			fade(button, Vector2(4, mid.y + h * 0.85), Vector2((wide + left + 40.0) * k, 2.0), PINK)
			chevron(button, Vector2(left - 14.0 - (1.0 - k) * 8.0, mid.y), h * 0.42, PINK, 4.0)
		"under":
			var w: float = maxf(wide + 24.0, 60.0) * k
			slab(button, Rect2(mid.x - w * 0.5, mid.y + h * 0.75, w, 3.0), PINK)
		_:
			var reach: float = wide * 0.5 + 16.0 + (1.0 - k) * 14.0
			slab(button, Rect2(mid.x - reach - 8.0, mid.y - h * 0.5, 12.0, h), PINK, 0.0, 6.0)
			slab(button, Rect2(mid.x + reach - 4.0, mid.y - h * 0.5, 12.0, h), PINK, 0.0, 6.0)
			var w: float = (wide + 20.0) * k
			fade(button, Vector2(mid.x, mid.y + h * 0.8), Vector2(w * 0.5, 2.0), PINK)
			fade(button, Vector2(mid.x, mid.y + h * 0.8), Vector2(-w * 0.5, 2.0), PINK)

## A leaning slider with a bright handle.
static func slider(bar: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(DIM, 0.22)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	track.skew = Vector2(0.4, 0)
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = CYAN
	var lit := track.duplicate() as StyleBoxFlat
	lit.bg_color = PINK
	bar.add_theme_stylebox_override("slider", track)
	bar.add_theme_stylebox_override("grabber_area", fill)
	bar.add_theme_stylebox_override("grabber_area_highlight", lit)
	bar.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var image := Image.create(20, 28, false, Image.FORMAT_RGBA8)
	for y in 28:
		for x in 20:
			var at := x - (27 - y) * 0.3
			if at >= 0.0 and at < 11.0:
				image.set_pixel(x, y, INK if at < 2.0 or at > 9.0 or y < 2 or y > 25 else PALE)
	var handle := ImageTexture.create_from_image(image)
	for state in ["grabber", "grabber_highlight", "grabber_disabled"]:
		bar.add_theme_icon_override(state, handle)
