extends CenterContainer
## Stats page for the pause and main menus. In a run it has a tab for that run and one for all time.

signal closed

const Art := preload("res://scripts/render/hud/hud_art.gd")
const HudButton := preload("res://scripts/render/hud/hud_button.gd")
const Stats := preload("res://scripts/autoload/run_stats.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const COLUMN := 330.0

const FIGHT: Array = [
	["kills", "ENEMIES KILLED"], ["elites", "ELITES KILLED"], ["bosses", "BOSSES KILLED"],
	["rooms", "FIGHTS WON"], ["clean", "CLEAN CLEARS"], ["visited", "ROOMS VISITED"],
	["shots", "SHOTS AND SWINGS"], ["dodges", "DODGES"], ["pulses", "PULSES USED"], ["damage", "HEARTS LOST"],
]
const LOOT: Array = [
	["scrap", "SCRAP EARNED"], ["spent", "SCRAP SPENT"], ["weapons", "WEAPONS TAKEN"],
	["cybernetics", "CYBERNETICS TAKEN"], ["props", "PROPS SMASHED"],
]

var _run_tab: Button
var _all_tab: Button
var _back: Button
var _heading: Label
var _left := VBoxContainer.new()
var _right := VBoxContainer.new()
var _middle := VBoxContainer.new()
var _show_run := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	var title := Art.label("STATS", 32, Art.CYAN, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(tabs)
	_run_tab = _tab("THIS RUN", true)
	_all_tab = _tab("ALL TIME", false)
	tabs.add_child(_run_tab)
	tabs.add_child(_all_tab)
	_heading = Art.label("", 16, Art.GOLD, true)
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_heading)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 56)
	body.custom_minimum_size.y = 340
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(body)
	for side in [_left, _middle, _right]:
		side.custom_minimum_size.x = COLUMN
		side.add_theme_constant_override("separation", 2)
		body.add_child(side)
	_back = _button("BACK", close)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(_back)

func _button(text: String, callback: Callable) -> Button:
	var button := HudButton.new(text)
	button.pressed.connect(func() -> void: Sfx.play(self, Sfx.MENU, "MenuSfx"))
	button.pressed.connect(callback)
	return button

func _tab(text: String, run: bool) -> Button:
	var button := _button(text, _fill.bind(run))
	button.custom_minimum_size.x = 220
	button.draw.connect(func() -> void:
		if _show_run == run:
			button.draw_rect(Rect2(40, button.size.y - 4, button.size.x - 80, 3), Art.CYAN))
	return button

func open(in_run: bool) -> void:
	Run.stats.save()
	_run_tab.get_parent().visible = in_run
	_fill(in_run)
	visible = true
	_back.grab_focus()

func close() -> void:
	visible = false
	closed.emit()

func _fill(run: bool) -> void:
	_show_run = run
	for tab in [_run_tab, _all_tab]:
		var lit: bool = (tab == _run_tab) == run
		tab.add_theme_color_override("font_color", Art.CYAN if lit else Color(Art.DIM, 0.6))
		tab.queue_redraw()
	for side in [_left, _middle, _right]:
		for child in side.get_children():
			side.remove_child(child)
			child.queue_free()
	var s: Stats = Run.stats
	var from: Dictionary = s.run if run else s.total
	if run:
		_heading.text = "%s    %s" % [s.floor_name, Stats.clock(s.now("time"))]
	elif _run_tab.get_parent().visible:
		_heading.text = "EVERY RUN SO FAR"
	else:
		_heading.text = "ALL TIME"
	_middle.visible = not run
	_section(_left, "COMBAT")
	_rows(_left, FIGHT, from)
	_section(_right, "LOOT")
	_rows(_right, LOOT, from)
	if not run:
		_section(_middle, "RUNS")
		_row(_middle, "RUNS STARTED", str(int(s.ever("runs"))))
		_row(_middle, "WINS", str(int(s.ever("wins"))))
		_row(_middle, "DEATHS", str(int(s.ever("deaths"))))
		_row(_middle, "TIME PLAYED", Stats.clock(s.ever("time")))
		_section(_middle, "BEST RUN")
		_row(_middle, "MOST KILLS", str(int(s.ever("best_kills"))))
		_row(_middle, "MOST FIGHTS WON", str(int(s.ever("best_rooms"))))
		_row(_middle, "MOST SCRAP", str(int(s.ever("best_scrap"))))
		_row(_middle, "FASTEST WIN", Stats.clock(s.ever("fastest_win")) if s.ever("fastest_win") > 0.0 else "-")

func _rows(side: Control, rows: Array, from: Dictionary) -> void:
	for row in rows:
		var value := float(from.get(row[0], 0.0))
		_row(side, row[1], ("%.1f" % (value * 0.5)).trim_suffix(".0") if row[0] == "damage" else str(int(value)))

func _section(side: Control, text: String) -> void:
	var label := Art.label(text, 17, Art.CYAN, true)
	label.custom_minimum_size.y = 26 if side.get_child_count() == 0 else 36
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	side.add_child(label)

func _row(side: Control, text: String, value: String) -> void:
	var row := HBoxContainer.new()
	var name_label := Art.label(text, 16, Art.DIM)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	row.add_child(Art.label(value, 16, Art.PALE, true))
	side.add_child(row)
