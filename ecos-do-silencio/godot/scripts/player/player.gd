extends CharacterBody3D
## Astronauta em primeira pessoa — gravidade e deslocamento específicos por mundo.

signal interact_target_changed(prompt: String)
signal interact_requested(id: String)
signal opened_panel(panel: String)

const PLAYER_SCENE_PATH := "res://scenes/player/player.tscn"

@export var walk_speed := 2.3
@export var sprint_speed := 4.0
@export var gravity := 1.62          # Lua; Marte usa 3.71
@export var jump_velocity := 3.0
@export var air_control := 0.35

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var ray: RayCast3D = $Head/Camera3D/InteractRay
@onready var ui: CanvasLayer = $UI

const FOOTPRINT_MAX := 220

var driving := false
var _entry_t := -1.0
var _entry_done := false
var _pitch := 0.0
var _target_interact: Node3D = null
var _prompt := ""
var _bob_time := 0.0
var _base_cam_y := 0.0
var _step_acc := 0.0
var _foot_side := 1.0
var _was_on_floor := true
var _footprints: Array[Node3D] = []
var _fp_mat: StandardMaterial3D
var _step_player: AudioStreamPlayer
var _dust: CPUParticles3D


func _ready() -> void:
	_base_cam_y = camera.position.y
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_step_player = AudioStreamPlayer.new()
	_step_player.bus = "Master"
	add_child(_step_player)
	_dust = CPUParticles3D.new()
	_dust.one_shot = true
	_dust.emitting = false
	_dust.amount = 14
	_dust.lifetime = 0.75
	_dust.explosiveness = 1.0
	_dust.direction = Vector3(0, 1, 0)
	_dust.spread = 60.0
	_dust.initial_velocity_min = 0.7
	_dust.initial_velocity_max = 1.9
	_dust.scale_amount_min = 0.05
	_dust.scale_amount_max = 0.16
	var quad := QuadMesh.new()
	quad.size = Vector2(0.14, 0.14)
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dmat.vertex_color_use_as_albedo = true
	quad.material = dmat
	_dust.mesh = quad
	_dust.local_coords = false
	add_child(_dust)
	_fp_mat = StandardMaterial3D.new()
	_fp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fp_mat.roughness = 1.0
	var gt := GradientTexture2D.new()
	gt.width = 64
	gt.height = 64
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.set_color(0, Color(0, 0, 0, 0.62))
	gr.set_color(1, Color(0, 0, 0, 0.0))
	gr.add_point(0.65, Color(0, 0, 0, 0.45))
	gt.gradient = gr
	_fp_mat.albedo_color = Color(1, 1, 1)
	_fp_mat.albedo_texture = gt
	_start_entry_stand()


func _start_entry_stand() -> void:
	# Foguete de chegada: o explorador ajoelhado se levanta ao pisar na Lua/Marte.
	if gravity > 5.0 or Game.current_world == "hub":
		return
	if OS.get_environment("ECOS_TEST") == "1":
		return
	_entry_t = 0.0
	camera.position = Vector3(0.0, _base_cam_y - 0.74, 0.0)
	head.rotation = Vector3(-0.62, 0.0, 0.0)
	# primeira pegada + poeira ao firmar o pé
	_do_step(false)


func _update_entry_stand(delta: float) -> void:
	if _entry_t < 0.0:
		return
	_entry_t += delta
	var dur := 1.55
	var k := clampf(_entry_t / dur, 0.0, 1.0)
	# sobe rápido, assenta devagar, com leve balanço lateral
	var e := 1.0 - pow(1.0 - k, 3.0)
	var settle := sin(k * PI * 2.0) * (1.0 - k) * 0.045
	var sway := sin(k * PI * 1.5) * (1.0 - k) * 0.075
	camera.position = Vector3(sway, _base_cam_y - 0.74 * (1.0 - e) - settle, 0.0)
	head.rotation.x = _pitch - (1.0 - e) * 0.62 - (1.0 - k) * 0.0
	head.rotation.z = -sway * 1.6
	if k >= 1.0:
		_entry_t = -1.0
		_entry_done = true
		camera.position = Vector3(0.0, _base_cam_y, 0.0)
		head.rotation = Vector3(_pitch, head.rotation.y, 0.0)


func set_gravity(g: float) -> void:
	gravity = g
	if g > 5.0 and _entry_t >= 0.0:
		_entry_t = -1.0
		camera.position = Vector3(0.0, _base_cam_y, 0.0)
		head.rotation = Vector3(_pitch, head.rotation.y, 0.0)
	# salto proporcional à gravidade local (mesma altura de pulo percebida)
	jump_velocity = sqrt(2.0 * g * 0.9) + 0.35


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var sens: float = Game.settings.mouse_sens
		if driving:
			# dentro do carro: olhar ao redor sem girar o veículo
			head.rotation.y = clampf(head.rotation.y - event.relative.x * sens, -1.25, 1.25)
		else:
			rotate_y(-event.relative.x * sens)
		_pitch = clampf(_pitch - event.relative.y * sens, -1.45, 1.45)
		head.rotation.x = _pitch
	elif event.is_action_pressed("interact"):
		if driving:
			return
		if _target_interact != null:
			interact_requested.emit(_target_interact.get_meta("mission", ""))
			set_prompt("", null)
	elif event.is_action_pressed("map"):
		opened_panel.emit("map")
	elif event.is_action_pressed("journal"):
		opened_panel.emit("journal")
	elif event.is_action_pressed("pause"):
		opened_panel.emit("pause")


func set_driving(v: bool) -> void:
	driving = v
	velocity = Vector3.ZERO
	_target_interact = null
	if _entry_t >= 0.0:
		_entry_t = -1.0
		camera.position = Vector3(0.0, _base_cam_y, 0.0)
		head.rotation = Vector3(_pitch, head.rotation.y, 0.0)
	if v:
		collision_layer = 0
		collision_mask = 0
		_pitch = -0.24
		head.rotation = Vector3(_pitch, 0.0, 0.0)
		if _step_player != null:
			_step_player.stop()
		if _dust != null:
			_dust.emitting = false
	else:
		collision_layer = 2
		collision_mask = 1
		_pitch = 0.0
		head.rotation = Vector3.ZERO


func _physics_process(delta: float) -> void:
	if driving:
		velocity = Vector3.ZERO
		return
	_update_entry_stand(delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		if Input.is_action_just_pressed("jump"):
			velocity.y = jump_velocity

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	if direction:
		var accel := 6.0 if is_on_floor() else 6.0 * air_control
		velocity.x = move_toward(velocity.x, direction.x * speed, accel * delta * speed)
		velocity.z = move_toward(velocity.z, direction.z * speed, accel * delta * speed)
	else:
		var decel := 5.0 if is_on_floor() else 2.0
		velocity.x = move_toward(velocity.x, 0.0, decel * delta * speed)
		velocity.z = move_toward(velocity.z, 0.0, decel * delta * speed)

	move_and_slide()
	_update_head_bob(delta)
	_update_interact_target()
	_update_steps(delta)


func _update_steps(delta: float) -> void:
	var on_floor := is_on_floor()
	var hspeed := Vector2(velocity.x, velocity.z).length()
	if on_floor and not _was_on_floor:
		_do_step(true)   # impacto do pouso
	_was_on_floor = on_floor
	if not on_floor or hspeed < 0.3:
		return
	_step_acc += hspeed * delta
	if _step_acc >= 0.85:
		_step_acc = 0.0
		_do_step(false)


func _do_step(is_landing: bool) -> void:
	var world: String = Game.current_world
	var stream: AudioStreamWAV
	var db := -8.0
	if world == "moon":
		stream = Game.audio.step_moon
		db = -6.0
	elif world == "mars":
		stream = Game.audio.step_mars
		db = -6.0
	else:
		stream = Game.audio.step_metal
		db = -16.0
	_step_player.stream = stream
	_step_player.volume_db = db - (2.0 if is_landing else 0.0)
	_step_player.pitch_scale = randf_range(0.9, 1.1)
	_step_player.play()

	var ground: Variant = _ground_point()
	if ground == null:
		return
	if world != "hub":
		# pegada (decalque suave no regolito)
		var fwd := -transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		var side := transform.basis.x.normalized()
		var off := side * (0.13 * _foot_side) + fwd * randf_range(-0.02, 0.02)
		_foot_side = -_foot_side
		var fp := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.17, 0.30) if not is_landing else Vector2(0.26, 0.42)
		fp.mesh = pm
		fp.material_override = _fp_mat
		get_parent().add_child(fp)
		fp.global_position = ground + Vector3(0, 0.015, 0) + off
		fp.rotation.y = atan2(-fwd.x, -fwd.z) + randf_range(-0.12, 0.12)
		_footprints.append(fp)
		if _footprints.size() > FOOTPRINT_MAX:
			var old: Node3D = _footprints.pop_front()
			if is_instance_valid(old):
				old.queue_free()
		# poeira levantada pelo passo
		_dust.color = Color(0.72, 0.68, 0.62) if world == "moon" else Color(0.78, 0.55, 0.38)
		_dust.gravity = Vector3(0, -0.55 if world == "moon" else -1.3, 0)
		_dust.global_position = ground + Vector3(0, 0.06, 0)
		_dust.restart()


func _ground_point() -> Variant:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(
		global_position + Vector3(0, 0.6, 0), global_position + Vector3(0, -1.6, 0), 1)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return null
	return hit["position"]


func _update_head_bob(delta: float) -> void:
	if _entry_t >= 0.0:
		return
	var hspeed := Vector2(velocity.x, velocity.z).length()
	if Game.settings.camera_fx and is_on_floor() and hspeed > 0.3:
		_bob_time += delta * hspeed * 2.4
		camera.position.y = _base_cam_y + sin(_bob_time) * 0.035
	else:
		_bob_time = 0.0
		camera.position.y = lerpf(camera.position.y, _base_cam_y, delta * 6.0)


func _update_interact_target() -> void:
	if ray == null:
		return
	if ray.is_colliding() and ray.get_collider() is Node3D and ray.get_collider().is_in_group("interactable"):
		var n := ray.get_collider() as Node3D
		if _target_interact != n:
			_target_interact = n
			var mission: String = n.get_meta("mission", "")
			var custom: String = n.get_meta("prompt", "")
			var prompt := custom if custom != "" else "[E] — INVESTIGAR EQUIPAMENTO"
			interact_target_changed.emit(prompt)
	else:
		if _target_interact != null:
			_target_interact = null
			set_prompt("", null)


func set_prompt(text: String, _t) -> void:
	_prompt = text
	interact_target_changed.emit(text)
