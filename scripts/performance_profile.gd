class_name SOLARAPerformance
extends RefCounted

## Centralized render and world-density budgets for desktop and Android.
## The Android profile is deliberately conservative for mid/low-range phones.

static func is_mobile() -> bool:
	# SOLARA_FORCE_MOBILE=1 lets CI and desktop testing exercise the Android profile.
	return OS.has_feature("mobile") or OS.get_name() == "Android" or OS.get_name() == "iOS" \
		or OS.get_environment("SOLARA_FORCE_MOBILE") == "1"


static func for_device(mobile: bool) -> Dictionary:
	if mobile:
		return {
			"tree_target": 480,
			"bush_target": 180,
			"rock_target": 120,
			"stump_target": 48,
			"grass_target": 1800,
			"reed_target": 260,
			"tree_view": 95.0,
			"bush_view": 52.0,
			"rock_view": 70.0,
			"grass_view": 24.0,
			"reed_view": 36.0,
			"terrain_visual_grid": 112,
			"terrain_collision_grid": 64,
			"water_subdivisions": 24,
			"ocean_size": 1600.0,
			"camera_far": 220.0,
			"pollen_amount": 18,
			"rain_particles": 1200,
			"rain_catcher_resolution": 256,
			"wildlife_active_radius": 95.0,
			"wildlife_lod_interval": 0.5,
			"shadow_distance": 55.0,
			"shadow_splits": 2,
			"sun_shadows": false,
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
		"ocean_size": 1600.0,
		"camera_far": 1200.0,
		"pollen_amount": 220,
		"rain_particles": 6000,
		"rain_catcher_resolution": 512,
		"wildlife_active_radius": 180.0,
		"wildlife_lod_interval": 0.5,
		"shadow_distance": 260.0,
		"shadow_splits": 4,
		"sun_shadows": true,
		"ssao": true,
		"glow": true,
		"volumetric_fog": true,
		"foliage_shadows": true
	}


static func current() -> Dictionary:
	return for_device(is_mobile())
