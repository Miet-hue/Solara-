class_name MitAuditor
extends Node

## Auditor de QA local do SOLARA. F10 abre o painel, F9 executa testes e F8 captura evidências.
const REPORT_DIR := "user://mit/reports"
const EVIDENCE_DIR := "user://mit/evidence"
const REPORT_PATH := REPORT_DIR + "/mit_latest.json"

var _world: Variant
var _canvas: CanvasLayer
var _panel: PanelContainer
var _report_label: Label
var _metrics_label: Label
var _last_report: Dictionary = {}
var _refresh_timer := 0.0


func setup(world_ref: Node3D) -> void:
	_world = world_ref
	_build_panel()
	_run_initial_audit.call_deferred()


func _build_panel() -> void:
	_canvas = CanvasLayer.new()
	_canvas.layer = 90
	add_child(_canvas)
	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.offset_left = -430.0
	_panel.offset_right = -16.0
	_panel.offset_top = 16.0
	_panel.offset_bottom = 560.0
	_panel.add_theme_stylebox_override("panel", _panel_style())
	_canvas.add_child(_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_panel.add_child(column)
	var heading := Label.new()
	heading.text = "MIT  /  TESTES E AUDITORIA SOLARA"
	heading.add_theme_font_size_override("font_size", 18)
	heading.add_theme_color_override("font_color", Color(1.0, 0.72, 0.34))
	column.add_child(heading)
	_metrics_label = Label.new()
	_metrics_label.add_theme_font_size_override("font_size", 12)
	_metrics_label.add_theme_color_override("font_color", Color(0.78, 0.84, 0.78))
	column.add_child(_metrics_label)
	_report_label = Label.new()
	_report_label.text = "Preparando primeira auditoria..."
	_report_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report_label.add_theme_font_size_override("font_size", 12)
	_report_label.custom_minimum_size = Vector2(390, 300)
	column.add_child(_report_label)

	var actions := HBoxContainer.new()
	column.add_child(actions)
	var audit_button := Button.new()
	audit_button.text = "Auditar agora (F9)"
	audit_button.pressed.connect(run_audit)
	actions.add_child(audit_button)
	var shot_button := Button.new()
	shot_button.text = "Capturar tela (F8)"
	shot_button.pressed.connect(capture_screenshot)
	actions.add_child(shot_button)
	var close_button := Button.new()
	close_button.text = "Fechar (F10)"
	close_button.pressed.connect(toggle_panel)
	actions.add_child(close_button)
	_update_metrics()


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.055, 0.045, 0.96)
	style.border_color = Color(0.78, 0.34, 0.12, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style


func _process(delta: float) -> void:
	if not is_instance_valid(_panel) or not _panel.visible:
		return
	_refresh_timer -= delta
	if _refresh_timer <= 0.0:
		_refresh_timer = 0.5
		_update_metrics()


func _run_initial_audit() -> void:
	if is_instance_valid(_world):
		run_audit()


func toggle_panel() -> void:
	if not is_instance_valid(_panel):
		return
	_panel.visible = not _panel.visible
	if _panel.visible:
		_update_metrics()
		if _last_report.is_empty():
			run_audit()


func _update_metrics() -> void:
	if not is_instance_valid(_world) or not is_instance_valid(_metrics_label):
		return
	var fps := Engine.get_frames_per_second()
	var nodes := _get_node_count()
	var memory_mb := float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0
	_metrics_label.text = "FPS: %d   |   Nós: %d   |   Memória estática: %.1f MB" % [fps, nodes, memory_mb]


func _get_node_count() -> int:
	if not is_instance_valid(_world):
		return 0
	var scene_tree: SceneTree = _world.get_tree()
	return scene_tree.get_node_count() if scene_tree != null else 0


func _add_check(checks: Array, code: String, label: String, passed: bool, detail: String) -> void:
	checks.append({"id": code, "label": label, "passed": passed, "detail": detail})


func run_audit() -> Dictionary:
	if not is_instance_valid(_world):
		return {}
	var checks: Array = []
	_add_check(checks, "WORLD", "Cena do mundo ativa", _world.is_inside_tree(), "World está na árvore de cenas.")
	_add_check(checks, "TERRAIN", "Terreno carregado", is_instance_valid(_world.terrain), "Referência do terreno.")
	_add_check(checks, "PLAYER", "Jogador carregado", is_instance_valid(_world.player), "Controlador do jogador.")
	_add_check(checks, "HUD", "HUD carregado", is_instance_valid(_world.hud), "Interface principal.")
	_add_check(checks, "WILDLIFE", "Sistema de fauna", is_instance_valid(_world.wildlife), "Gerenciador de animais e peixes.")
	_add_check(checks, "BUILD", "Construção carregada", is_instance_valid(_world.build), "Sistema de construções.")
	_add_check(checks, "WEATHER", "Clima carregado", is_instance_valid(_world.weather), "Sistema climático.")
	_add_check(checks, "NETWORK", "Rede carregada", is_instance_valid(_world.net), "Camada ENet/LAN.")
	if is_instance_valid(_world.player):
		_add_check(checks, "PLAYER_STATE", "Estado do jogador", _world.player.alive, "Jogador vivo: %s." % str(_world.player.alive))
	if is_instance_valid(_world.trees):
		_add_check(checks, "TREES", "Árvores geradas", _world.trees.trees.size() > 0, "%d árvores registradas." % _world.trees.trees.size())
	if is_instance_valid(_world.wildlife):
		var animal_count: int = _world.wildlife.animals.size()
		var fish_count: int = _world.wildlife.fish.size()
		_add_check(checks, "FAUNA", "Fauna gerada", animal_count > 0, "%d animais e %d peixes." % [animal_count, fish_count])
	if is_instance_valid(_world.net):
		var peer_count: int = _world.net.peers.size()
		_add_check(checks, "LAN_LIMIT", "Limite multiplayer", peer_count <= 3, "%d clientes conectados; máximo permitido: 3." % peer_count)

	var passed := 0
	for item in checks:
		if item.passed:
			passed += 1
	var total := checks.size()
	var score := int(round(100.0 * float(passed) / maxf(1.0, float(total))))
	var verdict := "APROVADO" if passed == total else ("APROVADO COM RESSALVAS" if score >= 75 else "REPROVADO")
	_last_report = {
		"project": "SOLARA", "auditor": "MIT", "schema_version": 1,
		"timestamp": Time.get_datetime_string_from_system(true),
		"scope": "Auditoria local de integridade em runtime; não substitui testes automatizados nem revisão visual.",
		"score": score, "passed": passed, "total": total, "verdict": verdict,
		"performance": {
			"fps": Engine.get_frames_per_second(),
			"node_count": _get_node_count(),
			"static_memory_bytes": Performance.get_monitor(Performance.MEMORY_STATIC)
		},
		"checks": checks, "evidence": []
	}
	_save_report()
	_refresh_report_text()
	print("MIT: %s — %d/%d verificações (%d/100)." % [verdict, passed, total, score])
	return _last_report


func capture_screenshot() -> String:
	if not is_instance_valid(_world):
		return ""
	var image: Image = _world.get_viewport().get_texture().get_image()
	if image.is_empty():
		push_warning("MIT: viewport sem imagem; screenshot não foi criado.")
		return ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(EVIDENCE_DIR))
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace(" ", "_")
	var unique_suffix := str(Time.get_ticks_msec())
	var path := EVIDENCE_DIR + "/solara_" + stamp + "_" + unique_suffix + ".png"
	var error_code: int = image.save_png(path)
	if error_code != OK:
		push_error("MIT: falha ao salvar screenshot: %s" % error_string(error_code))
		return ""
	if not _last_report.is_empty():
		var evidence: Array = _last_report.get("evidence", [])
		evidence.append({"type": "screenshot", "path": path, "captured_at": Time.get_datetime_string_from_system(true)})
		_last_report["evidence"] = evidence
		_save_report()
	if is_instance_valid(_report_label):
		_report_label.text = "CAPTURA SALVA\n%s\n\n%s" % [path, _report_label.text]
	print("MIT: screenshot salvo em %s" % path)
	return path


func _save_report() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(REPORT_DIR))
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	if file == null:
		push_error("MIT: não foi possível escrever o relatório: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(_last_report, "\t"))
	file.close()


func _refresh_report_text() -> void:
	if not is_instance_valid(_report_label):
		return
	var lines := PackedStringArray()
	lines.append("RESULTADO: %s  |  NOTA: %d/100" % [_last_report.verdict, _last_report.score])
	lines.append("Verificações: %d/%d aprovadas" % [_last_report.passed, _last_report.total])
	lines.append("")
	for item in _last_report.checks:
		lines.append("%s  %s" % ["OK" if item.passed else "FALHA", item.label])
		lines.append("    " + item.detail)
	_report_label.text = "\n".join(lines)
