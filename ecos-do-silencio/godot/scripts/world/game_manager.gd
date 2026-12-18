extends Node
## Autoload "Game" — estado global, configurações, diário e transições de cena.

const SAVE_PATH := "user://ecos_save.json"
const AudioBank := preload("res://scripts/world/audio_bank.gd")

var settings := {
	"mouse_sens": 0.0022,
	"volume": 0.8,
	"subtitles": true,
	"camera_fx": true,
}
var journal := {}       # mission_id -> true (descoberto)
var explored := {}      # site_id -> { mission_id: true } (objeto explorado naquele local)
var visited := {}       # site_id -> true (visitado)
var current_world := "hub"
var current_site := ""
var audio: AudioBank

var _fade: ColorRect
var _fade_title: Label
var _busy := false
var _ui_player: AudioStreamPlayer


func _ready() -> void:
	audio = AudioBank.new()
	_load_state()
	_build_overlay()
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_environment("ECOS_TEST") == "1":
		var runner: Node = load("res://tests/test_runner.gd").new()
		runner.name = "TestRunner"
		add_child(runner)
	elif OS.get_environment("ECOS_SCENE") != "":
		_boot_to_scene(OS.get_environment("ECOS_SCENE"), OS.get_environment("ECOS_SHOT"))


func _boot_to_scene(path: String, shot_path: String = "") -> void:
	await get_tree().process_frame
	get_tree().change_scene_to_file(path)
	if path.contains("/moon/"):
		current_world = "moon"
		current_site = path.get_file().get_basename()
	elif path.contains("/mars/"):
		current_world = "mars"
		current_site = path.get_file().get_basename()
	if OS.get_environment("ECOS_CAM") != "":
		await get_tree().create_timer(1.0).timeout
		var parts := OS.get_environment("ECOS_CAM").split(";")
		var p := parts[0].split(",")
		var r := parts[1].split(",")
		var cam := get_viewport().get_camera_3d()
		cam.global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
		cam.global_rotation_degrees = Vector3(float(r[0]), float(r[1]), float(r[2]))
	if OS.get_environment("ECOS_MAP") == "1":
		await get_tree().create_timer(1.0).timeout
		var cs := get_tree().current_scene
		if cs != null:
			for ui in cs.find_children("*", "CanvasLayer", true, false):
				if ui.has_method("open_panel"):
					ui.open_panel("map")
					break
	if OS.get_environment("ECOS_ROVER") == "1":
		await get_tree().create_timer(1.0).timeout
		var rv := get_tree().get_first_node_in_group("space_rover")
		if rv != null and rv.has_method("enter"):
			var pl: Node = null
			for ui in get_tree().current_scene.find_children("*", "CanvasLayer", true, false):
				if ui.has_method("_open_dossier"):
					pl = ui.get_parent()
					break
			if pl != null:
				rv.enter(pl)
	if shot_path != "":
		var delay := 3.5
		if OS.get_environment("ECOS_SHOT_DELAY") != "":
			delay = float(OS.get_environment("ECOS_SHOT_DELAY"))
		await get_tree().create_timer(delay).timeout
		var vp := get_viewport()
		var img := vp.get_texture().get_image()
		img.save_png(shot_path)
		print("ECOS_SHOT_SAVED ", shot_path)
		get_tree().quit(0)


# ---------------------------------------------------------- estado
func ui_click() -> void:
	_play_ui(audio.ui_click, -12.0)


func ui_open() -> void:
	_play_ui(audio.ui_open, -10.0)


func _play_ui(stream: AudioStreamWAV, db: float) -> void:
	if _ui_player == null:
		_ui_player = AudioStreamPlayer.new()
		_ui_player.bus = "Master"
		add_child(_ui_player)
	_ui_player.stream = stream
	_ui_player.volume_db = db
	_ui_player.play()


func discover(mission_id: String) -> void:
	if mission_id != "" and not journal.has(mission_id):
		journal[mission_id] = true
		_save_state()


func mark_explored(mission_id: String) -> void:
	if current_site == "" or mission_id == "":
		return
	if not explored.has(current_site) or typeof(explored[current_site]) != TYPE_DICTIONARY:
		explored[current_site] = {}
	if not explored[current_site].has(mission_id):
		explored[current_site][mission_id] = true
		_save_state()


func is_explored(site_id: String, mission_id: String) -> bool:
	return explored.has(site_id) and typeof(explored[site_id]) == TYPE_DICTIONARY and explored[site_id].has(mission_id)


func visit_site(site_id: String) -> void:
	visited[site_id] = true
	current_site = site_id
	var s: Dictionary = MissionDB.site(site_id)
	if not s.is_empty():
		current_world = str(s.get("world", current_world))
	_save_state()


func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(clampf(settings.volume, 0.0, 1.0)))
	_save_state()


func _save_state() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"settings": settings, "journal": journal, "visited": visited, "explored": explored}))


func _load_state() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) == TYPE_DICTIONARY:
		for k in settings.keys():
			if data.has("settings") and data["settings"].has(k):
				settings[k] = data["settings"][k]
		if data.has("journal"):
			journal = data["journal"]
		if data.has("visited"):
			visited = data["visited"]
		if data.has("explored") and typeof(data["explored"]) == TYPE_DICTIONARY:
			explored = data["explored"]
	apply_settings()


# ---------------------------------------------------------- transições
func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	_fade_title = Label.new()
	_fade_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fade_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fade_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_title.add_theme_font_size_override("font_size", 34)
	_fade_title.add_theme_color_override("font_color", Color(0.75, 0.85, 1.0))
	_fade_title.add_theme_constant_override("line_spacing", 10)
	_fade_title.text = ""
	_fade_title.modulate.a = 0.0
	layer.add_child(_fade_title)


func goto_scene(path: String, title: String = "", subtitle: String = "") -> void:
	if _busy:
		return
	_busy = true
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_fade, "color:a", 1.0, 0.45)
	if title != "":
		_fade_title.text = title + ("\n" + subtitle if subtitle != "" else "")
		_fade_title.modulate.a = 0.0
		tw.parallel().tween_property(_fade_title, "modulate:a", 1.0, 0.5)
	await tw.finished
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.9).timeout
	var tw2 := create_tween()
	tw2.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw2.tween_property(_fade, "color:a", 0.0, 0.6)
	tw2.parallel().tween_property(_fade_title, "modulate:a", 0.0, 0.3)
	await tw2.finished
	_busy = false


func goto_site(site_id: String) -> void:
	var site := MissionDB.site(site_id)
	if site.is_empty():
		push_error("Site desconhecido: " + site_id)
		return
	current_world = site.get("world", "")
	current_site = site_id
	goto_scene(
		site.get("scene", ""),
		"EXPEDIÇÃO %s" % ("LUNAR" if site.world == "moon" else "MARCIANA"),
		str(site.get("name", "")) + "  •  " + str(site.get("region", ""))
	)


func return_to_hub() -> void:
	current_world = "hub"
	current_site = ""
	goto_scene("res://scenes/hub/hub.tscn", "CENTRO DE OPERAÇÕES", "Módulo de Comando — Expedição Ecos do Silêncio")


func quit_game() -> void:
	_save_state()
	get_tree().quit()
