class_name RemotePlayer
extends Node3D

## Another person in the game, as seen on this machine. Moves smoothly toward
## the last state they sent. On the host it also stands in for them in the
## bear's senses: noise, scent, and taking hits (forwarded to their machine).

var peer_id := 0
var player_name := ""
var alive := true
var god_mode := false
var swimming := false
var crouching := false
var sprinting := false
var airborne := false
var noise := 1.0
var scent := 0.0
var held := ""
var net: NetSync

var _target_pos := Vector3.ZERO
var _target_yaw := 0.0
var _pitch := 0.0
var _has_state := false
var _visual: SolaraCharacterVisual
var character_id := "levy"
var _label: Label3D
var _bob := 0.0
var _swing_parity := false
var _tool: ToolHand
var _tool_shown := "?"

const COLORS := [Color(0.80, 0.33, 0.25), Color(0.25, 0.50, 0.80), Color(0.85, 0.70, 0.25),
	Color(0.45, 0.70, 0.35), Color(0.65, 0.40, 0.75), Color(0.30, 0.70, 0.70), Color(0.85, 0.50, 0.60)]


func setup(id: int, name_text: String, n: NetSync, selected_character := "levy") -> void:
	peer_id = id
	player_name = name_text
	net = n
	character_id = Session.normalize_character(str(selected_character))
	add_to_group("players")
	var col: Color = COLORS[absi(id) % COLORS.size()]

	_visual = SolaraCharacterVisual.new()
	_visual.name = "RemoteCharacterVisual"
	_visual.configure(character_id)
	add_child(_visual)
	_mount_tool()

	_label = Label3D.new()
	_label.text = player_name
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.fixed_size = true
	_label.pixel_size = 0.0022
	_label.font_size = 28
	_label.outline_size = 8
	_label.position = Vector3(0, 2.15, 0)
	add_child(_label)


func set_character(id: String) -> void:
	character_id = Session.normalize_character(id)
	if is_instance_valid(_visual):
		# configure() rebuilds the rig and frees the old hand joint with it.
		if _tool != null and _tool.get_parent() != null:
			_tool.get_parent().remove_child(_tool)
		_visual.configure(character_id)
		_mount_tool()


## Hold the same tool models as the local player, on the right hand joint.
func _mount_tool() -> void:
	if not is_instance_valid(_visual) or _visual.get_tool_mount() == null:
		return
	if _tool == null:
		_tool = ToolHand.new()
		_tool.name = "RemoteToolHand"
		_tool.set_first_person(false)
	_visual.get_tool_mount().add_child(_tool)
	_tool.position = Vector3(0.0, -0.43, -0.06)
	_tool_shown = "?"


func is_alive() -> bool:
	return alive


func noise_level() -> float:
	return noise


func scent_bonus() -> float:
	return scent


## Only happens on the host: pass the blow on to that player's own game.
func take_damage(amount: float, from: Vector3) -> void:
	if is_instance_valid(net) and alive and peer_id > 1:
		# Defer the RPC out of the bear physics callback; the host owns damage
		# routing and the client applies it to its local PlayerController.
		net.call_deferred("send_hurt", peer_id, amount, from)


func apply_state(pos: Vector3, yaw: float, pitch: float, flags: int, n: float, sc: float, item: String) -> void:
	_target_pos = pos
	_target_yaw = yaw
	_pitch = pitch
	alive = flags & 1 != 0
	crouching = flags & 2 != 0
	swimming = flags & 4 != 0
	sprinting = flags & 8 != 0
	airborne = flags & 16 != 0
	noise = n
	scent = sc
	held = item
	var parity := flags & 32 != 0
	if _has_state and parity != _swing_parity and alive and is_instance_valid(_visual):
		_visual.play_action("punch" if held == "rod" or held == "" else held)
	_swing_parity = parity
	if not _has_state:
		_has_state = true
		global_position = pos
		rotation.y = yaw


func _process(delta: float) -> void:
	if not _has_state:
		return
	var prev := global_position
	global_position = global_position.lerp(_target_pos, clampf(delta * 12.0, 0.0, 1.0))
	rotation.y = lerp_angle(rotation.y, _target_yaw, clampf(delta * 12.0, 0.0, 1.0))
	var step := global_position - prev
	var horizontal_speed := Vector3(step.x, 0.0, step.z).length() / maxf(delta, 0.0001)
	var vertical_speed := step.y / maxf(delta, 0.0001)
	_visual.set_look_pitch(_pitch)
	_visual.set_motion(horizontal_speed, not airborne, crouching, swimming, not alive, sprinting, vertical_speed)
	# Show the held tool once its rig is ready (the node may enter the tree later).
	var want := "" if held == "rod" else held
	if _tool != null and _tool.is_node_ready() and want != _tool_shown:
		_tool.show_item(want)
		_tool_shown = want
	_label.text = player_name if alive else player_name + " (down)"
