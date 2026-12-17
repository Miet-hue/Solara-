extends SceneTree

## Render evidence probe. NOT a headless test: run it under a real (software)
## renderer, e.g. `xvfb-run godot --rendering-method mobile --rendering-driver
## vulkan --script tests/render_probe.gd -- --out build/render`.
##
## It produces (1) screenshots, (2) a pixel check that the terrain really draws
## (frame with terrain vs. frame with the terrain mesh hidden) and has sane
## lighting, and (3) hardware-independent render counters. Frame times from a
## software rasterizer are only comparable between variants of the same run;
## they are NOT Android FPS.

const WARM_FRAMES := 10
const MEASURE_FRAMES := 20

var world: Node
var out_dir := "build/render"
var ok := true


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		out_dir = args[at + 1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out_dir))
	print("RENDER_PROBE_START adapter=%s method=%s mobile_profile=%s" % [
		RenderingServer.get_video_adapter_name(),
		str(ProjectSettings.get_setting("rendering/renderer/rendering_method")),
		str(SOLARAPerformance.is_mobile())])
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	_run()


func _check(passed: bool, text: String) -> void:
	ok = ok and passed
	print("  %s %s" % ["PASS" if passed else "FAIL", text])


func _grab(label: String) -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://%s/%s.png" % [out_dir, label])
	img.save_png(path)
	print("  INFO  screenshot %s (%dx%d)" % [path, img.get_width(), img.get_height()])
	return img


func _luma(c: Color) -> float:
	return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _measure(label: String) -> void:
	var times: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in MEASURE_FRAMES:
		await process_frame
		var now := Time.get_ticks_usec()
		times.append(float(now - last) / 1000.0)
		last = now
	times.sort()
	var median: float = times[times.size() / 2]
	var vp := root
	print("  METRIC %s: median_frame_ms=%.1f draw_calls=%d primitives=%d objects=%d msaa3d=%d fxaa=%d scale3d=%.2f size=%s" % [
		label, median,
		int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)),
		int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)),
		int(vp.msaa_3d), int(vp.screen_space_aa), vp.scaling_3d_scale, str(vp.size)])


func _run() -> void:
	await _frames(WARM_FRAMES)
	var terrain: ForestTerrain = world.terrain
	var player: PlayerController = world.player
	var mesh: MeshInstance3D = terrain.get_node("TerrainMesh")

	# Dedicated top-down-ish camera over the spawn so the view is deterministic.
	var spawn := player.global_position
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.global_position = spawn + Vector3(0.0, 6.0, 8.0)
	cam.look_at(spawn, Vector3.UP)
	cam.fov = 70.0
	cam.make_current()
	await _frames(4)

	mesh.visible = true
	var with_ground := await _grab("ground_visible")
	mesh.visible = false
	await _frames(2)
	var without_ground := await _grab("ground_hidden")
	mesh.visible = true

	# The lower half of the frame is where the ground is.
	var w := with_ground.get_width()
	var h := with_ground.get_height()
	var changed := 0
	var total := 0
	var luma_sum := 0.0
	var green_sum := 0.0
	var step := 4
	for y in range(int(h * 0.55), h, step):
		for x in range(0, w, step):
			var a := with_ground.get_pixel(x, y)
			var b := without_ground.get_pixel(x, y)
			total += 1
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.06:
				changed += 1
				luma_sum += _luma(a)
				green_sum += a.g - a.b
	var coverage := float(changed) / maxf(float(total), 1.0)
	var mean_luma := luma_sum / maxf(float(changed), 1.0)
	print("  INFO  ground coverage=%.2f mean_luma=%.3f mean(g-b)=%.3f" % [
		coverage, mean_luma, green_sum / maxf(float(changed), 1.0)])
	_check(coverage > 0.55, "o chão aparece na renderização (cobre %.0f%% da metade inferior)" % (coverage * 100.0))
	_check(mean_luma > 0.10 and mean_luma < 0.92, "o chão está iluminado (luminância média %.2f, nem preto nem estourado)" % mean_luma)

	cam.queue_free()
	player.camera.make_current()
	await _frames(WARM_FRAMES)
	await _grab("gameplay_default_view")
	await _measure("estado_atual")

	print("RENDER_PROBE_%s" % ("OK" if ok else "FAILED"))
	quit(0 if ok else 1)
