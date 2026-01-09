extends CharacterBody3D

# Referensi data yang disuntikkan oleh GameManager
var target_exit: Node3D
var target_player: Node3D
var stats: VirusType

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var anim_player: AnimationPlayer = get_node_or_null("AnimationPlayer")

var current_hp: float = 25.0 # Nilai default lebih tinggi untuk Purple
var is_dead: bool = false
var is_attacking: bool = false

signal died(points: int)
signal escaped

func _ready() -> void:
	add_to_group("virus")

# Fungsi inisialisasi saat spawn (Panggilan dari GameManager)
func setup(p_exit: Node3D, p_player: Node3D, p_stats: VirusType) -> void:
	target_exit = p_exit
	target_player = p_player
	stats = p_stats
	
	if stats:
		current_hp = stats.health
		if nav_agent:
			nav_agent.max_speed = stats.move_speed
	
	# Animasi muncul (Jump) - Sesuai permintaan untuk kemunculan wave tinggi
	if anim_player and anim_player.has_animation("Jump"):
		anim_player.play("Jump")
		await anim_player.animation_finished
	
	_play_animation("Run")

func _physics_process(_delta: float) -> void:
	if is_dead or is_attacking or not target_exit:
		return
	
	# Deteksi sampai ke tujuan (Exit)
	if global_position.distance_to(target_exit.global_position) < 1.2:
		on_reached_exit()
		return

	# Cek Jarak Serang ke Player (Purple Virus biasanya lebih agresif)
	if target_player and global_position.distance_to(target_player.global_position) < 1.7:
		_perform_attack()
		return

	# Update Navigasi
	nav_agent.target_position = target_exit.global_position
	
	if not nav_agent.is_navigation_finished():
		var next_path_pos = nav_agent.get_next_path_position()
		var dir = (next_path_pos - global_position).normalized()
		velocity = dir * (stats.move_speed if stats else 4.0)
		
		# Rotasi menghadap arah jalan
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
	# Pastikan tidak memutus animasi serang atau hit
	if anim_player and anim_player.current_animation != anim_name and not is_attacking:
		if anim_player.has_animation(anim_name):
			anim_player.play(anim_name)

func _perform_attack() -> void:
	if is_attacking or is_dead: return
	is_attacking = true
	velocity = Vector3.ZERO
	
	# Putar virus menghadap player saat memukul
	if target_player:
		look_at(Vector3(target_player.global_position.x, global_position.y, target_player.global_position.z), Vector3.UP)
		rotate_y(PI) 

	if anim_player and anim_player.has_animation("Punch"):
		anim_player.play("Punch")
		
		# Tunggu animasi sampai tangan mengayun (sekitar 0.3 - 0.5 detik)
		await get_tree().create_timer(0.4).timeout 
		
		# Berikan damage ke player
		if target_player and target_player.has_method("apply_damage"):
			var dmg = stats.attack_damage if stats else 10
			target_player.apply_damage(dmg)
			print("Virus menyerang player! Damage: ", dmg)
			
		await anim_player.animation_finished
	
	is_attacking = false

func take_damage(amount: float) -> void:
	if is_dead: return
	current_hp -= amount
	
	if current_hp <= 0:
		_die()
	else:
		_play_hit_react()

func _play_hit_react() -> void:
	if anim_player and anim_player.has_animation("HitReact"):
		anim_player.stop() 
		anim_player.play("HitReact")
		await anim_player.animation_finished
		if not is_dead: _play_animation("Run")

func _die() -> void:
	is_dead = true
	set_physics_process(false)
	collision_layer = 0 # Agar tidak bisa ditembak lagi saat animasi mati
	
	if anim_player and anim_player.has_animation("Death"):
		anim_player.play("Death")
		await anim_player.animation_finished
	
	died.emit(stats.points if stats else 60) # Point lebih besar untuk Purple
	queue_free()

func on_reached_exit() -> void:
	if is_dead: return
	escaped.emit()
	queue_free()
