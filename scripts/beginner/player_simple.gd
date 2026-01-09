extends CharacterBody3D

# Versi super-sederhana Player untuk pemula.
# - Movement: langsung (tanpa acceleration)
# - Shooting: hitscan (raycast), tidak pakai Bullet scene

@export var move_speed: float = 8.0
@export var mouse_sensitivity: float = 0.0025
@export var max_pitch_degrees: float = 75.0
@export var damage: int = 10

@onready var yaw_pivot: Node3D = $YawPivot
@onready var pitch_pivot: Node3D = $YawPivot/PitchPivot
@onready var camera: Camera3D = $YawPivot/PitchPivot/SpringArm3D/Camera3D

var _yaw := 0.0
var _pitch := 0.0

func _ready() -> void:
	# Input minimal
	if not InputMap.has_action("move_forward"):
		InputMap.add_action("move_forward")
		var ev := InputEventKey.new(); ev.physical_keycode = KEY_W
		InputMap.action_add_event("move_forward", ev)
	# (Untuk versi lengkap, lihat scripts/player.gd)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * mouse_sensitivity
		_pitch -= event.relative.y * mouse_sensitivity
		var max_pitch := deg_to_rad(max_pitch_degrees)
		_pitch = clamp(_pitch, -max_pitch, max_pitch)
		yaw_pivot.rotation.y = _yaw
		pitch_pivot.rotation.x = _pitch

func _physics_process(delta: float) -> void:
	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var local_dir := Vector3(input_vec.x, 0, input_vec.y)
	var desired_dir := (Basis(Vector3.UP, _yaw) * local_dir)
	if desired_dir.length() > 0.001:
		desired_dir = desired_dir.normalized()

	velocity.x = desired_dir.x * move_speed
	velocity.z = desired_dir.z * move_speed
	velocity.y = -0.01
	move_and_slide()

	if Input.is_action_just_pressed("shoot"):
		_shoot_hitscan()

func _shoot_hitscan() -> void:
	var from := camera.global_position
	var to := from + (-camera.global_transform.basis.z) * 200.0
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [self]
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return
	var body := hit.get("collider")
	if body and body.has_method("take_damage"):
		body.take_damage(damage)
