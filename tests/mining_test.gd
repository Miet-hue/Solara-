extends SceneTree

## CAPETA: verifies the starter tools and host-authoritative stone mining.

var world


func _initialize() -> void:
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	_run()


func _run() -> void:
	await process_frame
	await process_frame
	var p: PlayerController = world.player
	var ok := p.tools.has("axe") and p.tools.has("pickaxe")
	ok = ok and p.held == "axe" and "pickaxe" in p.hotbar()
	print("  %s kit inicial contém machado e picareta; machado equipado" % ("PASS" if ok else "FAIL"))

	var index := -1
	var best := INF
	for i in world.rocks.positions.size():
		if world.rocks.taken[i] == 1:
			continue
		var d := p.global_position.distance_to(world.rocks.positions[i])
		if d < best:
			best = d
			index = i
	if index >= 0:
		p.global_position = world.rocks.positions[index] + Vector3.UP * 1.2
		await physics_frame
		var before := int(p.inv.rock)
		world._do(world.net.my_id(), "mine_rock", [index])
		ok = ok and world.rocks.taken[index] == 1
		ok = ok and int(p.inv.rock) >= before + 2 and int(p.inv.rock) <= before + 3
	else:
		ok = false
	print("  %s picareta minera rocha e entrega 2–3 pedras" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)
