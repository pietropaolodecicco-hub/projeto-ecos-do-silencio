extends Node3D
## Centro de Operações — módulo de comando ficcional com consoles de expedição.
## Além do modelo base (hub.glb), o código acrescenta telas vivas, globos
## holográficos de Lua e Marte, feixe de projeção, letreiros e luzes em movimento.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const MissionTable := preload("res://scripts/world/mission_table.gd")

var _mission_table: CanvasLayer
var _t := 0.0
var _holo_nodes: Array[Node3D] = []
var _orbit_nodes: Array[Node3D] = []
var _screen_mats: Array[StandardMaterial3D] = []
var _sweep: OmniLight3D
var _beam_mat: StandardMaterial3D
var _table_glow: OmniLight3D


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.005, 0.008, 0.014)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.30, 0.38, 0.50)
	env.ambient_light_energy = 0.24
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# luzes internas: 3 principais + acentos coloridos nos consoles
	for i in 3:
		var l := OmniLight3D.new()
		var ang: float = TAU * i / 3.0 + PI / 4.0
		l.position = Vector3(cos(ang) * 2.4, 3.0, sin(ang) * 2.4)
		l.light_color = Color(0.95, 0.97, 1.0)
		l.light_energy = 1.0
		l.omni_range = 7.0
		l.omni_attenuation = 1.6
		l.shadow_enabled = true
		add_child(l)
	var l_holo := OmniLight3D.new()
	l_holo.position = Vector3(0, 2.6, 0)
	l_holo.light_color = Color(0.55, 0.8, 1.0)
	l_holo.light_energy = 0.65
	l_holo.omni_range = 4.0
	l_holo.omni_attenuation = 1.6
	add_child(l_holo)
	var l_moon_side := OmniLight3D.new()
	l_moon_side.position = Vector3(-2.6, 2.4, -2.6)
	l_moon_side.light_color = Color(0.6, 0.75, 1.0)
	l_moon_side.light_energy = 0.8
	l_moon_side.omni_range = 3.5
	add_child(l_moon_side)
	var l_mars_side := OmniLight3D.new()
	l_mars_side.position = Vector3(2.6, 2.4, -2.6)
	l_mars_side.light_color = Color(1.0, 0.7, 0.5)
	l_mars_side.light_energy = 0.8
	l_mars_side.omni_range = 3.5
	add_child(l_mars_side)

	var hub: Node = load("res://assets/models/hub.glb").instantiate()
	add_child(hub)
	for mi in hub.find_children("*", "MeshInstance3D", true, false):
		mi.create_trimesh_collision()

	# consoles de expedição (posições espelham hub_models.py: r=R-2.4=3.6)
	_make_interactable("console_moon", Vector3(cos(2.36) * 3.6, 0.6, sin(2.36) * 3.6),
		"action:go_moon", "[E] — INICIAR EXPEDIÇÃO LUNAR")
	_make_interactable("console_mars", Vector3(cos(0.78) * 3.6, 0.6, sin(0.78) * 3.6),
		"action:go_mars", "[E] — INICIAR EXPEDIÇÃO MARCIANA")
	_make_interactable("holo_table", Vector3(0, 0.5, 0), "action:open_table", "[E] — MESA DE MISSÕES: MAPAS E OBJETIVOS")

	_mission_table = MissionTable.new()
	_mission_table.name = "MissionTable"
	add_child(_mission_table)

	var player := PLAYER_SCENE.instantiate()
	add_child(player)
	player.position = Vector3(0, 1.2, 3.2)
	player.rotation.y = 0.0
	player.set_gravity(9.8)

	# zumbido interno do módulo
	var hum := AudioStreamPlayer.new()
	hum.stream = Game.audio.suit_hum
	hum.volume_db = -24.0
	add_child(hum)
	hum.play()

	_decorate_hub(hub)


# ------------------------------------------------------------------ decoração
func _decorate_hub(hub: Node) -> void:
	var sites_done := 0
	for sid in Game.visited.keys():
		if Game.visited[sid]:
			sites_done += 1
	var missions_done := 0
	for k in Game.journal.keys():
		if Game.journal[k]:
			missions_done += 1
	var explored_done := 0
	for sid in Game.explored.keys():
		if typeof(Game.explored[sid]) == TYPE_DICTIONARY:
			explored_done += Game.explored[sid].size()

	var cyan := Color(0.42, 0.86, 1.0)
	var amber := Color(1.0, 0.66, 0.34)
	var green := Color(0.52, 0.95, 0.78)

	# 1. telas dos consoles com conteúdo real (texto e gráficos)
	var screens := {
		"consolescr0": ["TELEMETRIA ORBITAL", [
			"ÓRBITA LUNAR  ·  SISTEMA NOMINAL",
			"SINAL  " + _bar(7, 10) + "  ESTÁVEL",
			"APOLLO 11 → 17  ·  5 LOCAIS"], cyan],
		"consolescr1": ["DIÁRIO DE BORDO", [
			"LOCAIS VISITADOS: %d / 13" % sites_done,
			"OBJETOS EXPLORADOS: %d / 27" % explored_done,
			"MISSÕES DESCOBERTAS: %d / 23" % missions_done], green],
		"consolescr2": ["CONEXÃO TERRA–LUA", [
			"LATÊNCIA 1,28 s  ·  LINK ESTÁVEL",
			"ESTAÇÃO DSN CANBERRA",
			"CANAL CIENTÍFICO ATIVO"], cyan],
		"consolescr3": ["COMUNICAÇÕES", [
			"TRANSMISSÃO DE DADOS",
			"BANDA X  ·  8,4 GHz",
			"AGUARDANDO EXPEDIÇÃO"], amber],
		"consolescr4": ["PROGRAMA MARTE", [
			"SOJOURNER  ·  SPIRIT  ·  OPPORTUNITY",
			"8 LOCAIS PARA EXPLORAR",
			"9 MISSÕES  ·  9 EQUIPAMENTOS"], amber],
		"consolescr5": ["ENERGIA DO MÓDULO", [
			"SOLAR     " + _bar(9, 10) + "  87%",
			"BATERIAS  " + _bar(7, 10) + "  74%",
			"SUPORTE DE VIDA  ·  OK"], green],
		"exp_moon_scr": ["PROGRAMA LUA", [
			"5 LOCAIS  ·  14 MISSÕES  ·  18 EQUIPAMENTOS",
			"APOLLO 11, 12, 15, 16 E 17",
			"PRESSIONE [E] NO CONSOLE LUNAR"], cyan],
		"exp_mars_scr": ["PROGRAMA MARTE", [
			"8 LOCAIS  ·  9 MISSÕES  ·  9 EQUIPAMENTOS",
			"VIKING · PATHFINDER · SPIRIT · OPPORTUNITY",
			"PRESSIONE [E] NO CONSOLE MARCIANO"], amber],
	}
	for nm in screens.keys():
		var node := hub.find_child(nm, true, false) as MeshInstance3D
		if node == null:
			continue
		var cfg: Array = screens[nm]
		var mat := _make_screen_material(str(cfg[0]), cfg[1], cfg[2])
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_screen_mats.append(mat)

	# 2. globos holográficos da Lua e de Marte com textura e anéis orbitais
	_dress_globe(hub, "holo_moon", "moon", cyan)
	_dress_globe(hub, "holo_mars", "mars", amber)

	# 3. feixe de projeção da mesa (do teto até a mesa central)
	var beam := MeshInstance3D.new()
	beam.name = "HoloBeam"
	var cone := CylinderMesh.new()
	cone.top_radius = 0.20
	cone.bottom_radius = 1.42
	cone.height = 2.48
	cone.radial_segments = 48
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_mat.albedo_color = Color(0.28, 0.68, 1.0, 0.085)
	_beam_mat.disable_receive_shadows = true
	_beam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	cone.material = _beam_mat
	beam.mesh = cone
	beam.position = Vector3(0.0, 2.06, 0.0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)

	# projetor no teto
	var proj := MeshInstance3D.new()
	proj.name = "HoloProjector"
	var disc := CylinderMesh.new()
	disc.top_radius = 0.42
	disc.bottom_radius = 0.30
	disc.height = 0.09
	disc.radial_segments = 32
	disc.material = _emissive_mat(Color(0.10, 0.16, 0.24), cyan, 1.6)
	proj.mesh = disc
	proj.position = Vector3(0.0, 3.31, 0.0)
	add_child(proj)
	var lens := OmniLight3D.new()
	lens.position = Vector3(0.0, 3.12, 0.0)
	lens.light_color = cyan
	lens.light_energy = 0.9
	lens.omni_range = 3.2
	lens.omni_attenuation = 1.4
	add_child(lens)

	# luz da mesa (pulsação suave)
	_table_glow = OmniLight3D.new()
	_table_glow.position = Vector3(0.0, 1.35, 0.0)
	_table_glow.light_color = Color(0.50, 0.82, 1.0)
	_table_glow.light_energy = 0.55
	_table_glow.omni_range = 2.6
	_table_glow.omni_attenuation = 1.8
	add_child(_table_glow)

	# 4. letreiros nas paredes
	_label3d("CENTRO DE OPERAÇÕES", Vector3(0.0, 2.92, -4.92), 100, 0.0040, Color(0.78, 0.93, 1.0), 0.0)
	_label3d("ECOS DO SILÊNCIO  ·  EXPEDIÇÃO ATIVA", Vector3(0.0, 2.55, -4.94), 46, 0.0026, amber, 0.0)
	# letreiros flutuantes sobre os consoles de expedição (sempre virados ao jogador)
	_billboard3d("LUA  ·  5 LOCAIS  ·  14 MISSÕES", Vector3(-2.55, 2.10, -2.45), 46, 0.0024, cyan)
	_billboard3d("MARTE  ·  8 LOCAIS  ·  9 MISSÕES", Vector3(2.55, 2.10, -2.45), 46, 0.0024, amber)
	# legenda na parede oposta (atrás do jogador)
	_label3d("BEM-VINDO, EXPLORADOR", Vector3(0.0, 2.50, 4.92), 80, 0.0036, Color(0.72, 0.90, 1.0), 180.0)
	_label3d("MESA CENTRAL  [E]  ·  MAPAS E OBJETIVOS", Vector3(0.0, 2.10, 4.93), 42, 0.0024, amber, 180.0)

	# 5. faixas de luz no piso: do portal até a mesa
	var strip_mat := _emissive_mat(Color(0.12, 0.24, 0.34), cyan, 1.5)
	for sz in [-0.55, 0.55]:
		var strip := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.9, 0.012, 0.055)
		bm.material = strip_mat
		strip.mesh = bm
		strip.position = Vector3(-3.55, 0.012, sz)
		add_child(strip)
	var door_strip := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(0.055, 0.012, 2.4)
	dm.material = _emissive_mat(Color(0.24, 0.16, 0.08), amber, 1.4)
	door_strip.mesh = dm
	door_strip.position = Vector3(-5.25, 0.012, 0.0)
	add_child(door_strip)

	# 6. poeira/partículas flutuando no ar
	var motes := CPUParticles3D.new()
	motes.name = "AirMotes"
	motes.amount = 44
	motes.lifetime = 11.0
	motes.preprocess = 8.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(5.0, 1.5, 5.0)
	motes.position = Vector3(0.0, 1.8, 0.0)
	motes.gravity = Vector3(0.0, 0.015, 0.0)
	motes.initial_velocity_min = 0.01
	motes.initial_velocity_max = 0.07
	motes.direction = Vector3(0, 1, 0)
	motes.spread = 180.0
	motes.scale_amount_min = 0.008
	motes.scale_amount_max = 0.020
	motes.color = Color(0.62, 0.84, 1.0, 0.34)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.02, 0.02)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pmat.vertex_color_use_as_albedo = true
	quad.material = pmat
	motes.mesh = quad
	add_child(motes)

	# 7. luz âmbar varrendo o ambiente
	_sweep = OmniLight3D.new()
	_sweep.light_color = Color(1.0, 0.72, 0.42)
	_sweep.light_energy = 0.75
	_sweep.omni_range = 5.0
	_sweep.omni_attenuation = 1.8
	_sweep.position = Vector3(3.6, 2.7, 0.0)
	add_child(_sweep)


func _dress_globe(hub: Node, node_name: String, kind: String, glow: Color) -> void:
	var node := hub.find_child(node_name, true, false) as MeshInstance3D
	if node == null:
		return
	var tex := _make_planet_texture(kind)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 1.0
	mat.emission_enabled = true
	mat.emission = Color(1, 1, 1)
	mat.emission_texture = tex
	mat.emission_energy_multiplier = 0.22 if kind == "moon" else 0.26
	# os globos originais não têm UV utilizável: trocamos por esferas próprias com textura
	node.visible = false
	var globe := MeshInstance3D.new()
	globe.name = node_name + "_Textured"
	var sph := SphereMesh.new()
	sph.radius = 0.285
	sph.height = 0.57
	sph.radial_segments = 40
	sph.rings = 20
	sph.material = mat
	globe.mesh = sph
	globe.position = node.global_position
	globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(globe)
	_holo_nodes.append(globe)

	# anel orbital com satélite girando
	var pivot := Node3D.new()
	pivot.name = "Orbit_" + node_name
	pivot.position = node.global_position
	pivot.rotation_degrees = Vector3(68.0, 0.0, 22.0) if kind == "moon" else Vector3(72.0, 0.0, -18.0)
	add_child(pivot)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.47
	torus.outer_radius = 0.482
	torus.rings = 48
	torus.ring_segments = 8
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(glow.r, glow.g, glow.b, 0.85)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	torus.material = rmat
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(ring)
	var sat := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.036
	sm.height = 0.072
	sm.radial_segments = 10
	sm.rings = 6
	sm.material = _emissive_mat(Color(0.9, 0.95, 1.0), glow, 2.2)
	sat.mesh = sm
	sat.position = Vector3(0.476, 0.0, 0.0)
	pivot.add_child(sat)
	_orbit_nodes.append(pivot)


func _process(delta: float) -> void:
	_t += delta
	for h in _holo_nodes:
		if is_instance_valid(h):
			h.rotate_y(delta * 0.38)
	for o in _orbit_nodes:
		if is_instance_valid(o):
			o.rotate_y(delta * 0.55)
	if _sweep != null:
		var a := _t * 0.45
		_sweep.position = Vector3(cos(a) * 3.5, 2.7, sin(a) * 3.5)
	if _beam_mat != null:
		_beam_mat.albedo_color = Color(0.28, 0.68, 1.0, 0.075 + 0.028 * sin(_t * 1.4))
	if _table_glow != null:
		_table_glow.light_energy = 0.55 + 0.14 * sin(_t * 2.1)
	for i in _screen_mats.size():
		var m := _screen_mats[i]
		if m != null:
			var br := 0.94 + 0.06 * sin(_t * 3.0 + i * 1.7)
			m.albedo_color = Color(br, br, br, 1.0)


# ------------------------------------------------------------------ auxiliares
func _bar(filled: int, total: int) -> String:
	var s := ""
	for i in total:
		s += "▮" if i < filled else "▯"
	return s


func _emissive_mat(base: Color, glow: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = base
	m.emission_enabled = true
	m.emission = glow
	m.emission_energy_multiplier = energy
	m.roughness = 0.5
	return m


func _label3d(text: String, pos: Vector3, font_size: int, pixel_size: float, color: Color, yaw_deg: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = font_size
	l.pixel_size = pixel_size
	l.modulate = color
	l.outline_size = 14
	l.outline_modulate = Color(0.008, 0.015, 0.035, 0.92)
	l.shaded = false
	l.double_sided = false
	l.position = pos
	l.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(l)
	return l


func _billboard3d(text: String, pos: Vector3, font_size: int, pixel_size: float, color: Color) -> Label3D:
	var l := _label3d(text, pos, font_size, pixel_size, color, 0.0)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.outline_size = 16
	return l


func _make_screen_material(title: String, lines: Array, accent: Color) -> StandardMaterial3D:
	var vp := SubViewport.new()
	vp.size = Vector2i(512, 188)
	vp.transparent_bg = false
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)

	var bg := ColorRect.new()
	bg.color = Color(0.008, 0.020, 0.046)
	bg.size = Vector2(512, 188)
	vp.add_child(bg)

	# brilho de fundo no canto
	var glow := ColorRect.new()
	glow.color = Color(accent.r, accent.g, accent.b, 0.07)
	glow.position = Vector2(0, 0)
	glow.size = Vector2(512, 70)
	vp.add_child(glow)

	var topbar := ColorRect.new()
	topbar.color = accent
	topbar.size = Vector2(512, 5)
	vp.add_child(topbar)

	var title_lbl := Label.new()
	title_lbl.text = title
	title_lbl.position = Vector2(22, 14)
	title_lbl.add_theme_font_size_override("font_size", 30)
	title_lbl.add_theme_color_override("font_color", accent)
	title_lbl.add_theme_color_override("font_shadow_color", Color(accent.r, accent.g, accent.b, 0.35))
	title_lbl.add_theme_constant_override("shadow_offset_y", 2)
	vp.add_child(title_lbl)

	var y := 60.0
	for ln in lines:
		var l := Label.new()
		l.text = str(ln)
		l.position = Vector2(24, y)
		l.add_theme_font_size_override("font_size", 19)
		l.add_theme_color_override("font_color", Color(0.80, 0.90, 0.98))
		vp.add_child(l)
		y += 31.0

	# cantos técnicos
	for corner in [Vector2(0, 0), Vector2(500, 0), Vector2(0, 176), Vector2(500, 176)]:
		var tick := ColorRect.new()
		tick.color = Color(accent.r, accent.g, accent.b, 0.6)
		tick.size = Vector2(12, 3) if corner.y == 0.0 else Vector2(12, 3)
		tick.position = corner
		vp.add_child(tick)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = vp.get_texture()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# as telas do modelo olham para dentro: espelha o eixo U para o texto ficar legível
	mat.uv1_scale = Vector3(-1.0, 1.0, 1.0)
	mat.uv1_offset = Vector3(1.0, 0.0, 0.0)
	return mat


func _make_planet_texture(kind: String) -> ImageTexture:
	var w := 512
	var h := 256
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 if kind == "moon" else 19
	if kind == "moon":
		img.fill(Color(0.44, 0.43, 0.42))
		for i in 16:
			var cx := rng.randf_range(0.0, w)
			var cy := rng.randf_range(30.0, h - 30.0)
			_fill_ellipse_tex(img, cx, cy, rng.randf_range(18.0, 70.0), rng.randf_range(10.0, 34.0), Color(0.24, 0.24, 0.27), 0.6)
		for i in 90:
			var cx := rng.randf_range(0.0, w)
			var cy := rng.randf_range(0.0, h)
			var r := rng.randf_range(2.0, 11.0)
			_fill_ellipse_tex(img, cx, cy, r, r * 0.9, Color(0.20, 0.20, 0.23), 0.65)
			_fill_ellipse_tex(img, cx - r * 0.25, cy - r * 0.25, r * 0.7, r * 0.6, Color(0.62, 0.61, 0.59), 0.4)
	else:
		for y in h:
			var t := y / float(h)
			var col := Color(0.60, 0.25, 0.11).lerp(Color(0.40, 0.15, 0.07), absf(t - 0.5) * 2.0)
			for x in w:
				img.set_pixel(x, y, col)
		for i in 26:
			var cx := rng.randf_range(0.0, w)
			var cy := rng.randf_range(24.0, h - 24.0)
			_fill_ellipse_tex(img, cx, cy, rng.randf_range(16.0, 62.0), rng.randf_range(8.0, 26.0), Color(0.24, 0.09, 0.05), 0.55)
		# Valles Marineris estilizado
		_fill_ellipse_tex(img, 250.0, 138.0, 76.0, 7.0, Color(0.16, 0.06, 0.03), 0.7)
		# calotas polares
		for y in 12:
			for x in w:
				img.set_pixel(x, y, Color(0.92, 0.90, 0.88))
				img.set_pixel(x, h - 1 - y, Color(0.92, 0.90, 0.88))
	return ImageTexture.create_from_image(img)


func _fill_ellipse_tex(img: Image, cx: float, cy: float, rw: float, rh: float, col: Color, alpha: float) -> void:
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
			var old := img.get_pixel(x, y)
			img.set_pixel(x, y, old.lerp(col, alpha))


# ------------------------------------------------------------------ API pública
func open_mission_table() -> void:
	if _mission_table != null and _mission_table.has_method("open_table"):
		_mission_table.open_table()


func close_mission_table() -> void:
	if _mission_table != null and _mission_table.has_method("close_table"):
		_mission_table.close_table()


func is_mission_table_open() -> bool:
	return _mission_table != null and _mission_table.has_method("is_open") and _mission_table.is_open()


func _make_interactable(nm: String, pos: Vector3, mission: String, prompt: String) -> void:
	var area := Area3D.new()
	area.name = nm
	area.collision_layer = 4
	area.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, 1.4, 1.6)
	cs.shape = box
	area.add_child(cs)
	area.position = pos
	area.add_to_group("interactable")
	area.set_meta("mission", mission)
	area.set_meta("prompt", prompt)
	add_child(area)
