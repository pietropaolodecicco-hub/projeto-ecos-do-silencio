extends Node3D
## Construtor genérico de locais de exploração — dados vindos de MissionDB (sites.json).
## Monta: ambiente/iluminação, terreno + rochas com colisão, equipamentos interativos e o jogador.

@export var site_id := "apollo11"

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")


var _equipment: Array[Node3D] = []
var _equipment_bodies: Array[RID] = []


func _ready() -> void:
	var site := MissionDB.site(site_id)
	if site.is_empty():
		push_error("Site não encontrado: " + site_id)
		return
	var world: String = site.get("world", "moon")
	_build_environment(world)
	_build_sun(world, site)
	# terreno/rochas por variante de site (opcional: "terrain": "moon_b" | "mars_c" ...)
	var tname: String = site.get("terrain", "moon" if world == "moon" else "mars")
	_spawn_model(tname + "_terrain", Vector3.ZERO, 0.0, true)
	_spawn_model(tname + "_rocks", Vector3.ZERO, 0.0, true)
	_spawn_equipment(site)
	_spawn_player(site, world)
	Game.visit_site(site_id)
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
	mi.mesh = sphere
	mi.material_override = mat
	mi.position.y = 40
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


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
		_equipment.append(inst)
		var sink: float = e.get("sink", 0.0)
		inst.position.y -= sink
		# colisão física aproximada (box do AABB)
		var aabb := _merged_aabb(inst)
		if aabb.size.length() > 0.0:
			var body := StaticBody3D.new()
			body.collision_layer = 1
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = aabb.size * Vector3(1.0, 1.0, 1.0) * 0.92
			shape.shape = box
			body.add_child(shape)
			body.position = aabb.get_center()
			body.position.y = maxf(body.position.y, aabb.position.y + aabb.size.y * 0.46)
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
			area.position = aabb.get_center()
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
