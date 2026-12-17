class_name SOLARAPerformance
extends RefCounted

## Centralized render and world-density budgets for desktop and Android.
## Mobile limits preserve gameplay-critical trees while reducing background cost.

static func is_mobile() -> bool:
	return OS.has_feature("mobile") or OS.get_name() == "Android" or OS.get_name() == "iOS"


static func for_device(mobile: bool) -> Dictionary:
	if mobile:
		return {
			"tree_target": 900,
			"bush_target": 420,
			"rock_target": 240,
			"stump_target": 100,
			"grass_target": 6500,
			"reed_target": 700,
			"tree_view": 220.0,
			"bush_view": 105.0,
			"rock_view": 145.0,
			"grass_view": 58.0,
			"reed_view": 85.0,
			"terrain_visual_grid": 144,
			"terrain_collision_grid": 80,
			"water_subdivisions": 64,
			"camera_far": 420.0,
			"pollen_amount": 60,
			"shadow_distance": 110.0,
			"shadow_splits": 2,
			"ssao": false,
			"glow": false,
			"volumetric_fog": false,
			"foliage_shadows": false
		}
	return {
		"tree_target": 1500,
		"bush_target": 900,
		"rock_target": 480,
		"stump_target": 220,
		"grass_target": 22000,
		"reed_target": 2200,
		"tree_view": 0.0,
		"bush_view": 220.0,
		"rock_view": 320.0,
		"grass_view": 115.0,
		"reed_view": 170.0,
		"terrain_visual_grid": 220,
		"terrain_collision_grid": 110,
		"water_subdivisions": 140,
		"camera_far": 1200.0,
		"pollen_amount": 220,
		"shadow_distance": 260.0,
		"shadow_splits": 4,
		"ssao": true,
		"glow": true,
		"volumetric_fog": true,
		"foliage_shadows": true
	}


static func current() -> Dictionary:
	return for_device(is_mobile())
