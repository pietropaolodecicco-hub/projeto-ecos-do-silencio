extends Node3D
## Menu inicial — cena lunar 3D com Terra, estrelas, rover e painel de navegação.

const ROVER_MODEL := "res://assets/models/space_rover.glb"

var _cam: Camera3D
var _earth: MeshInstance3D
var _stars: MeshInstance3D
var _rover: Node3D
var _ui: Control
var _t := 0.0


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = false
	_build_environment()
	_build_sky()
	_build_ground()
	_build_earth()
	_build_rover()
	_build_camera()
	_build_ui()


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.006, 0.010, 0.028)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.30, 0.40, 0.62)
	env.ambient_light_energy = 0.38
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.08
	env.fog_enabled = true
	env.fog_light_color = Color(0.055, 0.075, 0.13)
	env.fog_light_energy = 0.9
	env.fog_density = 0.0018
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "EntrySun"
	sun.rotation_degrees = Vector3(-30.0, 26.0, 0.0)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.shadow_bias = 0.05
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)

	# luz fria de preenchimento (brilho azulado da Terra)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-12.0, -150.0, 0.0)
	fill.light_color = Color(0.45, 0.62, 0.95)
	fill.light_energy = 0.35
	fill.shadow_enabled = false
	add_child(fill)


func _build_sky() -> void:
	_stars = MeshInstance3D.new()
	_stars.name = "Stars"
	var sphere := SphereMesh.new()
	sphere.radius = 700.0
	sphere.height = 1400.0
	sphere.radial_segments = 48
	sphere.rings = 24
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = _make_star_texture()
	mat.cull_mode = BaseMaterial3D.CULL_FRONT
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sphere.material = mat
	_stars.mesh = sphere
	_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stars)


func _make_star_texture() -> ImageTexture:
	var w := 1024
	var h := 512
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	img.fill(Color(0.004, 0.007, 0.02))
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261218
	# faixa esbranquiçada suave (Via Láctea)
	for i in 260:
		var t := rng.randf()
		var cx := 100.0 + t * 820.0
		var cy := 150.0 + sin(t * 5.2) * 70.0 + rng.randf_range(-36.0, 36.0)
		_fill_ellipse(img, cx, cy, rng.randf_range(8.0, 26.0), rng.randf_range(3.0, 9.0), Color(0.05, 0.07, 0.13), 0.35)
	for i in 1700:
		var x := rng.randi_range(0, w - 1)
		var y := rng.randi_range(0, h - 1)
		var b := rng.randf_range(0.35, 1.0)
		if rng.randf() < 0.12:
			b = 1.0
		var tint := rng.randf()
		var col := Color(b, b, b * 0.97)
		if tint < 0.12:
			col = Color(b, b * 0.82, b * 0.66)
		elif tint > 0.88:
			col = Color(b * 0.74, b * 0.86, b)
		img.set_pixel(x, y, col)
		if b > 0.85:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var xx := clampi(x + d.x, 0, w - 1)
				var yy := clampi(y + d.y, 0, h - 1)
				img.set_pixel(xx, yy, Color(b * 0.55, b * 0.55, b * 0.6))
	return ImageTexture.create_from_image(img)


func _build_ground() -> void:
	var tex := _make_ground_texture()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 1.0
	mat.metallic = 0.0
	mat.uv1_scale = Vector3(34.0, 34.0, 1.0)
	mat.texture_repeat = true
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	var ground := MeshInstance3D.new()
	ground.name = "LunarSoil"
	var plane := PlaneMesh.new()
	plane.size = Vector2(700.0, 700.0)
	plane.material = mat
	ground.mesh = plane
	ground.position = Vector3(0.0, 0.0, -100.0)
	add_child(ground)

	# rochas espalhadas
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.42, 0.41, 0.39)
	rock_mat.roughness = 1.0
	rock_mat.albedo_texture = tex
	rock_mat.uv1_scale = Vector3(0.6, 0.6, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in 46:
		var is_hill := i < 9
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		if is_hill:
			sm.radius = rng.randf_range(16.0, 42.0)
			sm.height = sm.radius * rng.randf_range(0.5, 0.9)
			sm.radial_segments = 20
			sm.rings = 10
			mi.position = Vector3(rng.randf_range(-160.0, 160.0), -sm.height * 0.42, rng.randf_range(-260.0, -95.0))
		else:
			sm.radius = rng.randf_range(0.10, 0.75)
			sm.height = sm.radius * rng.randf_range(1.0, 1.7)
			sm.radial_segments = 8
			sm.rings = 5
			var ang := rng.randf_range(0.0, TAU)
			var dist := rng.randf_range(2.2, 16.0)
			var px := cos(ang) * dist
			var pz := -absf(sin(ang)) * dist * 1.3 + 4.0
			if px > 0.6 and px < 4.6 and pz > 1.5 and pz < 7.5:
				px = -3.0 - rng.randf_range(0.0, 5.0)   # não cobrir o rover
			mi.position = Vector3(px, sm.radius * 0.22, pz)
		sm.material = rock_mat
		mi.mesh = sm
		mi.rotation.y = rng.randf_range(0.0, TAU)
		mi.scale = Vector3(1.0, rng.randf_range(0.5, 0.85), rng.randf_range(0.8, 1.15))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)


func _make_ground_texture() -> ImageTexture:
	var n := 256
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for y in n:
		for x in n:
			var v := 0.50 + rng.randf_range(-0.06, 0.06)
			img.set_pixel(x, y, Color(v, v * 0.99, v * 0.96))
	for i in 26:
		var cx := rng.randf_range(0.0, 256.0)
		var cy := rng.randf_range(0.0, 256.0)
		var r := rng.randf_range(4.0, 20.0)
		# interior mais escuro
		_fill_ellipse(img, cx, cy, r, r * rng.randf_range(0.7, 1.0), Color(0.36, 0.355, 0.34), 0.55)
		# borda iluminada (anel)
		for a in 28:
			var ang := TAU * a / 28.0
			var rx := cx + cos(ang) * r
			var ry := cy + sin(ang) * r * 0.9
			if rx >= 0.0 and rx < n and ry >= 0.0 and ry < n:
				img.set_pixel(int(rx), int(ry), Color(0.72, 0.71, 0.68))
	return ImageTexture.create_from_image(img)


func _build_earth() -> void:
	_earth = MeshInstance3D.new()
	_earth.name = "Earth"
	var sphere := SphereMesh.new()
	sphere.radius = 5.2
	sphere.height = 10.4
	sphere.radial_segments = 48
	sphere.rings = 24
	var mat := StandardMaterial3D.new()
	var tex := _make_earth_texture()
	mat.albedo_texture = tex
	mat.roughness = 0.9
	mat.emission_enabled = true
	mat.emission = Color(1.0, 1.0, 1.0)
	mat.emission_texture = tex
	mat.emission_energy_multiplier = 0.14
	mat.rim_enabled = true
	mat.rim = 0.45
	mat.rim_tint = 0.65
	sphere.material = mat
	_earth.mesh = sphere
	_earth.position = Vector3(9.6, 13.6, -24.0)
	_earth.rotation_degrees = Vector3(14.0, -48.0, -16.0)
	_earth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_earth)


func _make_earth_texture() -> ImageTexture:
	var w := 512
	var h := 256
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		var lat := absf((y / float(h)) * 2.0 - 1.0)
		var col := Color(0.02, 0.16, 0.52).lerp(Color(0.06, 0.36, 0.82), 1.0 - lat)
		for x in w:
			img.set_pixel(x, y, col)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	# continentes
	var land_cols := [Color(0.26, 0.50, 0.24), Color(0.36, 0.52, 0.26), Color(0.56, 0.48, 0.30), Color(0.22, 0.44, 0.22)]
	for c in 7:
		var cx := rng.randf_range(30.0, w - 30.0)
		var cy := rng.randf_range(52.0, h - 52.0)
		var col: Color = land_cols[c % land_cols.size()]
		for b in 8:
			var bx := cx + rng.randf_range(-42.0, 42.0)
			var by := cy + rng.randf_range(-26.0, 26.0)
			_fill_ellipse(img, bx, by, rng.randf_range(10.0, 34.0), rng.randf_range(7.0, 20.0), col, 1.0)
	# calotas polares
	for y in 16:
		for x in w:
			img.set_pixel(x, y, Color(0.86, 0.92, 0.97))
			img.set_pixel(x, h - 1 - y, Color(0.86, 0.92, 0.97))
	# nuvens finas
	for i in 70:
		var cx := rng.randf_range(0.0, w)
		var cy := rng.randf_range(22.0, h - 22.0)
		_fill_ellipse(img, cx, cy, rng.randf_range(10.0, 34.0), rng.randf_range(2.5, 6.0), Color(0.92, 0.95, 0.98), 0.28)
	return ImageTexture.create_from_image(img)


func _build_rover() -> void:
	_rover = Node3D.new()
	_rover.name = "MenuRover"
	var ps: PackedScene = load(ROVER_MODEL)
	if ps != null:
		var model := ps.instantiate() as Node3D
		if model != null:
			_rover.add_child(model)
	_rover.position = Vector3(2.75, 0.04, 4.7)
	_rover.rotation_degrees = Vector3(0.0, 208.0, 0.0)
	add_child(_rover)


func _build_camera() -> void:
	_cam = Camera3D.new()
	_cam.name = "MenuCam"
	_cam.fov = 60.0
	_cam.near = 0.08
	_cam.far = 2000.0
	_cam.position = Vector3(-0.6, 1.62, 9.4)
	_cam.rotation_degrees = Vector3(5.0, -5.0, 0.0)
	_cam.current = true
	add_child(_cam)


func _process(delta: float) -> void:
	_t += delta
	if _stars != null:
		_stars.rotation.y += delta * 0.003
	if _earth != null:
		_earth.rotation.y += delta * 0.02
	if _cam != null:
		_cam.position.x = -0.6 + sin(_t * 0.13) * 0.28
		_cam.position.y = 1.62 + sin(_t * 0.21) * 0.045
		_cam.rotation_degrees = Vector3(5.0 + sin(_t * 0.16) * 0.5, -5.0 + sin(_t * 0.11) * 1.2, 0.0)


# ------------------------------------------------------------------ UI
func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "MenuUI"
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)

	# véu de leitura à esquerda (some para a direita, deixando a cena visível)
	var veil := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.width = 256
	gt.height = 4
	gt.fill_from = Vector2(0.0, 0.0)
	gt.fill_to = Vector2(1.0, 0.0)
	var g := Gradient.new()
	g.set_color(0, Color(0.008, 0.014, 0.035, 0.94))
	g.set_color(1, Color(0.008, 0.014, 0.035, 0.0))
	g.add_point(0.24, Color(0.008, 0.014, 0.035, 0.90))
	g.add_point(0.38, Color(0.008, 0.014, 0.035, 0.46))
	g.add_point(0.52, Color(0.008, 0.014, 0.035, 0.0))
	gt.gradient = g
	veil.texture = gt
	veil.stretch_mode = TextureRect.STRETCH_SCALE
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(veil)

	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 68)
	root.add_theme_constant_override("margin_top", 44)
	root.add_theme_constant_override("margin_bottom", 30)
	_ui.add_child(root)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	root.add_child(col)

	# assinatura
	var kicker_row := HBoxContainer.new()
	kicker_row.add_theme_constant_override("separation", 12)
	col.add_child(kicker_row)
	var bar := ColorRect.new()
	bar.color = Color(1.0, 0.62, 0.27)
	bar.custom_minimum_size = Vector2(36, 3)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kicker_row.add_child(bar)
	var kicker := Label.new()
	kicker.text = "SIMULADOR ESPACIAL EDUCACIONAL"
	kicker.add_theme_font_size_override("font_size", 13)
	kicker.add_theme_color_override("font_color", Color(0.55, 0.84, 1.0))
	kicker_row.add_child(kicker)

	col.add_child(_spacer(18))

	var title := Label.new()
	title.text = "ECOS DO\nSILÊNCIO"
	title.add_theme_font_size_override("font_size", 62)
	title.add_theme_color_override("font_color", Color(0.97, 0.985, 1.0))
	title.add_theme_color_override("font_shadow_color", Color(0.10, 0.45, 0.9, 0.55))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 4)
	title.add_theme_constant_override("line_spacing", -10)
	col.add_child(title)

	var subtitle_row := HBoxContainer.new()
	subtitle_row.add_theme_constant_override("separation", 10)
	col.add_child(subtitle_row)
	var sub_mark := Label.new()
	sub_mark.text = "▸"
	sub_mark.add_theme_font_size_override("font_size", 20)
	sub_mark.add_theme_color_override("font_color", Color(1.0, 0.62, 0.27))
	subtitle_row.add_child(sub_mark)
	var subtitle := Label.new()
	subtitle.text = "EXPLORADORES ESQUECIDOS"
	subtitle.add_theme_font_size_override("font_size", 21)
	subtitle.add_theme_color_override("font_color", Color(0.72, 0.80, 0.92))
	subtitle_row.add_child(subtitle)

	col.add_child(_spacer(20))

	var desc := Label.new()
	desc.text = "Visite os locais onde as máquinas da NASA\nficaram para trás, na Lua e em Marte. Cada\nequipamento guarda uma história de ciência."
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", Color(0.58, 0.67, 0.80))
	desc.add_theme_constant_override("line_spacing", 3)
	col.add_child(desc)

	col.add_child(_spacer(30))

	var start := _btn("INICIAR EXPEDIÇÃO", true, func():
		Game.goto_scene("res://scenes/hub/hub.tscn", "CENTRO DE OPERAÇÕES", "Módulo de Comando — Expedição Ecos do Silêncio"))
	col.add_child(start)

	if Game.visited.size() > 0 or Game.journal.size() > 0:
		col.add_child(_spacer(10))
		var cont := _btn("CONTINUAR EXPEDIÇÃO", false, func():
			if Game.current_site != "":
				Game.goto_site(Game.current_site)
			else:
				Game.goto_scene("res://scenes/hub/hub.tscn", "CENTRO DE OPERAÇÕES", "Módulo de Comando"))
		col.add_child(cont)

	col.add_child(_spacer(10))
	col.add_child(_btn("FONTES CIENTÍFICAS", false, _open_sources))
	col.add_child(_spacer(10))
	col.add_child(_btn("SAIR", false, func(): Game.quit_game()))

	# rodapé fixo
	var foot := Label.new()
	foot.text = "WASD mover   •   E interagir   •   M mapa   •   TAB diário   •   ESPAÇO saltar"
	foot.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	foot.position = Vector2(68, -34)
	foot.add_theme_font_size_override("font_size", 12)
	foot.add_theme_color_override("font_color", Color(0.48, 0.56, 0.68))
	_ui.add_child(foot)

	# pequeno selo à direita
	var badge := VBoxContainer.new()
	badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	badge.position = Vector2(-286, 30)
	badge.custom_minimum_size = Vector2(250, 0)
	badge.alignment = BoxContainer.ALIGNMENT_END
	_ui.add_child(badge)
	var b1 := Label.new()
	b1.text = "13 LOCAIS  •  23 MISSÕES"
	b1.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b1.add_theme_font_size_override("font_size", 13)
	b1.add_theme_color_override("font_color", Color(0.68, 0.86, 1.0))
	badge.add_child(b1)
	var b2 := Label.new()
	b2.text = "LUA  ·  MARTE  ·  HISTÓRIA REAL DA NASA"
	b2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b2.add_theme_font_size_override("font_size", 10)
	b2.add_theme_color_override("font_color", Color(0.45, 0.55, 0.68))
	badge.add_child(b2)

	# entrada suave
	_ui.modulate = Color(1, 1, 1, 0)
	var tw := create_tween()
	tw.tween_property(_ui, "modulate", Color(1, 1, 1, 1), 0.7).set_trans(Tween.TRANS_SINE)


func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _btn(label: String, primary: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(360, 50)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 16)
	b.focus_mode = Control.FOCUS_NONE

	var normal := StyleBoxFlat.new()
	normal.set_corner_radius_all(9)
	normal.content_margin_left = 26
	normal.content_margin_right = 22
	normal.content_margin_top = 12
	normal.content_margin_bottom = 12
	var hover := normal.duplicate() as StyleBoxFlat
	var pressed := normal.duplicate() as StyleBoxFlat

	if primary:
		normal.bg_color = Color(0.96, 0.58, 0.22)
		normal.border_color = Color(1.0, 0.78, 0.48)
		normal.set_border_width_all(1)
		hover.bg_color = Color(1.0, 0.67, 0.31)
		hover.border_color = Color(1.0, 0.9, 0.72)
		hover.set_border_width_all(1)
		hover.shadow_color = Color(1.0, 0.55, 0.18, 0.35)
		hover.shadow_size = 10
		pressed.bg_color = Color(0.80, 0.46, 0.15)
		pressed.set_border_width_all(1)
		b.add_theme_color_override("font_color", Color(0.07, 0.09, 0.14))
		b.add_theme_color_override("font_hover_color", Color(0.05, 0.07, 0.11))
		b.add_theme_color_override("font_pressed_color", Color(0.05, 0.07, 0.11))
		b.add_theme_color_override("font_focus_color", Color(0.07, 0.09, 0.14))
	else:
		normal.bg_color = Color(0.055, 0.095, 0.18, 0.78)
		normal.border_color = Color(0.38, 0.68, 0.95, 0.35)
		normal.set_border_width_all(1)
		hover.bg_color = Color(0.09, 0.18, 0.33, 0.92)
		hover.border_color = Color(0.48, 0.82, 1.0, 0.85)
		hover.set_border_width_all(1)
		hover.shadow_color = Color(0.2, 0.6, 1.0, 0.22)
		hover.shadow_size = 8
		pressed.bg_color = Color(0.04, 0.08, 0.16, 0.95)
		pressed.set_border_width_all(1)
		b.add_theme_color_override("font_color", Color(0.80, 0.88, 0.98))
		b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
		b.add_theme_color_override("font_pressed_color", Color(0.82, 0.9, 1))

	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.mouse_entered.connect(func(): b.modulate = Color(1.06, 1.06, 1.06))
	b.mouse_exited.connect(func(): b.modulate = Color(1, 1, 1))
	b.pressed.connect(func():
		Game.ui_click()
		cb.call())
	return b


func _open_sources() -> void:
	var d := AcceptDialog.new()
	d.title = "Fontes Científicas"
	d.dialog_text = "Dados baseados em fontes oficiais da NASA:\n\n• nssdc.gsfc.nasa.gov (catálogo mestre de missões)\n• history.nasa.gov/alsj (Apollo Lunar Surface Journal)\n• nasa.gov/the-apollo-program\n• mars.nasa.gov/mer (Spirit e Opportunity)\n• mars.nasa.gov/insight\n• mars.nasa.gov/mars2020/mission/helicopter (Ingenuity)\n• jpl.nasa.gov (Viking e Pathfinder)\n\nArquivo completo: docs/scientific_sources.md"
	add_child(d)
	d.popup_centered(Vector2i(560, 420))


static func _fill_ellipse(img: Image, cx: float, cy: float, rw: float, rh: float, col: Color, alpha: float = 1.0) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var y0 := maxi(0, int(cy - rh))
	var y1 := mini(h - 1, int(cy + rh))
	for y in range(y0, y1 + 1):
		var dy := (y - cy) / maxf(rh, 0.001)
		var half := rw * sqrt(maxf(1.0 - dy * dy, 0.0))
		if half <= 0.5:
			continue
		var x0 := maxi(0, int(cx - half))
		var x1 := mini(w - 1, int(cx + half))
		for x in range(x0, x1 + 1):
			if alpha >= 0.999:
				img.set_pixel(x, y, col)
			else:
				var old := img.get_pixel(x, y)
				img.set_pixel(x, y, old.lerp(col, alpha))
