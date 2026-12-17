extends SceneTree

## CAPETA: backpack displays the real inventory and owned tool durability.

func _initialize() -> void:
	var player := PlayerController.new()
	root.add_child(player)
	player.add_item("axe")
	player.add_item("pickaxe")
	player.inv.rock = 4
	player.inv.bandage = 2
	player.tools.axe = 37
	player.tools.pickaxe = 82
	var hud := ForestHUD.new()
	root.add_child(hud)
	await process_frame
	hud.set_vitals(player)
	hud.toggle_backpack()
	hud.set_vitals(player)
	var contents := hud.backpack_label.text
	var ok := hud.backpack_open and hud.backpack_panel.visible
	ok = ok and "rock  × 4" in contents
	ok = ok and "bandage  × 2" in contents
	ok = ok and "durabilidade: 37/60" in contents
	ok = ok and "stone pickaxe" in contents and "durabilidade: 82/90" in contents
	print("  %s mochila reflete inventário e durabilidade reais" % ("PASS" if ok else "FAIL"))
	quit(0 if ok else 1)
