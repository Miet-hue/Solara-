class_name SolaraCharacterVisual
extends Node3D

## Shared, lightweight humanoid rig. All visible geometry is generated at runtime.
## Forward is -Z. The local player and remote players use the same proportions/rig.

const SKIN := Color(0.67, 0.43, 0.29)
const EYE_WHITE := Color(0.96, 0.95, 0.88)
const IRIS := Color(0.12, 0.39, 0.68)
const PUPIL := Color(0.035, 0.025, 0.02)
const MOUTH := Color(0.25, 0.075, 0.065)

var character_id := "levy"
var _rig: Node3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _elbow_l: Node3D
var _elbow_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _knee_l: Node3D
var _knee_r: Node3D
## Meshes and materials are shared by every character instance (local player
## plus up to three remote players), which keeps memory and draw state small on
## Android. Nothing mutates them after creation.
static var _mat_cache := {}
static var _mesh_cache := {}
## Lifts the rig so the boot soles rest exactly on the ground plane.
const FOOT_LIFT := 0.099
var _leather: StandardMaterial3D
var _metal: StandardMaterial3D
var _sole: StandardMaterial3D
var _time := 0.0
var _idle_t := 0.0
var _idle_weight := 0.0
const RIG_SCALE := 0.9
const IDLE_BREATH_RATE := 1.9
const IDLE_SWAY_RATE := 0.8
const IDLE_HEAD_RATE := 0.55
var _speed := 0.0
var _grounded := true
var _crouching := false
var _swimming := false
var _dead := false
var _sprinting := false
var _vertical_speed := 0.0
var _action := ""
var _action_t := 0.0
const ACTION_DURATION := 0.62
var _skin: StandardMaterial3D
var _shirt: StandardMaterial3D
var _pants: StandardMaterial3D
var _hair: StandardMaterial3D
var _accent: StandardMaterial3D
var _dark: StandardMaterial3D


func _ready() -> void:
	_build()


func configure(id: String) -> void:
	character_id = "isis" if id.to_lower() == "isis" else "levy"
	if is_inside_tree():
		for child in get_children():
			child.queue_free()
		_build()



## Hide every part of the local body in first person. Keeping this explicit
## avoids legs/torso leaking into the view when the camera pitches downward.
## The first-person arms and held item live under PlayerCamera, not this rig.
func set_first_person_hidden(hidden: bool) -> void:
	visible = not hidden
	for node in find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if is_instance_valid(mesh):
			mesh.visible = not hidden


func set_look_pitch(value: float) -> void:
	if is_instance_valid(_head):
		_head.rotation.x = clampf(value, -0.65, 0.65)


func get_tool_mount() -> Node3D:
	return _elbow_r


func set_motion(
	speed: float,
	grounded: bool,
	crouching: bool,
	swimming: bool,
	dead: bool = false,
	sprinting: bool = false,
	vertical_speed: float = 0.0
) -> void:
	_speed = clampf(speed / 7.5, 0.0, 1.25)
	_grounded = grounded
	_crouching = crouching
	_swimming = swimming
	_dead = dead
	_sprinting = sprinting and speed > 0.5
	_vertical_speed = vertical_speed


## Trigger a short, readable upper-body action without creating per-frame nodes.
func play_action(action: String) -> void:
	if action.is_empty():
		return
	_action = action
	_action_t = 0.0


func _build() -> void:
	var is_isis := character_id == "isis"
	_skin = _mat(SKIN if not is_isis else Color(0.78, 0.55, 0.40))
	_shirt = _mat(Color(0.13, 0.34, 0.57) if not is_isis else Color(0.55, 0.20, 0.37))
	_pants = _mat(Color(0.16, 0.19, 0.25) if not is_isis else Color(0.25, 0.20, 0.29))
	_hair = _mat(Color(0.075, 0.045, 0.03) if not is_isis else Color(0.16, 0.075, 0.035))
	_accent = _mat(Color(0.86, 0.59, 0.20) if not is_isis else Color(0.90, 0.68, 0.32))
	_dark = _mat(Color(0.10, 0.065, 0.05))
	_leather = _mat(Color(0.30, 0.19, 0.11) if not is_isis else Color(0.36, 0.22, 0.13))
	_metal = _mat(Color(0.62, 0.60, 0.55))
	_sole = _mat(Color(0.055, 0.045, 0.04))

	_rig = Node3D.new()
	_rig.name = "ArticulatedCharacterRig"
	_rig.scale = Vector3.ONE * RIG_SCALE
	add_child(_rig)

	# Torso, shoulders and pelvis: visual-only meshes, independent of collision.
	_ellipsoid(_rig, Vector3(0.27, 0.39, 0.17), _shirt, Vector3(0, 1.08, 0))
	_ellipsoid(_rig, Vector3(0.255, 0.15, 0.16), _pants, Vector3(0, 0.69, 0))
	_ellipsoid(_rig, Vector3(0.285, 0.105, 0.18), _shirt, Vector3(0, 1.39, 0))
	_ellipsoid(_rig, Vector3(0.105, 0.13, 0.105), _skin, Vector3(0, 1.52, 0))
	_ellipsoid(_rig, Vector3(0.265, 0.045, 0.17), _accent, Vector3(0, 0.83, -0.006))
	# Detail: shirt hem, collar, belt buckle, crossbody strap and a hip pouch.
	# Levy wears the strap over the left shoulder, Isis over the right.
	_ellipsoid(_rig, Vector3(0.275, 0.05, 0.175), _shirt, Vector3(0, 0.76, 0))
	_ellipsoid(_rig, Vector3(0.15, 0.04, 0.125), _accent, Vector3(0, 1.455, -0.012))
	_box(_rig, Vector3(0.075, 0.055, 0.02), _metal, Vector3(0, 0.83, -0.172))
	var strap_tilt := 0.5 if not is_isis else -0.5
	_ellipsoid(_rig, Vector3(0.028, 0.34, 0.022), _dark, Vector3(0, 1.07, -0.163), Vector3(0, 0, strap_tilt))
	var pouch_x := -0.23 if not is_isis else 0.23
	_box(_rig, Vector3(0.12, 0.13, 0.085), _leather, Vector3(pouch_x, 0.73, 0.13))
	_box(_rig, Vector3(0.125, 0.045, 0.09), _dark, Vector3(pouch_x, 0.785, 0.13))

	_head = Node3D.new()
	_head.name = "NeckHeadJoint"
	_head.position = Vector3(0, 1.68, 0)
	_rig.add_child(_head)
	_ellipsoid(_head, Vector3(0.31, 0.35, 0.285), _skin, Vector3(0, 0.035, 0))
	# Ears
	for side in [-1.0, 1.0]:
		_ellipsoid(_head, Vector3(0.055, 0.085, 0.045), _skin, Vector3(side * 0.305, 0.015, 0))
	# Eyes, iris and pupils. All face forward (-Z).
	for side in [-1.0, 1.0]:
		var eye_x: float = side * 0.115
		_ellipsoid(_head, Vector3(0.071, 0.088, 0.035), _mat(EYE_WHITE), Vector3(eye_x, 0.085, -0.247))
		_ellipsoid(_head, Vector3(0.039, 0.055, 0.018), _mat(IRIS), Vector3(eye_x, 0.082, -0.278))
		_ellipsoid(_head, Vector3(0.019, 0.034, 0.010), _mat(PUPIL), Vector3(eye_x, 0.08, -0.294))
		_ellipsoid(_head, Vector3(0.012, 0.014, 0.008), _mat(Color.WHITE), Vector3(eye_x - 0.012, 0.105, -0.304))
		_part(_head, _capsule(0.018, 0.12), _hair, Vector3(eye_x, 0.205, -0.245), Vector3(0, 0, -side * 0.10))
	# Nose and subtle smile.
	_ellipsoid(_head, Vector3(0.052, 0.062, 0.055), _skin, Vector3(0, -0.025, -0.29))
	_part(_head, _capsule(0.012, 0.12), _mat(MOUTH), Vector3(0, -0.155, -0.263), Vector3(0, 0, PI * 0.5))

	# Hair silhouette differs clearly between protagonists.
	if is_isis:
		_ellipsoid(_head, Vector3(0.322, 0.19, 0.30), _hair, Vector3(0, 0.265, 0.035))
		_ellipsoid(_head, Vector3(0.105, 0.29, 0.13), _hair, Vector3(-0.255, -0.12, 0.055), Vector3(0, 0, -0.08))
		_ellipsoid(_head, Vector3(0.105, 0.29, 0.13), _hair, Vector3(0.255, -0.12, 0.055), Vector3(0, 0, 0.08))
		_ellipsoid(_head, Vector3(0.19, 0.075, 0.11), _accent, Vector3(0, 0.28, -0.22))
		# Ponytail with a tie, so Isis reads clearly from behind as well.
		_ellipsoid(_head, Vector3(0.10, 0.30, 0.10), _hair, Vector3(0, -0.02, 0.30), Vector3(-0.22, 0, 0))
		_ellipsoid(_head, Vector3(0.075, 0.04, 0.075), _accent, Vector3(0, 0.15, 0.285))
	else:
		_ellipsoid(_head, Vector3(0.32, 0.17, 0.29), _hair, Vector3(0, 0.265, 0.025))
		# Sideburns and a fuller back of the head for Levy.
		for side in [-1.0, 1.0]:
			_ellipsoid(_head, Vector3(0.04, 0.10, 0.06), _hair, Vector3(side * 0.29, 0.10, -0.06))
		_ellipsoid(_head, Vector3(0.28, 0.20, 0.12), _hair, Vector3(0, 0.12, 0.215))
		for i in range(5):
			var x := (float(i) - 2.0) * 0.105
			_ellipsoid(_head, Vector3(0.09, 0.105, 0.105), _hair, Vector3(x, 0.20, -0.205))

	_arm_l = _make_arm(-1.0)
	_arm_r = _make_arm(1.0)
	_leg_l = _make_leg(-1.0)
	_leg_r = _make_leg(1.0)


func _make_arm(side: float) -> Node3D:
	var shoulder := Node3D.new()
	shoulder.name = "LeftShoulder" if side < 0.0 else "RightShoulder"
	shoulder.position = Vector3(side * 0.31, 1.34, 0)
	_rig.add_child(shoulder)
	_ellipsoid(shoulder, Vector3(0.13, 0.15, 0.14), _shirt, Vector3(0, -0.035, 0))
	_part(shoulder, _capsule(0.105, 0.43), _shirt, Vector3(0, -0.255, 0))
	var elbow := Node3D.new()
	elbow.name = "ElbowJoint"
	elbow.position = Vector3(0, -0.47, 0)
	shoulder.add_child(elbow)
	_part(elbow, _capsule(0.085, 0.39), _skin, Vector3(0, -0.205, 0))
	_ellipsoid(elbow, Vector3(0.075, 0.095, 0.06), _accent, Vector3(0, -0.06, 0))
	# Wrist cuff, palm, fingers and thumb. The tool mount sits at the palm.
	_ellipsoid(elbow, Vector3(0.092, 0.03, 0.09), _accent, Vector3(0, -0.385, 0))
	_ellipsoid(elbow, Vector3(0.078, 0.085, 0.05), _skin, Vector3(0, -0.44, 0))
	_ellipsoid(elbow, Vector3(0.072, 0.075, 0.042), _skin, Vector3(0, -0.515, -0.012), Vector3(-0.18, 0, 0))
	_ellipsoid(elbow, Vector3(0.028, 0.06, 0.03), _skin, Vector3(-side * 0.07, -0.47, -0.03), Vector3(0, 0, -side * 0.45))
	if side < 0.0:
		_elbow_l = elbow
	else:
		_elbow_r = elbow
	return shoulder


func _make_leg(side: float) -> Node3D:
	var hip := Node3D.new()
	hip.name = "LeftHip" if side < 0.0 else "RightHip"
	hip.position = Vector3(side * 0.145, 0.65, 0)
	_rig.add_child(hip)
	_part(hip, _capsule(0.125, 0.43), _pants, Vector3(0, -0.225, 0))
	var knee := Node3D.new()
	knee.name = "KneeJoint"
	knee.position = Vector3(0, -0.43, 0)
	hip.add_child(knee)
	# Shin stops inside the boot so nothing hangs below the sole.
	_part(knee, _capsule(0.105, 0.30), _pants, Vector3(0, -0.16, 0))
	# Lace-up boot: shaft, rolled cuff, laces, toe cap, welt and flat sole.
	_part(knee, _capsule(0.118, 0.25), _leather, Vector3(0, -0.205, 0))
	_ellipsoid(knee, Vector3(0.125, 0.03, 0.125), _dark, Vector3(0, -0.095, 0))
	_box(knee, Vector3(0.05, 0.14, 0.02), _accent, Vector3(0, -0.2, -0.108))
	_ellipsoid(knee, Vector3(0.105, 0.065, 0.12), _leather, Vector3(0, -0.265, -0.15))
	_box(knee, Vector3(0.17, 0.035, 0.34), _dark, Vector3(0, -0.285, -0.065))
	_box(knee, Vector3(0.165, 0.04, 0.33), _sole, Vector3(0, -0.31, -0.065))
	if side < 0.0:
		_knee_l = knee
	else:
		_knee_r = knee
	return hip


func _process(delta: float) -> void:
	if not is_instance_valid(_rig):
		return
	_time += delta * lerpf(4.8, 10.0, _speed)
	if _action != "":
		_action_t += delta
		if _action_t >= ACTION_DURATION:
			_action = ""
			_action_t = 0.0

	var stride := 0.0
	var arm_stride := 0.0
	if _grounded and not _swimming and not _crouching:
		var gait_amplitude := 0.78 if _sprinting else 0.55
		stride = sin(_time) * gait_amplitude * _speed
		arm_stride = -stride * (0.82 if _sprinting else 0.72)
	elif _swimming:
		stride = sin(_time) * 0.18
		arm_stride = sin(_time) * 0.30

	var leg_l_target := stride
	var leg_r_target := -stride
	var knee_l_target := maxf(0.0, -stride) * 0.75
	var knee_r_target := maxf(0.0, stride) * 0.75
	var arm_l_target := arm_stride
	var arm_r_target := -arm_stride
	var elbow_l_target := maxf(0.0, -stride) * 0.35
	var elbow_r_target := maxf(0.0, stride) * 0.35
	var body_lean := -0.13 if _sprinting and _grounded else 0.0
	var crouch_y := -0.17 if _crouching else 0.0

	if _crouching:
		leg_l_target = 0.52
		leg_r_target = 0.52
		knee_l_target = -0.92
		knee_r_target = -0.92
		arm_l_target = -0.22
		arm_r_target = -0.22
		body_lean = 0.16
	elif not _grounded and not _swimming:
		arm_l_target = -0.78
		arm_r_target = -0.78
		leg_l_target = 0.38 if _vertical_speed > 0.0 else -0.12
		leg_r_target = leg_l_target
		knee_l_target = -0.72
		knee_r_target = -0.72
		body_lean = -0.08

	var action_body_lean := 0.0
	var action_body_twist := 0.0
	var action_body_roll := 0.0
	var action_shift := 0.0
	if _action in ["axe", "hatchet", "pickaxe"]:
		# Three readable phases: load, impact and recovery. Pickaxe uses a
		# stronger overhead arc; the torso counter-rotates to sell the weight.
		var phase := clampf(_action_t / ACTION_DURATION, 0.0, 1.0)
		var is_pickaxe := _action == "pickaxe"
		var windup := -1.28 if is_pickaxe else -1.05
		var impact := 1.48 if is_pickaxe else 1.30
		var chop_pose := 0.0
		if phase < 0.30:
			chop_pose = windup * (phase / 0.30)
			var load_t := phase / 0.30
			action_body_lean = -0.10 * load_t
			action_body_twist = 0.18 * load_t
			action_body_roll = -0.045 * load_t
			action_shift = -0.035 * load_t
		elif phase < 0.46:
			var hit_t := smoothstep(0.30, 0.46, phase)
			chop_pose = lerpf(windup, impact, hit_t)
			action_body_lean = lerpf(-0.10, 0.22, hit_t)
			action_body_twist = lerpf(0.18, -0.13, hit_t)
			action_body_roll = lerpf(-0.045, 0.065, hit_t)
			action_shift = lerpf(-0.035, 0.055, hit_t)
		elif phase < 0.58:
			# Impact hold: freeze on the hit with a tiny rattle.
			var shake := sin((phase - 0.46) / 0.12 * PI * 5.0) * 0.02
			chop_pose = impact
			action_body_lean = 0.22 + shake
			action_body_twist = -0.13
			action_body_roll = 0.065
			action_shift = 0.055
		else:
			var recover_t := smoothstep(0.58, 1.0, phase)
			chop_pose = lerpf(impact, 0.0, recover_t)
			action_body_lean = lerpf(0.22, 0.0, recover_t)
			action_body_twist = lerpf(-0.13, 0.0, recover_t)
			action_body_roll = lerpf(0.065, 0.0, recover_t)
			action_shift = lerpf(0.055, 0.0, recover_t)
		arm_r_target = chop_pose
		elbow_r_target = 0.28 + absf(chop_pose) * 0.34
		arm_l_target = -0.34 if is_pickaxe else -0.28
		elbow_l_target = 0.24 if is_pickaxe else 0.18
	elif _action != "":
		var phase2 := clampf(_action_t / ACTION_DURATION, 0.0, 1.0)
		var strike := sin(phase2 * PI)
		arm_r_target = -0.65 * strike
		arm_l_target = -0.18 * strike

	var blend := clampf(delta * 13.0, 0.0, 1.0)

	# Idle ("parado"): slow breathing, a gentle weight shift and a small head
	# sway. Fades in only when standing still on the ground with no action, so
	# it never fights walking, crouching, swimming or tool animations.
	_idle_t += delta
	var idle_target := 1.0 if (
		_grounded and not _swimming and not _crouching and not _dead
		and _action == "" and _speed < 0.05
	) else 0.0
	_idle_weight = lerpf(_idle_weight, idle_target, clampf(delta * 4.0, 0.0, 1.0))
	var breath := sin(_idle_t * IDLE_BREATH_RATE)
	var sway := sin(_idle_t * IDLE_SWAY_RATE)
	arm_l_target += (breath * 0.045 + sway * 0.02) * _idle_weight
	arm_r_target += (breath * 0.045 - sway * 0.02) * _idle_weight
	elbow_l_target += (0.10 + breath * 0.03) * _idle_weight
	elbow_r_target += (0.10 + breath * 0.03) * _idle_weight
	leg_l_target += sway * 0.02 * _idle_weight
	leg_r_target -= sway * 0.02 * _idle_weight
	var idle_roll := sway * 0.014 * _idle_weight
	_rig.scale = Vector3(RIG_SCALE, RIG_SCALE * (1.0 + breath * 0.009 * _idle_weight), RIG_SCALE)
	_head.rotation.y = lerpf(_head.rotation.y, sin(_idle_t * IDLE_HEAD_RATE) * 0.07 * _idle_weight, blend)

	_leg_l.rotation.x = lerpf(_leg_l.rotation.x, leg_l_target, blend)
	_leg_r.rotation.x = lerpf(_leg_r.rotation.x, leg_r_target, blend)
	_arm_l.rotation.x = lerpf(_arm_l.rotation.x, arm_l_target, blend)
	_arm_r.rotation.x = lerpf(_arm_r.rotation.x, arm_r_target, blend)
	_elbow_l.rotation.x = lerpf(_elbow_l.rotation.x, elbow_l_target, blend)
	_elbow_r.rotation.x = lerpf(_elbow_r.rotation.x, elbow_r_target, blend)
	_knee_l.rotation.x = lerpf(_knee_l.rotation.x, knee_l_target, blend)
	_knee_r.rotation.x = lerpf(_knee_r.rotation.x, knee_r_target, blend)
	var bob := absf(sin(_time * 2.0)) * 0.035 * _speed if _grounded and not _crouching else 0.0
	_rig.position.y = lerpf(_rig.position.y, FOOT_LIFT + crouch_y + bob, blend)
	_rig.rotation.x = lerpf(_rig.rotation.x, body_lean + action_body_lean, blend)
	_rig.rotation.y = lerpf(_rig.rotation.y, action_body_twist, blend)
	_rig.position.x = lerpf(_rig.position.x, action_shift, blend)
	_head.rotation.x = lerpf(_head.rotation.x, -0.10 if _crouching else 0.0, blend)
	_rig.rotation.z = lerpf(_rig.rotation.z, (1.25 if _dead else 0.0) + action_body_roll + idle_roll, blend)


func _mat(color: Color) -> StandardMaterial3D:
	var key := color.to_rgba32()
	if _mat_cache.has(key):
		return _mat_cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.84
	_mat_cache[key] = material
	return material


func _ellipsoid(parent: Node3D, radii: Vector3, material: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	if not _mesh_cache.has("ellipsoid"):
		var mesh := SphereMesh.new()
		mesh.radius = 0.5
		mesh.height = 1.0
		mesh.radial_segments = 12
		mesh.rings = 8
		_mesh_cache["ellipsoid"] = mesh
	var node := MeshInstance3D.new()
	node.mesh = _mesh_cache["ellipsoid"]
	node.scale = radii * 2.0
	node.material_override = material
	node.position = pos
	node.rotation = rot
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if radii.length() < 0.07 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(node)
	return node


func _capsule(radius: float, height: float) -> CapsuleMesh:
	var key := "cap_%.3f_%.3f" % [radius, height]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 6
	_mesh_cache[key] = mesh
	return mesh


func _box(parent: Node3D, size: Vector3, material: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var key := "box_%.3f_%.3f_%.3f" % [size.x, size.y, size.z]
	if not _mesh_cache.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		_mesh_cache[key] = mesh
	return _part(parent, _mesh_cache[key], material, pos, rot)


func _part(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.rotation = rot
	parent.add_child(node)
	return node
