extends CanvasLayer
## Mesa de Missões do Centro de Operações.
## Mostra, para cada local de data/missions/sites.json, a foto do mapa e a lista
## de missões/itens a explorar (dados de MissionDB, estado de Game).
## Abre sobre o hub, pausa a árvore e fecha com E, ESC ou botão.

const ACCENT := Color(0.30, 0.75, 1.0)
const GOLD := Color(1.0, 0.80, 0.42)
const GREEN := Color(0.40, 0.95, 0.58)
const PANEL_BG := Color(0.015, 0.045, 0.085, 0.97)
const CARD_BG := Color(0.028, 0.062, 0.110, 0.97)
const PHOTO_BG := Color(0.05, 0.085, 0.13, 1.0)
const TEXT_MAIN := Color(0.94, 0.96, 1.0)
const TEXT_DIM := Color(0.62, 0.70, 0.80)
const CARD_W := 352.0
const PHOTO_H := 176.0
const PHOTO_DIR := "res://assets/ui/site_photos/%s.png"

var _open := false
var _tab := "all"
var _opened_frame := -1
var _summary: Label
var _scroll: ScrollContainer
var _grid: HFlowContainer
var _tab_buttons: Dictionary = {}


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_static()


func is_open() -> bool:
	return _open


func open_table() -> void:
	if _open:
		return
	_open = true
	_opened_frame = Engine.get_process_frames()
	_tab = "all"
	visible = true
	_refresh()
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	Game.ui_open()
	_scroll.set_deferred("scroll_vertical", 0)
	if _tab_buttons.has(_tab):
		_tab_buttons[_tab].call_deferred("grab_focus")


func close_table() -> void:
	if not _open:
		return
	_open = false
	visible = false
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	Game.ui_click()


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if Engine.get_process_frames() == _opened_frame:
		return
	if event is InputEventKey and (not event.is_pressed() or event.is_echo()):
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		close_table()


# ================================================================ estrutura fixa
func _build_static() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.005, 0.018, 0.04, 0.88)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.border_color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	frame.add_theme_stylebox_override("panel", sb)
	margin.add_child(frame)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	frame.add_child(v)

	# cabeçalho: título + resumo + fechar
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	v.add_child(header)

	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 2)
	header.add_child(titles)

	var title := Label.new()
	title.text = "MESA DE MISSÕES"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", ACCENT)
	titles.add_child(title)

	var sub := Label.new()
	sub.text = "MAPAS, FOTOS E OBJETIVOS DE EXPLORAÇÃO — CENTRO DE OPERAÇÕES"
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", TEXT_DIM)
	titles.add_child(sub)

	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 8)
	header.add_child(right)

	_summary = Label.new()
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_summary.add_theme_font_size_override("font_size", 13)
	_summary.add_theme_color_override("font_color", GOLD)
	right.add_child(_summary)

	var close_btn := Button.new()
	close_btn.text = "FECHAR  (E / ESC)"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_btn.custom_minimum_size = Vector2(0, 34)
	close_btn.add_theme_font_size_override("font_size", 13)
	close_btn.pressed.connect(close_table)
	right.add_child(close_btn)

	var line := ColorRect.new()
	line.color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.35)
	line.custom_minimum_size = Vector2(0, 1)
	v.add_child(line)

	# abas
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 10)
	v.add_child(tab_row)

	for def in [["all", "TODOS"], ["moon", "LUA"], ["mars", "MARTE"]]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(140, 36)
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(_on_tab_pressed.bind(def[0]))
		tab_row.add_child(b)
		_tab_buttons[def[0]] = b

	var hint := Label.new()
	hint.text = "Role a lista para ver todos os locais   •   ✓ explorado   ○ pendente"
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", TEXT_DIM)
	tab_row.add_child(hint)

	# grade com rolagem
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(0, 400)
	v.add_child(_scroll)

	_grid = HFlowContainer.new()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 16)
	_scroll.add_child(_grid)


func _on_tab_pressed(tab: String) -> void:
	if _tab == tab:
		return
	_tab = tab
	Game.ui_click()
	_refresh()
	_scroll.set_deferred("scroll_vertical", 0)


# ================================================================ dados
func _sites_for_tab() -> Array:
	if _tab == "moon":
		return MissionDB.sites_for("moon")
	if _tab == "mars":
		return MissionDB.sites_for("mars")
	var out: Array = []
	out.append_array(MissionDB.sites_for("moon"))
	out.append_array(MissionDB.sites_for("mars"))
	return out


func _refresh() -> void:
	var moon := MissionDB.sites_for("moon")
	var mars := MissionDB.sites_for("mars")
	_tab_buttons["all"].text = "TODOS (%d)" % (moon.size() + mars.size())
	_tab_buttons["moon"].text = "LUA (%d)" % moon.size()
	_tab_buttons["mars"].text = "MARTE (%d)" % mars.size()
	for key in _tab_buttons.keys():
		_style_tab(_tab_buttons[key], key == _tab)

	var all_sites: Array = []
	all_sites.append_array(moon)
	all_sites.append_array(mars)
	var visited := 0
	var total_obj := 0
	var done_obj := 0
	for s in all_sites:
		var sid := str(s.get("id", ""))
		if Game.visited.has(sid):
			visited += 1
		for e in s.get("equipment", []):
			total_obj += 1
			if Game.is_explored(sid, str(e.get("mission", ""))):
				done_obj += 1
	_summary.text = "LOCAIS VISITADOS %d/%d   •   OBJETIVOS EXPLORADOS %d/%d" % [
		visited, all_sites.size(), done_obj, total_obj]

	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	for site in _sites_for_tab():
		_grid.add_child(_make_card(site))


func _style_tab(b: Button, active: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.24) if active else Color(0.04, 0.08, 0.13, 0.92)
	sb.border_color = ACCENT if active else Color(0.25, 0.35, 0.48, 0.7)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("pressed", sb)
	var hover := sb.duplicate()
	hover.bg_color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.34 if active else 0.14)
	hover.border_color = ACCENT
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_color_override("font_color", TEXT_MAIN if active else TEXT_DIM)
	b.add_theme_color_override("font_hover_color", TEXT_MAIN)
	b.add_theme_color_override("font_pressed_color", TEXT_MAIN)
	b.add_theme_color_override("font_focus_color", TEXT_MAIN)


# ================================================================ cards
func _make_card(site: Dictionary) -> PanelContainer:
	var sid := str(site.get("id", ""))
	var world := str(site.get("world", ""))
	var is_moon := world == "moon"
	var world_col := Color(0.62, 0.80, 1.0) if is_moon else Color(1.0, 0.62, 0.38)
	var idle_border := Color(world_col.r, world_col.g, world_col.b, 0.32)
	var lit_border := Color(world_col.r, world_col.g, world_col.b, 0.92)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(CARD_W, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = CARD_BG
	sb.border_color = idle_border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", sb)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_entered.connect(func(): sb.border_color = lit_border)
	card.mouse_exited.connect(func(): sb.border_color = idle_border)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)

	# foto do mapa + selos
	var photo := Control.new()
	photo.custom_minimum_size = Vector2(0, PHOTO_H)
	photo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	photo.clip_contents = true
	v.add_child(photo)

	var tex := _load_photo(sid)
	if tex != null:
		var tr := TextureRect.new()
		photo.add_child(tr)
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		var ph := ColorRect.new()
		photo.add_child(ph)
		ph.color = PHOTO_BG
		ph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pl := Label.new()
		photo.add_child(pl)
		pl.text = "FOTO INDISPONÍVEL"
		pl.add_theme_font_size_override("font_size", 12)
		pl.add_theme_color_override("font_color", TEXT_DIM)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pl.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var top := HBoxContainer.new()
	photo.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 8
	top.offset_right = -8
	top.offset_top = 8
	top.offset_bottom = 32
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_badge("LUA" if is_moon else "MARTE", world_col))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)
	var is_visited: bool = Game.visited.has(sid)
	top.add_child(_badge("✓ VISITADO" if is_visited else "NÃO VISITADO",
		GREEN if is_visited else Color(0.72, 0.78, 0.86)))

	# nome e região
	var name_l := Label.new()
	name_l.text = str(site.get("name", sid))
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.add_theme_font_size_override("font_size", 16)
	name_l.add_theme_color_override("font_color", TEXT_MAIN)
	v.add_child(name_l)

	var region_txt := str(site.get("region", ""))
	var coords_txt := str(site.get("coords", ""))
	if coords_txt != "":
		region_txt = ("%s  •  %s" % [region_txt, coords_txt]) if region_txt != "" else coords_txt
	if region_txt != "":
		var region_l := Label.new()
		region_l.text = region_txt
		region_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		region_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		region_l.add_theme_font_size_override("font_size", 12)
		region_l.add_theme_color_override("font_color", TEXT_DIM)
		v.add_child(region_l)

	# objetivos do local
	var eqs: Array = site.get("equipment", [])
	var total := eqs.size()
	var done := 0
	for e in eqs:
		if Game.is_explored(sid, str(e.get("mission", ""))):
			done += 1
	var complete := total > 0 and done >= total

	var obj_row := HBoxContainer.new()
	obj_row.add_theme_constant_override("separation", 8)
	v.add_child(obj_row)
	var obj_title := Label.new()
	obj_title.text = "MISSÕES E ITENS A EXPLORAR"
	obj_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	obj_title.add_theme_font_size_override("font_size", 12)
	obj_title.add_theme_color_override("font_color", ACCENT)
	obj_row.add_child(obj_title)
	var obj_count := Label.new()
	obj_count.text = "%d/%d" % [done, total]
	obj_count.add_theme_font_size_override("font_size", 12)
	obj_count.add_theme_color_override("font_color", GREEN if complete else GOLD)
	obj_row.add_child(obj_count)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 6)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.show_percentage = false
	bar.max_value = maxf(1.0, float(total))
	bar.value = float(done)
	bar.add_theme_stylebox_override("background", _flat(Color(0.08, 0.12, 0.18, 1.0), 3))
	bar.add_theme_stylebox_override("fill", _flat(GREEN if complete else GOLD, 3))
	v.add_child(bar)

	if total == 0:
		var none_l := Label.new()
		none_l.text = "Nenhum equipamento cadastrado neste local."
		none_l.add_theme_font_size_override("font_size", 12)
		none_l.add_theme_color_override("font_color", TEXT_DIM)
		v.add_child(none_l)
	else:
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 3)
		v.add_child(list)
		for e in eqs:
			var mid := str(e.get("mission", ""))
			var m := MissionDB.mission(mid)
			var nm := str(m.get("name", mid))
			var explored := Game.is_explored(sid, mid)
			var item := Label.new()
			item.text = ("✓  " if explored else "○  ") + nm
			item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			item.add_theme_font_size_override("font_size", 12)
			item.add_theme_color_override("font_color", GREEN if explored else GOLD)
			list.add_child(item)

	return card


func _badge(text: String, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.01, 0.03, 0.06, 0.86)
	sb.border_color = color
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p


func _flat(color: Color, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	return sb


func _load_photo(sid: String) -> Texture2D:
	var path := PHOTO_DIR % sid
	if not ResourceLoader.exists(path):
		return null
	var res: Resource = load(path)
	if res is Texture2D:
		return res
	return null
