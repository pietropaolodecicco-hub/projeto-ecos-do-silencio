extends Node
## Testes automatizados (ECOS_TEST=1, Godot headless):
## 1. Valida MissionDB (missões/locais carregados e referências cruzadas).
## 2. Carrega e roda cada cena (hub e sites), checando jogador, terreno e interativos.
## 3. Testa movimentação, gravidade e pulo do jogador em um site lunar e um marciano.
## Ao final imprime resumo e encerra com exit code (0 = OK, 1 = falhas).

var _failures: Array[String] = []
var _passes: int = 0


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_run_all()


func _check(cond: bool, label: String) -> void:
	if cond:
		_passes += 1
		print("  [PASS] ", label)
	else:
		_failures.append(label)
		print("  [FAIL] ", label)


func _run_all() -> void:
	print("=== ECOS SMOKE TEST — início ===")

	# 1. dados
	_check(MissionDB.missions.size() >= 5, "MissionDB: missões carregadas (%d)" % MissionDB.missions.size())
	_check(MissionDB.all_sites().size() >= 2, "MissionDB: sites com cena existente (%d)" % MissionDB.all_sites().size())
	var ids_ok := true
	for site in MissionDB.all_sites():
		for e in site.get("equipment", []):
			if not MissionDB.missions.has(e["mission"]):
				ids_ok = false
				print("    missão faltando: ", e["mission"])
	_check(ids_ok, "MissionDB: todas as missões referenciadas existem")
	var prev_site := Game.current_site
	var had12: bool = Game.explored.has("apollo12")
	Game.current_site = "apollo12"
	Game.mark_explored("alsep")
	_check(Game.is_explored("apollo12", "alsep") and not Game.is_explored("apollo15", "alsep"),
		"Exploração por local: ALSEP explorado na Apollo 12 não conta na Apollo 15")
	if not had12:
		Game.explored.erase("apollo12")
		Game._save_state()
	Game.current_site = prev_site

	# 2. hub
	get_tree().change_scene_to_file("res://scenes/hub/hub.tscn")
	await _settle(40)
	_check(_scene_ok(), "Hub: cena carregada sem erro")
	_check(_has_player(), "Hub: jogador presente")
	var hub_interact := _count_interactables()
	_check(hub_interact >= 3, "Hub: 3 pontos interativos (mapa, lua, marte) — encontrados %d" % hub_interact)
	var hub_cs := get_tree().current_scene
	var hub_ui := _player().get_node_or_null("UI")
	if hub_ui != null and hub_cs != null and hub_cs.has_method("is_mission_table_open"):
		hub_ui._on_interact("action:open_table")
		await get_tree().process_frame
		var table_open: bool = hub_cs.is_mission_table_open()
		_check(table_open, "Hub: mesa de missões abre com (E) e mostra mapas/objetivos")
		hub_cs.close_mission_table()
		await get_tree().process_frame
		_check(not hub_cs.is_mission_table_open(), "Hub: mesa de missões fecha com (E)/ESC")
	else:
		_check(false, "Hub: mesa de missões ausente")

	# 3. cada site
	for site in MissionDB.all_sites():
		var sid: String = site["id"]
		get_tree().change_scene_to_file(site["scene"])
		await _settle(50)
		_check(_scene_ok(), "Site %s: cena carregada" % sid)
		_check(_has_player(), "Site %s: jogador presente" % sid)
		var n := _count_interactables()
		_check(n >= 1, "Site %s: equipamentos interativos (%d)" % [sid, n])
		var terr := _count_meshes() > 0
		_check(terr, "Site %s: geometria de terreno presente" % sid)
		_check(_player_grounded(), "Site %s: jogador apoiado no terreno (não caiu)" % sid)
		var eqs: Array = site.get("equipment", [])
		var spaced := true
		for i in eqs.size():
			for j in range(i + 1, eqs.size()):
				var a: Array = eqs[i]["pos"]
				var b: Array = eqs[j]["pos"]
				if Vector2(a[0], a[2]).distance_to(Vector2(b[0], b[2])) < 15.0:
					spaced = false
		var sp: Array = site.get("spawn", [0, 0, 0])
		var first: Array = eqs[0]["pos"]
		var spawn_near: bool = Vector2(sp[0], sp[2]).distance_to(Vector2(first[0], first[2])) <= 12.0
		_check(spaced and spawn_near, "Site %s: equipamentos espalhados (>=15 m) e jogador ao lado da nave" % sid)
		var cs := get_tree().current_scene
		var map_ok: bool = cs != null and cs.has_method("get_map_data")
		var n_items := 0
		if map_ok:
			var md: Dictionary = cs.get_map_data()
			n_items = md.get("items", []).size()
			map_ok = n_items == eqs.size() and int(md.get("play_limit", 0)) >= 100
		_check(map_ok, "Site %s: mapa local com %d itens e limite" % [sid, n_items])
		var walls := 0
		if cs != null:
			# paredes do limite: StaticBody3D filho direto da cena (os equipamentos ficam sob os modelos)
			for ch in cs.get_children():
				if ch is StaticBody3D:
					walls += 1
		_check(walls >= 4, "Site %s: paredes de limite presentes (%d)" % [sid, walls])
		var direct_hills := 0
		if cs != null:
			for ch in cs.get_children():
				if ch is MeshInstance3D and (ch as MeshInstance3D).mesh is SphereMesh and ((ch as MeshInstance3D).mesh as SphereMesh).radius < 5.0:
					direct_hills += 1
		_check(direct_hills == 0, "Site %s: borda sem bolas/colinas (só parede invisível)" % sid)
		var obj_areas := 0
		var areas_centered := true
		if cs != null:
			for a in cs.find_children("*", "Area3D", true, false):
				if a.is_in_group("interactable") and str(a.get_meta("mission", "")) != "action:rover":
					obj_areas += 1
					if (a as Node3D).position.length() > 9.0:
						areas_centered = false
		_check(obj_areas == eqs.size() and areas_centered,
			"Site %s: todos os %d objetos têm área (E) centrada no modelo" % [sid, eqs.size()])
		var ray_ok := true
		if cs != null:
			var sst: PhysicsDirectSpaceState3D = cs.get_world_3d().direct_space_state
			for a in cs.find_children("*", "Area3D", true, false):
				if a.is_in_group("interactable") and str(a.get_meta("mission", "")) != "action:rover":
					var ac := (a as Node3D).global_position
					var reached := false
					for dir in [Vector3(8.0, 0.0, 0.0), Vector3(-8.0, 0.0, 0.0), Vector3(0.0, 0.0, 8.0), Vector3(0.0, 0.0, -8.0)]:
						var rq := PhysicsRayQueryParameters3D.create(ac + dir, ac, 4)
						rq.collide_with_areas = true
						rq.collide_with_bodies = false
						var rh: Dictionary = sst.intersect_ray(rq)
						if not rh.is_empty() and rh.get("collider") == a:
							reached = true
							break
					if not reached:
						ray_ok = false
		_check(ray_ok, "Site %s: feixe de interação (camada 4) alcança todas as áreas" % sid)
		var rover := get_tree().get_first_node_in_group("space_rover")
		_check(rover != null and rover is CharacterBody3D, "Site %s: carro espacial estacionado perto do início" % sid)
		if sid == "apollo11":
			var ui_node := _player().get_node_or_null("UI")
			var had_flag: bool = Game.is_explored("apollo11", "apollo11_flag")
			if ui_node != null:
				ui_node._on_interact("apollo11_flag")
				await get_tree().process_frame
				var dossier_ok: bool = ui_node._open_panel == "dossier"
				ui_node.close_all()
				var marked: bool = Game.is_explored("apollo11", "apollo11_flag")
				_check(dossier_ok and marked, "Apollo 11: interagir abre ficha de registro e marca objeto como explorado")
				if not had_flag:
					if Game.explored.has("apollo11"):
						Game.explored["apollo11"].erase("apollo11_flag")
					Game._save_state()
			else:
				_check(false, "Apollo 11: HUD ausente para abrir ficha")

	# 4. física: Lua
	get_tree().change_scene_to_file("res://scenes/moon/apollo11.tscn")
	await _settle(50)
	var moon_test := await _movement_test("apollo11", 1.62)
	_check(moon_test[0], "Física Lua: deslocou-se ao andar (Δ=%.2f m)" % moon_test[1])
	_check(moon_test[2], "Física Lua: pulo altura razoável (h=%.2f m)" % moon_test[3])

	# 5. física: Marte (pulou mais baixo que na Lua)
	get_tree().change_scene_to_file("res://scenes/mars/pathfinder.tscn")
	await _settle(50)
	var mars_test := await _movement_test("pathfinder", 3.71)
	_check(mars_test[0], "Física Marte: deslocou-se ao andar (Δ=%.2f m)" % mars_test[1])
	_check(mars_test[2] and mars_test[3] < moon_test[3], "Física Marte: pulo menor que na Lua (h=%.2f m)" % mars_test[3])

	# 6. limite do mapa: jogador não atravessa a borda
	get_tree().change_scene_to_file("res://scenes/moon/apollo11.tscn")
	await _settle(50)
	var pl := _player()
	if pl != null:
		var gq := PhysicsRayQueryParameters3D.create(Vector3(0.0, 120.0, 138.0), Vector3(0.0, -20.0, 138.0), 1)
		var space_state: PhysicsDirectSpaceState3D = get_tree().current_scene.get_world_3d().direct_space_state
		var gh: Dictionary = space_state.intersect_ray(gq)
		var gy: float = float(gh["position"].y) if not gh.is_empty() else 0.0
		pl.global_position = Vector3(0.0, gy + 1.0, 138.0)
		pl.rotation.y = PI
		await _settle(5)
		Input.action_press("move_forward")
		for i in 420:
			await get_tree().physics_frame
		Input.action_release("move_forward")
		await _settle(5)
		_check(pl.global_position.z < 146.4 and pl.global_position.z > 140.0 and pl.global_position.y > 10.0,
			"Limite do mapa: jogador para um pouco antes da borda (z=%.1f, y=%.1f)" % [pl.global_position.z, pl.global_position.y])
	else:
		_check(false, "Limite do mapa: jogador ausente")

	# 7. carro espacial: entrar, acelerar mais que andando, sair
	get_tree().change_scene_to_file("res://scenes/moon/apollo12_surveyor3.tscn")
	await _settle(50)
	var rv := get_tree().get_first_node_in_group("space_rover")
	var pl2 := _player()
	if rv != null and pl2 != null:
		rv.global_position = Vector3(-20.0, rv.global_position.y, 0.0)
		rv.rotation.y = deg_to_rad(-90.0)
		await _settle(5)
		rv.enter(pl2)
		await _settle(4)
		_check(pl2.driving and pl2.collision_layer == 0, "Carro espacial: (E) coloca o jogador na direção")
		var rstart: Vector3 = pl2.global_position
		Input.action_press("move_forward")
		await _settle(120)
		Input.action_release("move_forward")
		await _settle(5)
		var rdist: float = Vector2(pl2.global_position.x - rstart.x, pl2.global_position.z - rstart.z).length()
		_check(rdist > 7.5 and pl2.driving, "Carro espacial: mais rápido que andando (%.1f m em 2 s)" % rdist)
		rv.exit_vehicle()
		await _settle(25)
		var off_rover: float = Vector2(pl2.global_position.x - rv.global_position.x, pl2.global_position.z - rv.global_position.z).length()
		_check(not pl2.driving and pl2.collision_mask == 1 and off_rover > 1.2 and pl2.global_position.y > -2.0,
			"Carro espacial: (E) sai do carro em pé ao lado (%.1f m)" % off_rover)
	else:
		_check(false, "Carro espacial ausente na Apollo 12")

	print("=== ECOS SMOKE TEST — %d PASSOU, %d FALHOU ===" % [_passes, _failures.size()])
	for f in _failures:
		print("    FALHA: ", f)
	get_tree().quit(0 if _failures.is_empty() else 1)


func _settle(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame


func _scene_ok() -> bool:
	return get_tree().current_scene != null


func _has_player() -> bool:
	var cs := get_tree().current_scene
	if cs == null:
		return false
	return cs.find_children("*", "CharacterBody3D", true, false).size() > 0


func _count_interactables() -> int:
	var cs := get_tree().current_scene
	if cs == null:
		return 0
	var n := 0
	for a in cs.find_children("*", "Area3D", true, false):
		if a.is_in_group("interactable"):
			n += 1
	return n


func _count_meshes() -> int:
	var cs := get_tree().current_scene
	if cs == null:
		return 0
	return cs.find_children("*", "MeshInstance3D", true, false).size()


func _player() -> CharacterBody3D:
	var cs := get_tree().current_scene
	for b in cs.find_children("*", "CharacterBody3D", true, false):
		if not b.is_in_group("space_rover"):
			return b
	return null


func _player_grounded() -> bool:
	var p := _player()
	if p == null:
		return false
	return p.global_position.y > -2.0 and (p.is_on_floor() or p.global_position.y < 5.0)


func _movement_test(site_id: String, expected_g: float) -> Array:
	var p := _player()
	if p == null:
		return [false, 0.0, false, 0.0]
	var g_ok: bool = absf(p.gravity - expected_g) < 0.01
	if not g_ok:
		_failures.append("Gravidade de %s: %.2f (esperado %.2f)" % [site_id, p.gravity, expected_g])
		print("  [FAIL] gravidade esperada")
	else:
		_passes += 1
		print("  [PASS] gravidade correta (%.2f m/s²)" % p.gravity)

	var start := p.global_position
	Input.action_press("move_forward")
	for i in 60:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await _settle(10)
	var moved: float = (p.global_position - start).length()

	var ground_y := p.global_position.y
	Input.action_press("jump")
	for i in 8:
		await get_tree().physics_frame
	Input.action_release("jump")
	var max_h := p.global_position.y
	for i in 240:
		await get_tree().physics_frame
		max_h = maxf(max_h, p.global_position.y)
		if p.is_on_floor() and i > 20:
			break
	var jump_h: float = max_h - ground_y
	return [moved > 0.8, moved, jump_h > 0.9 and jump_h < 6.0, jump_h]
