extends Node3D
## Construtor genérico de locais de exploração — dados vindos de MissionDB (sites.json).
## Monta: ambiente/iluminação, terreno + rochas com colisão, equipamentos interativos e o jogador.

@export var site_id := "apollo11"

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ROVER_SCRIPT := preload("res://scripts/vehicle/space_rover.gd")
const WORLD_HALF := 150.0   # metade do terreno (300 x 300 m)
const PLAY_LIMIT := 147.0   # parede invisível: um pouco antes da borda do terreno


var _equipment: Array[Node3D] = []
var _equipment_bodies: Array[RID] = []
var _sun: DirectionalLight3D
var _player: CharacterBody3D
var _spawn_pos := Vector3.ZERO
var _rover: CharacterBody3D


func get_rover() -> CharacterBody3D:
	return _rover


func _ready() -> void:
	var site := MissionDB.site(site_id)
	if site.is_empty():
		push_error("Site não encontrado: " + site_id)
		return
	var world: String = site.get("world", "moon")
	Game.visit_site(site_id)
	_build_environment(world)
	_build_sun(world, site)
	if world == "moon":
		add_child(_make_earth())
	_ambient_audio(world)
	# terreno/rochas por variante de site (opcional: "terrain": "moon_b" | "mars_c" ...)
	var tname: String = site.get("terrain", "moon" if world == "moon" else "mars")
	_spawn_model(tname + "_terrain", Vector3.ZERO, 0.0, true)
	_spawn_model(tname + "_rocks", Vector3.ZERO, 0.0, true)
	_spawn_equipment(site)
	_spawn_player(site, world)
	_spawn_rover(site, world)
	_build_boundary(world)
	_settle_equipment()


# ---------------------------------------------------------------- ambiente
func _build_environment(world: String) -> void:
	var env := Environment.new()
	if world == "moon":
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0, 0, 0)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.08, 0.08, 0.10)
		env.ambient_light_energy = 1.6
		env.fog_enabled = false
	else:
		var sky := Sky.new()
		var mat := ProceduralSkyMaterial.new()
		mat.sky_top_color = Color(0.40, 0.21, 0.13)
		mat.sky_horizon_color = Color(0.73, 0.46, 0.30)
		mat.sky_curve = 0.12
		mat.ground_bottom_color = Color(0.32, 0.16, 0.10)
		mat.ground_horizon_color = Color(0.75, 0.50, 0.34)
		sky.sky_material = mat
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = 0.85
		env.fog_enabled = true
		env.fog_light_color = Color(0.66, 0.44, 0.31)
		env.fog_density = 0.0035
		env.fog_sky_affect = 0.1
		env.fog_depth_begin = 60.0
		env.fog_depth_end = 260.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	if world == "moon":
		add_child(_make_stars())


func _make_stars() -> MeshInstance3D:
	var w := 1024
	var h := 512
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 1))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 900:
		var x := rng.randi_range(0, w - 1)
		var y := rng.randi_range(h / 4, h - 1)
		var b := rng.randf_range(0.25, 1.0)
		img.set_pixel(x, y, Color(b, b, b * 0.97, 1))
		if rng.randf() < 0.3:
			var dx := 1 if rng.randf() < 0.5 else -1
			img.set_pixel(clampi(x + dx, 0, w - 1), y, Color(b * 0.55, b * 0.55, b * 0.55, 1))
	var tex := ImageTexture.create_from_image(img)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1)
	mat.albedo_texture = tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_FRONT

	var sphere := SphereMesh.new()
	sphere.radius = 480.0
	sphere.height = 960.0
	sphere.radial_segments = 24
	sphere.rings = 12
	var mi := MeshInstance3D.new()
	mi.name = "Earth"
	mi.mesh = sphere
	mi.material_override = mat
	mi.position.y = 40
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Terra no céu lunar — esfera iluminada pelo Sol da própria cena (fase emergente).
func _make_earth() -> MeshInstance3D:
	var img := Image.create_empty(256, 128, false, Image.FORMAT_RGB8)
	img.fill(Color(0.09, 0.24, 0.52))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	# continentes (elipses irregulares)
	for i in 16:
		var cx := rng.randf_range(24.0, 232.0)
		var cy := rng.randf_range(26.0, 102.0)
		var rw := rng.randf_range(7.0, 20.0)
		var rh := rng.randf_range(5.0, 14.0)
		var col := Color(rng.randf_range(0.24, 0.38), rng.randf_range(0.36, 0.5), rng.randf_range(0.18, 0.26))
		_fill_ellipse(img, cx, cy, rw, rh, col)
	# calotas polares
	_fill_ellipse(img, 128, 4, 130, 8, Color(0.9, 0.93, 0.95))
	_fill_ellipse(img, 128, 124, 130, 8, Color(0.9, 0.93, 0.95))
	# nuvens
	for i in 10:
		var cx := rng.randf_range(16.0, 240.0)
		var cy := rng.randf_range(14.0, 114.0)
		_fill_ellipse(img, cx, cy, rng.randf_range(9.0, 22.0), rng.randf_range(3.0, 6.0), Color(0.88, 0.9, 0.92))
	var tex := ImageTexture.create_from_image(img)

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 1.0
	var sphere := SphereMesh.new()
	sphere.radius = 7.0
	sphere.height = 14.0
	sphere.radial_segments = 32
	sphere.rings = 16
	sphere.material = mat
	var mi := MeshInstance3D.new()
	mi.name = "Earth"
	mi.mesh = sphere
	# fase fisicamente coerente: Terra longe do Sol no céu (gibosa ~93%)
	var az := 0.0
	var el := deg_to_rad(38.0)
	if _sun != null:
		var sd := -_sun.global_basis.z
		var raw_az := atan2(sd.x, -sd.z)
		az = raw_az + deg_to_rad(150.0)
	else:
		az = 0.0
	var earth_dir := Vector3(cos(el) * sin(az), sin(el), -cos(el) * cos(az))
	mi.position = earth_dir * 280.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func _fill_ellipse(img: Image, cx: float, cy: float, rw: float, rh: float, col: Color) -> void:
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
			img.set_pixel(x, y, col)


func _ambient_audio(world: String) -> void:
	var p := AudioStreamPlayer.new()
	p.bus = "Master"
	if world == "mars":
		p.stream = Game.audio.wind_mars
		p.volume_db = -13.0
	else:
		p.stream = Game.audio.suit_hum
		p.volume_db = -26.0
	add_child(p)
	p.play()


func _build_sun(world: String, site: Dictionary) -> void:
	var sun := DirectionalLight3D.new()
	if world == "moon":
		sun.light_color = Color(1.0, 0.985, 0.955)
		sun.light_energy = 1.2
		sun.shadow_blur = 0.9
	else:
		sun.light_color = Color(1.0, 0.90, 0.78)
		sun.light_energy = 1.0
		sun.shadow_blur = 1.4
	sun.shadow_enabled = true
	sun.shadow_bias = 0.6
	sun.shadow_normal_bias = 2.0
	var deg: Array = site.get("sun_deg", [-52.0, 40.0])
	sun.rotation_degrees = Vector3(deg[0], deg[1], 0)
	sun.light_angular_distance = 0.4
	add_child(sun)
	_sun = sun


# ---------------------------------------------------------------- modelos
func _spawn_model(name: String, pos: Vector3, rot_deg: float, with_collision: bool) -> Node:
	var path := "res://assets/models/%s.glb" % name
	var ps: PackedScene = load(path)
	if ps == null:
		push_error("Modelo não encontrado: " + path)
		return null
	var inst := ps.instantiate()
	add_child(inst)
	inst.position = pos
	inst.rotation.y = deg_to_rad(rot_deg)
	if with_collision:
		_add_trimesh_collision(inst)
	return inst


func _add_trimesh_collision(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		mi.create_trimesh_collision()


func _merged_aabb(inst: Node3D) -> AABB:
	var first := true
	var total := AABB()
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = mi.global_transform * mi.get_aabb()
		if first:
			total = box
			first = false
		else:
			total = total.merge(box)
	return total


func _spawn_equipment(site: Dictionary) -> void:
	var eqs: Array = site.get("equipment", [])
	for e in eqs:
		var posv := Vector3(e["pos"][0], e["pos"][1], e["pos"][2])
		var inst := _spawn_model(e["model"], posv, float(e.get("rot_deg", 0.0)), false)
		if inst == null:
			continue
		inst.name = "Eq_" + str(e["model"])
		inst.set_meta("model", str(e["model"]))
		inst.set_meta("mission", str(e.get("mission", "")))
		_equipment.append(inst)
		var sink: float = e.get("sink", 0.0)
		inst.position.y -= sink
		# colisão física aproximada (box do AABB) — centro convertido para coordenadas LOCAIS do modelo
		var aabb := _merged_aabb(inst)
		var local_center: Vector3 = inst.to_local(aabb.get_center())
		var local_bottom_y: float = aabb.position.y - inst.global_position.y
		if aabb.size.length() > 0.0:
			var body := StaticBody3D.new()
			body.collision_layer = 1
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = aabb.size * Vector3(1.0, 1.0, 1.0) * 0.92
			shape.shape = box
			body.add_child(shape)
			body.position = Vector3(local_center.x, maxf(local_center.y, local_bottom_y + aabb.size.y * 0.46), local_center.z)
			inst.add_child(body)
			_equipment_bodies.append(body.get_rid())
		# área interativa
		if e.has("mission"):
			var area := Area3D.new()
			area.collision_layer = 4
			area.collision_mask = 0
			var ashape := CollisionShape3D.new()
			var abox := BoxShape3D.new()
			abox.size = (aabb.size * 1.25).max(Vector3(1.6, 1.6, 1.6))
			ashape.shape = abox
			area.add_child(ashape)
			area.position = local_center
			area.add_to_group("interactable")
			area.set_meta("mission", e["mission"])
			if e.has("prompt"):
				area.set_meta("prompt", e["prompt"])
			inst.add_child(area)


func _spawn_player(site: Dictionary, world: String) -> void:
	var player := PLAYER_SCENE.instantiate()
	add_child(player)
	var sp: Array = site.get("spawn", [0.0, 1.5, 20.0])
	player.position = Vector3(sp[0], sp[1] + 1.2, sp[2])
	player.rotation.y = deg_to_rad(float(site.get("spawn_yaw", 0.0)))
	player.set_gravity(1.62 if world == "moon" else 3.71)
	_player = player
	_spawn_pos = player.position


func _spawn_rover(site: Dictionary, world: String) -> void:
	_rover = ROVER_SCRIPT.new()
	_rover.name = "SpaceRover"
	add_child(_rover)
	var sp: Array = site.get("spawn", [0.0, 1.5, 20.0])
	_rover.position = Vector3(sp[0] + 4.4, sp[1] + 0.35, sp[2] - 2.0)
	_rover.rotation.y = deg_to_rad(-28.0)
	_rover.set_world_gravity(1.62 if world == "moon" else 3.71)


func _physics_process(_delta: float) -> void:
	# segurança: se por algum motivo cair fora do terreno, volta ao ponto de partida
	if _player != null and is_instance_valid(_player) and _player.global_position.y < -12.0:
		_player.global_position = _spawn_pos
		_player.velocity = Vector3.ZERO


## Borda do mapa: apenas paredes invisíveis um pouco antes do fim do terreno (sem bolas/colinas).
func _build_boundary(_world: String) -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	for side in 4:
		var body := StaticBody3D.new()
		body.name = "BoundaryWall"
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		if side < 2:
			box.size = Vector3(2.0, 80.0, WORLD_HALF * 2.0)
			body.position = Vector3((-PLAY_LIMIT if side == 0 else PLAY_LIMIT), 20.0, 0.0)
		else:
			box.size = Vector3(WORLD_HALF * 2.0, 80.0, 2.0)
			body.position = Vector3(0.0, 20.0, (-PLAY_LIMIT if side == 2 else PLAY_LIMIT))
		cs.shape = box
		body.add_child(cs)
		add_child(body)


## Dados para o mapa local: itens, jogador, limites e símbolos.
func get_map_data() -> Dictionary:
	var items: Array = []
	for inst in _equipment:
		if not is_instance_valid(inst):
			continue
		var mission: String = str(inst.get_meta("mission", ""))
		var m: Dictionary = MissionDB.mission(mission) if mission != "" else {}
		items.append({
			"pos": Vector2(inst.global_position.x, inst.global_position.z),
			"model": str(inst.get_meta("model", "")),
			"kind": symbol_kind(str(inst.get_meta("model", ""))),
			"mission": mission,
			"name": str(m.get("name", inst.name)),
			"explored": Game.is_explored(site_id, mission),
		})
	var ppos := Vector2.ZERO
	var pyaw := 0.0
	if _player != null and is_instance_valid(_player):
		ppos = Vector2(_player.global_position.x, _player.global_position.z)
		pyaw = _player.rotation.y
	return {
		"items": items,
		"player": ppos,
		"yaw": pyaw,
		"world_half": WORLD_HALF,
		"play_limit": PLAY_LIMIT,
	}


static func symbol_kind(model: String) -> String:
	if model.ends_with("_lm") or model in ["viking_lander", "pathfinder_base", "phoenix", "insight"]:
		return "nave"
	if model in ["apollo_lrv", "mer_rover", "sojourner"]:
		return "rover"
	if model == "apollo11_flag":
		return "bandeira"
	if model == "apollo11_camera":
		return "camera"
	if model in ["apollo11_psep", "alsep_station"]:
		return "instrumento"
	if model == "apollo11_lrrr":
		return "refletor"
	if model == "ingenuity":
		return "helicoptero"
	return "equipamento"


## Assenta cada equipamento sobre o terreno real (raycast), evitando afundar/flutuar.
func _settle_equipment() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	for inst in _equipment:
		if not is_instance_valid(inst):
			continue
		var aabb := _merged_aabb(inst)
		if aabb.size.length() <= 0.0:
			continue
		var cx := inst.global_position.x
		var cz := inst.global_position.z
		var q := PhysicsRayQueryParameters3D.create(Vector3(cx, 80.0, cz), Vector3(cx, -30.0, cz), 1)
		q.exclude = _equipment_bodies
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			continue
		var ground_y: float = hit["position"].y
		inst.global_position.y += ground_y - aabb.position.y - 0.02
		if OS.get_environment("ECOS_DEBUG_EQ") != "":
			print("[ECOS_EQ] ", inst.name, " pos=", inst.global_position, " aabb=", _merged_aabb(inst))
