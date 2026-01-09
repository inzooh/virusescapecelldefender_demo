extends Node3D
class_name Turret

@export var bullet_scene: PackedScene
@export var turret_range: float = 12.0
@export var fire_rate: float = 0.18
@export var bullet_speed: float = 45.0
@export var damage: int = 8
@export var lifetime: float = 10.0

@onready var timer: Timer = $Timer
@onready var muzzle: Marker3D = $Muzzle
@onready var area: Area3D = $RangeArea

var _targets: Array[Node3D] = []

func _ready() -> void:
	timer.wait_time = fire_rate
	timer.timeout.connect(_try_shoot)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)
	timer.start()

	# Auto-despawn turret after lifetime
	await get_tree().create_timer(lifetime).timeout
	queue_free()

func _on_body_entered(b: Node) -> void:
	if b is Node3D and b.is_in_group("virus"):
		_targets.append(b)

func _on_body_exited(b: Node) -> void:
	if b is Node3D:
		_targets.erase(b)

func _try_shoot() -> void:
	_targets = _targets.filter(func(t): return is_instance_valid(t))
	if _targets.is_empty():
		return
	if bullet_scene == null:
		return

	var target: Node3D = _pick_nearest_target()
	if target == null:
		return

	var dir := (target.global_position - muzzle.global_position).normalized()
	var bullet := bullet_scene.instantiate()
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = muzzle.global_position
	bullet.look_at(bullet.global_position + dir, Vector3.UP)
	if bullet.has_method("setup"):
		bullet.setup(dir, bullet_speed, damage)

func _pick_nearest_target() -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for t in _targets:
		if not is_instance_valid(t):
			continue
		var d := muzzle.global_position.distance_to(t.global_position)
		if d < best_d and d <= turret_range:
			best_d = d
			best = t
	return best
