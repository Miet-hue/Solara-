extends SceneTree

const CapetaChat = preload("res://scripts/capeta_chat.gd")

var submitted := ""


func _initialize() -> void:
	var chat := CapetaChat.new()
	root.add_child(chat)
	await process_frame
	_check(chat.has_signal("message_submitted"), "chat exposes a message submission signal")
	_check(chat.get_node_or_null("CapetaChatToggle") != null, "CAPETA chat has an in-game toggle button")
	_check(chat.get_node_or_null("CapetaChatPanel") != null, "chat panel is created")
	_check(chat._messages.get_child_count() == 1, "chat starts with a CAPETA welcome message")
	chat.message_submitted.connect(_capture_message)
	chat._input_line.text = "/status"
	chat._submit()
	_check(submitted == "/status", "chat sends typed commands through its signal")
	_check(chat._input_line.text.is_empty(), "message input clears after sending")
	_check(chat._messages.get_child_count() == 2, "sent message is appended to history")
	chat.receive_message("CAPETA", "Teste de resposta.")
	_check(chat._messages.get_child_count() == 3, "CAPETA responses are appended to history")
	chat.toggle_chat()
	_check(chat._panel.visible, "chat panel can be opened")
	chat.toggle_chat()
	_check(not chat._panel.visible, "chat panel can be closed")
	print("PASS: CAPETA chat UI, history, submission and toggle")
	quit(0)


func _capture_message(message: String) -> void:
	submitted = message


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		push_error("FAIL: " + description)
		quit(1)
