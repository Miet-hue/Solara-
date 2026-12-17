extends SceneTree

## CAPETA: mobile budgets must reduce render cost without disabling core gameplay.

func _initialize() -> void:
	var mobile := SOLARAPerformance.for_device(true)
	var desktop := SOLARAPerformance.for_device(false)
	var ok := true
	ok = ok and int(mobile.tree_target) >= 700
	ok = ok and int(mobile.grass_target) < int(desktop.grass_target)
	ok = ok and int(mobile.terrain_visual_grid) < int(desktop.terrain_visual_grid)
	ok = ok and int(mobile.terrain_collision_grid) >= 64
	ok = ok and not bool(mobile.ssao) and not bool(mobile.volumetric_fog)
	ok = ok and not bool(mobile.foliage_shadows)
	ok = ok and float(mobile.camera_far) >= 350.0
	ok = ok and int(mobile.pollen_amount) < int(desktop.pollen_amount)
	print("  %s perfil Android reduz custo mantendo árvores e colisão" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)
