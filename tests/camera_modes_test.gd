extends SceneTree

## MIT: verifies that SOLARA stays third-person and tools remain attached to the world rig.

func _initialize() -> void:
	var player := PlayerController.new()
	root.add_child(player)
	await process_frame
	assert(player.character_visual.visible)
	assert(is_equal_approx(player.spring_arm.spring_length, 5.2))
	assert(is_equal_approx(player.spring_arm.rotation.y, 0.0))
	assert(player.hand == null, "First-person hand must not be created")

	var f3 := InputEventKey.new()
	f3.keycode = KEY_F3
	f3.pressed = true
	player._unhandled_input(f3)
	assert(player.character_visual.visible)
	assert(is_equal_approx(player.spring_arm.spring_length, 5.2))
	assert(is_equal_approx(player.camera.fov, 72.0))

	player.setup_rod(null)
	assert(player.world_hand != null)
	assert(player.world_hand.get_parent() == player.character_visual.get_tool_mount())
	assert(not player.world_hand._first_person)
	assert(player.rod != null)
	assert(player.rod._pivot.top_level)

	player.set_character("isis")
	assert(player.character_id == "isis")
	assert(player.world_hand.get_parent() == player.character_visual.get_tool_mount())
	assert(player.character_visual.visible)
	print("  PASS  third-person-only camera, no F3 camera switch, world-mounted tools and fishing rod")
	quit(0)
