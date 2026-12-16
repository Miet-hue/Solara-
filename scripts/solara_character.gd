class_name SolaraCharacter
extends Node3D

## Lightweight procedural protagonist. All parts are primitive meshes with
## explicit pivots, so animation can be driven directly from GDScript.
enum Identity { LEVY, ISIS }

@export var identity: Identity = Identity.LEVY

var _parts: Dictionary = {}
var _clock := 0.0
var _skin: StandardMaterial3D
var _hair: StandardMaterial3D
var _cloth: StandardMaterial3D
var _accent: StandardMaterial3D
var _dark: StandardMaterial3D
var _eye_white: StandardMaterial3D
var _iris: StandardMaterial3D

const BODY_HEIGHT := 1.82


func _ready() -> void:
	_build()


func set_identity(value: Identity) -> void:
	identity = value
	for child in get_children():
		child.queue_free()
	_parts.clear()
	_build()


func _material(color: Color, roughness := 0.82) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m


func _build() -> void:
	var is_isis := identity == Identity.ISIS
	_skin = _material(Color(0.66, 0.43, 0.29))
	_hair = _material(Color(0.16, 0.095, 0.055) if not is_isis else Color(0.20, 0.105, 0.065))
	_cloth = _material(Color(0.16, 0.34, 0.48) if not is_isis else Color(0.48, 0.22, 0.30))
	_accent = _material(Color(0.82, 0.55, 0.22) if not is_isis else Color(0.86, 0.64, 0.34))
	_dark = _material(Color(0.12, 0.105, 0.10))
	_eye_white = _material(Color(0.96, 0.94, 0.86), 0.35)
	_iris = _material(Color(0.16, 0.42, 0.68) if not is_isis else Color(0.28, 0.48, 0.30), 0.3)

	# Torso and pelvis. The visual body is separate from the physics capsule.
	_sphere(self, "Torso", Vector3(0, 1.02, 0), Vector3(0.39, 0.48, 0.25), _cloth)
	_sphere(self, "Chest", Vector3(0, 1.28, 0), Vector3(0.34, 0.28, 0.24), _cloth)
	_sphere(self, "Belt", Vector3(0, 0.69, 0), Vector3(0.31, 0.13, 0.22), _accent)
	_sphere(self, "Neck", Vector3(0, 1.48, 0), Vector3(0.13, 0.16, 0.13), _skin)

	var head := Node3D.new()
	head.name = "HeadPivot"
	head.position = Vector3(0, 1.61, 0)
	add_child(head)
	_parts["head"] = head
	_sphere(head, "Head", Vector3(0, 0.13, 0), Vector3(0.36, 0.42, 0.33), _skin)
	_sphere(head, "HairCap", Vector3(0, 0.43, 0.025), Vector3(0.37, 0.16, 0.34), _hair)
	# Simple front fringe, kept as one low-cost mesh.
	if is_isis:
		_sphere(head, "HairFringe", Vector3(0, 0.32, -0.245), Vector3(0.30, 0.18, 0.12), _hair)
	else:
		_sphere(head, "HairFringe", Vector3(0, 0.34, -0.25), Vector3(0.22, 0.10, 0.10), _hair)
	for side in [-1.0, 1.0]:
		_sphere(head, "Ear", Vector3(side * 0.35, 0.10, 0), Vector3(0.075, 0.11, 0.07), _skin)
		_sphere(head, "EyeWhite", Vector3(side * 0.135, 0.18, -0.285), Vector3(0.092, 0.12, 0.055), _eye_white)
		_sphere(head, "Iris", Vector3(side * 0.135, 0.18, -0.333), Vector3(0.052, 0.071, 0.026), _iris)
		_sphere(head, "Pupil", Vector3(side * 0.135, 0.18, -0.354), Vector3(0.025, 0.043, 0.014), _dark)
		_sphere(head, "Brow", Vector3(side * 0.14, 0.315, -0.29), Vector3(0.105, 0.026, 0.035), _hair)
	_sphere(head, "Cheek", Vector3(side * 0.22, 0.015, -0.255), Vector3(0.065, 0.045, 0.025), _accent)
	_sphere(head, "HairSide", Vector3(side * 0.31, 0.26, 0.02), Vector3(0.09, 0.24, 0.25), _hair)
	_sphere(head, "Hand", Vector3.ZERO, Vector3.ONE * 0.001, _skin)
	_sphere(head, "EyeHighlight", Vector3(side * 0.15, 0.205, -0.36), Vector3(0.018, 0.022, 0.012), _eye_white)
	_sphere(head, "Nostril", Vector3(side * 0.035, 0.075, -0.39), Vector3(0.018, 0.015, 0.012), _dark)
	_sphere(head, "Mouth", Vector3(0, -0.055, -0.318), Vector3(0.095, 0.025, 0.025), _dark)
	_sphere(head, "Nose", Vector3(0, 0.07, -0.36), Vector3(0.065, 0.075, 0.065), _skin)

	# Articulated limbs: each segment is a child of a joint at its upper end.
	_make_limb("arm_l", Vector3(-0.39, 1.34, 0), 0.34, 0.31, _skin, true)
	_make_limb("arm_r", Vector3(0.39, 1.34, 0), 0.34, 0.31, _skin, true)
	_make_limb("forearm_l", Vector3(-0.39, 1.00, 0), 0.31, 0.29, _skin, true)
	_make_limb("forearm_r", Vector3(0.39, 1.00, 0), 0.31, 0.29, _skin, true)
	_make_limb("leg_l", Vector3(-0.17, 0.65, 0), 0.39, 0.36, _cloth, false)
	_make_limb("leg_r", Vector3(0.17, 0.65, 0), 0.39, 0.36, _cloth, false)
	_make_limb("shin_l", Vector3(-0.17, 0.26, 0), 0.37, 0.34, _skin, false)
	_make_limb("shin_r", Vector3(0.17, 0.26, 0), 0.37, 0.34, _skin, false)
	_sphere(self, "FootL", Vector3(-0.17, 0.075, -0.09), Vector3(0.15, 0.09, 0.25), _accent)
	_sphere(self, "FootR", Vector3(0.17, 0.075, -0.09), Vector3(0.15, 0.09, 0.25), _accent)


func _sphere(parent: Node3D, node_name: String, pos: Vector3, scale: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	node.mesh = mesh
	node.scale = scale
	node.position = pos
	node.material_override = mat
	parent.add_child(node)
	return node


func _make_limb(key: String, origin: Vector3, length: float, radius: float, mat: Material, arm: bool) -> void:
	var pivot := Node3D.new()
	pivot.name = key.capitalize()
	pivot.position = origin
	add_child(pivot)
	var mesh_node := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = length
	mesh_node.mesh = capsule
	mesh_node.position.y = -length * 0.48
	mesh_node.material_override = mat
	pivot.add_child(mesh_node)
	_parts[key] = pivot


## Procedural walk cycle. No imported clips or AnimationPlayer required.
func animate(delta: float, horizontal_speed: float, sprinting := false, crouching := false, grounded := true, swimming := false) -> void:
	var speed_ratio := clampf(horizontal_speed / 5.0, 0.0, 1.8)
	_clock += delta * (8.0 if sprinting else 5.5) * speed_ratio
	var stride := sin(_clock) * 0.62 * speed_ratio
	var arm_swing := sin(_clock + PI) * 0.48 * speed_ratio
	if swimming:
		stride = sin(_clock) * 0.28
		arm_swing = sin(_clock + PI) * 0.7
	if not grounded and not swimming:
		stride = -0.35
		arm_swing = 0.25
	var crouch_angle := 0.45 if crouching else 0.0
	_parts["leg_l"].rotation.x = lerpf(_parts["leg_l"].rotation.x, stride + crouch_angle, delta * 12.0)
	_parts["leg_r"].rotation.x = lerpf(_parts["leg_r"].rotation.x, -stride + crouch_angle, delta * 12.0)
	_parts["shin_l"].rotation.x = lerpf(_parts["shin_l"].rotation.x, maxf(0.0, -stride) * 0.8, delta * 12.0)
	_parts["shin_r"].rotation.x = lerpf(_parts["shin_r"].rotation.x, maxf(0.0, stride) * 0.8, delta * 12.0)
	_parts["arm_l"].rotation.x = lerpf(_parts["arm_l"].rotation.x, arm_swing, delta * 12.0)
	_parts["arm_r"].rotation.x = lerpf(_parts["arm_r"].rotation.x, -arm_swing, delta * 12.0)
	_parts["forearm_l"].rotation.x = lerpf(_parts["forearm_l"].rotation.x, -0.12 if not swimming else -0.7, delta * 10.0)
	_parts["forearm_r"].rotation.x = lerpf(_parts["forearm_r"].rotation.x, -0.12 if not swimming else -0.7, delta * 10.0)
	_parts["head"].rotation.x = lerpf(_parts["head"].rotation.x, -0.08 if crouching else 0.0, delta * 8.0)
	position.y = lerpf(position.y, 0.035 if horizontal_speed > 0.5 and grounded else 0.0, delta * 14.0)


func set_look_pitch(value: float) -> void:
	_parts["head"].rotation.x = clampf(value, -0.35, 0.35)
