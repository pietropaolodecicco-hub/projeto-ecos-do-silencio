extends Node3D
## Centro de Operações — módulo de comando ficcional com consoles de expedição.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.005, 0.008, 0.014)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.30, 0.38, 0.50)
	env.ambient_light_energy = 0.22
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
	l_holo.light_energy = 0.9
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
	_make_interactable("holo_table", Vector3(0, 0.5, 0), "action:open_map", "[E] — ABRIR MAPA DE EXPLORAÇÃO")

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
