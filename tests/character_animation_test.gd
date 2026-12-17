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
	visual.play_action("pickaxe")
	assert(visual._action == "pickaxe")
	visual._process(0.10)
	assert(absf(visual._rig.rotation.y) > 0.001 or absf(visual._rig.position.x) > 0.001)
	print("  PASS  walk, sprint, crouch, jump, axe, hatchet and weighted pickaxe animation states")

	# Idle: standing still fades the breathing/sway in; moving or crouching fades it out.
	for id in ["levy", "isis"]:
		var who := SolaraCharacterVisual.new()
		who.character_id = id
		root.add_child(who)
		await process_frame
		who._action = ""
		who.set_motion(0.0, true, false, false)
		var min_y := 99.0
		var max_y := -99.0
		for i in 120:
			who._process(1.0 / 60.0)
			min_y = minf(min_y, who._rig.scale.y)
			max_y = maxf(max_y, who._rig.scale.y)
		assert(who._idle_weight > 0.9)
		assert(max_y - min_y > 0.002)
		assert(absf(who._head.rotation.y) <= 0.08)
		who.set_motion(7.5, true, false, false, false, true, 0.0)
		for i in 60:
			who._process(1.0 / 60.0)
		assert(who._idle_weight < 0.1)
		who.set_motion(0.0, true, true, false)
		for i in 60:
			who._process(1.0 / 60.0)
		assert(who._idle_weight < 0.1)
		who.queue_free()
	print("  PASS  idle breathing and sway for Levy and Isis (fades out when moving or crouching)")
	# Model quality, Android budget and skeleton compatibility.
	var joint_sets := {}
	for id in ["levy", "isis"]:
		var who := SolaraCharacterVisual.new()
		who.character_id = id
		root.add_child(who)
		await process_frame
		who.set_motion(0.0, true, false, false)
		for i in 90:
			who._process(1.0 / 60.0)

		var meshes := who.find_children("*", "MeshInstance3D", true, false)
		var tri_cache := {}
		var triangles := 0
		var min_y := 99.0
		for node in meshes:
			var mi := node as MeshInstance3D
			if not tri_cache.has(mi.mesh):
				tri_cache[mi.mesh] = int(mi.mesh.get_faces().size() / 3.0)
			triangles += int(tri_cache[mi.mesh])
			min_y = minf(min_y, (mi.global_transform * mi.get_aabb()).position.y)
		print("  INFO  %s: %d meshes, %d triangles, %d unique meshes, lowest point y=%.3f" % [
			id, meshes.size(), triangles, tri_cache.size(), min_y])
		assert(meshes.size() <= 150)
		assert(triangles <= 30000)
		assert(absf(min_y) <= 0.04)

		var joints := []
		for node in who.find_children("*", "Node3D", true, false):
			if not (node is MeshInstance3D):
				joints.append(str(who._rig.get_path_to(node)))
		joints.sort()
		joint_sets[id] = joints
		assert(who.get_tool_mount() != null)
		who.queue_free()
	assert(joint_sets["levy"] == joint_sets["isis"])
	print("  PASS  Levy and Isis share the same skeleton, stay within the Android mesh budget and stand on the ground")

	visual.queue_free()
	quit(0)
