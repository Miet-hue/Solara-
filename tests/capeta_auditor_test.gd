extends SceneTree

const CapetaAuditor = preload("res://scripts/capeta_auditor.gd")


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
	var terrain: Node = Node.new()
	var player: MockPlayer = MockPlayer.new()
	var hud: Node = Node.new()
	var wildlife: MockWildlife = MockWildlife.new()
	var build: Node = Node.new()
	var weather: Node = Node.new()
	var net: MockNetwork = MockNetwork.new()
	var trees: MockTrees = MockTrees.new()


func _initialize() -> void:
	var world := MockWorld.new()
	root.add_child(world)
	var auditor := CapetaAuditor.new()
	root.add_child(auditor)
	auditor.setup(world)
	await process_frame

	var report: Dictionary = auditor.run_audit()
	_check(not report.is_empty(), "auditor produces a runtime report")
	_check(report.get("auditor") == "CAPETA", "report identifies CAPETA as local auditor")
	_check(report.get("total", 0) >= 10, "report contains runtime integrity checks")
	_check(report.get("passed", 0) == report.get("total", -1), "healthy mock world passes all checks")
	_check(report.get("verdict") == "APROVADO", "healthy mock world receives approved verdict")
	_check(FileAccess.file_exists("user://capeta/reports/capeta_latest.json"), "JSON report is saved locally")
	_check(auditor.has_method("capture_screenshot"), "CAPETA exposes local screenshot capture")
	_check(auditor.has_method("run_audit"), "CAPETA exposes manual runtime audit")
	print("PASS: CAPETA local auditor, runtime checks, JSON report and screenshot entry point")
	quit(0)


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		push_error("FAIL: " + description)
		quit(1)
