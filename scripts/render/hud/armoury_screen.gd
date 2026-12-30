extends "res://scripts/render/hud/record_screen.gd"
## The armoury terminal: try on unlocked gear and keep builds. The gear only lasts inside the lobby.

## Asks the room to put this build on the player.
signal wear(build: Dictionary)

const ItemView := preload("res://scripts/render/hud/item_view.gd")
const POOL: ItemPool = preload("res://data/items/floor_1_item_pool.tres")
const TABS := {"weapons": "WEAPONS", "parts": "BODY MODS", "chips": "CHIPS", "builds": "BUILDS"}
const HINTS := {
	"weapons": "Get a kill with a weapon in a run to unlock it here.",
	"parts": "Pick up a body mod in a run to unlock it here.",
	"chips": "Pick up a chip or cybernetic in a run to unlock it here.",
}
const ICON := Vector2i(120, 90)

var player: Node
var _tab_on := "weapons"
## Tab -> [{data, name, text}]
var _stock: Dictionary = {}
var _icons: Dictionary = {}
var _queue: Array[Resource] = []
var _waiting: Dictionary = {}
var _baker: ItemView
var _baking := false
var _cells: Dictionary = {}
var _focus: Resource
var _name: Label
var _text: Label
var _extra: Label
var _save: Button
var _said: Label
var _pick := 0
var _sure := false
var _side: VBoxContainer
var _entries: Array[Button] = []

func _ready() -> void:
	super()
	_baker = ItemView.new(ICON, true)
	_baker.modulate.a = 0.0
	root.add_child(_baker)

func _records() -> Records:
	return Run.records

func open() -> void:
	_fill_stock()
	_focus = null
	_sure = false
	_open()
	_refresh_sheet()
	_build()

func _fill_stock() -> void:
	_stock = {"weapons": [], "parts": [], "chips": []}
	var pistol: Resource = load(Records.PISTOL)
	_stock.weapons.append({"data": pistol, "name": pistol.get("display_name"), "text": POOL._weapon_text(pistol)})
	for item in POOL.list_items():
		var data: Resource = item.data
		if data.resource_path == Records.PISTOL:
			continue
		var tab := "weapons" if data is WeaponData else ("parts" if _slot(data) != "" else "chips")
		_stock[tab].append({"data": data, "name": str(item.display_name), "text": str(item.description)})
	var order: Array = Sheet.SLOT_NAMES.keys()
	for tab in _stock:
		_stock[tab].sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ua := _records().unlocked(a.data)
			if ua != _records().unlocked(b.data):
				return ua
			var sa := order.find(_slot(a.data))
			var sb := order.find(_slot(b.data))
			return sa < sb if sa != sb else str(a.name) < str(b.name))

func _slot(data: Resource) -> String:
	return (data as ChipData).part_slot if data is ChipData else ""

func _now() -> Dictionary:
	return Sheet.snapshot(player)

func _refresh_sheet() -> void:
	sheet.show_build(_now(), true, "LOADOUT")

func _worn(data: Resource) -> bool:
	if data is WeaponData:
		return player.get_node("Weapon").get("weapon") == data
	return Run.chips.has(data) or Run.cybernetics.has(data)

func _build() -> void:
	_empty(page)
	_cells.clear()
	_waiting.clear()
	_entries.clear()
	_queue.clear()
	var head := _row(page, 16)
	var title := Art.slant("ARMOURY", 34)
	Art.shadow(title, 3.0)
	head.add_child(title)
	var warn := Art.label("GEAR STAYS IN THE LOBBY", 14, Art.PINK, true)
	warn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	warn.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(warn)
	var tabs := _row(page, 0)
	for tab in TABS:
		var text: String = TABS[tab]
		if _stock.has(tab):
			var all: Array = _stock[tab]
			text += " %d/%d" % [all.filter(func(e: Dictionary) -> bool: return _records().unlocked(e.data)).size(), all.size()]
		else:
			text += " %d" % _builds().size()
		var b := _tab(text, tab == _tab_on, _switch.bind(tab))
		b.add_theme_font_size_override("font_size", 17)
		tabs.add_child(b)
	if _tab_on == "builds":
		_build_list()
	else:
		_build_grid()
	_said = Art.slant("", 15, GOOD)
	_said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(_said)
	var bar := _row(page, 6, true)
	_save = _button("SAVE BUILD", _keep, 20)
	bar.add_child(_save)
	bar.add_child(_button("RESET", _reset, 20))
	var done := _button("DONE", leave, 22)
	bar.add_child(done)
	_check_save()
	if _tab_on == "builds":
		(_entries[_pick] if not _entries.is_empty() else _save).grab_focus()
	else:
		_cells[_focus].grab_focus()

func _switch(tab: String) -> void:
	_tab_on = tab
	_focus = null
	_sure = false
	_build()

# Catalog

func _build_grid() -> void:
	var list := _scroll(page)
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	list.add_child(grid)
	for e: Dictionary in _stock[_tab_on]:
		var cell := _cell(e)
		grid.add_child(cell)
		_cells[e.data] = cell
		if _focus == null and _worn(e.data):
			_focus = e.data
	if _focus == null or not _cells.has(_focus):
		_focus = _stock[_tab_on][0].data
	var info := _col(page, 2)
	info.custom_minimum_size.y = 104
	_name = Art.slant("", 22, Art.GOLD)
	info.add_child(_name)
	_text = _note(info, "", Art.PALE, 15)
	_extra = _note(info, "", Art.DIM, 14)
	_describe(_focus)

func _cell(e: Dictionary) -> Button:
	var data: Resource = e.data
	var known := _records().unlocked(data)
	var cell := _bare(Vector2(94, 80))
	cell.draw.connect(func() -> void:
		var box := Rect2(Vector2.ONE * 2, cell.size - Vector2.ONE * 4)
		var shape := Art.cut(box, 10)
		if _worn(data):
			cell.draw_colored_polygon(shape, Color(Art.CYAN, 0.2))
			Art.ring(cell, shape, Art.CYAN, 2.5)
		else:
			Art.ring(cell, shape, Color(Art.DIM, 0.3 if known else 0.14), 1.5)
		if not known:
			_write(cell, cell.size * 0.5 + Vector2(-8, 11), "?", 32, Color(Art.DIM, 0.4), Art.FONT_SLANT)
		if cell.has_focus():
			Art.brackets(cell, box.grow(1), 16, Art.PINK, 3.5))
	if known:
		var pic := Art.icon(_icons.get(data.resource_path), 0)
		pic.position = Vector2(5, 6)
		pic.size = Vector2(84, 68)
		cell.add_child(pic)
		if pic.texture == null:
			_waiting[data.resource_path] = pic
			_queue.append(data)
			if not _baking:
				_bake()
	cell.mouse_entered.connect(cell.grab_focus)
	cell.focus_entered.connect(_describe.bind(data))
	cell.pressed.connect(_toggle.bind(data))
	return cell

## Draws catalog pictures one at a time with a single view, and keeps them.
func _bake() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_baking = true
	while not _queue.is_empty():
		var data: Resource = _queue.pop_front()
		_baker.show_item(data)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var image := (_baker.get("_view") as SubViewport).get_texture().get_image()
		if image == null or image.is_empty():
			continue
		var tex := ImageTexture.create_from_image(image)
		_icons[data.resource_path] = tex
		var pic = _waiting.get(data.resource_path)
		if is_instance_valid(pic):
			pic.texture = tex
	_baker.clear()
	_baking = false

func _entry_of(data: Resource) -> Dictionary:
	for e: Dictionary in _stock[_tab_on]:
		if e.data == data:
			return e
	return {}

func _describe(data: Resource) -> void:
	_focus = data
	var e := _entry_of(data)
	var slot := str(Sheet.SLOT_NAMES.get(_slot(data), ""))
	if not _records().unlocked(data):
		_name.text = "LOCKED" + ("  (%s)" % slot if slot != "" else "")
		_name.add_theme_color_override("font_color", Art.DIM)
		_text.text = HINTS[_tab_on]
		_extra.text = ""
		return
	_name.text = str(e.name).to_upper() + ("  (%s)" % slot if slot != "" else "")
	_name.add_theme_color_override("font_color", Art.GOLD)
	_text.text = e.text
	var act := "TAP" if touch else "SELECT"
	if data is WeaponData:
		var w := data as WeaponData
		var n := int(_records().kills.get(w.resource_path, 0))
		_extra.text = "%s DAMAGE    %.1f/S    %d %s    %s" % [String.num(w.damage, 2) + (" x %d" % w.pellets if w.pellets > 1 and not w.melee else ""),
			1.0 / maxf(w.fire_interval, 0.01), n, "KILL" if n == 1 else "KILLS", "EQUIPPED" if _worn(data) else act + " TO EQUIP"]
	else:
		_extra.text = act + (" TO REMOVE" if _worn(data) else " TO INSTALL")

func _toggle(data: Resource) -> void:
	_describe(data)
	if not _records().unlocked(data):
		Sfx.cue(self, "locked", -8.0)
		return
	var build := _now()
	var path := data.resource_path
	if data is WeaponData:
		if _worn(data):
			return
		build.weapon = path
	else:
		var key := "chips" if data is ChipData else "cybernetics"
		var list: Array = build[key]
		if list.has(path):
			list.erase(path)
		else:
			list.append(path)
	_put_on(build, "equip" if data is WeaponData else "install")

func _put_on(build: Dictionary, sound: String) -> void:
	wear.emit(build)
	Sfx.cue(self, sound, -6.0)
	_refresh_sheet()
	_said.text = ""
	_check_save()
	for cell: Button in _cells.values():
		cell.queue_redraw()
	if _tab_on != "builds" and _focus != null:
		_describe(_focus)

func _reset() -> void:
	_put_on({"weapon": Records.PISTOL, "chips": [], "cybernetics": []}, "ui-back")
	_said.text = "BACK TO DEFAULT"

# Builds

func _builds() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var r := _records()
	for i in r.builds.size():
		out.append({"name": str(r.builds[i].get("name", "BUILD")), "build": r.builds[i], "own": i})
	for id in r.saved:
		out.append({"name": "RUN %d" % id, "build": r.find(id), "own": -1})
	return out

func _build_list() -> void:
	var all := _builds()
	var body := _row(page, 22)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if all.is_empty():
		var none := _col(body)
		none.alignment = BoxContainer.ALIGNMENT_CENTER
		_note(none, "No builds yet. Put one together and save it, or save a run in the archive.", Art.DIM, 18).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return
	_pick = clampi(_pick, 0, all.size() - 1)
	var list := _scroll(_col(body, 4, 320))
	for i in all.size():
		var b: Dictionary = all[i].build
		var own: bool = all[i].own >= 0
		var mods := Records.items(b, "chips").size() + Records.items(b, "cybernetics").size()
		var e := _entry(all[i].name, Art.PALE if own else tint_of(b), "%s   +%d" % [str(Records.weapon(b).get("display_name")).to_upper(), mods],
			"" if own else "SAVED RUN")
		e.focus_entered.connect(_select.bind(i))
		e.pressed.connect(_select.bind(i))
		e.pressed.connect(func() -> void: (_side.find_children("*", "Button", true, false)[0] as Button).grab_focus())
		list.add_child(e)
		_entries.append(e)
	_side = _col(body, 6)
	_fill_side()

func _select(i: int) -> void:
	if i != _pick:
		_pick = i
		_sure = false
		_fill_side()

func _fill_side(focus := "") -> void:
	_empty(_side)
	for i in _entries.size():
		_entries[i].set_meta("lit", i == _pick)
		_entries[i].queue_redraw()
	var entry := _builds()[_pick]
	var b: Dictionary = entry.build
	_side.add_child(Art.slant(entry.name, 26))
	if entry.own < 0:
		_side.add_child(Art.slant("%s    %s" % [Records.outcome(b), Records.floor_text(b)], 16, tint_of(b)))
	_section(_side, "WEAPON")
	var gun := Records.weapon(b)
	var locked := not _records().unlocked(gun)
	_note(_side, str(gun.get("display_name")).to_upper() + ("  (LOCKED)" if locked else ""), Art.DIM if locked else Art.GOLD, 18)
	var mods := Records.items(b, "chips")
	mods.append_array(Records.items(b, "cybernetics"))
	_section(_side, "MODS  %d" % mods.size())
	var list := _scroll(_side)
	if mods.is_empty():
		_note(list, "None.", Art.DIM, 15)
	for m in mods:
		var slot := str(Sheet.SLOT_NAMES.get(_slot(m), "CHIP"))
		_fact(list, slot, str(m.get("display_name")).to_upper(), Art.PALE, 14)
	if locked:
		_note(_side, "No kills with this weapon yet, so the pistol is used.", Art.PINK, 14)
	var bar := _row(_side, 6)
	var load_b := _button("LOAD", _load.bind(b), 22)
	bar.add_child(load_b)
	if entry.own >= 0:
		var drop := _button("SURE?" if _sure else "DELETE", _drop.bind(int(entry.own)), 20)
		bar.add_child(drop)
		if focus == "drop":
			drop.grab_focus()

func _load(b: Dictionary) -> void:
	var build := b.duplicate(true)
	if not _records().unlocked(Records.weapon(b)):
		build.weapon = Records.PISTOL
	_put_on(build, "equip")
	_said.text = "BUILD LOADED"

func _drop(i: int) -> void:
	if not _sure:
		_sure = true
		_fill_side("drop")
		return
	_sure = false
	_records().drop_build(i)
	_build()

func _same(a: Dictionary, b: Dictionary) -> bool:
	if str(a.get("weapon")) != str(b.get("weapon")):
		return false
	for key in ["chips", "cybernetics"]:
		var x: Array = Array(a.get(key, [])).duplicate()
		var y: Array = Array(b.get(key, [])).duplicate()
		x.sort()
		y.sort()
		if x != y:
			return false
	return true

func _check_save() -> void:
	var now := _now()
	var r := _records()
	_save.disabled = false
	_save.text = "SAVE BUILD"
	if r.builds.size() >= Records.BUILDS:
		_save.text = "BUILDS FULL"
		_save.disabled = true
	for b in r.builds:
		if _same(now, b):
			_save.text = "BUILD SAVED"
			_save.disabled = true

func _keep() -> void:
	if not _records().save_build(_now()):
		return
	Sfx.cue(self, "install", -6.0)
	_pick = 0
	_sure = false
	if _tab_on == "builds":
		_build()
	else:
		_check_save()
		_cells[_focus].grab_focus()
	_said.text = "%s SAVED" % _records().builds[0].name
