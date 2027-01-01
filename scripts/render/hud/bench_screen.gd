extends "res://scripts/render/hud/record_screen.gd"
## The two workshop stations. The weapons bench sells weapons for good and picks the one runs start with.
## The assembly table does the same for basic body mods. Both recolour what they handle.

## Asks the room to put the saved loadout on the player.
signal wear(build: Dictionary)
## Asks the room to take up new colours.
signal painted

const POOL: ItemPool = preload("res://data/items/floor_1_item_pool.tres")
const ItemView := preload("res://scripts/render/hud/item_view.gd")
const BodyView := preload("res://scripts/render/hud/body_view.gd")
const Paint := preload("res://scripts/render/paint.gd")
const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const ICON := Vector2i(120, 96)
## Followed by a slot, names that slot's default part.
const DEFAULT := "default:"

var player: Node
var _assembly := false
var _colours := false
var _focus := ""
var _said := ""
var _said_tint := GOOD
var _dirty := false
var _unsaved := 0.0

var _stage := VBoxContainer.new()
var _body: BodyView
var _gun: ItemView
var _guns: Array[Resource] = []
var _gun_at := 0
var _gun_name: Label
var _picker: HBoxContainer
var _hint: Label

var _channel := "primary"
var _hsv := Vector3.ZERO
var _bars: Array[HSlider] = []
var _marks: Array[Control] = []

var _icons: Dictionary = {}
var _queue: Array[String] = []
var _waiting: Dictionary = {}
var _baker: ItemView
var _baking := false
var _cells: Dictionary = {}
var _name: Label
var _text: Label
var _act: Button
var _purse: Label
var _status: Label
var _mouse := false
func _ready() -> void:
	super()
	_stage.position = Vector2(30, 22)
	_stage.size = Vector2(400, 676)
	_stage.alignment = BoxContainer.ALIGNMENT_CENTER
	_stage.add_theme_constant_override("separation", 10)
	_stage.visible = false
	page.get_parent().add_child(_stage)
	_body = BodyView.new()
	_body.custom_minimum_size = Vector2(400, 533)
	_stage.add_child(_body)
	_gun = ItemView.new(Vector2i(600, 420))
	_gun.zoom = 1.15
	_gun.custom_minimum_size = Vector2(400, 280)
	_stage.add_child(_gun)
	_picker = _row(_stage, 0, true)
	_picker.add_child(_button("<", _next_gun.bind(-1), 24))
	_gun_name = Art.slant("", 20, Art.GOLD)
	_gun_name.custom_minimum_size.x = 240
	_gun_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gun_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_gun_name.clip_text = true
	_picker.add_child(_gun_name)
	_picker.add_child(_button(">", _next_gun.bind(1), 24))
	_hint = _note(_stage, "", Art.DIM, 14)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_baker = ItemView.new(ICON, true)
	_baker.modulate.a = 0.0
	root.add_child(_baker)

func open(assembly := false) -> void:
	_assembly = assembly
	_colours = false
	_channel = "primary"
	_focus = str(Run.records.fitted.get("hat", DEFAULT + "hat")) if assembly else Run.records.loadout
	_said = ""
	_guns = [load(Records.PISTOL)]
	for w in POOL.all_weapons():
		if w != null and not _guns.has(w):
			_guns.append(w)
	_gun_at = maxi(_guns.find(Run.records.start_weapon()), 0)
	_open()
	_build()

func close() -> void:
	if not visible:
		return
	_settle()
	_body.stop()
	_gun.clear()
	_stage.visible = false
	_queue.clear()
	_waiting.clear()
	_cells.clear()
	super.close()

func _process(delta: float) -> void:
	super(delta)
	if not visible:
		return
	if _unsaved > 0.0:
		_unsaved -= delta
		if _unsaved <= 0.0:
			_unsaved = 0.0
			Run.records.save()
	if _gun.visible and _stage.visible:
		_gun.turn.rotation.y = sin(Time.get_ticks_msec() * 0.0008) * 0.45

## Passes colour changes on to the world.
func _settle() -> void:
	if _unsaved > 0.0:
		_unsaved = 0.0
		Run.records.save()
	if _dirty:
		_dirty = false
		Paint.stamp += 1
		_icons.clear()
		painted.emit()

func _what() -> String:
	return "body" if _assembly else "weapon"

func _build() -> void:
	_empty(page)
	_cells.clear()
	_waiting.clear()
	_queue.clear()
	_bars.clear()
	_marks.clear()
	_status = null
	_show_stage()
	var head := _row(page, 10)
	var title := Art.slant("ASSEMBLY TABLE" if _assembly else "WEAPONS BENCH", 34)
	Art.shadow(title, 3.0)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Art.icon(Art.DATA if _assembly else Art.NETCOIN, 36))
	var purse := "INF" if Run.test_mode else str(Run.records.data if _assembly else Run.records.netcoin)
	_purse = Art.slant(("%s DATA" if _assembly else "%s NETCOIN") % purse, 28, Art.VIOLET if _assembly else Art.MINT)
	_purse.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_purse)
	var tabs := _row(page, 0)
	tabs.add_child(_tab("BODY MODS" if _assembly else "WEAPONS", not _colours, _switch.bind(false)))
	tabs.add_child(_tab("COLOURS", _colours, _switch.bind(true)))
	var grab: Control
	if _colours:
		grab = _build_colours()
	elif _assembly:
		grab = _build_mods()
	else:
		grab = _build_weapons()
	var bar := _row(page, 6, true)
	if _colours:
		bar.add_child(_button("RANDOMISE", _random_paint, 20))
		bar.add_child(_button("DEFAULT", _paint.bind(""), 20))
		bar.add_child(_button("RESET ALL", _reset_paint, 20))
	var done := _button("DONE", leave, 22)
	bar.add_child(done)
	(grab if grab != null else done).grab_focus()

func _switch(colours: bool) -> void:
	if colours == _colours:
		return
	_settle()
	_colours = colours
	_said = ""
	_build()

func _show_stage() -> void:
	var staged := _assembly or _colours
	_stage.visible = staged
	_body.visible = _assembly
	_gun.visible = staged and not _assembly
	_picker.visible = _gun.visible
	if staged:
		sheet.hide_sheet()
	else:
		sheet.show_build(Sheet.snapshot(player), true, "LOADOUT")
	if _assembly:
		_dress()
		_hint.text = "DRAG TO TURN"
	else:
		_body.stop()
	if _gun.visible:
		_show_gun()
		_hint.text = "PREVIEW ON ANY WEAPON"
	else:
		_gun.clear()

func _dress(trying := "") -> void:
	var worn := Parts.worn(Records.items({"chips": Run.records.start_mods()}, "chips"))
	if trying.begins_with(DEFAULT):
		worn.erase(_slot_of(trying))
	elif trying != "":
		var mod := load(trying) as ChipData
		worn[mod.part_slot] = mod.id
	_body.dress(worn)

func _show_gun() -> void:
	_gun.show_item(_guns[_gun_at])
	_gun_name.text = str(_guns[_gun_at].get("display_name")).to_upper()

func _next_gun(by: int) -> void:
	_gun_at = posmod(_gun_at + by, _guns.size())
	_show_gun()

func _say(text: String, tint := GOOD) -> void:
	_said = text
	_said_tint = tint
	if _status != null:
		_status.text = text
		_status.add_theme_color_override("font_color", tint)

func _add_status() -> void:
	_status = Art.slant(_said, 16, _said_tint)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.custom_minimum_size.y = 24
	page.add_child(_status)

# Weapons

func _build_weapons() -> Control:
	_note(page, "Challenge rooms pay Netcoin. Take the workshop portal after a boss to keep it. Weapons bought here are yours for good, and every run starts with the one equipped.", Art.DIM, 15)
	var list := _scroll(page)
	list.add_theme_constant_override("separation", 6)
	var paths: Array = [Records.PISTOL]
	paths.append_array(Records.BENCH.keys())
	var grab: Button
	for path: String in paths:
		var b := _offer(list, path)
		if path == _focus:
			grab = b
	_add_status()
	return grab

func _offer(list: Control, path: String) -> Button:
	var r: Records = Run.records
	var w := load(path) as WeaponData
	var owned := r.owns(path)
	var on := r.loadout == path
	var price := int(Records.BENCH.get(path, 0))
	var row := _row(list, 14)
	row.custom_minimum_size.y = 96
	row.draw.connect(func() -> void:
		if on:
			Art.fade(row, Vector2.ZERO, row.size, Color(Art.CYAN, 0.22))
			Art.slab(row, Rect2(0, 8, 8, row.size.y - 16), Art.CYAN, 0.0, 4.0)
		row.draw_rect(Rect2(0, row.size.y - 1, row.size.x, 1), Color(Art.DIM, 0.16)))
	var pic: TextureRect
	if Paint.chosen("weapon").is_empty():
		pic = Art.icon(load("res://assets/ui/hud/gun_%s.png" % path.get_file().get_basename()), 80)
	else:
		var live := ItemView.new(Vector2i(255, 120), true)
		live.show_item(w)
		pic = live
	pic.custom_minimum_size = Vector2(170, 80)
	row.add_child(pic)
	var info := _col(row, 2)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_child(Art.slant(w.display_name.to_upper(), 24, Art.CYAN if on else Art.GOLD))
	_note(info, POOL._weapon_text(w), Art.PALE, 15)
	var state := "EQUIPPED" if on else ("OWNED" if owned else "%d NETCOIN" % price)
	info.add_child(Art.label(state, 14, Art.CYAN if on else (GOOD if owned else Art.MINT), true))
	var text := "IN USE" if on else ("EQUIP" if owned else "BUY")
	var b := _button(text, _use.bind(path), 20, 170)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not owned and r.netcoin < price:
		b.add_theme_color_override("font_color", Color(Art.DIM, 0.5))
	row.add_child(b)
	return b

func _use(path: String) -> void:
	var r: Records = Run.records
	_focus = path
	var title := str(load(path).get("display_name")).to_upper()
	if r.loadout == path:
		return
	if r.owns(path):
		r.choose(path)
		Sfx.cue(self, "equip", -6.0)
		_said = "%s EQUIPPED" % title
	elif r.buy(path):
		Sfx.cue(self, "buy", -5.0)
		_said = "%s BOUGHT AND EQUIPPED" % title
	else:
		Sfx.cue(self, "denied", -7.0)
		_said = "NEED %d MORE NETCOIN" % (int(Records.BENCH[path]) - r.netcoin)
		_said_tint = Art.PINK
		_build()
		return
	_said_tint = GOOD
	_gun_at = maxi(_guns.find(r.start_weapon()), 0)
	Run.data_changed.emit()
	wear.emit({})
	_build()

# Body mods

func _build_mods() -> Control:
	_note(page, "Body mods bought here are yours for good. Fit one per slot and every run starts with them.", Art.DIM, 15)
	var list := _scroll(page)
	list.add_theme_constant_override("separation", 3)
	var row: HBoxContainer
	var slot := ""
	for path: String in Records.MODS:
		if _slot_of(path) != slot:
			slot = _slot_of(path)
			row = _row(list, 6)
			var tag := Art.slant(str(Sheet.SLOT_NAMES.get(slot, slot)), 14, Art.DIM)
			tag.custom_minimum_size.x = 58
			tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(tag)
			_mod_cell(row, DEFAULT + slot)
		_mod_cell(row, path)
	var info := _row(page, 10)
	info.custom_minimum_size.y = 64
	var words := _col(info, 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	_name = Art.slant("", 21, Art.GOLD)
	words.add_child(_name)
	_text = _note(words, "", Art.PALE, 15)
	_act = _button("", func() -> void: _use_mod(_focus), 20, 220)
	_act.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_child(_act)
	_add_status()
	_pick(_focus)
	return _cells[_focus]

func _slot_of(path: String) -> String:
	return path.trim_prefix(DEFAULT) if path.begins_with(DEFAULT) else (load(path) as ChipData).part_slot

func _title_of(path: String) -> String:
	if path.begins_with(DEFAULT):
		var slot := _slot_of(path)
		return "NO HAT" if slot == "hat" else "FRAME " + str(Sheet.SLOT_NAMES[slot])
	return (load(path) as ChipData).display_name.to_upper()

func _owned(path: String) -> bool:
	return path.begins_with(DEFAULT) or Run.records.owned_mods.has(path)

func _fitted(path: String) -> bool:
	if path.begins_with(DEFAULT):
		return not Run.records.fitted.has(_slot_of(path))
	return Run.records.fitted.values().has(path)

func _mod_cell(row: Control, path: String) -> void:
	var cell := _bare(Vector2(0, 62 if touch else 50))
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := _title_of(path)
	var plain := path.begins_with(DEFAULT)
	var empty := plain and str(Parts.FRAME.get(_slot_of(path), "")) == ""
	cell.draw.connect(func() -> void:
		var r: Records = Run.records
		var box := Rect2(Vector2.ONE, cell.size - Vector2.ONE * 2)
		var shape := Art.cut(box, 8)
		var on := _fitted(path)
		var owned := _owned(path)
		var price := int(Records.MODS.get(path, 0))
		if on:
			cell.draw_colored_polygon(shape, Color(Art.CYAN, 0.18))
		Art.ring(cell, shape, Art.CYAN if on else Color(Art.DIM, 0.28), 2.0 if on else 1.5)
		if path == _focus:
			Art.brackets(cell, box, 14, Art.PINK, 3.0)
		var mid := cell.size.y * 0.5
		if empty:
			cell.draw_arc(Vector2(28, mid), 11, 0, TAU, 32, Color(Art.DIM, 0.6), 2.5, true)
			cell.draw_line(Vector2(20, mid + 8), Vector2(36, mid - 8), Color(Art.DIM, 0.6), 2.5, true)
		_write(cell, Vector2(56, mid - 2), title, 15, Art.CYAN if on else (Art.PALE if plain else Art.GOLD), Art.FONT_SLANT)
		var state := "FITTED" if on else ("DEFAULT" if plain else ("OWNED" if owned else "%d DATA" % price))
		var tint := Art.CYAN if on else (Art.DIM if plain else (GOOD if owned else (Art.VIOLET if r.data >= price else Color(Art.VIOLET, 0.55))))
		_write(cell, Vector2(56, mid + 16), state, 13, tint, Art.FONT_BOLD))
	if not empty:
		var pic := Art.icon(_icons.get(path), 0)
		pic.position = Vector2(5, 3)
		pic.size = Vector2(46, cell.custom_minimum_size.y - 6)
		cell.add_child(pic)
		if pic.texture == null:
			_waiting[path] = pic
			_queue.append(path)
			if not _baking:
				_bake.call_deferred()
	if not touch:
		cell.focus_entered.connect(func() -> void:
			# A pointer selects on click. Hover must not steal the part about to be bought.
			if not _mouse:
				_pick(path))
	cell.pressed.connect(func() -> void:
		_pick(path)
		# Pressing the chosen owned part again fits or removes it. Buying with a pointer takes the button below.
		if _owned(path) and not _mouse and not touch:
			_use_mod(path))
	row.add_child(cell)
	_cells[path] = cell

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_mouse = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		_mouse = false
	super(event)

## Shows a part on the robot before it is bought or fitted.
func _pick(path: String) -> void:
	if path != _focus:
		_say("")
	_focus = path
	var r: Records = Run.records
	var price := int(Records.MODS.get(path, 0))
	var plain := path.begins_with(DEFAULT)
	_name.text = _title_of(path)
	_text.text = "Default. No effect." if plain else (load(path) as ChipData).description
	var owned := _owned(path)
	_act.text = ("IN USE" if plain else "REMOVE") if _fitted(path) else ("FIT" if owned else "BUY  %d DATA" % price)
	_act.add_theme_color_override("font_color", Art.DIM if owned or r.data >= price else Color(Art.DIM, 0.5))
	_act.queue_redraw()
	for cell: Button in _cells.values():
		cell.queue_redraw()
	_dress(path)

func _use_mod(path: String) -> void:
	var r: Records = Run.records
	var title := _title_of(path)
	if path.begins_with(DEFAULT):
		if _fitted(path):
			return
		r.unfit(_slot_of(path))
		Sfx.cue(self, "install", -6.0)
		_say("%s FITTED" % title)
	elif r.owned_mods.has(path):
		r.toggle_mod(path)
		Sfx.cue(self, "install" if _fitted(path) else "ui-remove", -6.0)
		_say("%s %s" % [title, "FITTED" if _fitted(path) else "REMOVED"])
	elif r.buy_mod(path):
		Sfx.cue(self, "buy", -5.0)
		_say("%s BOUGHT AND FITTED" % title)
		_purse.text = "%d DATA" % r.data
		Run.data_changed.emit()
	else:
		Sfx.cue(self, "denied", -7.0)
		_say("NEED %d MORE DATA" % (int(Records.MODS[path]) - r.data), Art.PINK)
		return
	wear.emit({})
	_pick(path)
	_dress()

## Draws mod pictures one at a time with a single view, and keeps them.
func _bake() -> void:
	if _baking or DisplayServer.get_name() == "headless":
		return
	_baking = true
	while not _queue.is_empty():
		var path: String = _queue.pop_front()
		if path.begins_with(DEFAULT):
			_baker.show_frame(_slot_of(path))
		else:
			_baker.show_item(load(path))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var image := (_baker.get("_view") as SubViewport).get_texture().get_image()
		if image == null or image.is_empty():
			continue
		var tex := ImageTexture.create_from_image(image)
		_icons[path] = tex
		var pic = _waiting.get(path)
		if is_instance_valid(pic):
			pic.texture = tex
	_baker.clear()
	_baking = false

# Colours

func _build_colours() -> Control:
	_note(page, "Free to change. Your colours are saved and apply to every body mod you wear." if _assembly
		else "Free to change. Your colours are saved and apply to every weapon you find.", Art.DIM, 15)
	var split := _row(page, 24)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := _col(split, 4, 230)
	var grab: Control
	for channel: String in Paint.CHANNELS[_what()]:
		var b := _bare(Vector2(230, 64))
		b.draw.connect(func() -> void:
			var on := channel == _channel
			if on:
				Art.fade(b, Vector2.ZERO, b.size, Color(Art.PINK, 0.3))
				Art.slab(b, Rect2(0, 8, 9, b.size.y - 16), Art.PINK, 0.0, 4.0)
			if b.has_focus():
				Art.brackets(b, Rect2(Vector2.ZERO, b.size).grow(-1), 10, Art.PALE, 2.0)
			var chip := Art.cut(Rect2(22, 14, 36, 36), 7)
			b.draw_colored_polygon(chip, Paint.colour(_what(), channel))
			Art.ring(b, chip, Color(Art.PALE, 0.6), 1.5)
			_write(b, Vector2(72, 31), str(Paint.CHANNELS[_what()][channel][0]), 18, Art.PALE if on else Art.DIM, Art.FONT_SLANT)
			var set_by_hand := Paint.chosen(_what()).has(channel)
			_write(b, Vector2(72, 49), "CUSTOM" if set_by_hand else "DEFAULT", 12, Art.CYAN if set_by_hand else Color(Art.DIM, 0.7), Art.FONT_BOLD))
		b.pressed.connect(_choose.bind(channel))
		left.add_child(b)
		_marks.append(b)
		if channel == _channel:
			grab = b
	var right := _col(split, 10)
	_section(right, "SWATCHES")
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	right.add_child(grid)
	for i in Paint.SWATCHES.size():
		var s := _bare(Vector2(56, 56))
		s.draw.connect(func() -> void:
			var hex := _swatch(i)
			var shape := Art.cut(Rect2(Vector2.ONE * 5, s.size - Vector2.ONE * 10), 9)
			s.draw_colored_polygon(shape, Color(hex))
			Art.ring(s, shape, Color(Art.PALE, 0.25), 1.5)
			if str(Paint.chosen(_what()).get(_channel, "")) == hex:
				Art.ring(s, Art.cut(Rect2(Vector2.ONE, s.size - Vector2.ONE * 2), 11), Art.PALE, 3.0)
			if s.has_focus():
				Art.brackets(s, Rect2(Vector2.ZERO, s.size), 14, Art.PINK, 3.5))
		s.pressed.connect(func() -> void:
			Sfx.cue(self, "paint", -9.0, 1.0, 0.1)
			_paint(_swatch(i)))
		grid.add_child(s)
		_marks.append(s)
	_section(right, "MIX YOUR OWN")
	for i in 3:
		var row := _row(right, 12)
		var tag := Art.label(["HUE", "SATURATION", "BRIGHTNESS"][i], 14, Art.DIM, true)
		tag.custom_minimum_size.x = 120
		tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(tag)
		var bar := HSlider.new()
		bar.max_value = 1.0
		bar.step = 0.01
		bar.custom_minimum_size = Vector2(300, 52 if touch else 40)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Art.slider(bar)
		for state in ["slider", "grabber_area", "grabber_area_highlight"]:
			bar.add_theme_stylebox_override(state, Art.padding(0, 6, 6))
		bar.draw.connect(_draw_bar.bind(bar, i))
		bar.value_changed.connect(_slide.bind(i))
		row.add_child(bar)
		_bars.append(bar)
		_marks.append(bar)
	_read_colour()
	return grab

func _swatch(i: int) -> String:
	return Paint.LIGHTS[i] if _channel == "light" else Paint.SWATCHES[i]

func _mixed(i: int, v: float) -> Color:
	var c := _hsv
	c[i] = v
	return Color.from_hsv(c.x, 1.0, 1.0) if i == 0 else Color.from_hsv(c.x, c.y, c.z)

func _draw_bar(bar: HSlider, i: int) -> void:
	var y := bar.size.y * 0.5 - 6.0
	var w := bar.size.x - 20.0
	var steps := 24
	for k in steps:
		var a := float(k) / steps
		var b := float(k + 1) / steps
		var x0 := 10.0 + w * a
		var x1 := 10.0 + w * b
		var ca := _mixed(i, a)
		var cb := _mixed(i, b)
		bar.draw_polygon(PackedVector2Array([Vector2(x0, y), Vector2(x1, y), Vector2(x1, y + 12), Vector2(x0, y + 12)]), PackedColorArray([ca, cb, cb, ca]))
	if bar.has_focus():
		Art.brackets(bar, Rect2(Vector2.ZERO, bar.size), 10, Art.PINK, 2.5)
	# The handle goes back over the strip.
	var handle := bar.get_theme_icon("grabber")
	bar.draw_texture(handle, Vector2(10.0 + w * bar.value - handle.get_width() * 0.5, bar.size.y * 0.5 - handle.get_height() * 0.5))

func _choose(channel: String) -> void:
	_channel = channel
	_read_colour()

func _read_colour() -> void:
	var c := Paint.colour(_what(), _channel)
	_hsv = Vector3(c.h, c.s, c.v)
	for i in _bars.size():
		_bars[i].set_value_no_signal(_hsv[i])
	_redraw()

func _redraw() -> void:
	for m in _marks:
		m.queue_redraw()

func _paint(hex: String) -> void:
	Run.records.set_paint(_what(), _channel, hex)
	_unsaved = 0.0
	_read_colour()
	_changed()

func _slide(v: float, i: int) -> void:
	_hsv[i] = v
	Sfx.cue(self, "ui-hover", -9.0, 0.8 + v * 0.5, 0.0, 0.08)
	Run.records.set_paint(_what(), _channel, Color.from_hsv(_hsv.x, _hsv.y, _hsv.z).to_html(false), false)
	_unsaved = 0.4
	_redraw()
	_changed()

func _random_paint() -> void:
	for channel in Paint.CHANNELS[_what()]:
		var hex := Color.from_hsv(randf(), randf_range(0.35, 1.0), randf_range(0.45, 1.0)).to_html(false)
		Run.records.set_paint(_what(), channel, hex, false)
	Run.records.save()
	Sfx.cue(self, "paint", -9.0, 1.0, 0.1)
	_unsaved = 0.0
	_read_colour()
	_changed()

func _reset_paint() -> void:
	Run.records.clear_paint(_what())
	Sfx.cue(self, "ui-remove", -8.0)
	_unsaved = 0.0
	_read_colour()
	_changed()

func _changed() -> void:
	_dirty = true
	if _assembly:
		_body.repaint()
	else:
		_gun.repaint()
