extends SceneTree

## Headless checks for the protagonist's locomotion and tool animation states.

func _initialize() -> void:
	var visual := SolaraCharacterVisual.new()
	root.add_child(visual)
	await process_frame
	visual.set_motion(2.5, true, false, false, false, false, 0.0)
	assert(is_equal_approx(visual._speed, 2.5 / 7.5))
	assert(not visual._sprinting)
	visual.set_motion(7.5, true, false, false, false, true, 0.0)
	assert(visual._sprinting)
	visual.set_motion(0.0, true, true, false)
	assert(visual._crouching)
	visual.set_motion(0.0, false, false, false, false, false, 4.0)
	assert(not visual._grounded and visual._vertical_speed > 0.0)
	visual.play_action("axe")
	assert(visual._action == "axe")
	assert(visual._action_t == 0.0)
	visual.play_action("hatchet")
	assert(visual._action == "hatchet")
	print("  PASS  walk, sprint, crouch, jump and axe action animation states")
	visual.queue_free()
	quit(0)
