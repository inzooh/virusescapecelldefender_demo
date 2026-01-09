extends Area3D
class_name Bullet

@export var lifetime: float = 2.0

var _direction: Vector3 = Vector3.FORWARD
var _speed: float = 0.1
var _damage: int = 10
var _time_left: float

func _ready() -> void:
	_time_left = lifetime
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func setup(dir: Vector3, speed: float, damage: int) -> void:
	_direction = dir.normalized()
	_speed = speed
	_damage = damage

func _physics_process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		queue_free()
		return
	global_position += _direction * _speed * delta

func _apply_damage(target: Node) -> void:
	if target and target.has_method("take_damage"):
		target.take_damage(_damage)

func _on_body_entered(body: Node) -> void:
	_apply_damage(body)
	queue_free()

func _on_area_entered(area: Area3D) -> void:
	var hit_target := area.get_parent()
	_apply_damage(hit_target)
	queue_free()
