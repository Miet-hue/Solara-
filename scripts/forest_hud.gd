class_name ForestHUD
extends CanvasLayer

## On-screen readout: controls on the left, live state on the right, a centred
## toast line for events, and in survival mode the player's vitals, an
## interaction prompt, the bear warning, a hurt flash and the game-over card.

var help_panel: PanelContainer
var help_label: Label
var stats_label: Label
var toast_label: Label
var prompt_label: Label
var warning_label: Label
var vignette: ColorRect
var vitals_panel: PanelContainer
var combat_vitals_panel: PanelContainer
var bag_label: Label
var status_label: Label
var game_over: PanelContainer
var game_over_label: Label
var compass_label: Label
var net_label: Label
var fade: ColorRect
var inv_label: Label
var hotbar_label: Label
signal hotbar_select_requested(slot_index: int)
signal mobile_move_changed(value: Vector2)
signal mobile_look_delta(value: Vector2)
signal mobile_action_requested

var _move_touch := -1
var _look_touch := -1
var _mobile_move := Vector2.ZERO
var _joystick_base: Panel
var _joystick_knob: Panel
var _mobile_action_button: Button
var _mobile_controls: Array[Control] = []

var hotbar_panel: PanelContainer
var hotbar_slots: Array[Button] = []
var hotbar_slot_labels: Array[Label] = []
var hotbar_slot_icons: Array[TextureRect] = []
var hud_toggle_button: Button
var _hotbar_items: Array[String] = []
var _selected_slot := 0
var crosshair: Label
var side_panel: PanelContainer
var side_label: Label
var stats_panel: PanelContainer
var hint_label: Label
var backpack_panel: PanelContainer
var backpack_label: Label
var backpack_grid: GridContainer
var backpack_quickbar: HBoxContainer
var backpack_slot_buttons: Array[Button] = []
var backpack_quickbar_labels: Array[Label] = []
var backpack_open := false

## 0 = compact (a small "H  controls" hint), 1 = controls shown, 2 = HUD hidden.
var hud_mode := 0
var _survival := true

var _bars := {}
var _toast_t := 0.0
var _hurt := 0.0
var _warn_t := 0.0

const SURVIVAL_HELP := """FOREST WORLD - SURVIVAL
  Stay alive. The bear hunts anything it
  can hear or smell, and that includes you.

  Mouse            look
  W A S D          move       (Shift = sprint)
  C                crouch / sneak  (quieter)
  Space            jump
  LMB              use held tool / place piece
  E                interact: pick up, open, fuel,
                   cast line / reel in a bite
  R                repair what you're looking at
  1 2 3 ...        choose held item
  Tab              crafting
  B                build mode  (wheel = piece)
  Q                eat (best food first)
  Z                use a bandage
  T                toggle day-night cycle
  M                mute / unmute audio
  H                controls / hide HUD
  P                switch to sandbox mode
  Esc              release mouse   (click to recapture)

  Rocks lie on the ground. Hit trees with one
  for branches, craft an axe, fell trees for
  logs, saw logs into planks and build.
  Walls keep the bear out; a roof, lean-to or
  campfire is a safe place to rest.
  Search abandoned cabins for supplies and
  weapons. Cook meat and fish on a fire -
  raw food can make you sick."""

const SANDBOX_HELP := """FOREST WORLD - SANDBOX
  Mouse            look
  W A S D          move        (Shift = sprint)
  Space            jump / fly up
  Ctrl             fly down
  F                toggle fly mode
  Tab              camera: player / bear / prey
  R                teleport to the bear
  B                build mode  (free, no costs)
  G                toggle rain
  T                toggle day-night cycle
  V                toggle volumetric fog
  M                mute / unmute audio
  H                controls / hide HUD
  P                back to survival (restarts)
  Esc              release mouse   (click to recapture)"""


func _ready() -> void:
	layer = 10

	vignette = ColorRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.material = _vignette_material()
	vignette.color = Color(0.55, 0.0, 0.0, 0.0)
	add_child(vignette)

	help_panel = PanelContainer.new()
	help_panel.add_theme_stylebox_override("panel", _bg(0.35))
	help_panel.offset_left = 16
	help_panel.offset_top = 16
	help_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help_panel.visible = false
	add_child(help_panel)

	help_label = Label.new()
	help_label.text = SURVIVAL_HELP
	help_label.add_theme_color_override("font_color", Color(0.92, 0.95, 0.90))
	help_label.add_theme_font_size_override("font_size", 13)
	_outline(help_label)
	help_panel.add_child(help_label)

	hint_label = Label.new()
	hint_label.text = "H  controls"
	hint_label.position = Vector2(18, 14)
	hint_label.modulate.a = 0.55
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.92))
	hint_label.add_theme_font_size_override("font_size", 13)
	_outline(hint_label)
	add_child(hint_label)

	# Pinned to the top-right corner; grows leftward as the text gets wider.
	var right := PanelContainer.new()
	stats_panel = right
	right.add_theme_stylebox_override("panel", _bg(0.58))
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.offset_left = -220
	right.offset_right = -16
	right.offset_top = 16
	right.offset_bottom = 16
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(right)

	stats_label = Label.new()
	stats_label.text = "..."
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.85))
	stats_label.add_theme_font_size_override("font_size", 13)
	stats_label.modulate.a = 0.85
	_outline(stats_label)
	right.add_child(stats_label)

	toast_label = _centred_label(34, 22, Color(1.0, 0.86, 0.55))
	toast_label.modulate.a = 0.0

	warning_label = _centred_label(72, 20, Color(1.0, 0.38, 0.30))
	warning_label.visible = false

	prompt_label = _centred_label(0, 20, Color(0.96, 0.96, 0.92))
	prompt_label.anchor_top = 1.0
	prompt_label.anchor_bottom = 1.0
	prompt_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	prompt_label.offset_top = -150
	prompt_label.offset_bottom = -150

	crosshair = _centred_label(0, 18, Color(1, 1, 1, 0.8))
	crosshair.text = "+"
	crosshair.anchor_top = 0.5
	crosshair.anchor_bottom = 0.5
	crosshair.grow_vertical = Control.GROW_DIRECTION_BOTH
	crosshair.offset_top = -12
	crosshair.offset_bottom = 12

	side_panel = PanelContainer.new()
	side_panel.add_theme_stylebox_override("panel", _bg(0.3))
	side_panel.anchor_left = 1.0
	side_panel.anchor_right = 1.0
	side_panel.anchor_top = 0.5
	side_panel.anchor_bottom = 0.5
	side_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	side_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	side_panel.offset_left = -16
	side_panel.offset_right = -16
	side_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side_panel.visible = false
	add_child(side_panel)
	side_label = Label.new()
	side_label.add_theme_color_override("font_color", Color(0.95, 0.94, 0.88))
	side_label.add_theme_font_size_override("font_size", 14)
	_outline(side_label)
	side_panel.add_child(side_label)

	compass_label = _centred_label(8, 15, Color(0.95, 0.95, 0.90))
	compass_label.modulate.a = 0.8

	net_label = Label.new()
	net_label.anchor_left = 1.0
	net_label.anchor_right = 1.0
	net_label.anchor_top = 1.0
	net_label.anchor_bottom = 1.0
	net_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	net_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	net_label.offset_right = -16
	net_label.offset_bottom = -12
	net_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	net_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	net_label.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
	net_label.add_theme_font_size_override("font_size", 13)
	_outline(net_label)
	add_child(net_label)

	_build_vitals()
	_build_hotbar()
	_build_hud_toggle()
	_build_backpack()
	_build_mobile_controls()
	_build_game_over()

	fade = ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.color = Color(0, 0, 0, 0)
	add_child(fade)


## Dark outline so text stays readable over bright scenery without a panel.
func _outline(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)


func _centred_label(top: float, size: int, col: Color) -> Label:
	var l := Label.new()
	l.anchor_left = 0.5
	l.anchor_right = 0.5
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.offset_top = top
	l.offset_bottom = top
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_font_size_override("font_size", size)
	add_child(l)
	return l


func _build_vitals() -> void:
	# Combat HUD: health and stamina sit beside the F3 readout at the top-left.
	combat_vitals_panel = PanelContainer.new()
	combat_vitals_panel.name = "TopLeftCombatVitals"
	combat_vitals_panel.add_theme_stylebox_override("panel", _bg(0.58))
	combat_vitals_panel.anchor_left = 0.0
	combat_vitals_panel.anchor_right = 0.0
	combat_vitals_panel.offset_left = 16
	combat_vitals_panel.offset_right = 224
	combat_vitals_panel.offset_top = 56
	combat_vitals_panel.offset_bottom = 118
	combat_vitals_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(combat_vitals_panel)

	var combat_box := VBoxContainer.new()
	combat_box.add_theme_constant_override("separation", 5)
	combat_vitals_panel.add_child(combat_box)
	_add_compact_bar(combat_box, "health", "VIDA", Color(0.90, 0.20, 0.18))
	_add_compact_bar(combat_box, "stamina", "ENERGIA", Color(0.96, 0.76, 0.20))

	# Survival needs and inventory remain grouped at the lower-left.
	vitals_panel = PanelContainer.new()
	vitals_panel.add_theme_stylebox_override("panel", _bg())
	vitals_panel.anchor_top = 1.0
	vitals_panel.anchor_bottom = 1.0
	vitals_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	vitals_panel.offset_left = 16
	vitals_panel.offset_top = -16
	vitals_panel.offset_bottom = -16
	vitals_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vitals_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	vitals_panel.add_child(box)
	_add_bar(box, "hunger", "FOOD", Color(0.88, 0.52, 0.20))

	inv_label = Label.new()
	inv_label.add_theme_color_override("font_color", Color(0.93, 0.90, 0.80))
	inv_label.add_theme_font_size_override("font_size", 12)
	_outline(inv_label)
	box.add_child(inv_label)

	# Inventory summary remains in the status panel; the equipment bar is
	# rendered separately at the bottom centre for clear in-world visibility.
	hotbar_label = Label.new()
	box.add_child(hotbar_label)

	bag_label = Label.new()
	bag_label.add_theme_color_override("font_color", Color(0.90, 0.94, 0.96))
	bag_label.add_theme_font_size_override("font_size", 12)
	_outline(bag_label)
	box.add_child(bag_label)

	status_label = Label.new()
	status_label.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	status_label.add_theme_font_size_override("font_size", 12)
	_outline(status_label)
	box.add_child(status_label)


func _build_hotbar() -> void:
	hotbar_panel = PanelContainer.new()
	hotbar_panel.name = "FiveSlotHotbar"
	hotbar_panel.anchor_left = 0.5
	hotbar_panel.anchor_right = 0.5
	hotbar_panel.anchor_top = 1.0
	hotbar_panel.anchor_bottom = 1.0
	hotbar_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hotbar_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hotbar_panel.offset_left = -332
	hotbar_panel.offset_right = 332
	hotbar_panel.offset_top = -72
	hotbar_panel.offset_bottom = -8
	hotbar_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	hotbar_panel.add_theme_stylebox_override("panel", _bg(0.58))
	add_child(hotbar_panel)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 7)
	hotbar_panel.add_child(row)
	for i in 9:
		var slot := Button.new()
		slot.name = "HotbarSlot%d" % (i + 1)
		slot.custom_minimum_size = Vector2(64, 56)
		slot.focus_mode = Control.FOCUS_NONE
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		slot.add_theme_stylebox_override("normal", _hotbar_style(i == _selected_slot))
		slot.add_theme_stylebox_override("hover", _hotbar_style(true))
		slot.add_theme_stylebox_override("pressed", _hotbar_style(true))
		slot.add_theme_stylebox_override("disabled", _hotbar_style(false))
		slot.pressed.connect(_on_hotbar_slot_pressed.bind(i))
		row.add_child(slot)

		var icon := TextureRect.new()
		icon.name = "ItemIcon"
		icon.position = Vector2(17, 2)
		icon.size = Vector2(30, 28)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)

		var label := Label.new()
		label.position = Vector2(1, 31)
		label.size = Vector2(62, 22)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", 9)
		label.add_theme_color_override("font_color", Color(0.96, 0.95, 0.88))
		_outline(label)
		slot.add_child(label)
		hotbar_slots.append(slot)
		hotbar_slot_labels.append(label)
		hotbar_slot_icons.append(icon)


func _build_hud_toggle() -> void:
	hud_toggle_button = Button.new()
	hud_toggle_button.name = "HudVisibilityToggle"
	hud_toggle_button.text = "HUD ON"
	hud_toggle_button.anchor_left = 1.0
	hud_toggle_button.anchor_right = 1.0
	hud_toggle_button.offset_left = -260
	hud_toggle_button.offset_right = -190
	hud_toggle_button.offset_top = 16
	hud_toggle_button.offset_bottom = 48
	hud_toggle_button.focus_mode = Control.FOCUS_NONE
	hud_toggle_button.pressed.connect(toggle_hud_visibility)
	add_child(hud_toggle_button)



## Touch controls are built at runtime so the same scene works on desktop and Android.
func _build_mobile_controls() -> void:
	var mobile := OS.has_feature("android") or OS.has_feature("ios")
	if not mobile:
		return
	_joystick_base = Panel.new()
	_joystick_base.name = "VirtualJoystick"
	_joystick_base.anchor_top = 1.0
	_joystick_base.anchor_bottom = 1.0
	_joystick_base.offset_left = 24
	_joystick_base.offset_right = 164
	_joystick_base.offset_top = -174
	_joystick_base.offset_bottom = -34
	_joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joystick_base.add_theme_stylebox_override("panel", _touch_disc(Color(0.12, 0.18, 0.20, 0.62)))
	add_child(_joystick_base)
	_mobile_controls.append(_joystick_base)

	_joystick_knob = Panel.new()
	_joystick_knob.name = "VirtualJoystickKnob"
	_joystick_knob.position = Vector2(44, 44)
	_joystick_knob.size = Vector2(52, 52)
	_joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joystick_knob.add_theme_stylebox_override("panel", _touch_disc(Color(0.78, 0.84, 0.76, 0.82)))
	_joystick_base.add_child(_joystick_knob)

	_mobile_action_button = _make_touch_button("AÇÃO", Vector2(-104, -132), Vector2(86, 86))
	_mobile_action_button.name = "MobileAction"
	_mobile_action_button.pressed.connect(func() -> void: mobile_action_requested.emit())
	var jump := _make_touch_button("PULAR", Vector2(-205, -205), Vector2(78, 62))
	jump.name = "MobileJump"
	jump.button_down.connect(func() -> void: Input.action_press("jump"))
	jump.button_up.connect(func() -> void: Input.action_release("jump"))
	var crouch := _make_touch_button("AGACHAR", Vector2(-104, -225), Vector2(86, 62))
	crouch.name = "MobileCrouch"
	crouch.button_down.connect(func() -> void: Input.action_press("crouch"))
	crouch.button_up.connect(func() -> void: Input.action_release("crouch"))
	var sprint := _make_touch_button("CORRER", Vector2(-205, -132), Vector2(86, 62))
	sprint.name = "MobileSprint"
	sprint.button_down.connect(func() -> void: Input.action_press("sprint"))
	sprint.button_up.connect(func() -> void: Input.action_release("sprint"))
	var bag := _make_touch_button("MOCHILA", Vector2(-104, -304), Vector2(86, 54))
	bag.name = "MobileBackpack"
	bag.pressed.connect(toggle_backpack)
	_mobile_shift_lock_button = _make_touch_button("LOCK: OFF", Vector2(-205, -374), Vector2(86, 54))
	_mobile_shift_lock_button.name = "MobileShiftLock"
	_mobile_shift_lock_button.pressed.connect(func() -> void: mobile_shift_lock_requested.emit())
	for control in [jump, crouch, sprint, bag, _mobile_shift_lock_button]:
		_mobile_controls.append(control)


signal mobile_shift_lock_requested
var _mobile_shift_lock_button: Button


func _touch_disc(col: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = col
	style.set_corner_radius_all(70)
	style.set_border_width_all(2)
	style.border_color = Color(0.9, 0.94, 0.9, 0.55)
	return style


func _make_touch_button(caption: String, bottom_right: Vector2, button_size: Vector2) -> Button:
	var button := Button.new()
	button.text = caption
	button.anchor_left = 1.0
	button.anchor_right = 1.0
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = bottom_right.x
	button.offset_right = bottom_right.x + button_size.x
	button.offset_top = bottom_right.y
	button.offset_bottom = bottom_right.y + button_size.y
	button.custom_minimum_size = button_size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_stylebox_override("normal", _touch_disc(Color(0.08, 0.12, 0.14, 0.78)))
	button.add_theme_stylebox_override("pressed", _touch_disc(Color(0.35, 0.48, 0.32, 0.92)))
	add_child(button)
	return button


func _input(event: InputEvent) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0 or _joystick_base == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < viewport_size.x * 0.43 and event.position.y > viewport_size.y * 0.38 and _move_touch == -1:
				_move_touch = event.index
				_update_virtual_stick(event.position, viewport_size)
			elif event.position.x > viewport_size.x * 0.43 and event.position.x < viewport_size.x * 0.78 and event.position.y < viewport_size.y * 0.78 and _look_touch == -1:
				_look_touch = event.index
		else:
			if event.index == _move_touch:
				_move_touch = -1
				_mobile_move = Vector2.ZERO
				_joystick_knob.position = Vector2(44, 44)
				mobile_move_changed.emit(Vector2.ZERO)
			if event.index == _look_touch:
				_look_touch = -1
	elif event is InputEventScreenDrag:
		if event.index == _move_touch:
			_update_virtual_stick(event.position, viewport_size)
		elif event.index == _look_touch:
			mobile_look_delta.emit(event.relative)


func _update_virtual_stick(point: Vector2, viewport_size: Vector2) -> void:
	var center := Vector2(94.0, viewport_size.y - 104.0)
	var delta := point - center
	var radius := 58.0
	if delta.length() > radius:
		delta = delta.normalized() * radius
	_mobile_move = delta / radius
	_joystick_knob.position = Vector2(44, 44) + delta * (44.0 / radius)
	mobile_move_changed.emit(_mobile_move)


func set_mobile_shift_lock(enabled: bool) -> void:
	if is_instance_valid(_mobile_shift_lock_button):
		_mobile_shift_lock_button.text = "LOCK: ON" if enabled else "LOCK: OFF"


func set_mobile_action_label(item: String) -> void:
	if not is_instance_valid(_mobile_action_button):
		return
	match item:
		"axe": _mobile_action_button.text = "MACHADO"
		"pickaxe": _mobile_action_button.text = "PICARETA"
		"rod": _mobile_action_button.text = "SOCO"
		_: _mobile_action_button.text = "ATACAR"



func _hotbar_style(selected: bool) -> StyleBoxFlat:
	var style := _bg(0.72 if selected else 0.38)
	style.set_border_width_all(2 if selected else 1)
	style.border_color = Color(0.96, 0.76, 0.30, 0.95) if selected else Color(0.75, 0.79, 0.82, 0.55)
	style.set_corner_radius_all(7)
	return style


func _update_hotbar(items: Array, selected_item: String) -> void:
	_hotbar_items.clear()
	for item in items:
		if _hotbar_items.size() >= 9:
			break
		_hotbar_items.append(String(item))
	_selected_slot = _hotbar_items.find(selected_item)
	set_mobile_action_label(selected_item)
	for i in 9:
		var item := _hotbar_items[i] if i < _hotbar_items.size() else ""
		var display := Items.label(item) if item != "" else "Vazio"
		if item != "" and Items.TOOLS.has(item):
			display = String(Items.TOOLS[item].label)
		hotbar_slot_labels[i].text = "%d  %s" % [i + 1, display]
		var icon_path := _hotbar_icon_path(item)
		hotbar_slot_icons[i].texture = load(icon_path) as Texture2D if item != "" else null
		var style := _hotbar_style(i == _selected_slot)
		hotbar_slots[i].add_theme_stylebox_override("normal", style)
		hotbar_slots[i].add_theme_stylebox_override("hover", _hotbar_style(true))
		hotbar_slots[i].disabled = item == ""


func _hotbar_icon_path(item: String) -> String:
	var known := ["axe", "pickaxe", "hatchet", "knife", "spear", "bow", "rock", "bandage"]
	if known.has(item):
		return "res://assets/hud/icons/%s.svg" % item
	return "res://assets/hud/icons/resource.svg"


func _on_hotbar_slot_pressed(slot_index: int) -> void:
	if slot_index >= 0 and slot_index < _hotbar_items.size():
		hotbar_select_requested.emit(slot_index)


func _add_compact_bar(parent: Control, key: String, title: String, col: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var label := Label.new()
	label.text = title
	label.custom_minimum_size = Vector2(54, 0)
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color(0.96, 0.96, 0.92))
	_outline(label)
	row.add_child(label)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(118, 8)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.max_value = 100.0
	bar.value = 100.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.42)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	fg.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	row.add_child(bar)
	_bars[key] = [bar, fg, col]


func _add_bar(parent: Control, key: String, title: String, col: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)

	var l := Label.new()
	l.text = title
	l.custom_minimum_size = Vector2(58, 0)
	l.add_theme_color_override("font_color", Color(0.92, 0.92, 0.88))
	l.add_theme_font_size_override("font_size", 10)
	_outline(l)
	row.add_child(l)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(150, 7)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.max_value = 100.0
	bar.value = 100.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.35)
	bg.set_corner_radius_all(3)
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	fg.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	row.add_child(bar)
	_bars[key] = [bar, fg, col]



## Inventory overlay reads the player's live inventory; it never owns item state.
## Fortnite-inspired inventory: nine quick slots and a 9 x 4 item grid.
## The overlay is a view of PlayerController data; it does not own inventory state.
func _build_backpack() -> void:
	backpack_panel = PanelContainer.new()
	backpack_panel.name = "BackpackPanel"
	backpack_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	backpack_panel.offset_left = 14
	backpack_panel.offset_top = 14
	backpack_panel.offset_right = -14
	backpack_panel.offset_bottom = -14
	backpack_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style := _bg(0.94)
	panel_style.set_corner_radius_all(12)
	panel_style.set_border_width_all(3)
	panel_style.border_color = Color(0.48, 0.52, 0.57, 0.95)
	panel_style.content_margin_left = 14
	panel_style.content_margin_right = 14
	panel_style.content_margin_top = 12
	panel_style.content_margin_bottom = 12
	backpack_panel.add_theme_stylebox_override("panel", panel_style)
	backpack_panel.visible = false
	add_child(backpack_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	backpack_panel.add_child(box)

	backpack_quickbar = HBoxContainer.new()
	backpack_quickbar.alignment = BoxContainer.ALIGNMENT_CENTER
	backpack_quickbar.add_theme_constant_override("separation", 5)
	box.add_child(backpack_quickbar)
	for i in 9:
		var quick := Button.new()
		quick.name = "InventoryQuickSlot%d" % (i + 1)
		quick.custom_minimum_size = Vector2(58, 42)
		quick.focus_mode = Control.FOCUS_NONE
		quick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		quick.add_theme_stylebox_override("normal", _inventory_slot_style(false))
		quick.add_theme_font_size_override("font_size", 10)
		quick.text = "%d\n—" % (i + 1)
		backpack_quickbar.add_child(quick)
		var quick_label := Label.new()
		quick_label.text = ""
		backpack_quickbar_labels.append(quick_label)

	var title := Label.new()
	title.text = "INVENTÁRIO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color(0.96, 0.96, 0.98))
	_outline(title)
	box.add_child(title)

	backpack_grid = GridContainer.new()
	backpack_grid.name = "InventoryGrid"
	backpack_grid.columns = 9
	backpack_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	backpack_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	backpack_grid.add_theme_constant_override("h_separation", 6)
	backpack_grid.add_theme_constant_override("v_separation", 6)
	box.add_child(backpack_grid)
	for i in 36:
		var cell := Button.new()
		cell.name = "InventoryCell%d" % (i + 1)
		cell.custom_minimum_size = Vector2(0, 48)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.focus_mode = Control.FOCUS_NONE
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_theme_stylebox_override("normal", _inventory_slot_style(false))
		cell.add_theme_stylebox_override("hover", _inventory_slot_style(false))
		cell.add_theme_font_size_override("font_size", 10)
		cell.add_theme_color_override("font_color", Color(0.94, 0.95, 0.98))
		cell.text = ""
		backpack_grid.add_child(cell)
		backpack_slot_buttons.append(cell)

	backpack_label = Label.new()
	backpack_label.name = "BackpackContents"
	backpack_label.custom_minimum_size = Vector2(0, 20)
	backpack_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	backpack_label.add_theme_font_size_override("font_size", 10)
	backpack_label.add_theme_color_override("font_color", Color(0.76, 0.82, 0.88))
	box.add_child(backpack_label)

	var close_button := Button.new()
	close_button.text = "FECHAR  (I)"
	close_button.custom_minimum_size = Vector2(0, 36)
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(toggle_backpack)
	box.add_child(close_button)


func _inventory_slot_style(selected: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.22, 0.23, 0.25, 0.96)
	style.border_color = Color(0.48, 0.50, 0.53, 0.95)
	style.set_border_width_all(2 if selected else 1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 3
	style.content_margin_right = 3
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	return style


func _update_backpack(p: PlayerController) -> void:
	if not backpack_open:
		return
	var lines := ["RECURSOS E CONSUMÍVEIS"]
	var entries: Array[String] = []
	for key in Items.LABELS:
		var amount := int(p.inv.get(key, 0))
		if amount > 0:
			lines.append("%s  × %d" % [Items.label(key), amount])
			entries.append("%s\n×%d" % [Items.label(key), amount])
	lines.append("")
	lines.append("FERRAMENTAS")
	for key in Items.TOOLS:
		if p.tools.has(key):
			var durability := int(p.tools[key])
			var maximum := int(Items.TOOLS[key].uses)
			lines.append("%s  |  durabilidade: %d/%d" % [Items.label(key), durability, maximum])
			entries.append("%s\n%d/%d" % [Items.label(key), durability, maximum])
	if entries.is_empty():
		lines.append("Nenhum item carregado")
	for i in backpack_slot_buttons.size():
		var cell := backpack_slot_buttons[i]
		cell.text = entries[i] if i < entries.size() else ""
		cell.disabled = i >= entries.size()
		cell.add_theme_stylebox_override("normal", _inventory_slot_style(i < entries.size()))
	for i in 9:
		var quick := backpack_quickbar.get_child(i) as Button
		var item := _hotbar_items[i] if i < _hotbar_items.size() else ""
		quick.text = "%d\n%s" % [i + 1, Items.label(item) if item != "" else "—"]
		quick.disabled = item == ""
	if p.held != "":
		lines.append("")
		lines.append("Equipado: %s" % Items.label(p.held))
	backpack_label.text = "  •  ".join(lines)


func toggle_backpack() -> void:
	backpack_open = not backpack_open
	backpack_panel.visible = backpack_open
	if backpack_open:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _update_backpack(p: PlayerController) -> void:
	if not backpack_open:
		return
	var lines := ["RECURSOS E CONSUMÍVEIS"]
	var found := false
	for key in Items.LABELS:
		var amount := int(p.inv.get(key, 0))
		if amount > 0:
			lines.append("• %s  × %d" % [Items.label(key), amount])
			found = true
	if not found:
		lines.append("Nenhum recurso carregado")
	lines.append("")
	lines.append("FERRAMENTAS")
	var tool_found := false
	for key in Items.TOOLS:
		if p.tools.has(key):
			lines.append("• %s  |  durabilidade: %d/%d" % [
				Items.label(key), int(p.tools[key]), int(Items.TOOLS[key].uses)])
			tool_found = true
	if not tool_found:
		lines.append("Nenhuma ferramenta")
	lines.append("")
	lines.append("Equipado: %s" % Items.label(p.held))
	backpack_label.text = "\n".join(lines)


func _build_game_over() -> void:
	game_over = PanelContainer.new()
	var sb := _bg()
	sb.bg_color = Color(0.04, 0.03, 0.03, 0.75)
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 28
	sb.content_margin_bottom = 28
	game_over.add_theme_stylebox_override("panel", sb)
	game_over.set_anchors_preset(Control.PRESET_CENTER)
	game_over.grow_horizontal = Control.GROW_DIRECTION_BOTH
	game_over.grow_vertical = Control.GROW_DIRECTION_BOTH
	game_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game_over.visible = false
	add_child(game_over)

	game_over_label = Label.new()
	game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_label.add_theme_color_override("font_color", Color(0.96, 0.92, 0.86))
	game_over_label.add_theme_font_size_override("font_size", 20)
	game_over.add_child(game_over_label)


## Dark red edges that are clear in the middle.
func _vignette_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
void fragment() {
	vec2 d = UV - vec2(0.5);
	float edge = smoothstep(0.25, 0.75, length(d) * 1.35);
	COLOR = vec4(COLOR.rgb, COLOR.a * edge);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _bg(alpha := 0.14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, alpha)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


# --- API ----------------------------------------------------------------------

func set_mode(survival: bool) -> void:
	_survival = survival
	help_label.text = SURVIVAL_HELP if survival else SANDBOX_HELP
	_apply_hud_mode()
	if not survival:
		prompt_label.text = ""
		warning_label.visible = false


## H cycles: compact -> controls -> HUD hidden -> compact.
func toggle_help() -> void:
	hud_mode = (hud_mode + 1) % 3
	_apply_hud_mode()


## Persistent touch control: hides the HUD but remains available to restore it.
func toggle_hud_visibility() -> void:
	hud_mode = 0 if hud_mode == 2 else 2
	_apply_hud_mode()


func _apply_hud_mode() -> void:
	var hud_visible := hud_mode != 2
	help_panel.visible = hud_mode == 1
	hint_label.visible = hud_mode == 0
	stats_panel.visible = hud_visible
	vitals_panel.visible = hud_visible and _survival
	combat_vitals_panel.visible = hud_visible and _survival
	hotbar_panel.visible = hud_visible and _survival
	crosshair.visible = hud_visible
	prompt_label.visible = hud_visible and prompt_label.text != ""
	warning_label.visible = hud_visible and warning_label.text != ""
	side_panel.visible = hud_visible and side_label.text != ""
	compass_label.visible = hud_visible and compass_label.text != ""
	net_label.visible = hud_visible and net_label.text != ""
	toast_label.visible = hud_visible
	hud_toggle_button.visible = true
	hud_toggle_button.text = "HUD ON" if hud_visible else "HUD OFF"
	for control in _mobile_controls:
		control.visible = hud_visible
	if not hud_visible:
		backpack_open = false
		backpack_panel.visible = false


func toast(text: String) -> void:
	toast_label.text = text
	toast_label.visible = hud_mode != 2
	toast_label.modulate.a = 1.0
	_toast_t = 3.5


func set_stats(lines: String) -> void:
	stats_label.text = lines
	stats_panel.visible = hud_mode != 2 and lines != ""


func set_prompt(text: String) -> void:
	prompt_label.text = text
	prompt_label.visible = hud_mode != 2 and text != ""


func set_warning(text: String) -> void:
	warning_label.text = text
	warning_label.visible = hud_mode != 2 and text != ""


func flash_hurt(amount: float) -> void:
	_hurt = minf(_hurt + amount / 45.0, 1.0)


func set_vitals(p: PlayerController) -> void:
	_set_bar("health", p.health, p.health < 30.0)
	_set_bar("stamina", p.stamina, p.exhausted)
	_set_bar("hunger", p.hunger, p.hunger < 20.0)

	var inv_text := "Rocks %d   Branches %d   Logs %d   Planks %d" % [
		p.inv.rock, p.inv.branch, p.inv.log, p.inv.plank]
	var extras := []
	if int(p.inv.bandage) > 0:
		extras.append("Bandages %d" % p.inv.bandage)
	if int(p.inv.arrow) > 0:
		extras.append("Arrows %d" % p.inv.arrow)
	if not extras.is_empty():
		inv_text += "\n" + "   ".join(extras)
	inv_label.text = inv_text
	var slots := []
	var bar := p.hotbar()
	for i in bar.size():
		var item: String = bar[i]
		var name := item
		if p.tools.has(item):
			name = "%s (%d)" % [item, p.tools[item]]
		slots.append(("[%d %s]" if item == p.held else " %d %s ") % [i + 1, name])
	hotbar_label.text = " ".join(slots)
	_update_hotbar(bar, p.held)
	_update_backpack(p)

	var food := []
	for k in Items.FOOD:
		var n := int(p.inv[k])
		if n > 0:
			food.append(Items.count_label(k, n))
	bag_label.text = "Food: none" if food.is_empty() else "Food: %s   (Q)" % ", ".join(food)

	var status := []
	if p.swimming:
		status.append("swimming")
	if p.crouching:
		status.append("sneaking")
	if p.exhausted:
		status.append("exhausted")
	if p.hunger <= 0.0:
		status.append("starving")
	if p.bleeding > 0.0:
		status.append("BLEEDING (Z)")
	if p.sick > 0.0:
		status.append("food poisoning")
	if p.swimming and p.stamina <= 0.0:
		status.append("DROWNING")
	elif p.sheltered:
		status.append("sheltered")
	status_label.text = "  ".join(status)

	# A low, steady red pulse when badly hurt.
	if p.alive and p.health < 30.0:
		_hurt = maxf(_hurt, 0.25 + sin(Time.get_ticks_msec() * 0.006) * 0.12)


func _set_bar(key: String, value: float, alarm: bool) -> void:
	var entry: Array = _bars[key]
	var bar: ProgressBar = entry[0]
	var fg: StyleBoxFlat = entry[1]
	var col: Color = entry[2]
	bar.value = value
	if alarm and fmod(Time.get_ticks_msec() * 0.001, 0.8) < 0.4:
		fg.bg_color = col.lightened(0.45)
	else:
		fg.bg_color = col


## The crafting list or build palette, pinned to the right edge.
func set_side_panel(text: String) -> void:
	side_label.text = text
	side_panel.visible = hud_mode != 2 and text != ""


func set_net(text: String) -> void:
	net_label.text = text
	net_label.visible = hud_mode != 2


func set_compass(text: String) -> void:
	compass_label.text = text
	compass_label.visible = hud_mode != 2


## Fade to black and back, for sleeping.
func fade_sleep() -> void:
	var tw := create_tween()
	fade.color.a = 1.0
	tw.tween_interval(0.6)
	tw.tween_property(fade, "color:a", 0.0, 1.4)


func show_game_over(text: String) -> void:
	game_over_label.text = text
	game_over.visible = true
	prompt_label.text = ""
	warning_label.visible = false


func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		toast_label.modulate.a = clampf(_toast_t, 0.0, 1.0)

	_hurt = maxf(_hurt - delta * 0.9, 0.0)
	vignette.color.a = _hurt * 0.85

	if warning_label.visible:
		_warn_t += delta
		warning_label.modulate.a = 0.65 + sin(_warn_t * 7.0) * 0.35
