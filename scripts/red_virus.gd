extends CharacterBody3D

# Referensi data dari GameManager
var target_exit: Node3D
var target_player: Node3D
var stats: VirusType

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var anim_player: AnimationPlayer = get_node_or_null("AnimationPlayer")

var current_hp: float = 10.0
var is_dead: bool = false
var is_exploding: bool = false

signal died(points: int)
signal escaped

func _ready() -> void:
	add_to_group("virus")

func setup(p_exit: Node3D, p_player: Node3D, p_stats: VirusType) -> void:
	target_exit = p_exit
	target_player = p_player
	stats = p_stats
	
	if stats:
		current_hp = stats.health
		if nav_agent:
			nav_agent.max_speed = stats.move_speed
	
	# Red Virus muncul dengan animasi Jump (Wave 5+)
	if anim_player and anim_player.has_animation("Jump"):
		anim_player.play("Jump")
		await anim_player.animation_finished
	
	_play_animation("Run")

func _physics_process(_delta: float) -> void:
	if is_dead or is_exploding or not target_exit:
		return
	
	# Cek Jarak ke Exit
	if global_position.distance_to(target_exit.global_position) < 1.2:
		on_reached_exit()
		return

	# Jarak Meledak ke Player (Lebih luas dari Punch biasa)
	if target_player and global_position.distance_to(target_player.global_position) < 2.0:
		_explode()
		return

	# Navigasi
	nav_agent.target_position = target_exit.global_position
	
	if not nav_agent.is_navigation_finished():
		var next_path_pos = nav_agent.get_next_path_position()
		var dir = (next_path_pos - global_position).normalized()
		velocity = dir * (stats.move_speed if stats else 3.0)
		
		if velocity.length() > 0.2:
			var look_target = global_position + velocity
			var direction = look_target - global_position
			if direction.length() > 0.01: 
		# Gunakan safe_look_at atau pastikan sumbu Y sama agar tidak miring
				var target_pos = Vector3(look_target.x, global_position.y, look_target.z)
				
				if global_position.distance_to(target_pos) > 0.01:
					look_at(target_pos, Vector3.UP)
					rotate_y(PI) 
			_play_animation("Run")
			
		move_and_slide()

func _play_animation(anim_name: String) -> void:
	if anim_player and anim_player.current_animation != anim_name and not is_exploding:
		if anim_player.has_animation(anim_name):
			anim_player.play(anim_name)

# --- MEKANISME MELEDAK ---
func _explode() -> void:
	if is_exploding: return
	is_exploding = true
	is_dead = true
	velocity = Vector3.ZERO
	
	if anim_player and anim_player.has_animation("Wave"):
		anim_player.play("Wave")
	
	# Cek jarak ke player saat meledak
	if target_player:
		var dist = global_position.distance_to(target_player.global_position)
		if dist <= stats.explode_radius:
			target_player.apply_damage(stats.explode_damage)
			print("Player terkena ledakan Red Virus!")

	# Beri jeda sebentar untuk efek visual sebelum menghilang
	await get_tree().create_timer(0.5).timeout
	_die_silent()

func take_damage(amount: float) -> void:
	if is_dead or is_exploding: return
	current_hp -= amount
	
	if current_hp <= 0:
		_explode() # Red Virus meledak saat mati
	else:
		_play_hit_react()

func _play_hit_react() -> void:
	if anim_player and anim_player.has_animation("HitReact"):
		anim_player.stop() 
		anim_player.play("HitReact")
		await anim_player.animation_finished
		if not is_dead: _play_animation("Run")

func _die_silent() -> void:
	# Mati tanpa memutar animasi Death lagi karena sudah meledak
	died.emit(stats.points if stats else 15)
	queue_free()

func on_reached_exit() -> void:
	if is_dead or is_exploding: return
	escaped.emit()
	queue_free()
