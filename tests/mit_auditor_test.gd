extends SceneTree

const MitAuditor = preload("res://scripts/mit_auditor.gd")


class MockPlayer extends Node:
	var alive := true


class MockTrees extends Node:
	var trees: Array = [1, 2, 3]


class MockWildlife extends Node:
	var animals: Array = [1]
	var fish: Array = [1, 2]


class MockNetwork extends Node:
	var peers: Array = []


class MockWorld extends Node3D:
	var terrain: Node
	var player: MockPlayer
	var hud: Node
	var wildlife: MockWildlife
	var build: Node
	var weather: Node
	var net: MockNetwork
	var trees: MockTrees


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	var world := MockWorld.new()
	world.terrain = Node.new()
	world.player = MockPlayer.new()
	world.hud = Node.new()
	world.wildlife = MockWildlife.new()
	world.build = Node.new()
	world.weather = Node.new()
	world.net = MockNetwork.new()
	world.trees = MockTrees.new()
	for child in [world.terrain, world.player, world.hud, world.wildlife, world.build, world.weather, world.net, world.trees]:
		world.add_child(child)
	root.add_child(world)
	await process_frame

	var auditor := MitAuditor.new()
	root.add_child(auditor)
	await process_frame
	auditor.setup(world)
	await process_frame

	var report: Dictionary = auditor.run_audit()
	_check(not report.is_empty(), "MIT produces a runtime report")
	_check(report.get("auditor") == "MIT", "report identifies MIT as local auditor")
	_check(report.get("total", 0) >= 10, "report contains runtime integrity checks")
	_check(report.get("passed", 0) == report.get("total", -1), "healthy mock world passes all checks")
	_check(report.get("verdict") == "APROVADO", "healthy mock world receives approved verdict")
	_check(FileAccess.file_exists("user://mit/reports/mit_latest.json"), "JSON report is saved locally")
	_check(auditor.has_method("capture_screenshot"), "MIT exposes local screenshot capture")
	_check(auditor.has_method("run_audit"), "MIT exposes manual runtime audit")
	print("PASS: MIT local auditor, runtime checks, JSON report and screenshot entry point")
	auditor.queue_free()
	world.queue_free()
	await process_frame
	quit(0)


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		push_error("FAIL: " + description)
		quit(1)
