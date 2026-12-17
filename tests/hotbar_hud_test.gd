extends SceneTree

const ForestHUD = preload("res://scripts/forest_hud.gd")

var selected_slot := -1


func _initialize() -> void:
	var hud := ForestHUD.new()
	root.add_child(hud)
	await process_frame
	_check(hud.hotbar_slots.size() == 9, "nine Fortnite-style quick slots are created")
	_check(hud.hotbar_slot_icons.size() == 9, "each quick slot has a dedicated item icon")
	_check(hud.combat_vitals_panel.position.x >= 0.0, "health and stamina HUD is anchored at the top-left")
	_check(hud._bars.has("health") and hud._bars.has("stamina"), "top-left health and energy bars are registered")
	_check(not hud._bars.has("thirst") and not hud._bars.has("warmth"), "thirst and temperature bars are removed")
	_check(hud.has_signal("mobile_move_changed"), "mobile virtual joystick publishes movement")
	_check(hud.has_signal("mobile_look_delta"), "mobile camera drag publishes look input")
	_check(hud.has_signal("mobile_action_requested"), "single contextual action button is available")
	_check(not hud.has_signal("mobile_camera_requested"), "third-person camera mode cannot be changed by touch")
	hud._update_hotbar(["rod", "axe", "pickaxe", "rock", "bandage", "knife"], "axe")
	_check(hud._hotbar_items.size() == 6, "hotbar keeps all supplied items within the nine-slot limit")
	_check(hud._selected_slot == 1, "currently equipped item is highlighted")
	_check(hud.hotbar_slot_labels[2].text.to_lower().contains("pickaxe"), "pickaxe appears in the hotbar")
	_check(hud.hotbar_slot_icons[1].texture != null, "pickaxe slot loads its SVG icon")
	_check(hud.hotbar_slot_icons[0].texture != null, "axe slot loads its SVG icon")
	hud.hotbar_select_requested.connect(_capture_hotbar)
	hud.hotbar_slots[2].pressed.emit()
	_check(selected_slot == 2, "touch/click selection emits the correct slot")
	_check(not hud.hotbar_slots[4].disabled, "occupied fifth slot is enabled")
	_check(not hud.hotbar_slots[5].disabled, "sixth quick slot is enabled")
	_check(not hud.hotbar_slots[0].disabled, "rod remains selectable")
	hud.toggle_hud_visibility()
	_check(hud.hud_mode == 2, "HUD can be hidden")
	_check(not hud.hotbar_panel.visible, "hotbar hides with the HUD")
	_check(hud.hud_toggle_button.visible and hud.hud_toggle_button.text == "HUD OFF", "restore control remains visible")
	hud.toggle_hud_visibility()
	_check(hud.hud_mode == 0 and hud.hotbar_panel.visible, "HUD can be restored")
	print("PASS: five-slot hotbar, touch selection and hide/restore HUD")
	quit(0)


func _capture_hotbar(slot_index: int) -> void:
	selected_slot = slot_index


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		push_error("FAIL: " + description)
		quit(1)
