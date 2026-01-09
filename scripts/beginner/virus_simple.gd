extends CharacterBody3D

# Versi super-sederhana Virus untuk pemula.
# Tetap menggunakan NavigationAgent3D, tapi:
# - tidak ada attack ke player
# - tidak ada scaling stats

@export var move_speed: float = 3.5

@onready var agent: NavigationAgent3D = $NavigationAgent3D

var target_node: Node3D

func _ready() -> void:
	agent.path_desired_distance = 0.2
	agent.target_desired_distance = 0.6

func _physics_process(delta: float) -> void:
	if target_node == null:
		return
	agent.target_position = target_node.global_position
	var next_pos := agent.get_next_path_position()
	var dir := next_pos - global_position
	dir.y = 0.0
	if dir.length() > 0.05:
		var v := dir.normalized() * move_speed
		velocity.x = v.x
		velocity.z = v.z
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	velocity.y = -0.01
	move_and_slide()
