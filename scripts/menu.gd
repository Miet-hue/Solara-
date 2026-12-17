extends Control

const InputSettings = preload("res://scripts/input_settings.gd")

## Start screen: single player, host a game, or join one by address.

var _name: LineEdit
var _addr: LineEdit
var _status: Label
var _controls_panel: PanelContainer
var _waiting_action := ""
var _control_buttons: Dictionary = {}
var _character_buttons: Dictionary = {}


func _ready() -> void:
	Session.load_settings()
	InputSettings.ensure_actions()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.texture = load("res://assets/branding/solara_menu.svg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var viewport_size := get_viewport_rect().size
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(minf(760.0, viewport_size.x - 36.0), minf(840.0, viewport_size.y - 32.0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	center.add_child(scroll)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(minf(700.0, viewport_size.x - 64.0), 0.0)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.025, 0.075, 0.09, 0.91)
	card_style.border_color = Color(0.62, 0.78, 0.58, 0.75)
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(22)
	card_style.content_margin_left = 30
	card_style.content_margin_right = 30
	card_style.content_margin_top = 26
	card_style.content_margin_bottom = 26
	card.add_theme_stylebox_override("panel", card_style)
	scroll.add_child(card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	card.add_child(box)

	var title := Label.new()
	title.text = "SOLARA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 68)
	title.add_theme_color_override("font_color", Color(0.94, 0.88, 0.66))
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.7))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 3)
	box.add_child(title)

	var subtitle := _caption("SOBREVIVA • EXPLORE • CONSTRUA")
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)
	box.add_child(_spacer(6))
	box.add_child(_caption("Escolha seu personagem"))
	var character_row := HBoxContainer.new()
	character_row.add_theme_constant_override("separation", 10)
	box.add_child(character_row)
	var levy_button := _button("LEVY\\nMasculino", _select_levy)
	levy_button.name = "CharacterLevy"
	levy_button.toggle_mode = true
	levy_button.custom_minimum_size = Vector2(0, 96)
	levy_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	character_row.add_child(levy_button)
	var isis_button := _button("ISIS\\nFeminino", _select_isis)
	isis_button.name = "CharacterIsis"
	isis_button.toggle_mode = true
	isis_button.custom_minimum_size = Vector2(0, 64)
	isis_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	character_row.add_child(isis_button)
	_character_buttons = {"levy": levy_button, "isis": isis_button}
	_refresh_character_selection()

	box.add_child(_spacer(6))
	box.add_child(_caption("SEU NOME"))
	_name = LineEdit.new()
	_name.text = Session.player_name
	_name.max_length = 20
	_name.custom_minimum_size.y = 56
	_name.add_theme_font_size_override("font_size", 22)
	box.add_child(_name)

	box.add_child(_spacer(6))
	box.add_child(_button("CONFIGURAÇÕES E CONTROLES", _open_controls))
	box.add_child(_button("JOGAR SOZINHO", _on_single))
	box.add_child(_button("CRIAR MUNDO / HOST", _on_host))

	box.add_child(_spacer(6))
	box.add_child(_caption("ENTRAR NO MUNDO DE UM AMIGO  •  ENDEREÇO DO HOST"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	_addr = LineEdit.new()
	_addr.text = Session.address if Session.port == Session.DEFAULT_PORT else "%s:%d" % [Session.address, Session.port]
	_addr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_addr.custom_minimum_size.y = 56
	_addr.add_theme_font_size_override("font_size", 20)
	row.add_child(_addr)
	var join := _button("Join", _on_join)
	join.custom_minimum_size = Vector2(130, 56)
	row.add_child(join)

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_color_override("font_color", Color(1.0, 0.75, 0.5))
	box.add_child(_status)

	box.add_child(_spacer(8))
	box.add_child(_button("SAIR", func() -> void: get_tree().quit()))

	_build_controls_panel()

	if Session.menu_message != "":
		_status.text = Session.menu_message
		Session.menu_message = ""
	else:
		_quick_start.call_deferred()


## Command-line shortcuts, e.g.  ForestWorld.exe -- --host --name=Marc
## or  --join=203.0.113.5  or  --single
func _quick_start() -> void:
	var mode := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--name="):
			_name.text = arg.substr(7)
		elif arg == "--single":
			mode = "single"
		elif arg == "--host":
			mode = "host"
		elif arg.begins_with("--join="):
			_addr.text = arg.substr(7)
			mode = "join"
	match mode:
		"single": _on_single()
		"host": _on_host()
		"join": _on_join()


func _caption(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color(0.75, 0.80, 0.72))
	return l


func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _button(t: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 62)
	b.add_theme_font_size_override("font_size", 22)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.10, 0.25, 0.25, 0.96)
	normal.border_color = Color(0.57, 0.72, 0.54, 0.9)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(12)
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.17, 0.39, 0.34, 1.0)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.28, 0.38, 0.25, 1.0)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_color_override("font_color", Color(0.96, 0.94, 0.83))
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.92))
	b.pressed.connect(cb)
	return b


func _select_levy() -> void:
	_select_character("levy")


func _select_isis() -> void:
	_select_character("isis")


func _select_character(id: String) -> void:
	Session.character_id = Session.normalize_character(id)
	_refresh_character_selection()


func _refresh_character_selection() -> void:
	for id in _character_buttons:
		var button: Button = _character_buttons[id]
		button.button_pressed = id == Session.character_id
		button.text = ("✓ " if button.button_pressed else "") + ("LEVY\\nMasculino" if id == "levy" else "ISIS\\nFeminino")


func _take_name() -> void:
	var n := _name.text.strip_edges()
	Session.player_name = n if n != "" else "Survivor"


func _start(mode: String) -> void:
	_take_name()
	Session.mode = mode
	Session.save_settings()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_single() -> void:
	_start("single")


func _on_host() -> void:
	Session.port = Session.DEFAULT_PORT
	_start("host")


func _on_join() -> void:
	var t := _addr.text.strip_edges()
	if t == "":
		_status.text = "Type your friend's address first."
		return
	var host := t
	var port := Session.DEFAULT_PORT
	var colon := t.rfind(":")
	if colon > 0 and t.count(":") == 1:
		host = t.substr(0, colon)
		port = int(t.substr(colon + 1))
	Session.address = host
	Session.port = port if port > 0 else Session.DEFAULT_PORT
	_start("client")



func _build_controls_panel() -> void:
	_controls_panel = PanelContainer.new()
	_controls_panel.set_anchors_preset(Control.PRESET_CENTER)
	_controls_panel.set_anchors_preset(Control.PRESET_CENTER)
	_controls_panel.offset_left = -minf(230.0, get_viewport_rect().size.x * 0.44)
	_controls_panel.offset_right = minf(230.0, get_viewport_rect().size.x * 0.44)
	_controls_panel.offset_top = -minf(260.0, get_viewport_rect().size.y * 0.44)
	_controls_panel.offset_bottom = minf(260.0, get_viewport_rect().size.y * 0.44)
	_controls_panel.custom_minimum_size = Vector2(0, 0)
	_controls_panel.visible = false
	add_child(_controls_panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	_controls_panel.add_child(outer)
	var heading := Label.new()
	heading.text = "CONFIGURAÇÕES — ajuste pelo toque ou teclado"
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outer.add_child(heading)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	for action in InputSettings.ACTIONS:
		var row := HBoxContainer.new()
		rows.add_child(row)
		var label := Label.new()
		label.text = str(InputSettings.ACTIONS[action]["label"])
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var button := Button.new()
		button.custom_minimum_size = Vector2(150, 36)
		button.text = InputSettings.binding_label(action)
		button.pressed.connect(_begin_rebind.bind(action))
		row.add_child(button)
		_control_buttons[action] = button

	var sensitivity_label := _caption("Sensibilidade da câmera (celular)")
	outer.add_child(sensitivity_label)
	var sensitivity := HSlider.new()
	sensitivity.min_value = 0.0015
	sensitivity.max_value = 0.009
	sensitivity.step = 0.0005
	sensitivity.value = InputSettings.mobile_look_sensitivity()
	sensitivity.value_changed.connect(func(value: float) -> void: InputSettings.set_mobile_look_sensitivity(value))
	outer.add_child(sensitivity)
	outer.add_child(_button("Restaurar teclas padrão", _reset_controls))
	outer.add_child(_button("Voltar ao menu", _close_controls))


func _open_controls() -> void:
	_refresh_control_labels()
	_controls_panel.visible = true


func _close_controls() -> void:
	_waiting_action = ""
	_controls_panel.visible = false


func _begin_rebind(action: String) -> void:
	_waiting_action = action
	_control_buttons[action].text = "Pressione uma tecla..."


func _input(event: InputEvent) -> void:
	if _waiting_action == "":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_waiting_action = ""
			_refresh_control_labels()
			get_viewport().set_input_as_handled()
			return
		if InputSettings.remap(_waiting_action, event):
			_waiting_action = ""
			_refresh_control_labels()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		if InputSettings.remap(_waiting_action, event):
			_waiting_action = ""
			_refresh_control_labels()
		get_viewport().set_input_as_handled()


func _refresh_control_labels() -> void:
	for action in _control_buttons:
		_control_buttons[action].text = InputSettings.binding_label(action)


func _reset_controls() -> void:
	InputSettings.reset_defaults()
	_waiting_action = ""
	_refresh_control_labels()
