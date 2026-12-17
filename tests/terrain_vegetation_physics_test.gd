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
	# Visual regression: collision alone is insufficient. The ground must have a
	# render mesh whose triangles are FRONT faces seen from above (Godot: clockwise,
	# which is how Plane(a, b, c) defines its normal), otherwise back-face culling
	# hides it while the separate collision mesh still holds the player up.
	var terrain_mesh: MeshInstance3D = terrain.get_node_or_null("TerrainMesh") as MeshInstance3D
	var visual_ok := is_instance_valid(terrain_mesh) and terrain_mesh.visible
	visual_ok = visual_ok and terrain_mesh.mesh != null and terrain_mesh.mesh.get_surface_count() == 1
	var facing_up := 0
	var facing_down := 0
	if visual_ok:
		var terrain_material := terrain_mesh.mesh.surface_get_material(0) as BaseMaterial3D
		visual_ok = is_instance_valid(terrain_material) and terrain_material.cull_mode == BaseMaterial3D.CULL_BACK
		var arrays := terrain_mesh.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for t_i in range(0, indices.size(), 3):
			var front := Plane(verts[indices[t_i]], verts[indices[t_i + 1]], verts[indices[t_i + 2]]).normal
			if front.y > 0.0:
				facing_up += 1
			else:
				facing_down += 1
		visual_ok = visual_ok and facing_up > 0 and facing_down == 0
	print("  INFO  terreno visual: %d triangulos de frente para cima, %d para baixo" % [facing_up, facing_down])
	print("  %s malha visual do terreno é face frontal vista de cima (com descarte de face de trás ativo)" % ("PASS" if visual_ok else "FAIL"))
	ok = ok and visual_ok
	var points := [Vector2(1.3, 0.7), Vector2(-118.7, 90.7), Vector2(121.3, 120.7)]
	for point in points:
		var ground_y := terrain.sample_height(point.x, point.y)
		var query := PhysicsRayQueryParameters3D.create(
			Vector3(point.x, ground_y + 25.0, point.y),
			Vector3(point.x, ground_y - 15.0, point.y), 1
		)
		query.hit_back_faces = true
		var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(query)
		var valid: bool = not hit.is_empty() and float(hit.get("normal", Vector3.ZERO).y) > 0.0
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

	# Regression: the actual player capsule must land on the terrain
	# trimesh without analytic-height teleport correction.
	var player: PlayerController = world.player
	var fall_point: Vector2 = points[0]
	player.flying = false
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(
		fall_point.x, terrain.sample_height(fall_point.x, fall_point.y) + 12.0, fall_point.y
	)
	for frame in 120:
		await physics_frame
	var grounded := player.is_on_floor()
	# The drop point can be steeper than floor_max_angle, in which case the
	# capsule slides downhill to flatter ground. Measure the physical ground
	# under where the player actually came to rest, not under the drop point.
	var rest_pos := player.global_position
	var ground_query := PhysicsRayQueryParameters3D.create(
		rest_pos + Vector3.UP * 10.0, rest_pos + Vector3.DOWN * 20.0, 1
	)
	ground_query.hit_back_faces = true
	# The player capsule and the combined tree-collider body both use physics
	# layer 1. Exclude both: otherwise a nearby trunk can be mistaken for the
	# ground and produce a large negative height delta while the player is
	# correctly standing on the terrain.
	var tree_body: StaticBody3D = trees.get_parent().get_node("TreeColliders")
	ground_query.exclude = [player.get_rid(), tree_body.get_rid()]
	var ground_hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(ground_query)
	var feet_y := player.global_position.y
	print("  INFO  player rest=%s (dropped at %s), floor=%s" % [
		str(rest_pos), str(fall_point), str(player.is_on_floor())])
	var physical_ground_y := float(ground_hit.get("position", Vector3(0.0, -9999.0, 0.0)).y)
	var hit_is_terrain: bool = not ground_hit.is_empty() and ground_hit.get("collider") == terrain
	var landed_on_surface: bool = grounded and hit_is_terrain and feet_y >= physical_ground_y - 0.08 and feet_y <= physical_ground_y + 0.65
	ok = ok and landed_on_surface
	print("  %s jogador pousa sobre o collider físico do terreno (floor=%s, collider_terrain=%s, delta=%.3f)" % [
		"PASS" if landed_on_surface else "FAIL", str(grounded), str(hit_is_terrain), feet_y - physical_ground_y
	])

	world.queue_free()
	print("  %s física do terreno e colisores da vegetação" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)
