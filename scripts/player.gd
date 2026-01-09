extends CharacterBody3D
class_name Player

signal health_changed(current: int, max: int)
signal died

@export_category("Movement")
@export var move_speed: float = 8.0
@export var mouse_sensitivity_yaw: float = 0.5
@export var mouse_sensitivity_pitch: float = 0.2

@export_category("Combat")
@export var bullet_scene: PackedScene
@export var fire_rate: float = 0.15
@export var bullet_speed: float = 40.0
@export var bullet_damage: int = 10

@export_category("Skill")
@export var turret_scene: PackedScene
@export var turret_cooldown: float = 6.0
@export var turret_offset_forward: float = 1.2

@export_category("Health")
@export var max_health: int = 100

@onready var pitch_pivot: Node3D = $YawPivot/PitchPivot
@onready var camera: Camera3D = $YawPivot/PitchPivot/SpringArm3D/Camera3D
@onready var muzzle: Marker3D = $YawPivot/Muzzle
@onready var anim_player: AnimationPlayer = $AnimationPlayer # Pastikan nama node sesuai di Inspector

var _health: int
var _shoot_cooldown: float = 0.0
var _turret_cd: float = 0.0
var _is_dead: bool = false
var _was_moving_last_frame: bool = false

func _ready() -> void:
	ensure_default_input()
	_health = max_health
	health_changed.emit(_health, max_health)
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _input(event: InputEvent) -> void:
	if _is_dead: return
	
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		return

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotation_degrees.y -= event.relative.x * mouse_sensitivity_yaw
		pitch_pivot.rotation_degrees.x -= event.relative.y * mouse_sensitivity_pitch
		pitch_pivot.rotation_degrees.x = clamp(pitch_pivot.rotation_degrees.x, -60.0, 60.0)

func _physics_process(delta: float) -> void:
	if _is_dead: return
	
	_shoot_cooldown = maxf(0.0, _shoot_cooldown - delta)
	_turret_cd = maxf(0.0, _turret_cd - delta)

	_handle_movement(delta)
	_handle_shooting()
	_handle_skill()

func _handle_movement(delta: float) -> void:
	var input_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_vec.x, 0, input_vec.y)).normalized()

	# Gravity
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = -0.01

	if direction:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
		
		# LOGIKA ANIMASI JALAN
		if input_vec.y < 0: # Menekan W
			_play_anim("RunForward")
		elif input_vec.y > 0: # Menekan S
			_play_anim("SteppingBackward")
		
		_was_moving_last_frame = true
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed)
		velocity.z = move_toward(velocity.z, 0, move_speed)
		
		# LOGIKA BERHENTI (RifleRunToStop)
		if _was_moving_last_frame:
			_play_anim("RifleRunToStop")
			_was_moving_last_frame = false
		elif not anim_player.is_playing() or anim_player.current_animation == "RifleRunToStop":
			_play_anim("Idle") # Asumsi ada animasi Idle, jika tidak ada anim_player akan abaikan

	move_and_slide()

func _handle_shooting() -> void:
	if bullet_scene == null or _shoot_cooldown > 0.0 or not Input.is_action_pressed("shoot"):
		return

	_shoot_cooldown = fire_rate
	_play_anim("FiringRifle", true) # Force play agar animasi tembak langsung muncul

	var from: Vector3 = camera.global_position
	var to: Vector3 = from + (-camera.global_transform.basis.z) * 1000.0
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, to, 0xFFFFFFFF, [self])
	var hit: Dictionary = space.intersect_ray(query)

	var aim_point: Vector3 = hit["position"] if not hit.is_empty() else to
	var dir: Vector3 = (aim_point - muzzle.global_position).normalized()

	var bullet := bullet_scene.instantiate()
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = muzzle.global_position
	bullet.look_at(bullet.global_position + dir, Vector3.UP)

	if bullet.has_method("setup"):
		bullet.setup(dir, bullet_speed, bullet_damage)

func _handle_skill() -> void:
	if turret_scene == null or _turret_cd > 0.0: return
	if Input.is_action_just_pressed("skill_turret"):
		_place_turret()

func _place_turret() -> void:
	_turret_cd = turret_cooldown
	var t := turret_scene.instantiate()
	get_tree().current_scene.add_child(t)
	var forward := -transform.basis.z
	t.global_position = global_position + forward * turret_offset_forward
	t.rotation.y = rotation.y
	if t is Turret:
		(t as Turret).bullet_scene = bullet_scene

func apply_damage(amount: int) -> void:
	if _is_dead or amount <= 0: return
	
	_health = clamp(_health - amount, 0, max_health)
	health_changed.emit(_health, max_health)
	
	if _health <= 0:
		_die()
	else:
		_play_anim("Reaction", true) # Mainkan animasi kaget saat kena pukul

func _die() -> void:
	_is_dead = true
	died.emit()
	_play_anim("Dying", true)

func heal(amount: int) -> void:
	_health = clamp(_health + amount, 0, max_health)
	health_changed.emit(_health, max_health)

# HELPER UNTUK MENGONTROL ANIMASI
func _play_anim(anim_name: String, force: bool = false) -> void:
	if anim_player == null: return
	if anim_player.has_animation(anim_name):
		if force or anim_player.current_animation != anim_name:
			anim_player.play(anim_name)

# ===========================
# AUTO INPUT MAP (TETAP SAMA)
# ===========================
func ensure_default_input() -> void:
	_ensure_key_action("move_forward", KEY_W)
	_ensure_key_action("move_back", KEY_S)
	_ensure_key_action("move_left", KEY_A)
	_ensure_key_action("move_right", KEY_D)
	_ensure_key_action("pause", KEY_ESCAPE)
	_ensure_key_action("ui_cancel", KEY_ESCAPE)
	_ensure_key_action("skill_turret", KEY_E)
	_ensure_mouse_action("shoot", MOUSE_BUTTON_LEFT)

func _ensure_key_action(action: StringName, key: Key) -> void:
	if not InputMap.has_action(action): InputMap.add_action(action)
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and e.physical_keycode == key: return
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	InputMap.action_add_event(action, ev)

func _ensure_mouse_action(action: StringName, button: MouseButton) -> void:
	if not InputMap.has_action(action): InputMap.add_action(action)
	for e in InputMap.action_get_events(action):
		if e is InputEventMouseButton and e.button_index == button: return
	var mb := InputEventMouseButton.new()
	mb.button_index = button
	InputMap.action_add_event(action, mb)
