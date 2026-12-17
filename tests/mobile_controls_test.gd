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
	_check(not hud.has_signal("mobile_camera_requested"), "third-person camera mode cannot be switched on touch")
	var player := PlayerController.new()
	root.add_child(player)
	await process_frame
	_check(not player.shift_lock_enabled, "shift lock starts disabled so movement does not rotate with camera")
	var camera_yaw_before := player.camera_yaw
	player.apply_mobile_look(Vector2(25, 0))
	_check(not is_equal_approx(camera_yaw_before, player.camera_yaw), "unlocked camera turns independently of character body")
	var enabled := player.toggle_shift_lock()
	_check(enabled and is_equal_approx(player.camera_yaw, 0.0), "shift lock can be enabled and transfers camera yaw to body")
	_check(not player.toggle_shift_lock(), "shift lock can be disabled again")
	player.set_mobile_move(Vector2(0.7, -0.7))
	_check(player._wish_dir().length() > 0.9, "virtual joystick drives player movement")
	player.set_mobile_move(Vector2.ZERO)
	var body_yaw_before := player.rotation.y
	var head_yaw_before := player.head.rotation.y
	player.apply_mobile_look(Vector2(30, 0))
	_check(not is_equal_approx(head_yaw_before, player.head.rotation.y), "unlocked touch drag rotates camera rig")
	_check(is_equal_approx(body_yaw_before, player.rotation.y), "unlocked camera drag does not rotate player body")
	_check(InputSettings.mobile_look_sensitivity() >= 0.0015, "mobile camera sensitivity has a persisted default")
	print("PASS: mobile joystick, touch look, action and camera controls")
	quit(0)


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		push_error("FAIL: " + description)
		quit(1)
