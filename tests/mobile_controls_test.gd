extends SceneTree

const ForestHUD = preload("res://scripts/forest_hud.gd")
const PlayerController = preload("res://scripts/player_controller.gd")
const InputSettings = preload("res://scripts/input_settings.gd")


func _initialize() -> void:
	InputSettings.ensure_actions()
	var hud := ForestHUD.new()
	root.add_child(hud)
	await process_frame
	_check(hud.has_signal("mobile_move_changed"), "HUD exposes virtual movement input")
	_check(hud.has_signal("mobile_look_delta"), "HUD exposes touch camera input")
	_check(hud.has_signal("mobile_action_requested"), "HUD exposes one contextual action")
	_check(hud.has_signal("mobile_camera_requested"), "HUD exposes touch camera mode switch")
	var player := PlayerController.new()
	root.add_child(player)
	await process_frame
	player.set_mobile_move(Vector2(0.7, -0.7))
	_check(player._wish_dir().length() > 0.9, "virtual joystick drives player movement")
	player.set_mobile_move(Vector2.ZERO)
	var before := player.rotation.y
	player.apply_mobile_look(Vector2(30, 0))
	_check(not is_equal_approx(before, player.rotation.y), "touch drag rotates player camera rig")
	_check(InputSettings.mobile_look_sensitivity() >= 0.0015, "mobile camera sensitivity has a persisted default")
	print("PASS: mobile joystick, touch look, action and camera controls")
	quit(0)


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		push_error("FAIL: " + description)
		quit(1)
