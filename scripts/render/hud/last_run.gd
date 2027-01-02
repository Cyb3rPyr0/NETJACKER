extends VBoxContainer
## The latest finished run, beside the robot on the main menu.

const Art := preload("res://scripts/render/hud/hud_art.gd")
const Records := preload("res://scripts/autoload/run_records.gd")
const Stats := preload("res://scripts/autoload/run_stats.gd")
const Screen := preload("res://scripts/render/hud/record_screen.gd")
const WIDE := 250.0

func _init() -> void:
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -WIDE - 52
	offset_right = -52
	grow_vertical = Control.GROW_DIRECTION_BOTH
	add_theme_constant_override("separation", 3)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func fill(record: Dictionary) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	visible = not record.is_empty()
	if record.is_empty():
		return
	var tint := Screen.tint_of(record)
	add_child(Art.section("LAST RUN  #%d" % int(record.get("id", 0)), 18))
	var head := Art.slant(Records.outcome(record), 38, tint)
	Art.shadow(head, 3.0, Art.INK)
	add_child(head)
	add_child(Art.label(Records.date(record), 13, Art.DIM, true))
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	add_child(gap)
	_row("REACHED", Records.floor_text(record).trim_prefix("FLOOR "))
	_row("LAST FLOOR", Records.last_floor(record))
	_row("TIME", Stats.clock(Records.count(record, "time")))
	for pair in [["kills", "KILLS"], ["bosses", "BOSSES"], ["rooms", "FIGHTS WON"], ["scrap", "SCRAP"]]:
		_row(pair[1], Screen.figure(record, pair[0]))
	var chips := Records.items(record, "cybernetics").size()
	var mods := 0
	for item in Records.items(record, "chips"):
		if item is ChipData and (item as ChipData).is_body_mod():
			mods += 1
		else:
			chips += 1
	var gun := Art.section("BUILD", 16)
	gun.custom_minimum_size.y = 32
	add_child(gun)
	_row("WEAPON", str(Records.weapon(record).get("display_name")).to_upper(), Art.GOLD)
	_row("CYBERNETICS", str(chips))
	if mods > 0:
		_row("BODY MODS", str(mods))
	offset_top = 0
	offset_bottom = 0

func _row(text: String, value: String, tint := Art.PALE) -> void:
	var r := HBoxContainer.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Art.label(text, 14, Art.DIM)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(l)
	r.add_child(Art.slant(value, 16, tint))
	add_child(Art.ruled(r))
