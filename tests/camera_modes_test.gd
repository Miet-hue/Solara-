extends SceneTree

## CAPETA: verifies F3 camera modes, first-person arms and fishing-rod mount.

func _initialize() -> void:
	var player := PlayerController.new()
	root.add_child(player)
	await process_frame
	assert(player.camera_mode == PlayerController.CAMERA_THIRD)
	assert(player.character_visual.visible)
	player.cycle_camera_mode()
	assert(player.camera_mode == PlayerController.CAMERA_FIRST)
	assert(not player.character_visual.visible)
	_check_body_meshes_hidden(player.character_visual, true)
	assert(is_equal_approx(player.spring_arm.spring_length, 0.06))
	player.cycle_camera_mode()
	assert(player.camera_mode == PlayerController.CAMERA_SECOND)
	assert(player.character_visual.visible)
	_check_body_meshes_hidden(player.character_visual, false)
	assert(is_equal_approx(player.spring_arm.rotation.y, PI))
	player.cycle_camera_mode()
	assert(player.camera_mode == PlayerController.CAMERA_THIRD)
	assert(is_equal_approx(player.spring_arm.spring_length, 5.2))
	_check_body_meshes_hidden(player.character_visual, false)
	var hand := ToolHand.new()
	player.camera.add_child(hand)
	await process_frame
	hand.set_first_person(true)
	assert(hand._arms.visible)
	hand.set_first_person(false)
	assert(not hand._arms.visible)
	var rod := FishingRod.new()
	player.camera.add_child(rod)
	rod.setup(player, null, null)
	rod.set_first_person(false)
	assert(rod._pivot.top_level)
	rod.set_first_person(true)
	assert(not rod._pivot.top_level)
	print("  PASS  F3 camera cycle, first-person arms and fishing rod camera/world mount")
	quit(0)



func _check_body_meshes_hidden(visual: SolaraCharacterVisual, hidden: bool) -> void:
	var meshes := visual.find_children("*", "MeshInstance3D", true, false)
	assert(meshes.size() >= 20, "Expected a complete protagonist mesh rig")
	for node in meshes:
		var mesh := node as MeshInstance3D
		assert(mesh.visible == not hidden, "Local body mesh visibility must match camera mode")
