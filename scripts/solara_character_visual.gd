class_name SolaraCharacterVisual
extends Node3D

## Lightweight, code-animated humanoid shared by Levy and Isis.
## Forward is -Z. Every limb rotates around a dedicated joint pivot.

const SKIN := Color(0.69, 0.43, 0.27)
const EYE_WHITE := Color(0.96, 0.96, 0.91)
const IRIS := Color(0.12, 0.42, 0.72)
const DARK := Color(0.10, 0.075, 0.06)

var character_id := "levy"
var _root := Node3D.new()
var _head := Node3D.new()
var _arm_l := Node3D.new()
var _arm_r := Node3D.new()
var _leg_l := Node3D.new()
var _leg_r := Node3D.new()
var _time := 0.0
var _speed := 0.0
var _grounded := true
var _crouching := false
var _swimming := false
var _dead := false

var _skin_mat: StandardMaterial3D
var _cloth_mat: StandardMaterial3D
var _pants_mat: StandardMaterial3D
var _hair_mat: StandardMaterial3D


func _ready() -> void:
	_build()


func configure(id: String) -> void:
	character_id = "isis" if id.to_lower() == "isis" else "levy"
	if is_inside_tree():
		for child in get_children():
			child.queue_free()
		_build()


func set_look_pitch(value: float) -> void:
	_head.rotation.x = clampf(value, -0.8, 0.8)


func set_motion(speed: float, grounded: bool, crouching: bool, swimming: bool, dead: bool = false) -> void:
	_speed = clampf(speed / 6.0, 0.0, 1.5)
	_grounded = grounded
	_crouching = crouching
	_swimming = swimming
	_dead = dead


func _build() -> void:
	_skin_mat = _mat(SKIN)
	_cloth_mat = _mat(Color(0.16, 0.34, 0.55) if character_id == "levy" else Color(0.55, 0.22, 0.38))
	_pants_mat = _mat(Color(0.16, 0.18, 0.23))
	_hair_mat = _mat(Color(0.075, 0.055, 0.045) if character_id == "levy" else Color(0.20, 0.10, 0.055))

	_root = Node3D.new()
	_root.name = "AnimatedRig"
	add_child(_root)

	# Rounded torso and pelvis, deliberately separate from the collision capsule.
	_part(_root, _capsule(0.29, 0.72), _cloth_mat, Vector3(0, 1.05, 0))
	_part(_root, _sphere(Vector3(0.29, 0.22, 0.20)), _pants_mat, Vector3(0, 0.67, 0))

	_head = Node3D.new()
	_head.name = "HeadJoint"
	_head.position = Vector3(0, 1.66, 0)
	_root.add_child(_head)
	_part(_head, _sphere(Vector3(0.34, 0.38, 0.31)), _skin_mat, Vector3(0, 0.04, 0))
	_part(_head, _sphere(Vector3(0.12, 0.10, 0.10)), _skin_mat, Vector3(0, -0.04, -0.29))
	# Eyes, irises and pupils face toward -Z.
	for side in [-1.0, 1.0]:
		var x := side * 0.13
		_part(_head, _sphere(Vector3(0.085, 0.105, 0.055)), _mat(EYE_WHITE), Vector3(x, 0.10, -0.274))
		_part(_head, _sphere(Vector3(0.047, 0.065, 0.025)), _mat(IRIS), Vector3(x, 0.10, -0.322))
		_part(_head, _sphere(Vector3(0.023, 0.04, 0.014)), _mat(DARK), Vector3(x, 0.10, -0.342))
		_part(_head, _capsule(0.027, 0.17), _hair_mat, Vector3(x, 0.245, -0.27), Vector3(0, 0, side * -0.16))
	_part(_head, _capsule(0.025, 0.20), _mat(Color(0.30, 0.12, 0.10)), Vector3(0, -0.13, -0.285), Vector3(0, 0, PI * 0.5))
	# Simple hair cap keeps the face readable and cheap to animate.
	_part(_head, _sphere(Vector3(0.345, 0.18, 0.32)), _hair_mat, Vector3(0, 0.28, 0.035))

	_arm_l = _make_arm(-1.0)
	_arm_r = _make_arm(1.0)
	_leg_l = _make_leg(-1.0)
	_leg_r = _make_leg(1.0)


func _make_arm(side: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = "LeftShoulder" if side < 0.0 else "RightShoulder"
	pivot.position = Vector3(side * 0.34, 1.34, 0)
	_root.add_child(pivot)
	_part(pivot, _capsule(0.105, 0.48), _cloth_mat, Vector3(0, -0.25, 0))
	var elbow := Node3D.new()
	elbow.name = "Elbow"
	elbow.position = Vector3(0, -0.48, 0)
	pivot.add_child(elbow)
	_part(elbow, _capsule(0.085, 0.43), _skin_mat, Vector3(0, -0.22, 0))
	_part(elbow, _sphere(Vector3(0.085, 0.09, 0.075)), _skin_mat, Vector3(0, -0.46, -0.015))
	return pivot


func _make_leg(side: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = "LeftHip" if side < 0.0 else "RightHip"
	pivot.position = Vector3(side * 0.15, 0.64, 0)
	_root.add_child(pivot)
	_part(pivot, _capsule(0.13, 0.48), _pants_mat, Vector3(0, -0.25, 0))
	var knee := Node3D.new()
	knee.name = "Knee"
	knee.position = Vector3(0, -0.48, 0)
	pivot.add_child(knee)
	_part(knee, _capsule(0.105, 0.43), _pants_mat, Vector3(0, -0.22, 0))
	_part(knee, _sphere(Vector3(0.12, 0.075, 0.20)), _skin_mat, Vector3(0, -0.46, -0.07))
	return pivot


func _process(delta: float) -> void:
	_time += delta * (5.5 + _speed * 2.0)
	var swing := sin(_time) * 0.62 * _speed if _grounded and not _swimming else 0.0
	var arm_swing := -swing * 0.75
	if _swimming:
		arm_swing = sin(_time) * 0.28
		swing = sin(_time) * 0.20
	var blend := clampf(delta * 12.0, 0.0, 1.0)
	_leg_l.rotation.x = lerpf(_leg_l.rotation.x, swing, blend)
	_leg_r.rotation.x = lerpf(_leg_r.rotation.x, -swing, blend)
	_arm_l.rotation.x = lerpf(_arm_l.rotation.x, arm_swing, blend)
	_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -arm_swing, blend)
	var body_y := -0.18 if _crouching else (0.0 if not _dead else -0.25)
	_root.position.y = lerpf(_root.position.y, body_y + (absf(sin(_time * 2.0)) * 0.045 * _speed if _grounded else 0.0), blend)
	_head.rotation.x = lerpf(_head.rotation.x, -0.12 if _crouching else 0.0, blend)
	_root.rotation.z = lerpf(_root.rotation.z, 1.25 if _dead else 0.0, blend)


func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	return material


func _sphere(size: Vector3) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = maxf(size.x, size.z)
	mesh.height = size.y * 2.0
	mesh.radial_segments = 12
	mesh.rings = 8
	return mesh


func _capsule(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 6
	return mesh


func _part(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.rotation = rot
	parent.add_child(node)
	return node
