class_name PlayerController
extends CharacterBody3D

const InputSettings = preload("res://scripts/input_settings.gd")

## The player. In survival mode they walk, sneak, swim, get hungry and can be
## mauled; in sandbox mode (god_mode) they are an invulnerable observer who can
## fly. Keyboard bindings are loaded through InputSettings for desktop and Android.

signal hurt(amount)
signal died(cause)
signal ate(kind, sick)
signal status(text)

const WALK := 5.0
const SPRINT := 9.0            # deliberately slower than the bear's charge
const CROUCH := 2.4
const SWIM := 3.0
const SWIM_FAST := 4.6
const FLY := 26.0
const FLY_FAST := 85.0
const JUMP := 8.0
const GRAVITY := 26.0
const ACCEL_GROUND := 14.0
const ACCEL_AIR := 4.0
const MOUSE_SENS := 0.0024

## Water deeper than this (at the player's column) means swimming.
const SWIM_DEPTH := 1.15
## Body origin sits this far under the surface while swimming (eyes just above).
const SWIM_SINK := 1.45

const MAX_HEALTH := 100.0
const MAX_STAMINA := 100.0
const MAX_HUNGER := 100.0
const HUNGER_RATE := MAX_HUNGER / 480.0   # full to empty in 8 minutes
const STARVE_DAMAGE := 1.5                # per second once hunger hits zero
const DROWN_DAMAGE := 12.0                # per second, swimming with no stamina
const REGEN := 1.2                        # health per second when fed and unhurt
const SPRINT_DRAIN := 10.0
const SWIM_DRAIN := 3.2
const STAMINA_REGEN := 16.0
const EXHAUSTED_UNTIL := 30.0             # stamina needed before sprinting again

const MAX_WARMTH := 100.0
const FREEZE_DAMAGE := 2.0               # per second once warmth hits zero
const RAIN_CHILL := 0.9                  # warmth per second lost in full rain, unsheltered
const NIGHT_CHILL := 0.3                 # ...and out in the open at night
const WATER_CHILL := 0.8
const FIRE_HEAT := 4.0
const SHELTER_HEAT := 0.8
const SUN_HEAT := 0.4

const MAX_THIRST := 100.0
const THIRST_RATE := MAX_THIRST / 420.0  # full to empty in 7 minutes
const THIRST_DAMAGE := 2.0
const SIP := 25.0                         # thirst per mouthful from a bottle
const LAKE_DRINK := 35.0
const SIPS_PER_BOTTLE := 4
const BLEED_DAMAGE := 1.2                 # per second while bleeding
const BLEED_TIME := 22.0                  # seconds a bear wound bleeds unbandaged
const BANDAGE_HEAL := 25.0
const SICK_TIME := 90.0

var flying := false
var god_mode := false
var head: Node3D
var spring_arm: SpringArm3D
var camera: Camera3D
var character_visual: SolaraCharacterVisual
var character_id := "levy"
var rod: FishingRod
var hand: ToolHand
var world_hand: ToolHand
var pitch := 0.0
var mobile_move := Vector2.ZERO
var mobile_look_sensitivity := 0.004
var camera_yaw := 0.0
var shift_lock_enabled := false

const CAMERA_THIRD := 0
const CAMERA_FIRST := 1
const CAMERA_SECOND := 2
var camera_mode := CAMERA_THIRD

var alive := true
var health := MAX_HEALTH
var stamina := MAX_STAMINA
var hunger := MAX_HUNGER
var crouching := false
var swimming := false
var sprinting := false
var exhausted := false
var warmth := MAX_WARMTH
var thirst := MAX_THIRST
var bleeding := 0.0             # seconds of bleeding left
var sick := 0.0                 # seconds of food poisoning left
var water_sips := 0             # carried in bottles
var inv := {
	"rock": 0, "branch": 0, "log": 0, "plank": 0,
	"raw_trout": 0, "cooked_trout": 0, "raw_pike": 0, "cooked_pike": 0,
	"raw_meat": 0, "cooked_meat": 0, "canned_food": 0,
	"bandage": 0, "bottle": 0, "arrow": 0,
}
## Tools and weapons owned, name -> remaining uses.
var tools := {}
var held := "rod"               # "rod", "rock", or a key of `tools`
var fish_caught := 0
var death_cause := ""

# Set by the world every frame - what the surroundings are doing to you.
var env_rain := 0.0
var env_night := 0.0
var sheltered := false
var fire_heat := 0.0

var audio: AudioDirector
var terrain: ForestTerrain
var _step_accum := 0.0
var _since_hurt := 99.0
var _since_sprint := 99.0
var _shake := 0.0
var _death_t := 0.0
var _head_y := 1.65

const STEP_STRIDE := 2.3   # metres of travel per footfall
const HEAD_STAND := 1.65
const HEAD_CROUCH := 1.0


func _ready() -> void:
	InputSettings.ensure_actions()
	mobile_look_sensitivity = InputSettings.mobile_look_sensitivity()
	add_to_group("players")
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	shape.shape = cap
	shape.position = Vector3(0, 0.9, 0)
	add_child(shape)

	head = Node3D.new()
	head.name = "CameraPivot"
	head.position = Vector3(0, HEAD_STAND, 0)
	add_child(head)

	# Third-person camera: the spring arm shortens automatically when geometry
	# blocks the view, preventing the camera from clipping through walls.
	spring_arm = SpringArm3D.new()
	spring_arm.name = "ThirdPersonSpringArm"
	spring_arm.spring_length = 5.2
	spring_arm.margin = 0.25
	spring_arm.collision_mask = 1
	var camera_clearance := SphereShape3D.new()
	camera_clearance.radius = 0.28
	spring_arm.shape = camera_clearance
	head.add_child(spring_arm)

	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	camera.fov = 72.0
	camera.near = 0.08
	camera.far = float(SOLARAPerformance.current().camera_far)
	spring_arm.add_child(camera)

	character_visual = SolaraCharacterVisual.new()
	character_visual.name = "LevyVisual"
	character_visual.configure(character_id)
	add_child(character_visual)

	# Keep the pointer available on Android; clicking the game view captures it.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE




func set_character(id: String) -> void:
	character_id = "isis" if id.to_lower() == "isis" else "levy"
	if is_instance_valid(character_visual):
		character_visual.configure(character_id)


func cycle_camera_mode() -> void:
	camera_mode = (camera_mode + 1) % 3
	_apply_camera_mode()
	var names := ["Terceira pessoa", "Primeira pessoa", "Segunda pessoa"]
	status.emit("Câmera: " + names[camera_mode])


func _apply_camera_mode() -> void:
	if not is_instance_valid(camera) or not is_instance_valid(spring_arm):
		return
	var first_person := camera_mode == CAMERA_FIRST
	var second_person := camera_mode == CAMERA_SECOND
	if is_instance_valid(character_visual):
		character_visual.set_first_person_hidden(first_person)
	spring_arm.spring_length = 0.06 if first_person else (4.4 if second_person else 5.2)
	spring_arm.rotation.y = PI if second_person else 0.0
	# Keep the first-person eye point clear of the head mesh and let the
	# dedicated hand rig occupy the lower view; the local body is hidden below.
	camera.position = Vector3(0.0, 0.0, -0.06) if first_person else Vector3.ZERO
	camera.fov = 78.0 if first_person else 72.0
	if is_instance_valid(hand):
		hand.visible = first_person
	if is_instance_valid(world_hand):
		world_hand.visible = not first_person and held != "rod"
	if is_instance_valid(rod):
		rod.set_first_person(first_person)


func setup_rod(m: WildlifeManager) -> void:
	rod = FishingRod.new()
	rod.name = "FishingRod"
	camera.add_child(rod)
	rod.setup(self, terrain, m)
	hand = ToolHand.new()
	hand.name = "FirstPersonToolHand"
	camera.add_child(hand)
	hand.set_first_person(true)
	world_hand = ToolHand.new()
	world_hand.name = "WorldToolHand"
	character_visual.get_tool_mount().add_child(world_hand)
	world_hand.set_first_person(false)
	world_hand.position = Vector3(0.0, -0.43, -0.06)
	_apply_camera_mode()


## Switch the held tool, if the player actually has it.
func equip(item: String) -> bool:
	match item:
		"rock":
			if int(inv.rock) <= 0:
				return false
		"rod":
			pass
		_:
			if not tools.has(item):
				return false
	if held == item:
		return true
	if held == "rod" and rod != null:
		rod.cancel()
	held = item
	if is_instance_valid(hand):
		hand.show_item(item if item != "rod" else "")
	if is_instance_valid(world_hand):
		world_hand.show_item(item if item != "rod" else "")
	_apply_camera_mode()
	return true


func is_alive() -> bool:
	return alive


func set_god_mode(on: bool) -> void:
	god_mode = on
	if not on and flying:
		flying = false


## How loud the player is right now, as a multiplier on the bear's hearing.
func noise_level() -> float:
	if swimming:
		return 0.8
	if crouching:
		return 0.45
	var speed := Vector2(velocity.x, velocity.z).length()
	if speed < 0.5:
		return 0.7
	if sprinting:
		return 1.6
	return 1.0


func smelly_count() -> int:
	var n := 0
	for k in Items.SMELLY:
		n += int(inv[k])
	return n


## Extra metres of detection radius from the fish and meat the player carries.
func scent_bonus() -> float:
	return minf(smelly_count() * 9.0, 36.0)


func add_fish(kind: String) -> void:
	inv["raw_" + kind] += 1
	fish_caught += 1


## Add loot or crafted goods. Tools replace a worn copy with a fresh one.
func add_item(key: String, n := 1) -> void:
	if Items.TOOLS.has(key):
		tools[key] = maxi(int(tools.get(key, 0)), int(Items.TOOLS[key].uses))
		return
	inv[key] = int(inv.get(key, 0)) + n


func food_count() -> int:
	var n := 0
	for k in Items.FOOD:
		n += int(inv[k])
	return n


## Eat the best food carried. Returns what was eaten, or "".
func eat() -> String:
	if not alive:
		return ""
	var kind := ""
	for k in Items.FOOD:
		if int(inv[k]) > 0:
			kind = k
			break
	if kind == "":
		return ""
	inv[kind] -= 1
	var food: Dictionary = Items.FOOD[kind]
	hunger = minf(hunger + float(food.hunger), MAX_HUNGER)
	health = minf(health + float(food.health), MAX_HEALTH)
	thirst = minf(thirst + float(food.get("thirst", 0.0)), MAX_THIRST)
	var got_sick := randf() < float(food.sick)
	if got_sick:
		sick = SICK_TIME
	ate.emit(kind, got_sick)
	return kind


## Drink from the lake (unlimited) or a bottle (one sip).
func drink_lake() -> void:
	thirst = minf(thirst + LAKE_DRINK, MAX_THIRST)


func drink_bottle() -> bool:
	if water_sips <= 0 or not alive:
		return false
	water_sips -= 1
	thirst = minf(thirst + SIP, MAX_THIRST)
	return true


func fill_bottles() -> bool:
	var cap := int(inv.bottle) * SIPS_PER_BOTTLE
	if cap <= 0 or water_sips >= cap:
		return false
	water_sips = cap
	return true


func use_bandage() -> bool:
	if int(inv.bandage) <= 0 or not alive:
		return false
	if bleeding <= 0.0 and health >= MAX_HEALTH:
		return false
	inv.bandage -= 1
	bleeding = 0.0
	health = minf(health + BANDAGE_HEAL, MAX_HEALTH)
	return true


## Hotbar order: only what the player actually has.
func hotbar() -> Array:
	var out := ["rod"]
	if int(inv.rock) > 0:
		out.append("rock")
	for t in Items.HOTBAR_ORDER:
		if tools.has(t):
			out.append(t)
	out.resize(mini(out.size(), 5))
	return out


## Spend one use of the held tool; drops back to bare hands when it breaks.
func wear_tool() -> bool:
	if not tools.has(held):
		return false
	tools[held] -= 1
	if tools[held] <= 0:
		tools.erase(held)
		equip("rod")
		return true
	return false


func take_damage(amount: float, from: Vector3) -> void:
	if god_mode or not alive:
		return
	health -= amount
	_since_hurt = 0.0
	_shake = minf(_shake + amount / 40.0, 1.0)
	var knock := global_position - from
	knock.y = 0.0
	if knock.length() > 0.01:
		velocity += knock.normalized() * 9.0
	velocity.y = maxf(velocity.y, 3.5)
	# Claws open wounds that keep bleeding until bandaged.
	if amount >= 15.0:
		bleeding = maxf(bleeding, BLEED_TIME)
	hurt.emit(amount)
	if health <= 0.0:
		_die("bear")


## Online respawn: fresh vitals, empty pockets.
func respawn_at(pos: Vector3) -> void:
	alive = true
	health = MAX_HEALTH
	stamina = MAX_STAMINA
	hunger = MAX_HUNGER
	thirst = MAX_THIRST
	warmth = MAX_WARMTH
	bleeding = 0.0
	sick = 0.0
	water_sips = 0
	exhausted = false
	for k in inv:
		inv[k] = 0
	tools.clear()
	tools["axe"] = int(Items.TOOLS["axe"].uses)
	tools["pickaxe"] = int(Items.TOOLS["pickaxe"].uses)
	held = "axe"
	if is_instance_valid(hand):
		hand.show_item("axe")
	if is_instance_valid(world_hand):
		world_hand.show_item("axe")
	_apply_camera_mode()
	death_cause = ""
	_death_t = 0.0
	pitch = 0.0
	_head_y = HEAD_STAND
	head.position.y = HEAD_STAND
	head.rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	global_position = pos


func _die(cause: String) -> void:
	if not alive:
		return
	alive = false
	health = 0.0
	death_cause = cause
	crouching = false
	if rod != null:
		rod.cancel()
	died.emit(cause)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if not alive:
			return
		_apply_look_delta(event.relative, MOUSE_SENS)
	elif event is InputEventMouseButton and event.pressed:
		if alive and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			# The click only recaptures the mouse - don't also swing or build.
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F3:
			cycle_camera_mode()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.is_action_pressed("fly_toggle") and god_mode:
			flying = not flying
			if flying:
				velocity.y = 0.0
		elif event.is_action_pressed("eat"):
			if alive and eat() == "":
				status.emit("You have nothing to eat")
		elif event.is_action_pressed("drink"):
			if alive:
				if drink_bottle():
					status.emit("You drink from your bottle")
				elif int(inv.bottle) > 0:
					status.emit("Your bottles are empty. Fill them at the lake (E)")
		elif event.is_action_pressed("bandage"):
			if alive:
				if use_bandage():
					status.emit("You bandage your wounds")
				elif int(inv.bandage) <= 0:
					status.emit("You have no bandages")


func _wish_dir() -> Vector3:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	input = (input + mobile_move).limit_length(1.0)
	return Vector3(input.x, 0.0, input.y).normalized()


func set_mobile_move(value: Vector2) -> void:
	mobile_move = value.limit_length(1.0)


func apply_mobile_look(delta: Vector2) -> void:
	if not alive:
		return
	_apply_look_delta(delta, mobile_look_sensitivity)


func _apply_look_delta(delta: Vector2, sensitivity: float) -> void:
	if shift_lock_enabled:
		rotate_y(-delta.x * sensitivity)
	else:
		camera_yaw = wrapf(camera_yaw - delta.x * sensitivity, -PI, PI)
		head.rotation.y = camera_yaw
	pitch = clampf(pitch - delta.y * sensitivity, -1.25, 1.25)
	head.rotation.x = pitch


func toggle_shift_lock() -> bool:
	shift_lock_enabled = not shift_lock_enabled
	if shift_lock_enabled:
		rotate_y(camera_yaw)
		camera_yaw = 0.0
		head.rotation.y = 0.0
	if is_instance_valid(character_visual):
		character_visual.rotation.y = 0.0
	return shift_lock_enabled


func _physics_process(delta: float) -> void:
	_since_hurt += delta
	_since_sprint += delta

	if not alive:
		_death_step(delta)
		return

	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	# Movement must not depend on mouse capture: Android may keep the pointer visible.
	var wish := _wish_dir()
	var fast := Input.is_action_pressed("sprint")

	if flying:
		_fly(wish, fast, captured, delta)
		_update_character_visual()
		_update_head(delta)
		return

	var depth := 0.0
	if terrain != null:
		depth = terrain.water_depth(global_position.x, global_position.z)
	swimming = depth > SWIM_DEPTH
	crouching = Input.is_action_pressed("crouch") and not swimming

	var moving := wish != Vector3.ZERO
	sprinting = fast and moving and not crouching and not swimming and not exhausted and stamina > 0.0

	var move_basis := global_transform.basis
	if not shift_lock_enabled:
		move_basis = move_basis * Basis(Vector3.UP, camera_yaw)
	var dir_flat := move_basis * wish
	dir_flat.y = 0.0
	dir_flat = dir_flat.normalized()

	var target_speed := WALK
	if swimming:
		target_speed = SWIM_FAST if (fast and stamina > 0.0) else SWIM
	elif crouching:
		target_speed = CROUCH
	elif sprinting:
		target_speed = SPRINT

	var accel := ACCEL_GROUND if (is_on_floor() or swimming) else ACCEL_AIR
	var horiz := Vector3(velocity.x, 0.0, velocity.z)
	horiz = horiz.move_toward(dir_flat * target_speed, accel * target_speed * delta)
	velocity.x = horiz.x
	velocity.z = horiz.z

	if swimming:
		# Float with the eyes just above the surface.
		var want_y := ForestTerrain.WATER_LEVEL - SWIM_SINK
		velocity.y = clampf((want_y - global_position.y) * 5.0, -4.0, 4.0)
	elif is_on_floor():
		if Input.is_action_just_pressed("jump") and not crouching:
			velocity.y = JUMP
		else:
			velocity.y = -1.0
	else:
		velocity.y -= GRAVITY * delta

	move_and_slide()
	if terrain != null and not flying:
		var ground_y := terrain.sample_height(global_position.x, global_position.z)
		if global_position.y < ground_y + 0.02 and not swimming:
			global_position.y = ground_y + 0.02
			velocity.y = maxf(velocity.y, 0.0)
	_vitals(delta, fast and swimming and moving)
	_update_character_visual()
	_orient_visual_to_velocity(delta)
	_update_head(delta)
	_footsteps(delta)


func _fly(wish: Vector3, fast: bool, _captured: bool, delta: float) -> void:
	swimming = false
	crouching = false
	sprinting = false
	var basis_cam := head.global_transform.basis
	var dir := (basis_cam * wish).normalized() if wish != Vector3.ZERO else Vector3.ZERO
	if Input.is_action_pressed("fly_up"):
		dir += Vector3.UP
	if Input.is_action_pressed("fly_down"):
		dir += Vector3.DOWN
	var speed := FLY_FAST if fast else FLY
	velocity = velocity.move_toward(dir.normalized() * speed if dir != Vector3.ZERO else Vector3.ZERO, 60.0 * delta)
	move_and_slide()


func _vitals(delta: float, swim_hard: bool) -> void:
	if god_mode:
		health = MAX_HEALTH
		stamina = MAX_STAMINA
		hunger = MAX_HUNGER
		warmth = MAX_WARMTH
		thirst = MAX_THIRST
		bleeding = 0.0
		sick = 0.0
		exhausted = false
		return

	# Stamina: spent sprinting and swimming, recovered on dry land.
	if sprinting:
		stamina -= SPRINT_DRAIN * delta
		_since_sprint = 0.0
	elif swimming:
		stamina -= SWIM_DRAIN * (2.0 if swim_hard else 1.0) * delta
		_since_sprint = 0.0
	elif _since_sprint > 0.8:
		stamina += STAMINA_REGEN * delta * (1.4 if crouching else 1.0)
	stamina = clampf(stamina, 0.0, MAX_STAMINA)
	if stamina <= 0.0:
		exhausted = true
	elif exhausted and stamina >= EXHAUSTED_UNTIL:
		exhausted = false

	# Food poisoning makes you burn through food and water and stops healing.
	var drain := 1.8 if sick > 0.0 else 1.0
	sick = maxf(sick - delta, 0.0)
	hunger = maxf(hunger - HUNGER_RATE * drain * delta, 0.0)
	thirst = maxf(thirst - THIRST_RATE * drain * delta, 0.0)

	if bleeding > 0.0:
		bleeding = maxf(bleeding - delta, 0.0)
		health -= BLEED_DAMAGE * delta
		_since_hurt = 0.0
		if health <= 0.0:
			_die("bled")
			return
	if thirst <= 0.0:
		health -= THIRST_DAMAGE * delta
		if health <= 0.0:
			_die("dehydrated")
			return

	# Warmth: rain, night air and the lake chill you; fire, shelter and sun warm you.
	var dw := 0.0
	if not sheltered:
		dw -= RAIN_CHILL * env_rain + NIGHT_CHILL * env_night
	if swimming:
		dw -= WATER_CHILL
	if fire_heat > 0.0:
		dw += FIRE_HEAT * fire_heat
	elif sheltered:
		dw += SHELTER_HEAT
	elif env_rain < 0.05 and env_night < 0.3:
		dw += SUN_HEAT
	warmth = clampf(warmth + dw * delta, 0.0, MAX_WARMTH)
	if warmth <= 0.0:
		health -= FREEZE_DAMAGE * delta
		_since_hurt = 0.0
		if health <= 0.0:
			_die("froze")
			return

	if swimming and stamina <= 0.0:
		health -= DROWN_DAMAGE * delta
		_since_hurt = 0.0
		if health <= 0.0:
			_die("drowned")
			return
	if hunger <= 0.0:
		health -= STARVE_DAMAGE * delta
		if health <= 0.0:
			_die("starved")
			return
	elif hunger > 40.0 and thirst > 25.0 and sick <= 0.0 and _since_hurt > 6.0:
		health = minf(health + REGEN * delta, MAX_HEALTH)


func play_tool_action(item: String) -> void:
	if is_instance_valid(character_visual):
		character_visual.play_action(item)


func _update_character_visual() -> void:
	if character_visual == null:
		return
	character_visual.set_motion(
		Vector2(velocity.x, velocity.z).length(),
		is_on_floor(),
		crouching,
		swimming,
		not alive,
		sprinting,
		velocity.y
	)


func _orient_visual_to_velocity(delta: float) -> void:
	if shift_lock_enabled or not is_instance_valid(character_visual):
		return
	var horizontal := Vector2(velocity.x, velocity.z)
	if horizontal.length_squared() < 0.12:
		return
	var target_global_yaw := atan2(-velocity.x, -velocity.z)
	var target_local_yaw := wrapf(target_global_yaw - global_rotation.y, -PI, PI)
	character_visual.rotation.y = lerp_angle(character_visual.rotation.y, target_local_yaw, clampf(delta * 12.0, 0.0, 1.0))


func _update_head(delta: float) -> void:
	var want := HEAD_CROUCH if crouching else HEAD_STAND
	_head_y = lerpf(_head_y, want, clampf(delta * 10.0, 0.0, 1.0))
	head.position.y = _head_y
	_apply_shake(delta)


func _process(_delta: float) -> void:
	if terrain == null or not is_instance_valid(camera) or camera_mode == CAMERA_FIRST:
		return
	var camera_floor := terrain.sample_height(camera.global_position.x, camera.global_position.z) + 0.45
	if camera.global_position.y < camera_floor:
		camera.global_position.y = camera_floor


func _apply_shake(delta: float) -> void:
	_shake = maxf(_shake - delta * 1.8, 0.0)
	var s := _shake * _shake * 0.18
	camera.h_offset = randf_range(-s, s)
	camera.v_offset = randf_range(-s, s)


## Slump to the ground and roll the view onto its side.
func _death_step(delta: float) -> void:
	_death_t += delta
	velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
	if death_cause == "drowned":
		velocity.y = -0.6
	elif is_on_floor():
		velocity.y = -1.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	_update_character_visual()
	var t := clampf(_death_t / 1.2, 0.0, 1.0)
	head.position.y = lerpf(_head_y, 0.35, t)
	head.rotation.z = lerpf(0.0, 1.2, t)
	head.rotation.x = lerpf(pitch, 0.15, t)
	_apply_shake(delta)


func _footsteps(delta: float) -> void:
	if audio == null or not is_on_floor() or swimming:
		_step_accum = STEP_STRIDE * 0.6   # land with a step on the next stride
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	if speed < 0.6:
		return
	_step_accum += speed * delta
	if _step_accum < STEP_STRIDE:
		return
	_step_accum = 0.0
	var wet := false
	if terrain != null:
		wet = terrain.water_depth(global_position.x, global_position.z) > -0.15
	# Sneaking is quieter.
	audio.footstep_at(global_position, wet, -8.0 if crouching else 0.0)
