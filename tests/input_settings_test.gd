extends SceneTree

const InputSettings = preload("res://scripts/input_settings.gd")


func _initialize() -> void:
	InputSettings.reset_defaults()
	InputSettings.ensure_actions()
	_check(InputMap.has_action("move_forward"), "move_forward action exists")
	_check(InputMap.action_get_events("move_forward").size() == 1, "default movement binding exists")
	_check(InputSettings.remap("move_forward", _key_event(KEY_I)), "valid remap accepted")
	_check(InputMap.action_get_events("move_forward")[0].physical_keycode == KEY_I, "remap applied to InputMap")
	_check(not InputSettings.remap("move_back", _key_event(KEY_I)), "duplicate binding rejected")
	_check(not InputSettings.remap("jump", _key_event(KEY_ESCAPE)), "reserved escape key rejected")
	InputSettings.reset_defaults()
	_check(InputMap.action_get_events("move_forward")[0].physical_keycode == KEY_W, "defaults restored")
	print("PASS: input settings actions, remapping, conflicts and reset")
	quit(0)


func _key_event(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	return event


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		push_error("FAIL: " + description)
