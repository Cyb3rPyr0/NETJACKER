extends CanvasLayer
signal reroll_purchased
signal reroll_dismissed
## Readout of the 3D game: hearts, scrap, pulse, weapon, dodge, map, boss and messages.

const Art := preload("res://scripts/render/hud/hud_art.gd")
const HudKey := preload("res://scripts/render/hud/hud_key.gd")
const HudBar := preload("res://scripts/render/hud/hud_bar.gd")
const HudDial := preload("res://scripts/render/hud/hud_dial.gd")
const HudAmmo := preload("res://scripts/render/hud/hud_ammo.gd")
const HudMap := preload("res://scripts/render/hud/hud_map.gd")
const TalkBox := preload("res://scripts/render/hud/talk_box.gd")
const RerollChoice := preload("res://scripts/render/hud/reroll_choice.gd")
const Models := preload("res://scripts/render/test_weapon_models.gd")
const GUNS: Dictionary = {
	"pistol": preload("res://assets/ui/hud/gun_pistol.png"),
	"rifle": preload("res://assets/ui/hud/gun_rifle.png"),
	"mac10": preload("res://assets/ui/hud/gun_mac10.png"),
	"ak47": preload("res://assets/ui/hud/gun_ak47.png"),
	"shotgun": preload("res://assets/ui/hud/gun_shotgun.png"),
	"katana": preload("res://assets/ui/hud/gun_katana.png"),
	"revolver": preload("res://assets/ui/hud/gun_revolver.png"),
	"desert_eagle": preload("res://assets/ui/hud/gun_desert_eagle.png"),
	"dual_pistols": preload("res://assets/ui/hud/gun_dual_pistols.png"),
	"dual_mac10s": preload("res://assets/ui/hud/gun_dual_mac10s.png"),
	"mp5": preload("res://assets/ui/hud/gun_mp5.png"),
	"battleaxe": preload("res://assets/ui/hud/gun_battleaxe.png"),
	"energy_blade": preload("res://assets/ui/hud/gun_energy_blade.png"),
}

const MARGIN: int = 14
const HEART_SIZE: float = 40.0
## Hearts wrap onto another row after this many, and shrink past two rows.
const HEARTS_PER_ROW: int = 8
## Messages sit above the weapon panel, which reaches the middle of the screen.
const PROMPT_LIFT: int = 116
## On a touch screen the item list hangs this far down the left side, below the scrap and keys.
const TOUCH_LIST_DROP: float = 190.0

var _health: int = 6
var _max_health: int = 6
var _shield: bool = false
var _dodge: int = 1
var _dodge_max: int = 1
var _dodge_progress: float = 1.0
var _ammo: int = 7
var _mag: int = 7
var _reloading: bool = false
var _reload_duration: float = 1.0
var _reload_elapsed: float = 0.0
var _scrap: int = 0
var _ability_progress: float = 1.0
var _ability_ready: bool = true
var _player: Node3D
var _built: bool = false

var _hearts: Array[TextureRect] = []
var _heart_box: GridContainer
var _shield_label: Label
var _scrap_label: Label
var _ability_label: Label
var _ability_bar: HudBar
var _gun: TextureRect
var _weapon_label: Label
var _ammo_label: Label
var _ammo_row: HudAmmo
var _dials: Array[HudDial] = []
var _dial_box: HBoxContainer
var _status_panel: PanelContainer
var _status_label: Label
var _map_panel: PanelContainer
var _minimap: HudMap
var _prompt_box: VBoxContainer
var _prompt: Label
var _prompt_detail: Label
var _prompt_key: HudKey
var _prompt_shown: String = ""
var _head_prompt: HBoxContainer
var _talk: TalkBox
var _reroll: RerollChoice
var _head_key: HudKey
var _head_label: Label
var _key_label: Label
var _summary_panel: PanelContainer
var _summary: Label
var _boss_panel: PanelContainer
var _boss_name: Label
var _boss_bar: HudBar
var _reload_icon: HudDial
var _reload_hint: VBoxContainer
var _reload_key: HudKey
var _weapon_panel: PanelContainer
var _dodge_box: VBoxContainer
## Where each docked part sits: [preset, margin, extra drop].
var _docks: Dictionary = {}

func _ready() -> void:
	_build()

func bind(player: Node, weapon: Node) -> void:
	_build()
	_player = player as Node3D
	player.health_changed.connect(_on_health)
	if player.has_signal("shield_changed"):
		player.shield_changed.connect(_on_shield)
		_shield = bool(player.get("shielded"))
	player.dodge_charges_changed.connect(_on_dodge)
	player.dodge_refresh_changed.connect(_on_dodge_refresh)
	weapon.ammo_changed.connect(_on_ammo)
	weapon.reload_started.connect(_on_reload_started)
	weapon.reload_finished.connect(_on_reload_finished)
	if weapon.has_signal("weapon_changed"):
		weapon.weapon_changed.connect(_on_weapon)
	if player.has_signal("ability_changed"):
		player.ability_changed.connect(_on_ability)
	if not Run.scrap_changed.is_connected(_on_scrap):
		Run.scrap_changed.connect(_on_scrap)
	if not Run.cybernetics_changed.is_connected(_on_cybernetics):
		Run.cybernetics_changed.connect(_on_cybernetics)
	if not Run.keys_changed.is_connected(_on_keys):
		Run.keys_changed.connect(_on_keys)
	_scrap = Run.scrap
	_on_keys(Run.keys)
	_on_cybernetics()
	var held: Resource = weapon.get("weapon") as Resource
	var held_name: String = "Pistol"
	if held != null:
		held_name = str(held.get("display_name"))
	_on_weapon(held_name, "pistol")
	_health = int(player.get("health"))
	_max_health = int(player.get("MAX_HEALTH"))
	_dodge = int(player.get("dodge_charges"))
	_dodge_max = int(player.get("dodge_max"))
	_ammo = int(weapon.get("ammo"))
	_refresh()

## The map shows where the player is, so the room name is not drawn.
func set_room(_text: String) -> void:
	_build()

func set_minimap(visited: Array, kinds: Dictionary, current: Vector2i, cells: Array, shown: bool, whole: bool = false) -> void:
	_build()
	_minimap.set("whole", whole)
	_map_panel.visible = shown
	if shown:
		_minimap.show_rooms(visited, kinds, current, cells)

## The thumbs cover the bottom corners, so the weapon and the item list make room for them.
func set_touch(on: bool) -> void:
	_build()
	HudKey.touch = on
	_prompt_shown = ""
	_docks[_weapon_panel][0] = Control.PRESET_CENTER_BOTTOM if on else Control.PRESET_BOTTOM_LEFT
	_docks[_status_panel] = [Control.PRESET_TOP_LEFT, MARGIN, TOUCH_LIST_DROP] if on else [Control.PRESET_BOTTOM_RIGHT, MARGIN, 0.0]
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if on else HORIZONTAL_ALIGNMENT_RIGHT
	for panel in [_weapon_panel, _status_panel]:
		_place(panel)
	_refresh()

## The prompt on screen that asks for a button, or an empty area.
func prompt_rect() -> Rect2:
	if talking():
		return _talk.box_rect()
	if _head_prompt.visible:
		return _head_prompt.get_global_rect()
	return _prompt_box.get_global_rect() if _prompt_box.visible and _prompt_key.visible else Rect2(Vector2.INF, Vector2.ZERO)

## Opens the talk box with the merchant's face beside `words`.
func say(words: String) -> void:
	_build()
	show_prompt("")
	_talk.say(words)

func hush() -> void:
	_build()
	_talk.hush()

func talking() -> bool:
	return _talk != null and _talk.visible

func advance_talk() -> void:
	_talk.advance()

func show_reroll(price: int) -> void:
	_build()
	_reroll.show_choice(price)

func hide_reroll() -> void:
	_build()
	_reroll.hide_choice()

func reroll_shown() -> bool:
	return _reroll != null and _reroll.visible

func press_reroll(at: Vector2) -> bool:
	return _reroll != null and _reroll.press_at(at)

func choice_hit(at: Vector2) -> bool:
	if not reroll_shown():
		return false
	return _reroll.buy_rect().grow(8.0).has_point(at) or _reroll.dismiss_rect().grow(8.0).has_point(at)

## `action` puts the key bound to it in front of the first line. Later lines go below.
func show_prompt(text: String, action: String = "") -> void:
	_build()
	_head_prompt.visible = false
	var asked: String = action + "|" + text
	if asked == _prompt_shown:
		return
	_prompt_shown = asked
	_prompt.text = text.get_slice("\n", 0)
	_prompt_detail.text = text.substr(_prompt.text.length() + 1)
	_prompt_detail.visible = not _prompt_detail.text.is_empty()
	_prompt_key.visible = not action.is_empty()
	if _prompt_key.visible:
		_prompt_key.show_action(action)
	_prompt_box.visible = not text.is_empty()
	_prompt_box.reset_size()

## A short prompt over the player's head, without a panel.
func show_head_prompt(text: String, action: String) -> void:
	show_prompt("")
	_head_label.text = text
	_head_key.show_action(action)
	_head_prompt.visible = true
	set_process(true)
	_place_head_prompt()

func show_summary(text: String) -> void:
	_build()
	_summary.text = text
	_summary_panel.visible = not text.is_empty()

func hide_summary() -> void:
	_build()
	_summary_panel.visible = false

func name_boss(title: String) -> void:
	_build()
	_boss_name.text = title

func set_boss(health: float, max_health: float) -> void:
	_build()
	_boss_panel.visible = max_health > 0.0 and health > 0.0
	if _boss_panel.visible:
		_boss_bar.share = health / max_health

func _on_scrap(scrap: int) -> void:
	_scrap = scrap
	_refresh()

func _on_keys(keys: int) -> void:
	_build()
	_key_label.text = str(keys)

func _on_cybernetics() -> void:
	_build()
	var names: PackedStringArray = PackedStringArray()
	for item in Run.cybernetics + Run.chips:
		if item != null and not str(item.get("display_name")).is_empty():
			names.append(str(item.get("display_name")).to_upper())
	_status_label.text = "\n".join(names)
	_status_panel.visible = not names.is_empty()

func _on_ability(progress: float, ready: bool) -> void:
	_ability_progress = progress
	_ability_ready = ready
	_refresh()

func _on_weapon(display_name: String, weapon_id: String) -> void:
	_build()
	_weapon_label.text = display_name.to_upper()
	_gun.texture = GUNS[Models.model_id(weapon_id)]

func _on_health(health: int, max_health: int) -> void:
	_health = health
	_max_health = max_health
	_refresh()

func _on_shield(active: bool) -> void:
	_shield = active
	_refresh()

func _on_dodge(charges: int) -> void:
	_dodge = charges
	_refresh()

func _on_dodge_refresh(progress: float, charges: int, max_charges: int) -> void:
	_dodge = charges
	_dodge_max = max_charges
	_dodge_progress = progress
	_refresh()

func _on_ammo(ammo: int, magazine_size: int) -> void:
	_ammo = ammo
	_mag = magazine_size
	_refresh()

func _on_reload_started(duration: float) -> void:
	_reloading = true
	_reload_duration = maxf(duration, 0.05)
	_reload_elapsed = 0.0
	_reload_icon.value = 0.0
	set_process(true)
	_refresh()

func _on_reload_finished() -> void:
	_reloading = false
	_reload_icon.visible = false
	set_process(false)
	_refresh()

func _process(delta: float) -> void:
	if _head_prompt != null and _head_prompt.visible:
		_place_head_prompt()
	elif not _reloading:
		set_process(false)
	if not _reloading:
		return
	_reload_elapsed += delta
	_reload_icon.value = _reload_elapsed / _reload_duration
	_place_reload_icon()

func _place_reload_icon() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(_player):
		_reload_icon.visible = false
		return
	var head: Vector3 = _player.global_position + Vector3(0.0, 1.55, 0.0)
	_reload_icon.visible = not camera.is_position_behind(head)
	_reload_icon.position = camera.unproject_position(head) + Vector2(12, -40)

func _place_head_prompt() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(_player):
		_head_prompt.visible = false
		return
	_head_prompt.reset_size()
	# Sits higher while the reload ring is over the head.
	var lift: float = 56.0 if _reloading else 14.0
	var head: Vector2 = camera.unproject_position(_player.global_position + Vector3(0.0, 1.55, 0.0))
	_head_prompt.position = (head - Vector2(_head_prompt.size.x * 0.5, _head_prompt.size.y + lift)).round()

func _build() -> void:
	if _built:
		return
	_built = true
	var old: Label = get_node_or_null("Label") as Label
	if old != null:
		old.visible = false
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_vitals(root)
	_build_weapon(root)

	_map_panel = Art.group()
	_minimap = HudMap.new()
	_map_panel.add_child(_minimap)
	_dock(root, _map_panel, Control.PRESET_TOP_RIGHT)
	_map_panel.visible = false

	_status_panel = Art.group()
	_status_label = Art.label("", 14, Art.CYAN)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status_panel.add_child(_status_label)
	_dock(root, _status_panel, Control.PRESET_BOTTOM_RIGHT)
	_status_panel.visible = false

	_prompt_box = VBoxContainer.new()
	_prompt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_box.add_theme_constant_override("separation", 4)
	var asked := _row(_prompt_box, 10)
	asked.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt_key = HudKey.new()
	asked.add_child(_prompt_key)
	_prompt = _message(17, Art.PALE)
	asked.add_child(_prompt)
	_prompt_detail = _message(15, Art.PALE)
	_prompt_box.add_child(_prompt_detail)
	_dock(root, _prompt_box, Control.PRESET_CENTER_BOTTOM, PROMPT_LIFT)
	_prompt_box.visible = false

	_head_prompt = _row(root, 8)
	_head_key = HudKey.new()
	_head_prompt.add_child(_head_key)
	_head_label = _message(17, Art.PALE)
	_head_prompt.add_child(_head_label)
	_head_prompt.visible = false

	_talk = TalkBox.new()
	root.add_child(_talk)

	_reroll = RerollChoice.new()
	_reroll.purchased.connect(func() -> void: reroll_purchased.emit())
	_reroll.dismissed.connect(func() -> void: reroll_dismissed.emit())
	root.add_child(_reroll)

	_summary_panel = Art.group()
	_summary = _message(20, Art.PALE)
	_summary_panel.custom_minimum_size = Vector2(360, 0)
	_summary_panel.add_child(_summary)
	_dock(root, _summary_panel, Control.PRESET_CENTER)
	_summary_panel.visible = false

	_boss_panel = Art.group()
	var boss := _column(_boss_panel, 5)
	var boss_name := _message(16, Art.PALE)
	boss_name.text = "BOSS"
	_boss_name = boss_name
	boss.add_child(boss_name)
	_boss_bar = HudBar.new(380.0)
	_boss_bar.fill = "boss"
	boss.add_child(_boss_bar)
	_dock(root, _boss_panel, Control.PRESET_CENTER_TOP)
	_boss_panel.visible = false

	_reload_icon = HudDial.new(38.0, true)
	_reload_icon.visible = false
	root.add_child(_reload_icon)
	set_process(false)

func _build_vitals(root: Control) -> void:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 6)
	_heart_box = GridContainer.new()
	_heart_box.columns = HEARTS_PER_ROW
	_heart_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heart_box.add_theme_constant_override("h_separation", 2)
	_heart_box.add_theme_constant_override("v_separation", 2)
	column.add_child(_heart_box)
	_shield_label = Art.label("SHIELD", 15, Art.CYAN, true)
	_shield_label.visible = false
	column.add_child(_shield_label)

	var pulse := Art.group()
	pulse.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(pulse)
	var pulse_column := _column(pulse, 4)
	_ability_label = Art.label("PULSE READY", 14, Art.CYAN)
	pulse_column.add_child(_ability_label)
	_ability_bar = HudBar.new(170.0)
	pulse_column.add_child(_ability_bar)

	var plate := Art.group()
	plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(plate)
	var scrap := HBoxContainer.new()
	scrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrap.add_theme_constant_override("separation", 8)
	plate.add_child(scrap)
	scrap.add_child(Art.icon(Art.SCRAP, 34.0))
	_scrap_label = Art.label("0", 22, Art.GOLD, true)
	_scrap_label.custom_minimum_size = Vector2(44, 0)
	scrap.add_child(_scrap_label)
	var keys := _row(column, 8)
	keys.add_child(Art.icon(Art.KEY, 38.0))
	_key_label = _message(22, Art.GOLD)
	keys.add_child(_key_label)
	_dock(root, column, Control.PRESET_TOP_LEFT)

func _build_weapon(root: Control) -> void:
	var panel := Art.group()
	var row := _row(panel, 16)
	_gun = Art.icon(GUNS["pistol"], 112.0)
	_gun.custom_minimum_size.y = 62.0
	row.add_child(_gun)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 6)
	row.add_child(column)
	var titles := _row(column, 12)
	_weapon_label = Art.label("PISTOL", 16, Art.PALE, true)
	_weapon_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(_weapon_label)
	_ammo_label = Art.label("", 16, Art.PALE, true)
	titles.add_child(_ammo_label)
	_ammo_row = HudAmmo.new()
	column.add_child(_ammo_row)
	_reload_hint = VBoxContainer.new()
	_reload_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reload_hint.alignment = BoxContainer.ALIGNMENT_CENTER
	_reload_hint.add_theme_constant_override("separation", 4)
	row.add_child(_reload_hint)
	_reload_key = HudKey.new(15)
	_reload_key.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_reload_hint.add_child(_reload_key)
	var reload_caption := Art.label("RELOAD", 13, Art.DIM)
	reload_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reload_hint.add_child(reload_caption)
	var dodge := VBoxContainer.new()
	dodge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dodge.alignment = BoxContainer.ALIGNMENT_CENTER
	dodge.add_theme_constant_override("separation", 0)
	row.add_child(dodge)
	_dial_box = _row(dodge, 2)
	_dial_box.alignment = BoxContainer.ALIGNMENT_CENTER
	var caption := Art.label("DODGE", 13, Art.DIM)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dodge.add_child(caption)
	_weapon_panel = panel
	_dodge_box = dodge
	_dock(root, panel, Control.PRESET_BOTTOM_LEFT)

## Keeps `panel` at its edge of the screen, at its smallest size, whatever its content does.
func _dock(root: Control, panel: Control, preset: Control.LayoutPreset, margin: int = MARGIN) -> void:
	root.add_child(panel)
	_docks[panel] = [preset, margin, 0.0]
	panel.minimum_size_changed.connect(_place.bind(panel), CONNECT_DEFERRED)
	_place(panel)

func _place(panel: Control) -> void:
	var dock: Array = _docks[panel]
	panel.set_anchors_and_offsets_preset(dock[0], Control.PRESET_MODE_MINSIZE, dock[1])
	panel.position.y += dock[2]

func _row(parent: Control, gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	return row

func _column(parent: Control, gap: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", gap)
	parent.add_child(column)
	return column

## Messages and button prompts step aside while a menu is open, and come back as they were.
func set_messages_shown(shown: bool) -> void:
	for part in [_prompt_box, _head_prompt, _talk, _reroll]:
		part.modulate.a = 1.0 if shown else 0.0

func _message(size: int, color: Color) -> Label:
	var made := Art.label("", size, color, true)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return made

func _refresh() -> void:
	if not _built:
		return
	var count: int = ceili(_max_health / 2.0)
	while _hearts.size() < count:
		_hearts.append(Art.icon(Art.HEARTS[0], HEART_SIZE))
		_heart_box.add_child(_hearts[-1])
	while _hearts.size() > count:
		_hearts.pop_back().queue_free()
	var side: float = HEART_SIZE if count <= HEARTS_PER_ROW * 2 else HEART_SIZE * 0.7
	_heart_box.columns = HEARTS_PER_ROW if count <= HEARTS_PER_ROW * 2 else 11
	for i in count:
		_hearts[i].custom_minimum_size = Vector2(side, side)
		_hearts[i].texture = Art.HEARTS[clampi(_health - i * 2, 0, 2)]
	_shield_label.visible = _shield
	while _dials.size() < _dodge_max:
		_dials.append(HudDial.new())
		_dial_box.add_child(_dials[-1])
	while _dials.size() > _dodge_max:
		_dials.pop_back().queue_free()
	# The touch button shows a single dodge by itself.
	_dodge_box.visible = not HudKey.touch or _dodge_max > 1
	for i in _dials.size():
		_dials[i].show_charge(1.0 if i < _dodge else (_dodge_progress if i == _dodge else 0.0))
	_ammo_row.visible = _mag > 0
	_reload_hint.visible = _mag > 0 and not HudKey.touch
	if _reload_hint.visible:
		_reload_key.show_action("reload")
		_reload_hint.modulate.a = 1.0 if _ammo < _mag and not _reloading else 0.5
	_ammo_row.show_rounds(_ammo, _mag)
	if _mag <= 0:
		_ammo_label.text = "MELEE"
	else:
		_ammo_label.text = "RELOAD" if _reloading else "%d / %d" % [_ammo, _mag]
	_scrap_label.text = str(_scrap)
	_ability_label.text = "PULSE READY" if _ability_ready else "PULSE %d%%" % int(_ability_progress * 100.0)
	_ability_label.add_theme_color_override("font_color", Art.CYAN if _ability_ready else Art.DIM)
	_ability_bar.fill = "cyan" if _ability_ready else "dim"
	_ability_bar.share = 1.0 if _ability_ready else _ability_progress
