extends SceneTree

## CAPETA: Android must use a genuinely reduced rendering budget and an ocean
## surface extending beyond the current playable terrain footprint.

func _initialize() -> void:
	var mobile := SOLARAPerformance.for_device(true)
	var desktop := SOLARAPerformance.for_device(false)
	var ok := true
	ok = ok and int(mobile.tree_target) <= 500 and int(mobile.tree_target) >= 400
	ok = ok and int(mobile.grass_target) <= 2000
	ok = ok and int(mobile.bush_target) <= 200
	ok = ok and int(mobile.terrain_visual_grid) < int(desktop.terrain_visual_grid)
	ok = ok and int(mobile.terrain_collision_grid) >= 64
	ok = ok and not bool(mobile.ssao) and not bool(mobile.volumetric_fog)
	ok = ok and not bool(mobile.foliage_shadows) and not bool(mobile.sun_shadows)
	ok = ok and float(mobile.ocean_size) > ForestTerrain.SIZE
	ok = ok and float(mobile.camera_far) >= 200.0 and float(mobile.camera_far) < 260.0
	ok = ok and float(mobile.tree_view) < 120.0
	ok = ok and float(mobile.grass_view) <= 25.0
	ok = ok and int(mobile.rain_particles) <= 1500
	ok = ok and int(mobile.rain_catcher_resolution) == 256
	ok = ok and float(mobile.wildlife_active_radius) <= 100.0
	ok = ok and int(mobile.pollen_amount) < int(desktop.pollen_amount)
	print("  %s Android usa orçamento gráfico reduzido e oceano cobre a borda do terreno" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)
