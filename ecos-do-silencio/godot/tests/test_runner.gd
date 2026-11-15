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

	# 2. hub
	get_tree().change_scene_to_file("res://scenes/hub/hub.tscn")
	await _settle(40)
	_check(_scene_ok(), "Hub: cena carregada sem erro")
	_check(_has_player(), "Hub: jogador presente")
	var hub_interact := _count_interactables()
	_check(hub_interact >= 3, "Hub: 3 pontos interativos (mapa, lua, marte) — encontrados %d" % hub_interact)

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
	var bodies := cs.find_children("*", "CharacterBody3D", true, false)
	return bodies[0] if bodies.size() > 0 else null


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
