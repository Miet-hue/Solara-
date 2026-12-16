class_name SolaraCharacter
extends Node3D

## Procedural third-person character rig.
## Temporary production scaffold until the authored Levy/Isis meshes and animations are added.

var head_pivot: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var torso: MeshInstance3D
var _phase := 0.0
var _dead := false


func setup(character_id: String) -> void:
	name = "CharacterVisual"
	var is_isis := character_id.to_lower() == "isis"
	var shirt := Color("b86f50") if is_isis else Color("397d78")
	var pants := Color("303c50") if is_isis else Color("45433d")
	var hair := Color("49352e") if is_isis else Color("292a2c")
	var skin := Color("d6a987")
	var shirt_mat := _mat(shirt, 0.82)
	var pants_mat := _mat(pants, 0.9)
	var hair_mat := _mat(hair, 0.95)
	var skin_mat := _mat(skin, 0.88)
	var boot_mat := _mat(Color("292b2b"), 0.95)

	# Pelvis and torso.
	var pelvis := _mesh(BoxMesh.new(), pants_mat, Vector3(0, 0.83, 0), Vector3(0.38, 0.28, 0.23))
	add_child(pelvis)
	torso = _mesh(CapsuleMesh.new(), shirt_mat, Vector3(0, 1.22, 0), Vector3(0.92, 1.0, 0.82))
	var torso_capsule := torso.mesh as CapsuleMesh
	torso_capsule.radius = 0.27
	torso_capsule.height = 0.82
	add_child(torso)

	# Neck and head pivot.
	var neck := _mesh(CylinderMesh.new(), skin_mat, Vector3(0, 1.68, 0), Vector3(0.13, 0.16, 0.13))
	add_child(neck)
	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0, 1.78, 0)
	add_child(head_pivot)
	var face := _mesh(SphereMesh.new(), skin_mat, Vector3(0, 0.10, 0), Vector3(0.34, 0.40, 0.32))
	head_pivot.add_child(face)
	var hair_cap := _mesh(SphereMesh.new(), hair_mat, Vector3(0, 0.23, 0.015), Vector3(0.37, 0.24, 0.35))
	head_pivot.add_child(hair_cap)
	var hair_back := _mesh(BoxMesh.new(), hair_mat, Vector3(0, 0.02, 0.13), Vector3(0.30, 0.29, 0.12))
	head_pivot.add_child(hair_back)
	# Simple face details, oriented toward -Z.
	var eye_mat := _mat(Color("302722"), 0.6)
	for side in [-1.0, 1.0]:
		var eye := _mesh(SphereMesh.new(), eye_mat, Vector3(side * 0.075, 0.13, -0.145), Vector3(0.035, 0.035, 0.02))
		head_pivot.add_child(eye)

	# Articulated arms.
	left_arm = _limb_pivot(Vector3(-0.34, 1.48, 0), 0.54, shirt_mat, skin_mat)
	right_arm = _limb_pivot(Vector3(0.34, 1.48, 0), 0.54, shirt_mat, skin_mat)
	add_child(left_arm)
	add_child(right_arm)

	# Articulated legs with boots.
	left_leg = _limb_pivot(Vector3(-0.12, 0.78, 0), 0.68, pants_mat, boot_mat)
	right_leg = _limb_pivot(Vector3(0.12, 0.78, 0), 0.68, pants_mat, boot_mat)
	add_child(left_leg)
	add_child(right_leg)


func _limb_pivot(at: Vector3, length: float, upper_mat: Material, lower_mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	var upper := _mesh(CapsuleMesh.new(), upper_mat, Vector3(0, -length * 0.24, 0), Vector3(0.19, length * 0.58, 0.19))
	var upper_capsule := upper.mesh as CapsuleMesh
	upper_capsule.radius = 0.095
	upper_capsule.height = length * 0.58
	pivot.add_child(upper)
	var lower := _mesh(CapsuleMesh.new(), lower_mat, Vector3(0, -length * 0.78, 0), Vector3(0.15, length * 0.48, 0.15))
	var lower_capsule := lower.mesh as CapsuleMesh
	lower_capsule.radius = 0.075
	lower_capsule.height = length * 0.48
	pivot.add_child(lower)
	return pivot


func _mesh(mesh: Mesh, material: Material, at: Vector3, dimensions: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = at
	mi.scale = dimensions
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi


func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m


func animate(delta: float, speed: float, crouching: bool, swimming: bool, alive: bool, look_pitch: float = 0.0) -> void:
	_phase += delta * lerpf(2.0, 10.0, clampf(speed / 7.0, 0.0, 1.0))
	var moving := speed > 0.35 and alive
	var swing := sin(_phase) * (0.65 if moving else 0.035)
	var target_arm := 0.0 if not moving else swing
	var target_leg := 0.0 if not moving else -swing
	if swimming:
		target_arm = sin(_phase * 0.7) * 0.45
		target_leg = sin(_phase * 0.7 + PI) * 0.25
	if crouching:
		target_arm *= 0.55
		target_leg *= 0.55
	left_arm.rotation.x = lerpf(left_arm.rotation.x, target_arm, clampf(delta * 12.0, 0.0, 1.0))
	right_arm.rotation.x = lerpf(right_arm.rotation.x, -target_arm, clampf(delta * 12.0, 0.0, 1.0))
	left_leg.rotation.x = lerpf(left_leg.rotation.x, target_leg, clampf(delta * 12.0, 0.0, 1.0))
	right_leg.rotation.x = lerpf(right_leg.rotation.x, -target_leg, clampf(delta * 12.0, 0.0, 1.0))
	head_pivot.rotation.x = lerpf(head_pivot.rotation.x, clampf(look_pitch * 0.25, -0.35, 0.35), clampf(delta * 8.0, 0.0, 1.0))
	var crouch_y := -0.22 if crouching else 0.0
	position.y = lerpf(position.y, crouch_y + (absf(sin(_phase * 2.0)) * 0.035 if moving else 0.0), clampf(delta * 10.0, 0.0, 1.0))
	var fall_angle := 1.35 if not alive else 0.0
	rotation.z = lerpf(rotation.z, fall_angle, clampf(delta * 3.0, 0.0, 1.0))
