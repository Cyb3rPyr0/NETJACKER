extends "res://scripts/render/hud/record_screen.gd"
## The weapons bench in the workshop: buy weapons for good with data and pick the one runs start with.

## Asks the room to hand the player the chosen weapon.
signal wear(build: Dictionary)

const POOL: ItemPool = preload("res://data/items/floor_1_item_pool.tres")

var player: Node
var _focus := ""
var _said := ""
var _said_tint := GOOD

func open() -> void:
	_focus = Run.records.loadout
	_said = ""
	_open()
	_build()

func _build() -> void:
	_empty(page)
	sheet.show_build(Sheet.snapshot(player), true, "LOADOUT")
	var r: Records = Run.records
	var head := _row(page, 10)
	var title := Art.slant("WEAPONS BENCH", 34)
	Art.shadow(title, 3.0)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Art.icon(Art.DATA, 36))
	var purse := Art.slant("%d DATA" % r.data, 28, Art.VIOLET)
	purse.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(purse)
	_note(page, "Bosses drop data. Take the workshop portal after a boss to keep it. Weapons bought here are yours for good, and every run starts with the one equipped.", Art.DIM, 15)
	var list := _scroll(page)
	list.add_theme_constant_override("separation", 6)
	var paths: Array = [Records.PISTOL]
	paths.append_array(Records.BENCH.keys())
	var grab: Button
	for path: String in paths:
		var b := _offer(list, path)
		if path == _focus:
			grab = b
	var said := Art.slant(_said, 16, _said_tint)
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	said.custom_minimum_size.y = 24
	page.add_child(said)
	var bar := _row(page, 6, true)
	var done := _button("DONE", leave, 22)
	bar.add_child(done)
	(grab if grab != null else done).grab_focus()

func _offer(list: Control, path: String) -> Button:
	var r: Records = Run.records
	var w := load(path) as WeaponData
	var owned := r.owns(path)
	var on := r.loadout == path
	var price := int(Records.BENCH.get(path, 0))
	var row := _row(list, 14)
	row.custom_minimum_size.y = 104
	row.draw.connect(func() -> void:
		if on:
			Art.fade(row, Vector2.ZERO, row.size, Color(Art.CYAN, 0.22))
			Art.slab(row, Rect2(0, 8, 8, row.size.y - 16), Art.CYAN, 0.0, 4.0)
		row.draw_rect(Rect2(0, row.size.y - 1, row.size.x, 1), Color(Art.DIM, 0.16)))
	var pic := Art.icon(load("res://assets/ui/hud/gun_%s.png" % path.get_file().get_basename()), 80)
	pic.custom_minimum_size = Vector2(170, 80)
	row.add_child(pic)
	var info := _col(row, 2)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_child(Art.slant(w.display_name.to_upper(), 24, Art.CYAN if on else Art.GOLD))
	_note(info, POOL._weapon_text(w), Art.PALE, 15)
	var state := "EQUIPPED" if on else ("OWNED" if owned else "%d DATA" % price)
	info.add_child(Art.label(state, 14, Art.CYAN if on else (GOOD if owned else Art.VIOLET), true))
	var text := "IN USE" if on else ("EQUIP" if owned else "BUY")
	var b := _button(text, _use.bind(path), 20, 170)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not owned and r.data < price:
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
		_said = "NEED %d MORE DATA" % (int(Records.BENCH[path]) - r.data)
		_said_tint = Art.PINK
		_build()
		return
	_said_tint = GOOD
	Run.data_changed.emit()
	wear.emit({"weapon": path})
	_build()
