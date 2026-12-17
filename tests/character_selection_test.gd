extends SceneTree

func _initialize() -> void:
	Session.character_id = "levy"
	var menu := Control.new()
	menu.set_script(load("res://scripts/menu.gd"))
	root.add_child(menu)
	await process_frame
	assert(menu._character_buttons.has("levy"))
	assert(menu._character_buttons.has("isis"))
	assert(menu._character_buttons["levy"].button_pressed)
	assert(not menu._character_buttons["isis"].button_pressed)
	menu._select_isis()
	assert(Session.character_id == "isis")
	assert(menu._character_buttons["isis"].button_pressed)
	assert(not menu._character_buttons["levy"].button_pressed)
	Session.save_settings()
	Session.character_id = "levy"
	Session.load_settings()
	assert(Session.character_id == "isis")
	var visual := SolaraCharacterVisual.new()
	root.add_child(visual)
	visual.configure(Session.character_id)
	assert(visual.character_id == "isis")
	visual.configure("levy")
	assert(visual.character_id == "levy")
	print("  PASS  menu character selection, persistence and Levy/Isis visual identity")
	quit(0)
