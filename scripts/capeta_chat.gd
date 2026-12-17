class_name CapetaChat
extends CanvasLayer

## Lightweight in-game chat shell for CAPETA. The game supplies real diagnostics;
## a remote generative provider can be connected later without changing this UI.
signal message_submitted(message: String)

const MAX_MESSAGES := 80

var _toggle_button: Button
var _panel: PanelContainer
var _messages: VBoxContainer
var _scroll: ScrollContainer
var _input_line: LineEdit
var _send_button: Button
var _message_count := 0


func _ready() -> void:
	layer = 80
	_build_toggle()
	_build_panel()
	_add_message("CAPETA", "Fala! Sou o CAPETA. Posso consultar o estado do jogo e executar auditorias. Digite /ajuda para ver os comandos.")
	_panel.visible = false


func _build_toggle() -> void:
	_toggle_button = Button.new()
	_toggle_button.name = "CapetaChatToggle"
	_toggle_button.text = "CAPETA  CHAT"
	_toggle_button.tooltip_text = "Abrir conversa com CAPETA (F6)"
	_toggle_button.anchor_left = 1.0
	_toggle_button.anchor_right = 1.0
	_toggle_button.offset_left = -164.0
	_toggle_button.offset_right = -16.0
	_toggle_button.offset_top = 58.0
	_toggle_button.offset_bottom = 98.0
	_toggle_button.focus_mode = Control.FOCUS_NONE
	_toggle_button.add_theme_font_size_override("font_size", 15)
	_toggle_button.pressed.connect(toggle_chat)
	add_child(_toggle_button)


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.name = "CapetaChatPanel"
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 0.0
	_panel.anchor_bottom = 0.0
	var viewport_width := get_viewport().get_visible_rect().size.x
	_panel.offset_left = -minf(390.0, maxf(300.0, viewport_width - 24.0))
	_panel.offset_right = -12.0
	_panel.offset_top = 108.0
	_panel.offset_bottom = 520.0
	_panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_panel.add_child(column)

	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "CAPETA  /  CHAT"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color", Color(1.0, 0.76, 0.40))
	title.add_theme_font_size_override("font_size", 17)
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "X"
	close_button.custom_minimum_size = Vector2(42, 34)
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(toggle_chat)
	header.add_child(close_button)

	var subtitle := Label.new()
	subtitle.text = "Português brasileiro • diagnóstico do jogo"
	subtitle.add_theme_font_size_override("font_size", 11)
	subtitle.add_theme_color_override("font_color", Color(0.70, 0.80, 0.73))
	column.add_child(subtitle)

	_scroll = ScrollContainer.new()
	_scroll.name = "ChatHistoryScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)

	_messages = VBoxContainer.new()
	_messages.name = "ChatMessages"
	_messages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_messages.add_theme_constant_override("separation", 7)
	_scroll.add_child(_messages)

	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 6)
	column.add_child(input_row)
	_input_line = LineEdit.new()
	_input_line.name = "ChatInput"
	_input_line.placeholder_text = "Mensagem para o CAPETA..."
	_input_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input_line.custom_minimum_size.y = 44
	_input_line.max_length = 500
	_input_line.text_submitted.connect(_on_text_submitted)
	input_row.add_child(_input_line)

	_send_button = Button.new()
	_send_button.name = "ChatSend"
	_send_button.text = "ENVIAR"
	_send_button.custom_minimum_size = Vector2(84, 44)
	_send_button.focus_mode = Control.FOCUS_NONE
	_send_button.pressed.connect(_submit)
	input_row.add_child(_send_button)


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.045, 0.04, 0.97)
	style.border_color = Color(0.78, 0.48, 0.20, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style


func toggle_chat() -> void:
	_panel.visible = not _panel.visible
	if _panel.visible:
		_input_line.grab_focus()
		_scroll_to_bottom()


func _on_text_submitted(_text: String) -> void:
	_submit()


func _submit() -> void:
	var message := _input_line.text.strip_edges()
	if message.is_empty():
		return
	_add_message("VOCÊ", message)
	_input_line.clear()
	message_submitted.emit(message)
	_input_line.grab_focus()


func receive_message(sender: String, message: String) -> void:
	_add_message(sender, message)


func _add_message(sender: String, message: String) -> void:
	if not is_instance_valid(_messages):
		return
	var bubble := PanelContainer.new()
	bubble.name = "ChatMessage_%d" % _message_count
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.16, 0.13, 0.96) if sender == "CAPETA" else Color(0.10, 0.13, 0.19, 0.96)
	style.set_corner_radius_all(7)
	style.content_margin_left = 9
	style.content_margin_right = 9
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	bubble.add_theme_stylebox_override("panel", style)
	_messages.add_child(bubble)

	var text_column := VBoxContainer.new()
	text_column.add_theme_constant_override("separation", 3)
	bubble.add_child(text_column)
	var sender_label := Label.new()
	sender_label.text = sender
	sender_label.add_theme_font_size_override("font_size", 11)
	sender_label.add_theme_color_override("font_color", Color(1.0, 0.76, 0.40) if sender == "CAPETA" else Color(0.55, 0.78, 1.0))
	text_column.add_child(sender_label)
	var body := Label.new()
	body.text = message
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("font_size", 13)
	body.add_theme_color_override("font_color", Color(0.94, 0.95, 0.90))
	text_column.add_child(body)

	_message_count += 1
	while _messages.get_child_count() > MAX_MESSAGES:
		_messages.get_child(0).queue_free()
	_scroll_to_bottom()


func _scroll_to_bottom() -> void:
	if not is_instance_valid(_scroll):
		return
	_scroll.call_deferred("set", "scroll_vertical", 1000000)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F6:
		toggle_chat()
		get_viewport().set_input_as_handled()
