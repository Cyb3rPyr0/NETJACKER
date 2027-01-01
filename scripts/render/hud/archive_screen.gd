extends "res://scripts/render/hud/record_screen.gd"
## The summary at the end of a run, and the archive terminal that browses, saves and shows off runs.

const Table := preload("res://scripts/render/hud/stats_panel.gd")

var _ending := false
var _saved_tab := false
var _pick := 0
## Pad the player came from, or -1.
var _pad := -1
var _choosing := false
var _sure := false
var _list: VBoxContainer
var _side: VBoxContainer
var _entries: Dictionary = {}
var _focus_key := ""

func _records() -> Records:
	return Run.records

## End of a run. The default way on is a new run. Closing it goes back to the lobby.
signal again

func open_summary(record: Dictionary) -> void:
	_ending = true
	_pick = int(record.id)
	_pad = -1
	_choosing = false
	_sure = false
	_focus_key = "again"
	_open(1.0)
	_build()

## `pad` picks a run for that showcase pad.
func open(pad := -1) -> void:
	_ending = false
	_pad = pad
	_choosing = false
	_sure = false
	_focus_key = ""
	var r := _records()
	_pick = r.shown[pad] if pad >= 0 else 0
	_saved_tab = (r.recent.is_empty() and not r.saved.is_empty()) or (_pick > 0 and not r.recent.has(_pick))
	_open()
	_build()

func _back() -> void:
	if _choosing or _sure:
		_choosing = false
		_sure = false
		_fill_side()
	else:
		leave()

func _build() -> void:
	_empty(page)
	_entries.clear()
	var r := _records()
	if _ending:
		var record := r.find(_pick)
		sheet.show_build(record, true, "RUN %d" % _pick)
		var head := Art.title(Records.outcome(record), 56, tint_of(record))
		page.add_child(head)
		_side = _col(page, 6)
		_side.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_fill_side()
		return
	var top := _row(page, 4)
	var head := Art.slant("ARCHIVE" if _pad < 0 else "SHOWCASE %d" % (_pad + 1), 34)
	Art.shadow(head, 3.0)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	top.add_child(_tab("RECENT %d" % r.recent.size(), not _saved_tab, _switch.bind(false)))
	top.add_child(_tab("SAVED %d/%d" % [r.saved.size(), Records.SAVED], _saved_tab, _switch.bind(true)))
	var ids: Array[int] = r.saved if _saved_tab else r.recent
	if not ids.has(_pick):
		_pick = ids[0] if not ids.is_empty() else 0
	var body := _row(page, 22)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if ids.is_empty():
		sheet.hide_sheet()
		var none := _col(body, 10)
		none.alignment = BoxContainer.ALIGNMENT_CENTER
		var words := "No saved runs. Pick a recent run and save it here." if _saved_tab else "No runs on record. Every run that ends in a death or a full win is logged here."
		_note(none, words, Art.DIM, 20).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var foot := _row(none, 8, true)
		if _pad >= 0 and r.shown[_pad] != 0:
			foot.add_child(_button("CLEAR SHOWCASE", _clear_pad))
		var back := _button("BACK", leave)
		foot.add_child(back)
		back.grab_focus()
		return
	var left := _col(body, 4, 270)
	_list = _scroll(left)
	for id in ids:
		var record := r.find(id)
		var mark := ""
		if r.pad_of(id) >= 0:
			mark = "ON SHOW"
		elif r.is_saved(id) and not _saved_tab:
			mark = "SAVED"
		var under := "%s   %s" % [Records.floor_text(record), Stats.clock(Records.count(record, "time"))]
		var e := _entry("#%d  %s" % [id, Records.outcome(record)], tint_of(record), under, mark, Art.GOLD if mark == "ON SHOW" else Art.CYAN)
		e.focus_entered.connect(_select.bind(id))
		e.pressed.connect(_select.bind(id))
		e.pressed.connect(func() -> void:
			var first := _side.find_children("*", "Button", true, false)
			for b: Button in first:
				if not b.disabled:
					b.grab_focus()
					break)
		_list.add_child(e)
		_entries[id] = e
	_side = _col(body, 4)
	_fill_side()

func _switch(saved: bool) -> void:
	_saved_tab = saved
	_choosing = false
	_sure = false
	_focus_key = ""
	_build()

func _select(id: int) -> void:
	if id == _pick:
		return
	_pick = id
	_choosing = false
	_sure = false
	_focus_key = ""
	_fill_side()

func _fill_side() -> void:
	_empty(_side)
	var r := _records()
	var record := r.find(_pick)
	if record.is_empty():
		_build()
		return
	for id in _entries:
		_entries[id].set_meta("lit", id == _pick)
		_entries[id].queue_redraw()
	if not _ending:
		sheet.show_build(record, true, "RUN %d" % _pick)
	var px := 16 if _ending else 14
	var place := Art.slant(where(record), 22 if _ending else 18, tint_of(record))
	var stamp := Art.label(("RUN %d    " % _pick if _ending else "") + Records.date(record), 14, Art.DIM, true)
	for l: Label in [place, stamp]:
		if _ending:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_side.add_child(l)

	var big := _row(_side, 10)
	for pair in [["time", "TIME"], ["kills", "KILLS"], ["rooms", "FIGHTS WON"], ["scrap", "SCRAP"]]:
		var cell := _col(big, 0)
		var value := Stats.clock(Records.count(record, "time")) if pair[0] == "time" else figure(record, pair[0])
		var number := Art.slant(value, 36 if _ending else 26)
		var caption := Art.label(pair[1], 13, Art.DIM, true)
		for l: Label in [number, caption]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell.add_child(l)

	var cols := _row(_side, 40 if _ending else 22)
	var a := _col(cols, 0)
	var b := _col(cols, 0)
	_section(a, "COMBAT")
	var rows: Array = Table.FIGHT.filter(func(row: Array) -> bool: return not row[0] in ["kills", "rooms"])
	for i in rows.size():
		_fact(a if i < 7 else b, rows[i][1], figure(record, rows[i][0]), Art.PALE, px)
	_section(b, "LOOT")
	var carried := int(record.get("data", 0))
	if carried > 0:
		var kept := Records.won(record) or Records.extracted(record)
		_fact(b, "DATA KEPT" if kept else "DATA LOST", str(carried), Art.VIOLET if kept else Art.PINK, px)
	var coin := int(record.get("netcoin", 0))
	if coin > 0:
		var banked := Records.won(record) or Records.extracted(record)
		_fact(b, "NETCOIN KEPT" if banked else "NETCOIN LOST", str(coin), Art.MINT if banked else Art.PINK, px)
	for row in Table.LOOT:
		if row[0] != "scrap":
			_fact(b, row[1], figure(record, row[0]), Art.PALE, px)
	var floors: Array = record.get("floors", [])
	_section(_side, "ROUTE")
	_note(_side, "  /  ".join(PackedStringArray(floors)), Art.PALE, 15 if _ending else 13)
	var fresh := Records.items(record, "unlocked")
	if _ending and not fresh.is_empty():
		var names := PackedStringArray()
		for item in fresh:
			names.append(str(item.get("display_name")).to_upper())
		_section(_side, "NEW IN THE ARMOURY  %d" % fresh.size())
		var text := ",  ".join(names.slice(0, 6)) + ("  +%d MORE" % (names.size() - 6) if names.size() > 6 else "")
		_note(_side, text, GOOD, 15)
	_grow(_side)
	_actions()

func _actions() -> void:
	var r := _records()
	var kept := r.is_saved(_pick)
	var on := r.pad_of(_pick)
	var blocked := r.full() and not kept
	var buttons := {}
	if blocked:
		_note(_side, "All %d save slots are full. Remove a saved run in the archive to keep this one." % Records.SAVED, Art.PINK, 14)
	if _choosing:
		_note(_side, "Pick a showcase. A taken one is replaced.", Art.CYAN, 14)
		var pads := _row(_side, 0, true)
		for i in Records.SHOWN:
			var held := r.shown[i]
			var b := _small("%d: %s" % [i + 1, "#%d" % held if held > 0 else "FREE"], _show.bind(i))
			b.add_theme_color_override("font_color", Art.GOLD if held > 0 else GOOD)
			pads.add_child(b)
			buttons["pad%d" % i] = b
		_focus_key = "pad%d" % (on if on >= 0 else maxi(r.free_pad(), 0))
	if _ending:
		# New run is the big lit choice. Lobby is the quiet way out.
		var stack := _col(_side, 2)
		stack.alignment = BoxContainer.ALIGNMENT_CENTER
		buttons["keep"] = _button("SAVED TO ARCHIVE" if kept else "SAVE RUN", _toggle_keep, 16)
		buttons["keep"].custom_minimum_size = Vector2(220, 32)
		buttons["keep"].disabled = kept or blocked
		buttons["keep"].add_theme_color_override("font_color", Color(Art.DIM, 0.7))
		if kept:
			buttons["keep"].add_theme_color_override("font_disabled_color", GOOD)
		buttons["again"] = _button("START NEW RUN", _start_again, 30, 420)
		buttons["again"].custom_minimum_size = Vector2(420, 58 if touch else 52)
		buttons["again"].add_theme_color_override("font_color", Art.GOLD)
		buttons["again"].add_theme_color_override("font_hover_color", Art.PALE)
		buttons["again"].add_theme_color_override("font_focus_color", Art.PALE)
		buttons["go"] = _button("BACK TO LOBBY", leave, 16, 220)
		buttons["go"].custom_minimum_size = Vector2(220, 32)
		buttons["go"].add_theme_color_override("font_color", Color(Art.DIM, 0.55))
		stack.add_child(buttons["again"])
		stack.add_child(buttons["keep"])
		stack.add_child(buttons["go"])
		var target: Button = buttons.get(_focus_key, buttons["again"])
		if target == null or target.disabled:
			target = buttons["again"]
		_focus_key = ""
		if not target.has_focus():
			target.grab_focus()
		return
	var bar := _row(_side, 6, true)
	if _pad >= 0:
		if on == _pad:
			buttons["show"] = _small("TAKE OFF SHOW", _clear_pad)
		else:
			buttons["show"] = _small("SHOW HERE", _show.bind(_pad))
			buttons["show"].disabled = blocked
	else:
		buttons["show"] = _small("CANCEL" if _choosing else ("MOVE" if on >= 0 else "SHOWCASE"), _choose)
		buttons["show"].disabled = blocked
	bar.add_child(buttons["show"])
	if on >= 0 and _pad < 0 and not _choosing:
		buttons["hide"] = _small("HIDE", _hide)
		bar.add_child(buttons["hide"])
	var gone := kept and not r.recent.has(_pick)
	buttons["keep"] = _small(("DELETE?" if _sure else ("REMOVE" if kept else "SAVE")), _toggle_keep)
	buttons["keep"].disabled = blocked
	if _sure and gone:
		buttons["keep"].add_theme_color_override("font_focus_color", Art.PINK)
		buttons["keep"].add_theme_color_override("font_hover_color", Art.PINK)
	bar.add_child(buttons["keep"])
	buttons["go"] = _small("BACK", leave)
	bar.add_child(buttons["go"])
	var target: Button = buttons.get(_focus_key)
	if target == null or target.disabled:
		target = buttons["go"] if _ending else _entries.get(_pick, buttons["go"])
	_focus_key = ""
	if not target.has_focus():
		target.grab_focus()

func _small(text: String, callback: Callable) -> Button:
	var b := HudButton.new(text, "under", 18)
	b.custom_minimum_size = Vector2(0, 52 if touch else 40)
	b.add_theme_color_override("font_disabled_color", Color(Art.DIM, 0.35))
	b.pressed.connect(func() -> void: Sfx.play(self, Sfx.MENU, "MenuSfx"))
	b.pressed.connect(callback)
	return b

func _start_again() -> void:
	again.emit()
	leave()

func _toggle_keep() -> void:
	var r := _records()
	_choosing = false
	_focus_key = "keep"
	if r.is_saved(_pick):
		if not r.recent.has(_pick) and not _sure:
			_sure = true
			_fill_side()
			return
		_sure = false
		r.forget(_pick)
		Sfx.cue(self, "ui-remove", -7.0)
	else:
		r.keep(_pick)
		Sfx.cue(self, "install", -6.0)
	if _ending:
		_fill_side()
	else:
		_build()

func _choose() -> void:
	_sure = false
	_choosing = not _choosing
	_focus_key = "show"
	_fill_side()

func _show(pad: int) -> void:
	_choosing = false
	_focus_key = "show"
	if _records().show_on(_pick, pad):
		Sfx.cue(self, "install", -6.0)
		if _pad >= 0:
			leave()
			return
	_build()

func _hide() -> void:
	Sfx.cue(self, "ui-remove", -7.0)
	_records().clear_pad(_records().pad_of(_pick))
	_focus_key = "show"
	_build()

func _clear_pad() -> void:
	Sfx.cue(self, "ui-remove", -7.0)
	_records().clear_pad(_pad)
	leave()
