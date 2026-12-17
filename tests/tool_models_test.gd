extends SceneTree

## CAPETA: stylised axe and pickaxe models (size, detail, Android budget) and the
## cartoon swing (anticipation, snap, impact hold, rebound) of the held-item rig.


func _item_stats(item: Node3D) -> Dictionary:
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	var count := 0
	var triangles := 0
	var cache := {}
	for node in item.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		count += 1
		if not cache.has(mi.mesh):
			cache[mi.mesh] = int(mi.mesh.get_faces().size() / 3.0)
		triangles += int(cache[mi.mesh])
		var box: AABB = mi.transform * mi.get_aabb()
		lo = lo.min(box.position)
		hi = hi.max(box.end)
	return {"meshes": count, "triangles": triangles, "size": hi - lo}


func _initialize() -> void:
	var hand := ToolHand.new()
	root.add_child(hand)
	await process_frame

	var axe: Node3D = hand._items["axe"]
	var pick: Node3D = hand._items["pickaxe"]
	var hatchet: Node3D = hand._items["hatchet"]
	var a := _item_stats(axe)
	var p := _item_stats(pick)
	var h := _item_stats(hatchet)
	print("  INFO  axe: %d meshes, %d tris, size %s | pickaxe: %d meshes, %d tris, size %s" % [
		a.meshes, a.triangles, str(a.size), p.meshes, p.triangles, str(p.size)])

	# Bigger and more detailed than the starter hatchet, but still cheap.
	assert(a.size.y * axe.scale.y > h.size.y * hatchet.scale.y * 1.5)
	assert(a.meshes >= 15 and a.meshes <= 40)
	assert(p.meshes >= 20 and p.meshes <= 45)
	assert(p.size.x >= 0.95)
	assert(a.size.x >= 0.45)
	assert(a.triangles <= 1500 and p.triangles <= 2000)
	print("  PASS  stylised axe and pickaxe are larger, more detailed and within the Android budget")

	# Swing curve: anticipation back, fast snap forward, impact hold, rebound to rest.
	assert(absf(ToolHand.heavy_arc(0.0, 1.0)) < 0.01)
	assert(ToolHand.heavy_arc(0.30, 1.0) < -1.4)
	assert(ToolHand.heavy_arc(0.46, 1.0) > 1.6)
	assert(absf(ToolHand.heavy_arc(1.0, 1.0)) < 0.02)
	var held_arc := ToolHand.heavy_arc(0.52, 1.0)
	assert(held_arc > 1.5)
	assert(ToolHand.heavy_arc(0.38, 1.0) > ToolHand.heavy_arc(0.32, 1.0))
	print("  PASS  heavy tool swing has anticipation, snap, impact hold and rebound")

	# Full swing cycle on both tools restores the rest pose, position and scale.
	for item in ["axe", "pickaxe"]:
		hand.show_item(item)
		hand.swing()
		var moved := false
		for i in 60:
			hand._process(1.0 / 60.0)
			if hand._pivot.position.distance_to(hand._base_pos()) > 0.01:
				moved = true
		assert(moved)
		for i in 30:
			hand._process(1.0 / 60.0)
		assert(hand._swing < 0.0)
		assert(hand._pivot.position.is_equal_approx(hand._base_pos()))
		assert(hand._pivot.scale.is_equal_approx(hand._base_scale()))
	hand.set_first_person(false)
	hand.show_item("pickaxe")
	hand.swing()
	for i in 90:
		hand._process(1.0 / 60.0)
	assert(hand._pivot.position.is_equal_approx(ToolHand.TP_POS))
	print("  PASS  axe and pickaxe swings return to rest in first and third person")

	hand.queue_free()
	quit(0)
