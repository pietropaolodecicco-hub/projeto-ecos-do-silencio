extends CanvasLayer
## Interface do astronauta: crosshair, prompts, dossiês de missão, mapa, diário e pausa.
## Construída por código para manter os dados históricos 100% data-driven (JSON).

const ACCENT := Color(0.30, 0.75, 1.0)
const PANEL_BG := Color(0.015, 0.045, 0.085, 0.94)
const TEXT_DIM := Color(0.62, 0.70, 0.80)

var _root: Control
var _crosshair: ColorRect
var _prompt: Label
var _hint: Label
var _journal_counter: Label

var _panel_holder: Control
var _open_panel := ""


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_static()
	_panel_holder = Control.new()
	_panel_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_holder.visible = false
	add_child(_panel_holder)
	var player := get_parent()
	if player.has_signal("interact_target_changed"):
		player.interact_target_changed.connect(_on_prompt)
	if player.has_signal("interact_requested"):
		player.interact_requested.connect(_on_interact)
	if player.has_signal("opened_panel"):
		player.opened_panel.connect(_on_panel_key)


# ================================================================ HUD estático
func _build_static() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_crosshair = ColorRect.new()
	_crosshair.color = Color(1, 1, 1, 0.85)
	_crosshair.custom_minimum_size = Vector2(5, 5)
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.position = Vector2(-2.5, -2.5)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_crosshair)

	_hint = Label.new()
	_hint.text = "WASD mover   •   Mouse olhar   •   E interagir   •   M mapa   •   TAB diário   •   ESC pausa"
	_hint.position = Vector2(18, 12)
	_hint.add_theme_font_size_override("font_size", 13)
	_hint.add_theme_color_override("font_color", Color(0.8, 0.87, 0.95, 0.75))
	_root.add_child(_hint)

	_journal_counter = Label.new()
	_journal_counter.position = Vector2(-190, 12)
	_journal_counter.custom_minimum_size = Vector2(170, 0)
	_journal_counter.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_journal_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_journal_counter.add_theme_font_size_override("font_size", 13)
	_journal_counter.add_theme_color_override("font_color", ACCENT)
	_refresh_counter()
	_root.add_child(_journal_counter)

	_prompt = Label.new()
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.position = Vector2(-250, -120)
	_prompt.custom_minimum_size = Vector2(500, 30)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 19)
	_prompt.add_theme_color_override("font_color", ACCENT)
	_prompt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_prompt.add_theme_constant_override("shadow_offset_y", 2)
	_root.add_child(_prompt)


func _on_prompt(text: String) -> void:
	_prompt.text = text


func _refresh_counter() -> void:
	var total := MissionDB.missions.size()
	var found := 0
	for id in MissionDB.missions.keys():
		if Game.journal.has(id):
			found += 1
	_journal_counter.text = "REGISTROS %d/%d" % [found, total]


# ================================================================ panels
func _on_panel_key(panel: String) -> void:
	if _open_panel == panel:
		close_all()
	else:
		open_panel(panel)


func open_panel(panel: String) -> void:
	close_all(true)
	_open_panel = panel
	_panel_holder.visible = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_crosshair.visible = false
	match panel:
		"dossier": pass  # preenchido por _open_dossier chamada externa
		"map": _build_map()
		"journal": _build_journal()
		"pause": _build_pause()


func close_all(keep_pause := false) -> void:
	_open_panel = ""
	for c in _panel_holder.get_children():
		c.queue_free()
	_panel_holder.visible = false
	_crosshair.visible = true
	if not keep_pause:
		get_tree().paused = false
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _dim_bg() -> ColorRect:
	var d := ColorRect.new()
	d.color = Color(0, 0, 0, 0.72)
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel_holder.add_child(d)
	return d


func _panel_frame(title: String, w: float, h: float) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.border_color = ACCENT
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 20
	sb.content_margin_bottom = 22
	pc.add_theme_stylebox_override("panel", sb)
	pc.custom_minimum_size = Vector2(w, h)
	pc.set_anchors_preset(Control.PRESET_CENTER)
	pc.position = Vector2(-w / 2, -h / 2)
	_panel_holder.add_child(pc)
	var v := VBoxContainer.new()
	pc.add_child(v)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", ACCENT)
	v.add_child(t)
	var line := ColorRect.new()
	line.color = ACCENT * Color(1, 1, 1, 0.45)
	line.custom_minimum_size = Vector2(0, 2)
	v.add_child(line)
	return pc


func _make_button(label: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.add_theme_font_size_override("font_size", 16)
	b.custom_minimum_size = Vector2(220, 40)
	b.pressed.connect(cb)
	return b


# ================================================================ interação
func _on_interact(id: String) -> void:
	if id == "" or Game.current_world == "hub" and not id.begins_with("action:"):
		if not id.begins_with("action:"):
			pass
	if id.begins_with("action:"):
		var act := id.substr(7)
		if act == "open_map":
			open_panel("map")
		elif act.begins_with("go_site:"):
			close_all()
			Game.goto_site(act.substr(8))
		elif act == "go_moon":
			close_all()
			Game.goto_site("apollo11")
		elif act == "go_mars":
			close_all()
			Game.goto_site("pathfinder")
		return
	if MissionDB.mission(id).is_empty():
		push_warning("Missão sem dados: " + id)
		return
	Game.discover(id)
	Game.ui_open()
	_open_dossier(id)


func _open_dossier(id: String) -> void:
	open_panel("dossier")
	var m := MissionDB.mission(id)
	_dim_bg()
	var pc := _panel_frame("FICHA DE REGISTRO — ARQUIVO DE MISSÃO", 860, 620)
	var v := pc.get_child(0)

	var name_l := Label.new()
	name_l.text = str(m.get("name", ""))
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_l.add_theme_font_size_override("font_size", 27)
	name_l.add_theme_color_override("font_color", Color(1, 1, 1))
	v.add_child(name_l)

	var meta := Label.new()
	meta.text = "%s   •   %s   •   %s" % [str(m.get("year", "")), str(m.get("type", "")), str(m.get("location", ""))]
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meta.add_theme_font_size_override("font_size", 14)
	meta.add_theme_color_override("font_color", ACCENT)
	v.add_child(meta)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 380)
	v.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)

	_section(body, "NARRATIVA DO REGISTRO", str(m.get("narrative", "")), true)
	_section(body, "OBJETIVO DA MISSÃO", str(m.get("purpose", "")))
	_section(body, "COMO FUNCIONAVA", str(m.get("operation", "")))
	_section(body, "DESCOBERTAS E RESULTADOS", str(m.get("discoveries", "")))
	_section(body, "FIM DA MISSÃO", str(m.get("end_of_mission", "")))
	_section(body, "SITUAÇÃO ATUAL DO EQUIPAMENTO", str(m.get("current_state", "")))

	var cur: Array = m.get("curiosities", [])
	if cur.size() > 0:
		var txt := ""
		for c in cur:
			txt += "•  " + str(c) + "\n"
		_section(body, "CURIOSIDADES HISTÓRICAS", txt.strip_edges())

	var src: Array = m.get("sources", [])
	if src.size() > 0:
		_section(body, "FONTES OFICIAIS", "\n".join(src), false, true)

	var close_hint := Label.new()
	close_hint.text = "E / ESC — fechar registro"
	close_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_hint.add_theme_font_size_override("font_size", 13)
	close_hint.add_theme_color_override("font_color", TEXT_DIM)
	v.add_child(close_hint)
	_refresh_counter()


func _section(body: VBoxContainer, title: String, text: String, narrative := false, small := false) -> void:
	if text.strip_edges() == "":
		return
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 13)
	t.add_theme_color_override("font_color", ACCENT if not narrative else Color(1.0, 0.8, 0.45))
	body.add_child(t)
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(0, 0)
	l.add_theme_font_size_override("font_size", 14 if not small else 12)
	l.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0) if not small else TEXT_DIM)
	if narrative:
		l.text = "“" + text + "”\n— registro dramatizado para fins educativos; não é citação real."
	body.add_child(l)


# ================================================================ mapa
func _build_map() -> void:
	_dim_bg()
	var pc := _panel_frame("MAPA DE EXPLORAÇÃO — SELECIONE UM LOCAL DE MISSÃO", 980, 600)
	var v := pc.get_child(0)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	var h := VBoxContainer.new()
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 14)
	scroll.add_child(h)

	for world in [["moon", "EXPEDIÇÃO LUNAR — Lua"], ["mars", "EXPEDIÇÃO MARCIANA — Marte"]]:
		var wl := Label.new()
		wl.text = world[1]
		wl.add_theme_font_size_override("font_size", 17)
		wl.add_theme_color_override("font_color", Color(0.95, 0.95, 1.0))
		h.add_child(wl)
		var grid := HFlowContainer.new()
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		h.add_child(grid)
		for site in MissionDB.sites_for(world[0]):
			var b := Button.new()
			var visited_tag := "  ✓ VISITADO" if Game.visited.has(site.id) else ""
			b.text = "%s%s\n%s\n%s" % [str(site.get("name", "")), visited_tag, str(site.get("region", "")), str(site.get("coords", ""))]
			b.add_theme_font_size_override("font_size", 14)
			b.custom_minimum_size = Vector2(280, 84)
			var sid: String = site.id
			b.pressed.connect(func():
				Game.ui_click()
				close_all()
				Game.goto_site(sid))
			grid.add_child(b)

	var back := _make_button("FECHAR (M)", close_all)
	back.custom_minimum_size = Vector2(0, 40)
	v.add_child(back)


# ================================================================ diário
func _build_journal() -> void:
	_dim_bg()
	var pc := _panel_frame("DIÁRIO DE EXPEDIÇÃO — REGISTROS ENCONTRADOS", 880, 600)
	var v := pc.get_child(0)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	scroll.add_child(body)

	var order := MissionDB.missions.keys()
	order.sort()
	var found := 0
	for id in order:
		var m := MissionDB.mission(id)
		if Game.journal.has(id):
			found += 1
			var l := Label.new()
			l.text = "✓ %s  (%s) — %s" % [str(m.get("name", "")), str(m.get("year", "")), str(m.get("type", ""))]
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.add_theme_font_size_override("font_size", 15)
			l.add_theme_color_override("font_color", Color(0.95, 0.95, 1.0))
			body.add_child(l)
		else:
			var l2 := Label.new()
			l2.text = "✗ %s — registro não encontrado. Explore os locais de pouso." % str(m.get("type", "Equipamento"))
			l2.add_theme_font_size_override("font_size", 14)
			l2.add_theme_color_override("font_color", Color(0.5, 0.55, 0.62, 0.8))
			body.add_child(l2)

	var sites_l := Label.new()
	var total_sites := MissionDB.all_sites().size()
	var visited_n := Game.visited.size()
	sites_l.text = "\nLOCAIS VISITADOS: %d de %d" % [visited_n, total_sites]
	sites_l.add_theme_font_size_override("font_size", 15)
	sites_l.add_theme_color_override("font_color", ACCENT)
	body.add_child(sites_l)

	var back := _make_button("FECHAR (TAB)", close_all)
	back.custom_minimum_size = Vector2(0, 40)
	v.add_child(back)
	_refresh_counter()


# ================================================================ pausa
func _build_pause() -> void:
	_dim_bg()
	var pc := _panel_frame("EXPEDIÇÃO PAUSADA", 560, 430)
	var v := pc.get_child(0)

	var row_sens := HBoxContainer.new()
	v.add_child(row_sens)
	var ls := Label.new()
	ls.text = "Sensibilidade do mouse"
	ls.custom_minimum_size = Vector2(250, 0)
	row_sens.add_child(ls)
	var sl := HSlider.new()
	sl.min_value = 0.0005
	sl.max_value = 0.006
	sl.step = 0.0002
	sl.value = Game.settings.mouse_sens
	sl.custom_minimum_size = Vector2(200, 20)
	sl.value_changed.connect(func(val): Game.settings.mouse_sens = val)
	row_sens.add_child(sl)

	var row_vol := HBoxContainer.new()
	v.add_child(row_vol)
	var lv := Label.new()
	lv.text = "Volume geral"
	lv.custom_minimum_size = Vector2(250, 0)
	row_vol.add_child(lv)
	var sv := HSlider.new()
	sv.min_value = 0.0
	sv.max_value = 1.0
	sv.step = 0.05
	sv.value = Game.settings.volume
	sv.custom_minimum_size = Vector2(200, 20)
	sv.value_changed.connect(func(val):
		Game.settings.volume = val
		Game.apply_settings())
	row_vol.add_child(sv)

	var cb_sub := CheckButton.new()
	cb_sub.text = "Legendas e textos narrativos"
	cb_sub.button_pressed = Game.settings.subtitles
	cb_sub.toggled.connect(func(on): Game.settings.subtitles = on)
	v.add_child(cb_sub)

	var cb_fx := CheckButton.new()
	cb_fx.text = "Efeitos de câmera (balanço do traje)"
	cb_fx.button_pressed = Game.settings.camera_fx
	cb_fx.toggled.connect(func(on): Game.settings.camera_fx = on)
	v.add_child(cb_fx)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 10)
	v.add_child(sp)

	v.add_child(_make_button("CONTINUAR", close_all))
	v.add_child(_make_button("VOLTAR AO CENTRO DE OPERAÇÕES", func():
		close_all()
		Game.return_to_hub()))
	v.add_child(_make_button("SAIR DA EXPEDIÇÃO", func():
		close_all()
		Game.quit_game()))


# ================================================================ input global de painéis
func _input(event: InputEvent) -> void:
	if _open_panel == "" or not get_tree().paused:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close_all()
	elif event.is_action_pressed("interact") and _open_panel == "dossier":
		get_viewport().set_input_as_handled()
		close_all()
	elif event.is_action_pressed("map") and _open_panel == "map":
		get_viewport().set_input_as_handled()
		close_all()
	elif event.is_action_pressed("journal") and _open_panel == "journal":
		get_viewport().set_input_as_handled()
		close_all()
