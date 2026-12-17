extends RefCounted
## Persistent keyboard and mouse bindings shared by the menu and gameplay.

const SETTINGS_PATH := "user://solara_controls.cfg"
const ACTIONS := {
	"move_forward": {"label": "Mover para frente", "key": KEY_W},
	"move_back": {"label": "Mover para trás", "key": KEY_S},
	"move_left": {"label": "Mover para esquerda", "key": KEY_A},
	"move_right": {"label": "Mover para direita", "key": KEY_D},
	"jump": {"label": "Pular", "key": KEY_SPACE},
	"sprint": {"label": "Correr", "key": KEY_SHIFT},
	"crouch": {"label": "Agachar", "key": KEY_C},
	"fly_toggle": {"label": "Alternar voo (sandbox)", "key": KEY_F},
	"fly_up": {"label": "Subir em voo", "key": KEY_SPACE},
	"fly_down": {"label": "Descer em voo", "key": KEY_CTRL},
	"eat": {"label": "Comer", "key": KEY_Q},
	"drink": {"label": "Beber", "key": KEY_X},
	"bandage": {"label": "Usar bandagem", "key": KEY_Z},
	"hotbar_1": {"label": "Atalho da hotbar 1", "key": KEY_1},
	"hotbar_2": {"label": "Atalho da hotbar 2", "key": KEY_2},
	"hotbar_3": {"label": "Atalho da hotbar 3", "key": KEY_3},
	"hotbar_4": {"label": "Atalho da hotbar 4", "key": KEY_4},
	"hotbar_5": {"label": "Atalho da hotbar 5", "key": KEY_5}
}

static var _initialized := false

static func mobile_look_sensitivity() -> float:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		return clampf(float(config.get_value("mobile", "look_sensitivity", 0.004)), 0.0015, 0.009)
	return 0.004


static func set_mobile_look_sensitivity(value: float) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("mobile", "look_sensitivity", clampf(value, 0.0015, 0.009))
	config.save(SETTINGS_PATH)


static func ensure_actions() -> void:
	if _initialized:
		return
	var config := ConfigFile.new()
	var has_config := config.load(SETTINGS_PATH) == OK
	for action in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var binding: Variant = null
		if has_config and config.has_section_key("bindings", action):
			binding = config.get_value("bindings", action)
		if binding is Dictionary and binding.get("type", "") == "mouse":
			var mouse := InputEventMouseButton.new()
			mouse.button_index = int(binding.get("code", MOUSE_BUTTON_LEFT))
			InputMap.action_add_event(action, mouse)
		elif binding is Dictionary and binding.get("type", "") == "key":
			var key := InputEventKey.new()
			key.physical_keycode = int(binding.get("code", ACTIONS[action]["key"]))
			InputMap.action_add_event(action, key)
		else:
			_add_default(action)
	_initialized = true


static func _add_default(action: String) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = int(ACTIONS[action]["key"])
	InputMap.action_add_event(action, key)


static func save_bindings() -> void:
	var config := ConfigFile.new()
	for action in ACTIONS:
		var events := InputMap.action_get_events(action)
		if events.is_empty():
			continue
		var event: InputEvent = events[0]
		if event is InputEventKey:
			var code := int(event.physical_keycode)
			if code == 0:
				code = int(event.keycode)
			config.set_value("bindings", action, {"type": "key", "code": code})
		elif event is InputEventMouseButton:
			config.set_value("bindings", action, {"type": "mouse", "code": int(event.button_index)})
	config.save(SETTINGS_PATH)


static func remap(action: String, event: InputEvent) -> bool:
	ensure_actions()
	if not ACTIONS.has(action):
		return false
	var replacement: InputEvent
	var signature := ""
	if event is InputEventKey:
		var code := int(event.physical_keycode)
		if code == 0:
			code = int(event.keycode)
		if code == 0 or code == KEY_ESCAPE or code == KEY_F8 or code == KEY_F9 or code == KEY_F10:
			return false
		signature = "key:%d" % code
		var key := InputEventKey.new()
		key.physical_keycode = code
		replacement = key
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		signature = "mouse:%d" % int(event.button_index)
		var mouse := InputEventMouseButton.new()
		mouse.button_index = event.button_index
		replacement = mouse
	else:
		return false

	for other_action in ACTIONS:
		if other_action == action:
			continue
		for existing in InputMap.action_get_events(other_action):
			if _signature(existing) == signature:
				return false

	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, replacement)
	save_bindings()
	return true


static func _signature(event: InputEvent) -> String:
	if event is InputEventKey:
		var code := int(event.physical_keycode)
		if code == 0:
			code = int(event.keycode)
		return "key:%d" % code
	if event is InputEventMouseButton:
		return "mouse:%d" % int(event.button_index)
	return ""


static func reset_defaults() -> void:
	_initialized = false
	for action in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		_add_default(action)
	var absolute_path := ProjectSettings.globalize_path(SETTINGS_PATH)
	if FileAccess.file_exists(absolute_path):
		DirAccess.remove_absolute(absolute_path)
	_initialized = true


static func binding_label(action: String) -> String:
	ensure_actions()
	if not ACTIONS.has(action):
		return "?"
	var events := InputMap.action_get_events(action)
	return events[0].as_text().replace("(Physical)", "").strip_edges() if not events.is_empty() else "Sem tecla"
