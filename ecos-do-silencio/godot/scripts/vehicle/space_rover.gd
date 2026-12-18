extends CharacterBody3D
## Carro espacial tripulável — primeiro veículo do jogo.
## O jogador entra com (E) perto do carro, acelera com W/S, esterça com A/D e sai com (E).
## O modelo (exterior + cabine) vem de res://assets/models/space_rover.glb.

const MODEL_PATH := "res://assets/models/space_rover.glb"
const SEAT_LOCAL := Vector3(-0.38, -0.06, -0.05)  # pés do motorista; câmera fica 1,62 m acima (assento esportivo)
const MAX_SPEED := 8.6
const REVERSE_SPEED := 3.4
const ACCEL := 6.2
const TURN_RATE := 2.05
const WHEEL_RADIUS := 0.43
const PLAY_LIMIT_SAFE := 146.2

var driver: CharacterBody3D = null
var gravity := 1.62
var _speed := 0.0
var _steer_angle := 0.0
var _wheel_spin := 0.0
var _wheel_front: Array[Node3D] = []
var _wheel_rear: Array[Node3D] = []
var _lights: Array[SpotLight3D] = []
var _prompt_area: Area3D
var _home := Vector3.ZERO
var _home_yaw := 0.0
var _model: Node3D


func _ready() -> void:
	add_to_group("space_rover")
	collision_layer = 1
	collision_mask = 1
	floor_stop_on_slope = true
	floor_max_angle = deg_to_rad(46.0)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.86, 1.05, 3.5)
	col.shape = box
	col.position = Vector3(0.0, 0.56, 0.0)
	add_child(col)

	_model = _load_model()
	if _model != null:
		add_child(_model)
		for wn in ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"]:
			var w := _model.find_child(wn, true, false) as Node3D
			if w != null:
				if wn in ["Wheel_FL", "Wheel_FR"]:
					_wheel_front.append(w)
				else:
					_wheel_rear.append(w)
	_build_lights()
	_build_prompt_area()
	_home = global_position
	_home_yaw = rotation.y


func set_world_gravity(g: float) -> void:
	gravity = g


func _load_model() -> Node3D:
	var ps: PackedScene = load(MODEL_PATH)
	if ps == null:
		push_error("Modelo do carro espacial não encontrado: " + MODEL_PATH)
		return null
	var inst := ps.instantiate() as Node3D
	if inst != null:
		inst.name = "Model"
	return inst


func _build_lights() -> void:
	for sx in [-1.0, 1.0]:
		var l := SpotLight3D.new()
		l.position = Vector3(sx * 0.47, 0.80, -1.72)
		l.rotation_degrees = Vector3(-4.0, 0.0, 0.0)
		l.light_color = Color(1.0, 0.95, 0.82)
		l.light_energy = 4.2
		l.spot_range = 24.0
		l.spot_angle = 30.0
		l.visible = false
		add_child(l)
		_lights.append(l)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0.0, 1.55, -0.1)
	glow.light_color = Color(0.35, 0.80, 1.0)
	glow.light_energy = 0.55
	glow.omni_range = 3.2
	glow.visible = false
	glow.name = "CabinGlow"
	add_child(glow)


func _build_prompt_area() -> void:
	_prompt_area = Area3D.new()
	_prompt_area.name = "RoverPrompt"
	_prompt_area.collision_layer = 4
	_prompt_area.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.2, 1.8, 3.9)
	cs.shape = shape
	_prompt_area.add_child(cs)
	_prompt_area.position = Vector3(0.0, 1.0, 0.0)
	_prompt_area.add_to_group("interactable")
	_prompt_area.set_meta("mission", "action:rover")
	_prompt_area.set_meta("prompt", "[E] — PILOTAR CARRO ESPACIAL")
	add_child(_prompt_area)


func is_occupied() -> bool:
	return driver != null


func enter(player: CharacterBody3D) -> void:
	if driver != null or player == null:
		return
	driver = player
	_speed = 0.0
	velocity = Vector3.ZERO
	floor_snap_length = 0.4
	if player.has_method("set_driving"):
		player.set_driving(true)
	player.global_position = to_global(SEAT_LOCAL)
	player.rotation.y = rotation.y
	player.interact_target_changed.emit("W/S acelerar  •  A/D dirigir  •  E sair do carro")
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	for l in _lights:
		l.visible = true
	var glow := get_node_or_null("CabinGlow") as OmniLight3D
	if glow != null:
		glow.visible = true


func exit_vehicle() -> void:
	if driver == null:
		return
	var p := driver
	var spot := _find_exit_spot()
	driver = null
	_speed = 0.0
	velocity = Vector3.ZERO
	for l in _lights:
		l.visible = false
	var glow := get_node_or_null("CabinGlow") as OmniLight3D
	if glow != null:
		glow.visible = false
	if p.has_method("set_driving"):
		p.set_driving(false)
	p.global_position = spot
	p.rotation.y = rotation.y
	p.interact_target_changed.emit("")
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _find_exit_spot() -> Vector3:
	var space := get_world_3d().direct_space_state
	var candidates := [
		Vector3(-2.05, 0.0, 0.15), Vector3(2.05, 0.0, 0.15),
		Vector3(0.0, 0.0, 2.7), Vector3(0.0, 0.0, -2.7),
		Vector3(-2.1, 0.0, 1.9), Vector3(2.1, 0.0, 1.9),
		Vector3(-2.1, 0.0, -1.9), Vector3(2.1, 0.0, -1.9),
	]
	for c in candidates:
		var wp := to_global(c)
		wp.x = clampf(wp.x, -PLAY_LIMIT_SAFE, PLAY_LIMIT_SAFE)
		wp.z = clampf(wp.z, -PLAY_LIMIT_SAFE, PLAY_LIMIT_SAFE)
		var q := PhysicsRayQueryParameters3D.create(
			Vector3(wp.x, global_position.y + 3.0, wp.z),
			Vector3(wp.x, global_position.y - 4.0, wp.z), 1)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var gy: float = hit["position"].y
		if gy < -5.0 or absf(gy - global_position.y) > 2.2:
			continue
		return Vector3(wp.x, gy + 0.08, wp.z)
	# fallback: ao lado, na altura atual
	var side := to_global(Vector3(-2.05, 0.0, 0.15))
	side.x = clampf(side.x, -PLAY_LIMIT_SAFE, PLAY_LIMIT_SAFE)
	side.z = clampf(side.z, -PLAY_LIMIT_SAFE, PLAY_LIMIT_SAFE)
	return Vector3(side.x, global_position.y + 0.6, side.z)


func _unhandled_input(event: InputEvent) -> void:
	if driver == null:
		return
	if event.is_action_pressed("interact"):
		exit_vehicle()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if global_position.y < -12.0:
		# segurança: nunca perder o carro no vazio
		global_position = _home
		rotation.y = _home_yaw
		velocity = Vector3.ZERO
	if driver == null:
		# carro estacionado: só assenta no terreno
		if not is_on_floor():
			velocity.y -= gravity * delta
		else:
			velocity.y = 0.0
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
		move_and_slide()
		return

	if not is_instance_valid(driver) or not driver.get("driving"):
		driver = null
		return

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.25

	var throttle := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
	var steer := Input.get_action_strength("move_left") - Input.get_action_strength("move_right")
	var target_speed := throttle * (MAX_SPEED if throttle >= 0.0 else REVERSE_SPEED)
	if absf(throttle) < 0.05:
		_speed = move_toward(_speed, 0.0, ACCEL * 1.4 * delta)
	else:
		_speed = move_toward(_speed, target_speed, ACCEL * delta * (2.0 if signf(target_speed) == signf(_speed) else 3.0))

	var speed_factor := clampf(absf(_speed) / 1.8, 0.0, 1.0)
	var dir_sign := 1.0 if _speed >= 0.0 else -1.0
	rotate_y(steer * TURN_RATE * delta * speed_factor * dir_sign)
	_steer_angle = lerp_angle(_steer_angle, steer * 0.42, clampf(delta * 7.0, 0.0, 1.0))

	var forward := -global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	velocity.x = forward.x * _speed
	velocity.z = forward.z * _speed
	move_and_slide()

	# rodas girando e esterçadas
	_wheel_spin -= _speed * delta / WHEEL_RADIUS
	for w in _wheel_front:
		w.rotation = Vector3(-_wheel_spin, _steer_angle, 0.0)
	for w in _wheel_rear:
		w.rotation = Vector3(-_wheel_spin, 0.0, 0.0)

	# motorista sentado: câmera na cabine, olhando para a frente do carro
	if is_instance_valid(driver):
		driver.global_position = to_global(SEAT_LOCAL)
		driver.rotation.y = rotation.y
		driver.velocity = Vector3.ZERO
