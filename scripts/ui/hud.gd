class_name Hud
extends CanvasLayer
## In-game HUD. Listens to a WeaponController's signals only; never touches the player.
## Usage: `hud.bind(player_weapon_controller)`.

const HeartIcon := preload("res://scripts/ui/heart_icon.gd")
const DodgePip := preload("res://scripts/ui/dodge_pip.gd")
const MinimapScript := preload("res://scripts/ui/minimap.gd")
const CYAN: Color = Color(0.0, 0.9, 1.0)
const CYAN_TIP: Color = Color(0.7, 1.0, 1.0)
const PINK: Color = Color(1.0, 0.15, 0.6)
const PINK_TIP: Color = Color(1.0, 0.7, 0.88)
const LIT: Color = Color(1, 1, 1, 1)
const SPENT: Color = Color(1, 1, 1, 0.18)
const RELOADING: Color = Color(1, 1, 1, 0.3)
const ICON_SIZE: Vector2 = Vector2(10, 24)
const TIP_HEIGHT: float = 8.0
const RELOAD_ICON_SIZE: Vector2 = Vector2(22, 22)
## Offset from the player origin to the top of Jack's head, in world pixels.
const HEAD_TOP: Vector2 = Vector2(0, -95)
## Sit just above and to the right of the head.
const RELOAD_HEAD_OFFSET: Vector2 = Vector2(10, -24)

var _controller: WeaponController
var _player: Player
var _hearts: Array[Control] = []
var _pips: Array[Control] = []
var _slots: Array[Control] = []
var _magazine_size: int = 0
var _ammo: int = 0
var _reloading: bool = false
var _reload_duration: float = 0.0
var _reload_elapsed: float = 0.0

@onready var _weapon_label: Label = %WeaponLabel
@onready var _ammo_label: Label = %AmmoLabel
@onready var _reload_icon: Control = %ReloadIcon
@onready var _icons: HBoxContainer = %Icons
@onready var _hearts_box: HBoxContainer = %Hearts
@onready var _pips_box: HBoxContainer = %DodgePips
@onready var _scrap_label: Label = %ScrapLabel

var _scrap: int = 0
var _scrap_tween: Tween
var _boss_panel: Control
var _boss_name: Label
var _boss_fill: ColorRect
var _boss_bar: Control
var _banner: Label
var _floor: Node
var _minimap: Control
var _ability_name: Label
var _ability_hint: Label
var _ability_fill: ColorRect
var _ability_ready: bool = true


func _ready() -> void:
	_reload_icon.visible = false
	_reload_icon.custom_minimum_size = RELOAD_ICON_SIZE
	_reload_icon.size = RELOAD_ICON_SIZE
	set_process(false)
	_scrap = Run.scrap
	_scrap_label.text = str(_scrap)
	_build_boss_ui()
	_build_minimap()
	_build_ability_ui()
	if not Run.scrap_changed.is_connected(_on_scrap_changed):
		Run.scrap_changed.connect(_on_scrap_changed)


func _exit_tree() -> void:
	if Run.scrap_changed.is_connected(_on_scrap_changed):
		Run.scrap_changed.disconnect(_on_scrap_changed)
	_unbind_floor()


## Shows the rooms the player has already entered. Call again after the floor restarts.
func bind_floor(floor: Node) -> void:
	_unbind_floor()
	_floor = floor
	if _floor == null:
		return
	if not _floor.room_changed.is_connected(_on_floor_room_changed):
		_floor.room_changed.connect(_on_floor_room_changed)
	_refresh_minimap()


func _unbind_floor() -> void:
	if _floor != null and is_instance_valid(_floor) and _floor.room_changed.is_connected(_on_floor_room_changed):
		_floor.room_changed.disconnect(_on_floor_room_changed)
	_floor = null


func _on_floor_room_changed(_cell: Vector2i, _room: Room) -> void:
	_refresh_minimap()


func _refresh_minimap() -> void:
	if _minimap == null or _floor == null:
		return
	var visited: Array = _floor.call("get_visited_cells")
	var kinds: Dictionary = {}
	for cell: Variant in visited:
		kinds[cell] = _floor.call("get_room_kind", cell)
	var floor_cells: Array = _floor.call("get_floor_cells")
	_minimap.call("show_rooms", visited, kinds, _floor.get("current_cell"), floor_cells)
	_place_minimap()


## Hides the floor map in the lounge, where there is no floor yet.
func set_minimap_visible(shown: bool) -> void:
	if _minimap != null:
		_minimap.visible = shown


func _build_minimap() -> void:
	var root: Control = $Root
	_minimap = MinimapScript.new()
	_minimap.name = "Minimap"
	root.add_child(_minimap)
	_place_minimap()
	_place_minimap.call_deferred()
	if not root.resized.is_connected(_place_minimap):
		root.resized.connect(_place_minimap)


func _place_minimap() -> void:
	if _minimap == null:
		return
	var root: Control = $Root
	_minimap.position = Vector2(root.size.x - _minimap.size.x - 16.0, 16.0)


func _on_scrap_changed(scrap: int) -> void:
	var gained: bool = scrap > _scrap
	_scrap = scrap
	_scrap_label.text = str(scrap)
	if gained:
		_pulse_scrap()


## Brief grow-and-settle on the number when scrap goes up.
func _pulse_scrap() -> void:
	if _scrap_tween != null:
		_scrap_tween.kill()
	_scrap_label.pivot_offset = Vector2(0.0, _scrap_label.size.y * 0.5)
	_scrap_label.scale = Vector2(1.3, 1.3)
	_scrap_tween = create_tween()
	_scrap_tween.tween_property(_scrap_label, "scale", Vector2.ONE, 0.15)


func _process(delta: float) -> void:
	_reload_elapsed += delta
	_reload_icon.set("progress", clampf(_reload_elapsed / _reload_duration, 0.0, 1.0))
	_place_reload_icon()


## Shows the boss health bar. Call again to update the fill.
func show_boss(display_name: String, health: float, max_health: float) -> void:
	if _boss_panel == null:
		return
	_boss_panel.visible = true
	_boss_name.text = display_name
	var ratio: float = 0.0 if max_health <= 0.0 else clampf(health / max_health, 0.0, 1.0)
	_boss_fill.size = Vector2(356.0 * ratio, 10.0)


## Hides the boss health bar.
func hide_boss() -> void:
	if _boss_panel != null:
		_boss_panel.visible = false


## Shows a short centre message, such as a floor clear.
func show_banner(text: String) -> void:
	if _banner == null:
		return
	_banner.text = text
	_banner.visible = true


## Hides the centre message.
func hide_banner() -> void:
	if _banner != null:
		_banner.visible = false


func bind(weapon_controller: WeaponController) -> void:
	if _controller != null:
		_controller.weapon_changed.disconnect(_on_weapon_changed)
		_controller.ammo_changed.disconnect(_on_ammo_changed)
		_controller.reload_started.disconnect(_on_reload_started)
		_controller.reload_finished.disconnect(_on_reload_finished)
	_controller = weapon_controller
	if _controller == null:
		return
	_controller.weapon_changed.connect(_on_weapon_changed)
	_controller.ammo_changed.connect(_on_ammo_changed)
	_controller.reload_started.connect(_on_reload_started)
	_controller.reload_finished.connect(_on_reload_finished)
	_controller.emit_state()


## Connects the player's health and dodge signals. Safe to call again with another player.
func bind_player(player: Player) -> void:
	if _player != null:
		if _player.health_changed.is_connected(_on_health_changed):
			_player.health_changed.disconnect(_on_health_changed)
		if _player.dodge_refresh_changed.is_connected(_on_dodge_refresh_changed):
			_player.dodge_refresh_changed.disconnect(_on_dodge_refresh_changed)
		if _player.ability_changed.is_connected(_on_ability_changed):
			_player.ability_changed.disconnect(_on_ability_changed)
	_player = player
	if _player == null:
		return
	if not _player.health_changed.is_connected(_on_health_changed):
		_player.health_changed.connect(_on_health_changed)
	if not _player.dodge_refresh_changed.is_connected(_on_dodge_refresh_changed):
		_player.dodge_refresh_changed.connect(_on_dodge_refresh_changed)
	if not _player.ability_changed.is_connected(_on_ability_changed):
		_player.ability_changed.connect(_on_ability_changed)
	_player.emit_state()


func _on_ability_changed(progress: float, ready: bool, display_name: String) -> void:
	if _ability_name == null:
		return
	_ability_ready = ready
	_ability_name.text = display_name.to_upper()
	_ability_hint.text = "READY  ·  Q / Y" if ready else "RECHARGING"
	_ability_fill.size = Vector2(148.0 * clampf(progress, 0.0, 1.0), 8.0)
	_ability_fill.color = Color(0.2, 1.0, 0.9, 1.0) if ready else Color(0.15, 0.55, 0.7, 1.0)
	_ability_name.add_theme_color_override("font_color", Color(0.2, 1.0, 0.9, 1.0) if ready else Color(0.55, 0.75, 0.8, 1.0))


func _on_health_changed(health: int, max_health: int) -> void:
	var heart_count: int = ceili(max_health / 2.0)
	if _hearts.size() != heart_count:
		for child: Node in _hearts_box.get_children():
			_hearts_box.remove_child(child)
			child.queue_free()
		_hearts.clear()
		for i: int in heart_count:
			var heart: Control = HeartIcon.new()
			_hearts_box.add_child(heart)
			_hearts.append(heart)
	for i: int in heart_count:
		var half_hearts: int = clampi(health - i * 2, 0, 2)
		_hearts[i].set("state", half_hearts)


func _on_dodge_refresh_changed(progress: float, charges: int, max_charges: int) -> void:
	if _pips.size() != max_charges:
		for child: Node in _pips_box.get_children():
			_pips_box.remove_child(child)
			child.queue_free()
		_pips.clear()
		for i: int in max_charges:
			var pip: Control = DodgePip.new()
			_pips_box.add_child(pip)
			_pips.append(pip)
	for i: int in max_charges:
		var pip: Control = _pips[i]
		if i < charges:
			pip.set("state", DodgePip.State.READY)
		elif i == charges:
			pip.set("state", DodgePip.State.REFRESHING)
			pip.set("progress", progress)
		else:
			pip.set("state", DodgePip.State.EMPTY)


## Takes a plain Resource (a WeaponData) on purpose: naming WeaponData here made Godot load
## weapon_data.gd too early in some load orders, leaving pistol.tres without its properties.
func _on_weapon_changed(weapon: Resource) -> void:
	_weapon_label.text = weapon.get("display_name") as String
	_magazine_size = weapon.get("magazine_size") as int
	_build_icons((weapon.get("magazine_size") as int) + (weapon.get("chamber_bonus") as int))
	_end_reload()
	_refresh()


func _on_ammo_changed(ammo: int, magazine_size: int) -> void:
	_ammo = ammo
	_magazine_size = magazine_size
	_refresh()


func _on_reload_started(duration: float) -> void:
	_reloading = true
	_reload_duration = maxf(duration, 0.01)
	_reload_elapsed = 0.0
	_reload_icon.set("progress", 0.0)
	_reload_icon.visible = true
	_place_reload_icon()
	set_process(true)
	_refresh()


func _on_reload_finished() -> void:
	_end_reload()
	_refresh()


func _end_reload() -> void:
	_reloading = false
	_reload_icon.visible = false
	_reload_icon.set("progress", 0.0)
	set_process(false)


## Keeps the small reload badge above the player, just to the top right of his head.
func _place_reload_icon() -> void:
	if _reload_icon == null or _player == null or not is_instance_valid(_player):
		return
	var head_world: Vector2 = _player.global_position + HEAD_TOP
	var body: Sprite2D = _player.get_node_or_null("Body") as Sprite2D
	if body != null and body.texture != null:
		var half_height: float = float(body.texture.get_height()) * absf(body.global_scale.y) * 0.5
		head_world = body.global_position + Vector2(0.0, -half_height)
	var screen: Vector2 = _player.get_viewport().get_canvas_transform() * head_world
	_reload_icon.size = RELOAD_ICON_SIZE
	_reload_icon.position = screen + RELOAD_HEAD_OFFSET


func _build_icons(slot_count: int) -> void:
	for child: Node in _icons.get_children():
		_icons.remove_child(child)
		child.queue_free()
	_slots.clear()
	for i: int in slot_count:
		var is_chamber: bool = i >= _magazine_size
		var slot: Control = _make_bullet(PINK if is_chamber else CYAN, PINK_TIP if is_chamber else CYAN_TIP)
		_icons.add_child(slot)
		_slots.append(slot)


func _make_bullet(body_color: Color, tip_color: Color) -> Control:
	var slot: Control = Control.new()
	slot.custom_minimum_size = ICON_SIZE
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var body: Panel = Panel.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.position = Vector2(0, TIP_HEIGHT - 2.0)
	body.size = Vector2(ICON_SIZE.x, ICON_SIZE.y - TIP_HEIGHT + 2.0)
	body.add_theme_stylebox_override("panel", _make_style(body_color, 1, 1))
	slot.add_child(body)
	var tip: Panel = Panel.new()
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip.position = Vector2(1, 0)
	tip.size = Vector2(ICON_SIZE.x - 2.0, TIP_HEIGHT)
	tip.add_theme_stylebox_override("panel", _make_style(tip_color, 5, 0))
	slot.add_child(tip)
	return slot


func _make_style(color: Color, top_radius: int, bottom_radius: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = top_radius
	style.corner_radius_top_right = top_radius
	style.corner_radius_bottom_left = bottom_radius
	style.corner_radius_bottom_right = bottom_radius
	return style


func _build_ability_ui() -> void:
	var root: Control = $Root
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "AbilityPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.offset_left = -196.0
	panel.offset_top = -168.0
	panel.offset_right = -16.0
	panel.offset_bottom = -88.0
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.09, 0.85)
	style.border_color = Color(0.0, 0.9, 1.0, 0.8)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)

	_ability_name = Label.new()
	_ability_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ability_name.add_theme_font_size_override("font_size", 14)
	_ability_name.add_theme_color_override("font_color", Color(0.2, 1.0, 0.9, 1.0))
	_ability_name.text = "CYBER PULSE"
	box.add_child(_ability_name)

	_ability_hint = Label.new()
	_ability_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ability_hint.add_theme_font_size_override("font_size", 12)
	_ability_hint.add_theme_color_override("font_color", Color(0.75, 0.9, 0.95, 1.0))
	_ability_hint.text = "READY  ·  Q / Y"
	box.add_child(_ability_hint)

	var bar: Control = Control.new()
	bar.custom_minimum_size = Vector2(148, 8)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(bar)
	var back: ColorRect = ColorRect.new()
	back.color = Color(0.08, 0.1, 0.14, 0.95)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(back)
	_ability_fill = ColorRect.new()
	_ability_fill.color = Color(0.2, 1.0, 0.9, 1.0)
	_ability_fill.position = Vector2.ZERO
	_ability_fill.size = Vector2(148, 8)
	_ability_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(_ability_fill)


func _build_boss_ui() -> void:
	var root: Control = $Root
	_boss_panel = Control.new()
	_boss_panel.name = "BossPanel"
	_boss_panel.visible = false
	_boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_panel.offset_left = -180.0
	_boss_panel.offset_top = 18.0
	_boss_panel.offset_right = 180.0
	_boss_panel.offset_bottom = 62.0
	root.add_child(_boss_panel)

	_boss_name = Label.new()
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_boss_name.offset_bottom = 22.0
	_boss_name.add_theme_color_override("font_color", Color(1.0, 0.35, 0.4, 1.0))
	_boss_name.add_theme_color_override("font_outline_color", Color.BLACK)
	_boss_name.add_theme_constant_override("outline_size", 5)
	_boss_name.add_theme_font_size_override("font_size", 16)
	_boss_name.text = "WARDEN"
	_boss_panel.add_child(_boss_name)

	_boss_bar = Control.new()
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_boss_bar.offset_top = -14.0
	_boss_panel.add_child(_boss_bar)

	var back: ColorRect = ColorRect.new()
	back.color = Color(0.08, 0.05, 0.07, 0.9)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.add_child(back)

	_boss_fill = ColorRect.new()
	_boss_fill.color = Color(1.0, 0.22, 0.32, 1.0)
	_boss_fill.position = Vector2(2, 2)
	_boss_fill.size = Vector2(356, 10)
	_boss_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.add_child(_boss_fill)

	_banner = Label.new()
	_banner.name = "Banner"
	_banner.visible = false
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.offset_left = -220.0
	_banner.offset_top = -28.0
	_banner.offset_right = 220.0
	_banner.offset_bottom = 28.0
	_banner.add_theme_color_override("font_color", Color(0.35, 1.0, 0.85, 1.0))
	_banner.add_theme_color_override("font_outline_color", Color.BLACK)
	_banner.add_theme_constant_override("outline_size", 8)
	_banner.add_theme_font_size_override("font_size", 32)
	root.add_child(_banner)


func _refresh() -> void:
	if _reloading:
		_ammo_label.text = "RELOADING"
		_ammo_label.add_theme_color_override("font_color", PINK)
		_ammo_label.add_theme_font_size_override("font_size", 24)
	else:
		if _ammo > _magazine_size:
			_ammo_label.text = "%d+%d" % [_magazine_size, _ammo - _magazine_size]
		else:
			_ammo_label.text = str(_ammo)
		_ammo_label.add_theme_color_override("font_color", PINK if _ammo <= 0 else Color.WHITE)
		_ammo_label.add_theme_font_size_override("font_size", 34)
	for i: int in _slots.size():
		_slots[i].modulate = RELOADING if _reloading else (LIT if i < _ammo else SPENT)
