extends SceneTree

const WorldScript = preload("res://scripts/world.gd")


func _initialize() -> void:
	var world := WorldScript.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42017
	world._rng = rng
	var occupied := {}
	var divisions := 18
	for i in range(divisions * divisions):
		var point: Vector2 = world._stratified_xz(i, divisions, 6.0)
		var cell := Vector2i(int((point.x + 214.0) / (428.0 / divisions)), int((point.y + 214.0) / (428.0 / divisions)))
		occupied[cell] = true
	_check(occupied.size() == divisions * divisions, "stratified scatter covers every world cell")
	_check(world._stratified_xz(0, divisions, 6.0).x >= -214.0, "scatter respects playable terrain bounds")
	print("PASS: world scatter uses broad, even spatial coverage")
	quit(0)


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		push_error("FAIL: " + description)
		quit(1)
