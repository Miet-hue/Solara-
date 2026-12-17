extends SceneTree

## CAPETA: character switching keeps tools mounted and arms recoloured, and
## remote players mirror sprint, jump, swing and the held tool.

var world: Node


func _initialize() -> void:
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	_run()


func _check(ok: bool, text: String) -> bool:
	print("  %s %s" % ["PASS" if ok else "FAIL", text])
	return ok


func _run() -> void:
	await process_frame
	await process_frame
	var all_ok := true
	var p: PlayerController = world.player

	# Local player: switching protagonist rebuilds the rig but keeps the tool.
	p.set_character("isis")
	await process_frame
	var mount_ok := is_instance_valid(p.world_hand) and p.world_hand.get_parent() == p.character_visual.get_tool_mount()
	var isis_arms: bool = p.hand._arm_sleeve.albedo_color.is_equal_approx(Color(0.55, 0.20, 0.37))
	p.set_character("levy")
	await process_frame
	var levy_arms: bool = p.hand._arm_sleeve.albedo_color.is_equal_approx(Color(0.13, 0.34, 0.57))
	mount_ok = mount_ok and is_instance_valid(p.world_hand) and p.world_hand.get_parent() == p.character_visual.get_tool_mount()
	all_ok = _check(mount_ok, "ferramenta em 3ª pessoa continua na mão após trocar de personagem") and all_ok
	all_ok = _check(isis_arms and levy_arms, "braços em 1ª pessoa seguem Isis e Levy") and all_ok

	var before := p.action_serial
	p.play_tool_action("axe")
	all_ok = _check(p.action_serial == before + 1, "contador de golpes incrementa a cada ação") and all_ok

	# Remote player: movement flags, held tool and swing parity.
	var av := RemotePlayer.new()
	world.add_child(av)
	av.setup(7, "Teste", null, "isis")
	av.apply_state(Vector3(2.0, 30.0, 2.0), 0.0, 0.0, 1 | 8 | 16, 1.0, 0.0, "pickaxe")
	for i in 5:
		await process_frame
	var tool_ok: bool = av._tool != null and av._tool_shown == "pickaxe"
	tool_ok = tool_ok and av._tool.get_parent() == av._visual.get_tool_mount()
	all_ok = _check(tool_ok, "jogador remoto segura a picareta") and all_ok
	all_ok = _check(av.sprinting and av.airborne and not av._visual._grounded, "jogador remoto reflete corrida e salto") and all_ok

	av.apply_state(Vector3(2.0, 30.0, 2.0), 0.0, 0.0, 1 | 32, 1.0, 0.0, "pickaxe")
	all_ok = _check(av._visual._action == "pickaxe", "troca de paridade dispara o golpe no jogador remoto") and all_ok
	av._visual._action = ""
	av.apply_state(Vector3(2.0, 30.0, 2.0), 0.0, 0.0, 1 | 32, 1.0, 0.0, "pickaxe")
	all_ok = _check(av._visual._action == "", "mesma paridade não repete o golpe") and all_ok

	av.set_character("levy")
	await process_frame
	var remount: bool = av._tool.get_parent() == av._visual.get_tool_mount()
	all_ok = _check(remount, "ferramenta remota é remontada ao trocar de personagem") and all_ok

	world.queue_free()
	print("  %s integração personagens, ferramentas e jogadores remotos" % ("PASS" if all_ok else "FAIL"))
	quit(0 if all_ok else 1)
