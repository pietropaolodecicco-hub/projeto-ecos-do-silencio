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

var _pitch := 0.0
var _target_interact: Node3D = null
var _prompt := ""
var _bob_time := 0.0
var _base_cam_y := 0.0


func _ready() -> void:
	_base_cam_y = camera.position.y
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func set_gravity(g: float) -> void:
	gravity = g
	# salto proporcional à gravidade local (mesma altura de pulo percebida)
	jump_velocity = sqrt(2.0 * g * 0.9) + 0.35


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var sens: float = Game.settings.mouse_sens
		rotate_y(-event.relative.x * sens)
		_pitch = clampf(_pitch - event.relative.y * sens, -1.45, 1.45)
		head.rotation.x = _pitch
	elif event.is_action_pressed("interact"):
		if _target_interact != null:
			interact_requested.emit(_target_interact.get_meta("mission", ""))
			set_prompt("", null)
	elif event.is_action_pressed("map"):
		opened_panel.emit("map")
	elif event.is_action_pressed("journal"):
		opened_panel.emit("journal")
	elif event.is_action_pressed("pause"):
		opened_panel.emit("pause")


func _physics_process(delta: float) -> void:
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


func _update_head_bob(delta: float) -> void:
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
