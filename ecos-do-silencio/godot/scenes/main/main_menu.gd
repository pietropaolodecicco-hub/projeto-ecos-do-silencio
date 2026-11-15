extends Control
## Tela inicial — título, entrada na expedição e acesso às fontes.

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = false

	var bg := ColorRect.new()
	bg.color = Color(0.004, 0.008, 0.02)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	add_child(v)

	var kicker := Label.new()
	kicker.text = "EXPEDIÇÃO CIENTÍFICA EDUCACIONAL"
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kicker.add_theme_font_size_override("font_size", 16)
	kicker.add_theme_color_override("font_color", Color(0.35, 0.75, 1.0))
	v.add_child(kicker)

	var title := Label.new()
	title.text = "ECOS DO SILÊNCIO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	v.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "EXPLORADORES ESQUECIDOS"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 24)
	subtitle.add_theme_color_override("font_color", Color(0.65, 0.75, 0.9))
	v.add_child(subtitle)

	var desc := Label.new()
	desc.text = "Visite os locais onde as máquinas da NASA ficaram para trás — na Lua e em Marte.\nCada equipamento guarda uma história de exploração e ciência."
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_font_size_override("font_size", 15)
	desc.add_theme_color_override("font_color", Color(0.6, 0.68, 0.8))
	v.add_child(desc)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 26)
	v.add_child(sp)

	var start := _btn("INICIAR EXPEDIÇÃO", func():
		Game.goto_scene("res://scenes/hub/hub.tscn", "CENTRO DE OPERAÇÕES", "Módulo de Comando — Expedição Ecos do Silêncio"))
	v.add_child(start)

	if Game.visited.size() > 0 or Game.journal.size() > 0:
		var cont := _btn("CONTINUAR EXPEDIÇÃO", func():
			if Game.current_site != "":
				Game.goto_site(Game.current_site)
			else:
				Game.goto_scene("res://scenes/hub/hub.tscn", "CENTRO DE OPERAÇÕES", "Módulo de Comando"))
		v.add_child(cont)

	var sites := _btn("FONTES CIENTÍFICAS", _open_sources)
	v.add_child(sites)

	var quit := _btn("SAIR", func(): Game.quit_game())
	v.add_child(quit)

	var foot := Label.new()
	foot.text = "Controles: WASD mover • Mouse olhar • E interagir • M mapa • TAB diário • ESPAÇO saltar"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_font_size_override("font_size", 13)
	foot.add_theme_color_override("font_color", Color(0.45, 0.52, 0.62))
	v.add_child(foot)


func _btn(label: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(360, 46)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(cb)
	return b


func _open_sources() -> void:
	var d := AcceptDialog.new()
	d.title = "Fontes Científicas"
	d.dialog_text = "Dados baseados em fontes oficiais da NASA:\n\n• nssdc.gsfc.nasa.gov (catálogo de missões)\n• nasa.gov/the-apollo-program\n• science.nasa.gov/mission/surveyor-3\n• science.nasa.gov/mission/mars-pathfinder\n• science.nasa.gov/mission/viking\n• science.nasa.gov/mission/mer-spirit e mer-opportunity\n• science.nasa.gov/mission/mars-phoenix\n• jpl.nasa.gov (InSight)\n• nasa.gov (Ingenuity)\n\nArquivo completo: docs/scientific_sources.md"
	add_child(d)
	d.popup_centered(Vector2i(560, 420))
