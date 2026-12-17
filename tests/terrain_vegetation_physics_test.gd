extends SceneTree

## CAPETA: terrain must be raycastable from above and generated tree colliders
## must be aligned with their visible trunks and block physical queries.

var world: Node


func _initialize() -> void:
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	_run()


func _run() -> void:
	await process_frame
	await process_frame
	await physics_frame
	var ok := true
	var terrain: ForestTerrain = world.terrain
	var points := [Vector2(1.3, 0.7), Vector2(-118.7, 90.7), Vector2(121.3, 120.7)]
	for point in points:
		var ground_y := terrain.sample_height(point.x, point.y)
		var query := PhysicsRayQueryParameters3D.create(
			Vector3(point.x, ground_y + 25.0, point.y),
			Vector3(point.x, ground_y - 15.0, point.y), 1
		)
		query.hit_back_faces = true
		var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(query)
		var valid: bool = not hit.is_empty() and float(hit.get("normal", Vector3.ZERO).y) > 0.75
		ok = ok and valid
		print("  %s terreno recebe raycast vertical em %s" % ["PASS" if valid else "FAIL", point])

	var trees: TreeRegistry = world.trees
	var tree_ok := trees.count_alive() > 0
	var checked := 0
	for entry in trees.trees:
		if not entry.alive:
			continue
		var base: Vector3 = entry.xf.origin
		var collider: CollisionShape3D = entry.collider
		var aligned := is_instance_valid(collider) and collider.shape is CylinderShape3D
		aligned = aligned and absf(base.y - (terrain.sample_height(base.x, base.z) - 0.25)) < 0.02
		tree_ok = tree_ok and aligned
		checked += 1
		if checked >= 20:
			break
	print("  %s árvores possuem collider cilíndrico alinhado ao terreno (%d verificadas)" % ["PASS" if tree_ok else "FAIL", checked])
	ok = ok and tree_ok and checked == mini(20, trees.count_alive())

	if checked > 0:
		for entry in trees.trees:
			if not entry.alive:
				continue
			var base: Vector3 = entry.xf.origin
			var radius: float = float(entry.collider.shape.radius)
			var half_height: float = float(entry.collider.shape.height) * 0.5
			# Query across the cylinder side at mid-height. A vertical ray at the
			# exact cap center is numerically fragile and can miss a convex cap.
			var query := PhysicsRayQueryParameters3D.create(
				base + Vector3(radius + 1.0, half_height, 0.0),
				base + Vector3(-radius - 1.0, half_height, 0.0), 1
			)
			var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(query)
			var expected_body: StaticBody3D = trees.get_parent().get_node("TreeColliders")
			var blocked: bool = not hit.is_empty() and hit.get("collider") == expected_body
			ok = ok and blocked
			print("  %s tronco bloqueia raycast físico" % ("PASS" if blocked else "FAIL"))
			break

	world.queue_free()
	print("  %s física do terreno e colisores da vegetação" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)
