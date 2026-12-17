class_name ToolHand
extends Node3D

## First-person view of whatever the player is holding, plus the swing / draw
## animation. The fishing rod draws itself.

var _pivot: Node3D
var _items := {}
var _swing := -1.0
var _held := ""
var _arms: Node3D
var _arm_sleeve: StandardMaterial3D
var _arm_skin: StandardMaterial3D
var _first_person := true

const SWING_TIME := 0.38
## Heavy tools use a longer, snappier cartoon swing (matches the body animation).
const TOOL_SWING_TIME := 0.62
const AXE_SCALE := 1.5
const PICKAXE_SCALE := 1.55
const FP_POS := Vector3(0.40, -0.42, -0.62)
const TP_POS := Vector3(0.0, -0.28, -0.04)
const REST := Vector3(-0.15, 0.35, 0.0)
const BOW_REST := Vector3(0.0, 0.05, 0.12)
const SPEAR_REST := Vector3(-1.35, 0.12, 0.0)


func _ready() -> void:
	_pivot = Node3D.new()
	_pivot.name = "HandPivot"
	_pivot.position = _base_pos()
	_pivot.rotation = REST
	_pivot.scale = _base_scale()
	add_child(_pivot)
	_build_first_person_arms()
	_arms.visible = _first_person

	var wood := CritterBuilder.material(Color(0.45, 0.32, 0.19), 0.8)
	var stone := CritterBuilder.material(Color(0.42, 0.42, 0.40), 0.95)
	var steel := CritterBuilder.material(Color(0.62, 0.64, 0.66), 0.35)
	var lashing := CritterBuilder.material(Color(0.55, 0.47, 0.30), 0.9)
	var dark := CritterBuilder.material(Color(0.12, 0.10, 0.09), 0.7)

	var rock := _item("rock")
	var rmi := _part(rock, Flora.rock(71), null, Vector3.ZERO)
	rmi.scale = Vector3(0.11, 0.09, 0.11)

	# Stylised, oversized tools (original designs, chunky "toy-like" proportions):
	# warm wooden hafts with red grip wraps, gold fittings and a bright edge.
	var haft := CritterBuilder.material(Color(0.62, 0.38, 0.18), 0.75)
	var haft_dark := CritterBuilder.material(Color(0.40, 0.24, 0.12), 0.8)
	var wrap := CritterBuilder.material(Color(0.78, 0.16, 0.14), 0.7)
	var gold := CritterBuilder.material(Color(0.95, 0.72, 0.20), 0.35)
	var iron := CritterBuilder.material(Color(0.38, 0.44, 0.52), 0.45)
	var bright := CritterBuilder.material(Color(0.80, 0.86, 0.92), 0.25)
	var edge := StandardMaterial3D.new()
	edge.albedo_color = Color(0.55, 0.95, 1.0)
	edge.emission_enabled = true
	edge.emission = Color(0.30, 0.85, 0.95)
	edge.emission_energy_multiplier = 0.7
	edge.roughness = 0.2

	# Felling axe: wide crescent bit with flared horns, hammer poll, socket bands.
	var axe := _item("axe")
	axe.scale = Vector3.ONE * AXE_SCALE
	_part(axe, _cone(0.026, 0.030, 0.80), haft, Vector3(0, 0.24, 0))
	_part(axe, _cone(0.050, 0.044, 0.07), gold, Vector3(0, -0.17, 0))
	_part(axe, _cone(0.036, 0.036, 0.05), haft_dark, Vector3(0, -0.215, 0))
	for wrap_y in [-0.11, -0.05, 0.01, 0.07, 0.13]:
		_part(axe, _cone(0.034, 0.034, 0.032), wrap, Vector3(0, wrap_y, 0))
	_part(axe, _boxm(Vector3(0.13, 0.22, 0.15)), iron, Vector3(0, 0.60, 0))
	for band_y in [0.50, 0.70]:
		_part(axe, _boxm(Vector3(0.145, 0.028, 0.165)), gold, Vector3(0, band_y, 0))
	_part(axe, _boxm(Vector3(0.20, 0.22, 0.075)), bright, Vector3(-0.16, 0.60, 0))
	_part_rot(axe, _boxm(Vector3(0.15, 0.11, 0.075)), bright, Vector3(-0.235, 0.725, 0), 0.38)
	_part_rot(axe, _boxm(Vector3(0.15, 0.11, 0.075)), bright, Vector3(-0.235, 0.475, 0), -0.38)
	_part(axe, _boxm(Vector3(0.028, 0.40, 0.09)), edge, Vector3(-0.285, 0.60, 0))
	_part(axe, _boxm(Vector3(0.11, 0.15, 0.12)), iron, Vector3(0.12, 0.60, 0))
	_part(axe, _boxm(Vector3(0.03, 0.16, 0.13)), gold, Vector3(0.185, 0.60, 0))
	for rivet_y in [0.66, 0.54]:
		var rv := _part(axe, _cone(0.018, 0.018, 0.10), gold, Vector3(-0.07, rivet_y, 0))
		rv.rotation.x = PI * 0.5

	# Pickaxe: long haft, heavy socket, one curved pointed pick and one adze blade.
	var pickaxe := _item("pickaxe")
	pickaxe.scale = Vector3.ONE * PICKAXE_SCALE
	_part(pickaxe, _cone(0.024, 0.029, 0.86), haft, Vector3(0, 0.27, 0))
	_part(pickaxe, _cone(0.050, 0.044, 0.07), gold, Vector3(0, -0.18, 0))
	_part(pickaxe, _cone(0.036, 0.036, 0.05), haft_dark, Vector3(0, -0.225, 0))
	for wrap_y in [-0.12, -0.06, 0.0, 0.06, 0.12]:
		_part(pickaxe, _cone(0.033, 0.033, 0.032), wrap, Vector3(0, wrap_y, 0))
	var hy := 0.67
	_part(pickaxe, _boxm(Vector3(0.17, 0.19, 0.15)), iron, Vector3(0, hy, 0))
	for band_y in [hy - 0.10, hy + 0.10]:
		_part(pickaxe, _boxm(Vector3(0.185, 0.028, 0.165)), gold, Vector3(0, band_y, 0))
	# Pointed pick (-X): five tapered segments along a downward arc.
	var prev := Vector3(-0.08, hy, 0)
	for i in range(1, 6):
		var t := float(i) / 5.0
		var nxt := Vector3(-0.08 - 0.46 * t, hy - 0.17 * t * t, 0)
		var r0 := lerpf(0.050, 0.012, float(i - 1) / 5.0)
		var r1 := lerpf(0.050, 0.012, t)
		_taper(pickaxe, prev, nxt, r0, r1, bright if i < 5 else edge)
		prev = nxt
	# Adze blade (+X): short curved neck ending in a flat, wide chisel edge.
	var aprev := Vector3(0.08, hy, 0)
	for i in range(1, 4):
		var at := float(i) / 3.0
		var anxt := Vector3(0.08 + 0.26 * at, hy - 0.06 * at * at, 0)
		_taper(pickaxe, aprev, anxt, 0.046, 0.040, bright)
		aprev = anxt
	_part_rot(pickaxe, _boxm(Vector3(0.12, 0.16, 0.05)), bright, Vector3(0.375, hy - 0.07, 0), -0.25)
	_part_rot(pickaxe, _boxm(Vector3(0.022, 0.17, 0.06)), edge, Vector3(0.435, hy - 0.08, 0), -0.25)
	for rivet_x in [-0.045, 0.045]:
		var rv2 := _part(pickaxe, _cone(0.016, 0.016, 0.17), gold, Vector3(rivet_x, hy, 0))
		rv2.rotation.x = PI * 0.5

	var hatchet := _item("hatchet")
	_part(hatchet, _cyl(0.016, 0.02, 0.5), wood, Vector3(0, 0.14, 0))
	_part(hatchet, _boxm(Vector3(0.025, 0.1, 0.17)), steel, Vector3(0, 0.36, -0.07))

	var knife := _item("knife")
	_part(knife, _boxm(Vector3(0.03, 0.12, 0.035)), dark, Vector3(0, 0.02, 0))
	_part(knife, _boxm(Vector3(0.008, 0.2, 0.04)), steel, Vector3(0, 0.18, 0))

	var spear := _item("spear")
	_part(spear, _cyl(0.016, 0.02, 1.6), wood, Vector3(0, 0.45, 0))
	var tip := _part(spear, _cyl(0.0, 0.03, 0.14), stone, Vector3(0, 1.32, 0))
	tip.scale = Vector3(1.0, 1.0, 0.5)

	# Bow: two limbs bending away from the archer, a grip, and the string.
	var bow := _item("bow")
	var grip := Vector3(0, 0, -0.13)
	for sy in [-1.0, 1.0]:
		var mid := Vector3(0, sy * 0.3, -0.1)
		var end := Vector3(0, sy * 0.56, 0.0)
		_stick(bow, grip, mid, 0.016, wood)
		_stick(bow, mid, end, 0.012, wood)
	_part(bow, _cyl(0.022, 0.022, 0.14), dark, grip)
	_stick(bow, Vector3(0, 0.56, 0.0), Vector3(0, -0.56, 0.0), 0.003, lashing)

	show_item("")


func _build_first_person_arms() -> void:
	_arms = Node3D.new()
	_arms.name = "FirstPersonArms"
	add_child(_arms)
	# Own (unshared) materials so they can be recoloured per character.
	_arm_sleeve = StandardMaterial3D.new()
	_arm_sleeve.roughness = 0.8
	_arm_skin = StandardMaterial3D.new()
	_arm_skin.roughness = 0.85
	set_character("levy")
	var sleeve := _arm_sleeve
	var skin := _arm_skin
	for side in [-1.0, 1.0]:
		var upper := MeshInstance3D.new()
		var upper_mesh := CapsuleMesh.new()
		upper_mesh.radius = 0.105
		upper_mesh.height = 0.48
		upper.mesh = upper_mesh
		upper.material_override = sleeve
		upper.position = Vector3(side * 0.34, -0.48, -0.43)
		upper.rotation.z = side * -0.42
		upper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_arms.add_child(upper)
		var forearm := MeshInstance3D.new()
		var forearm_mesh := CapsuleMesh.new()
		forearm_mesh.radius = 0.075
		forearm_mesh.height = 0.40
		forearm.mesh = forearm_mesh
		forearm.material_override = skin
		forearm.position = Vector3(side * 0.23, -0.29, -0.63)
		forearm.rotation.z = side * -0.24
		forearm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_arms.add_child(forearm)


## Match the first-person arms to the selected protagonist (same palette as
## SolaraCharacterVisual).
func set_character(id: String) -> void:
	var is_isis := id.to_lower() == "isis"
	if _arm_sleeve != null:
		_arm_sleeve.albedo_color = Color(0.55, 0.20, 0.37) if is_isis else Color(0.13, 0.34, 0.57)
	if _arm_skin != null:
		_arm_skin.albedo_color = Color(0.78, 0.55, 0.40) if is_isis else Color(0.67, 0.43, 0.29)


func set_first_person(enabled: bool) -> void:
	_first_person = enabled
	if is_instance_valid(_arms):
		_arms.visible = enabled
	if is_instance_valid(_pivot):
		_pivot.position = _base_pos()
		_pivot.scale = _base_scale()
		_pivot.rotation = _rest()


func _item(key: String) -> Node3D:
	var n := Node3D.new()
	n.name = key
	_pivot.add_child(n)
	_items[key] = n
	return n


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if mat != null:
		mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A cylinder from `a` to `b`.
func _stick(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var mi := _part(parent, _cyl(r, r, a.distance_to(b)), mat, (a + b) * 0.5)
	var up := (b - a).normalized()
	var side := up.cross(Vector3.RIGHT)
	if side.length() < 0.01:
		side = up.cross(Vector3.FORWARD)
	side = side.normalized()
	mi.basis = Basis(up.cross(side), up, side)


static func _cone(top: float, bottom: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = 8
	c.rings = 1
	return c


func _part_rot(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_z: float) -> MeshInstance3D:
	var mi := _part(parent, mesh, mat, pos)
	mi.rotation.z = rot_z
	return mi


## A tapered cylinder from `a` (radius r0) to `b` (radius r1).
func _taper(parent: Node3D, a: Vector3, b: Vector3, r0: float, r1: float, mat: Material) -> void:
	var mi := _part(parent, _cone(r1, r0, a.distance_to(b)), mat, (a + b) * 0.5)
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD)
	if side.length() < 0.01:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	mi.basis = Basis(up.cross(side), up, side)


static func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = 6
	c.rings = 1
	return c


static func _boxm(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func show_item(item: String) -> void:
	_held = item
	for k in _items:
		_items[k].visible = k == item
	_pivot.rotation = _rest()


func _rest() -> Vector3:
	match _held:
		"bow": return BOW_REST
		"spear": return SPEAR_REST
	return REST


func swing() -> void:
	_swing = 0.0


func _base_pos() -> Vector3:
	return FP_POS if _first_person else TP_POS


func _base_scale() -> Vector3:
	return Vector3.ONE * (0.72 if _first_person else 0.42)


func _is_heavy_tool() -> bool:
	return _held == "axe" or _held == "pickaxe"


## Cartoon-style chop: wind up with anticipation, snap forward, freeze briefly
## on impact (with a little squash and rattle), then rebound back to rest.
## Returns the pitch arc in radians; positive = head swung forward and down.
static func heavy_arc(t: float, reach: float) -> float:
	var windup := -1.5 * reach
	var impact := 1.7 * reach
	if t < 0.30:
		var u := t / 0.30
		return windup * (1.0 - pow(1.0 - u, 3.0))
	if t < 0.46:
		var u2 := (t - 0.30) / 0.16
		return lerpf(windup, impact, u2 * u2)
	if t < 0.58:
		var u3 := (t - 0.46) / 0.12
		return impact + sin(u3 * PI * 5.0) * 0.05 * (1.0 - u3)
	var u4 := (t - 0.58) / 0.42
	return impact * (1.0 - smoothstep(0.0, 1.0, u4)) - sin(u4 * PI) * 0.12 * reach


func _process(delta: float) -> void:
	var rest := _rest()
	if _swing < 0.0:
		_pivot.rotation = _pivot.rotation.lerp(rest, clampf(delta * 10.0, 0.0, 1.0))
		return
	_swing += delta
	var duration := TOOL_SWING_TIME if _is_heavy_tool() else SWING_TIME
	var t := clampf(_swing / duration, 0.0, 1.0)
	var base_pos := _base_pos()
	var base_scale := _base_scale()
	if _held == "bow":
		# Kick back on release.
		_pivot.rotation = rest + Vector3(0.25 * (1.0 - t), 0, 0)
	elif _held == "spear":
		# Thrust forward.
		var k := sin(t * PI)
		_pivot.rotation = rest
		_pivot.position = base_pos + Vector3(0.0, 0.0, -0.35 * k)
	elif _is_heavy_tool():
		var reach := 1.12 if _held == "pickaxe" else 1.0
		var arc := heavy_arc(t, reach)
		_pivot.rotation = rest + Vector3(-arc, arc * 0.25, arc * 0.2)
		# Lunge forward during the strike, then settle back.
		var lunge := smoothstep(0.30, 0.46, t) * (1.0 - smoothstep(0.58, 0.85, t))
		_pivot.position = base_pos + Vector3(0.0, -0.05 * lunge, -0.16 * lunge)
		# Squash and stretch on the impact frame.
		var hit := smoothstep(0.44, 0.48, t) * (1.0 - smoothstep(0.50, 0.64, t))
		_pivot.scale = base_scale * Vector3(1.0 + 0.10 * hit, 1.0 - 0.12 * hit, 1.0 + 0.10 * hit)
	else:
		# Wind up, then chop forward and down.
		var arc2: float
		if t < 0.35:
			arc2 = -0.9 * (t / 0.35)
		else:
			arc2 = lerpf(-0.9, 1.2, smoothstep(0.35, 0.7, t)) * (1.0 - smoothstep(0.75, 1.0, t))
		_pivot.rotation = rest + Vector3(-arc2, arc2 * 0.25, arc2 * 0.2)
	if t >= 1.0:
		_swing = -1.0
		_pivot.position = base_pos
		_pivot.scale = base_scale
