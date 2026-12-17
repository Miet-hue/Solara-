extends SceneTree

## MIT: imports the two protagonists and shared GLB animation sources; reports rig metadata.

const ASSETS := {
	"Levy": ["res://assets/Characters/Levy/Rogue.glb", false],
	"Isis": ["res://assets/Characters/Isis/Mage.glb", false],
	"General": ["res://assets/Animations/Rig_Medium_General.glb", true],
	"MovementBasic": ["res://assets/Animations/Rig_Medium_MovementBasic.glb", true],
}

func _initialize() -> void:
	for label in ASSETS:
		_audit_asset(label, str(ASSETS[label][0]), bool(ASSETS[label][1]))
	print("  PASS  four GLB assets imported and inspected")
	quit(0)


func _audit_asset(label: String, path: String, is_animation_asset: bool) -> void:
	var packed := ResourceLoader.load(path) as PackedScene
	assert(packed != null, "Could not load GLB: " + path)
	var instance := packed.instantiate()
	assert(instance != null, "Could not instantiate GLB: " + path)
	root.add_child(instance)
	var report := {"meshes": 0, "skeletons": [], "players": []}
	_inspect(instance, report)
	var skeletons: Array = report["skeletons"]
	var players: Array = report["players"]
	var skeleton_count: int = skeletons.size()
	var clip_count := 0
	for player in players:
		clip_count += player["clips"].size()
	print("GLB_AUDIT %s meshes=%d skeletons=%d animation_players=%d clips=%d" % [
		label, report["meshes"], skeleton_count, players.size(), clip_count
	])
	for skeleton in skeletons:
		print("GLB_SKELETON %s/%s bones=%s" % [label, skeleton["name"], ",".join(skeleton["bones"])])
	for player in report["players"]:
		print("GLB_ANIMATIONS %s/%s clips=%s" % [label, player["name"], ",".join(player["clips"])])
	if is_animation_asset:
		assert(skeleton_count > 0 or clip_count > 0,
			"Animation GLB has no skeleton or clips: " + path)
	else:
		assert(report["meshes"] > 0, "Character GLB has no MeshInstance3D: " + path)
	instance.queue_free()


func _inspect(node: Node, report: Dictionary) -> void:
	if node is MeshInstance3D:
		report["meshes"] += 1
	elif node is Skeleton3D:
		var bones: Array[String] = []
		for index in range(node.get_bone_count()):
			bones.append(node.get_bone_name(index))
		report["skeletons"].append({"name": node.name, "bones": bones})
	elif node is AnimationPlayer:
		var clips: Array[String] = []
		for clip in node.get_animation_list():
			clips.append(str(clip))
		report["players"].append({"name": node.name, "clips": clips})
	for child in node.get_children():
		_inspect(child, report)
