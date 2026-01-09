extends Node3D
class_name GameManager

## --- 1. SCENES & RESOURCES ---
@export_category("Virus Scenes")
@export var green_virus: PackedScene     
@export var yellow_virus: PackedScene 
@export var red_virus: PackedScene    
@export var purple_virus: PackedScene 

@export_category("Support Scenes")
@export var bullet_scene: PackedScene 
@export var spawn_portal_scene: PackedScene

@export_category("Virus Types (Resources)")
@export var type_normal: VirusType
@export var type_fast: VirusType
@export var type_exploder: VirusType
@export var type_tank: VirusType

@export_category("Rules")
@export var max_escaped_limit: int = 10

@export_category("Wave Scaling")
@export var base_virus_count: int = 6
@export var virus_count_per_wave: int = 2
@export var base_spawn_interval: float = 0.65
@export var spawn_interval_decay: float = 0.04
@export var min_spawn_interval: float = 0.18

## --- 2. NODES & REFERENCES ---
@onready var navigation_region: NavigationRegion3D = $NavigationRegion3D
@onready var exit_cell: Area3D = $ExitCell
@onready var spawn_points_root: Node3D = $SpawnPoints
@onready var player: Player = $Player
@onready var ui: UI = $UI
@onready var exit_indicator = get_node_or_null("ExitIndicator")

## --- 3. STATE VARIABLES ---
var wave: int = 0
var score: int = 0
var escaped_total: int = 0
var current_wave: int = 1

var _navmesh_ready: bool = false
var _is_game_over: bool = false
var _is_spawning_wave: bool = false

var _spawned_in_wave: int = 0
var _finished_in_wave: int = 0
var _total_to_spawn: int = 0

# VFX preloads (Sesuai kode lama Anda)
var _hit_vfx: PackedScene = preload("res://scenes/vfx/HitVFX.tscn")
var _escape_vfx: PackedScene = preload("res://scenes/vfx/EscapeVFX.tscn")
var _explode_vfx: PackedScene = preload("res://scenes/vfx/ExplodeVFX.tscn")
var _portal_vfx: PackedScene = preload("res://scenes/vfx/SpawnPortal.tscn")

## --- 4. INITIALIZATION ---

func _ready() -> void:
	# WAJIB: Agar tombol UI & Input ESC tetap jalan saat pause
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()

	# Injeksi Peluru ke Player
	if bullet_scene and player:
		player.bullet_scene = bullet_scene
	else:
		push_error("CRITICAL: bullet_scene belum dipasang di Inspector!")

	# Injeksi Turret (Fitur lama Anda)
	var turret_res = load("res://scenes/skills/Turret.tscn")
	if turret_res and player:
		player.turret_scene = turret_res

	# MENGHUBUNGKAN SIGNAL UI (FITUR LAMA ANDA)
	if ui:
		ui.resume_requested.connect(_resume_game)
		ui.restart_requested.connect(_restart)
		ui.main_menu_requested.connect(_go_to_main_menu)
		ui.quit_requested.connect(_quit_game)
		
		ui.set_score(0)
		ui.set_wave(0)
		ui.set_escaped(0, max_escaped_limit)

	# MENGHUBUNGKAN SIGNAL PLAYER (FITUR LAMA ANDA)
	if player:
		if not player.health_changed.is_connected(ui.set_player_health):
			player.health_changed.connect(ui.set_player_health)
		if not player.died.is_connected(_on_player_died):
			player.died.connect(_on_player_died)
	
	# MENGHUBUNGKAN SIGNAL EXIT CELL
	if exit_cell:
		if not exit_cell.body_entered.is_connected(_on_exit_body_entered):
			exit_cell.body_entered.connect(_on_exit_body_entered)

	_bake_navmesh_runtime()

func _process(_delta: float) -> void:
	_update_exit_indicator()
	_check_wave_completion()

func _update_exit_indicator() -> void:
	if not exit_indicator: return
	var near := false
	var viruses = get_tree().get_nodes_in_group("virus")
	for v in viruses:
		if v.global_position.distance_to(exit_cell.global_position) < 7.0:
			near = true
			break
	exit_indicator.set_alert(near)

func _check_wave_completion() -> void:
	if not _is_spawning_wave and _finished_in_wave >= _total_to_spawn and _total_to_spawn > 0:
		_total_to_spawn = 0 
		_prepare_next_wave()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not _is_game_over:
		_toggle_pause()

## --- 5. NAVMESH LOGIC ---

func _bake_navmesh_runtime() -> void:
	ui.show_message("Baking NavMesh...")
	get_tree().paused = true 
	
	if navigation_region.navigation_mesh == null:
		navigation_region.navigation_mesh = NavigationMesh.new()
	
	var nav_mesh = navigation_region.navigation_mesh
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN

	if not navigation_region.bake_finished.is_connected(_on_navmesh_baked):
		navigation_region.bake_finished.connect(_on_navmesh_baked, CONNECT_ONE_SHOT)
	
	navigation_region.bake_navigation_mesh(true)

func _on_navmesh_baked() -> void:
	_navmesh_ready = true
	get_tree().paused = false 
	ui.show_message("Sistem Siap!")
	_start_gameplay()

## --- 6. WAVE & SPAWN LOGIC ---

func _start_gameplay() -> void:
	_is_game_over = false
	escaped_total = 0
	score = 0
	_start_next_wave()

func _prepare_next_wave() -> void:
	if _is_game_over: return
	ui.show_message("Wave Selesai!")
	await get_tree().create_timer(3.0).timeout
	if not _is_game_over:
		_start_next_wave()

func _start_next_wave() -> void:
	if _is_game_over or not _navmesh_ready: return
	wave += 1
	ui.set_wave(wave)
	ui.show_message("Wave %d Mulai!" % wave)
	_run_wave_async(wave)

func _run_wave_async(wave_idx: int) -> void:
	_is_spawning_wave = true
	_spawned_in_wave = 0
	_finished_in_wave = 0
	_total_to_spawn = base_virus_count + (wave_idx - 1) * virus_count_per_wave
	
	var interval = maxf(min_spawn_interval, base_spawn_interval - (wave_idx - 1) * spawn_interval_decay)

	for i in range(_total_to_spawn):
		if _is_game_over: break
		
		# Memilih data dan scene virus
		var data = _get_virus_selection(wave_idx)
		await _spawn_virus_cinematic(data.type, data.scene)
		
		await get_tree().create_timer(interval).timeout
	
	_is_spawning_wave = false

func _get_virus_selection(_wave_idx: int) -> Dictionary:
	var index = _spawned_in_wave % 4
	match index:
		0: return {"scene": green_virus, "type": type_normal}
		1: return {"scene": yellow_virus, "type": type_fast}
		2: return {"scene": red_virus, "type": type_exploder}
		3: return {"scene": purple_virus, "type": type_tank}
	return {"scene": green_virus, "type": type_normal}

func _spawn_virus_cinematic(type_data: VirusType, scene_to_use: PackedScene) -> void:
	if not scene_to_use: return
	var spawn_pos := _pick_spawn_point()

	# VFX Portal
	var portal = _portal_vfx.instantiate()
	add_child(portal)
	portal.global_position = spawn_pos
	await get_tree().create_timer(0.6).timeout

	# Instantiate Virus
	var v = scene_to_use.instantiate()
	add_child(v)
	v.global_position = spawn_pos
	v.add_to_group("virus") 

	# Injeksi dependensi (VFX & Data)
	if "hit_vfx_scene" in v: v.hit_vfx_scene = _hit_vfx
	if "escape_vfx_scene" in v: v.escape_vfx_scene = _escape_vfx
	if "explode_vfx_scene" in v: v.explode_vfx_scene = _explode_vfx
	
	if v.has_method("setup"):
		v.setup(exit_cell, player, type_data)

	# Koneksi signal dari virus
	if v.has_signal("died"): v.died.connect(_on_virus_died)
	if v.has_signal("escaped"): v.escaped.connect(_on_virus_escaped)
	_spawned_in_wave += 1

func _pick_spawn_point() -> Vector3:
	var markers = spawn_points_root.get_children()
	return markers.pick_random().global_position if not markers.is_empty() else global_position

## --- 7. SIGNAL HANDLERS ---

func _on_virus_died(points: int) -> void:
	score += points
	ui.set_score(score)
	_finished_in_wave += 1

func _on_exit_body_entered(body: Node) -> void:
	if body.is_in_group("virus") and body.has_method("on_reached_exit"):
		body.on_reached_exit()

func _on_virus_escaped() -> void:
	escaped_total += 1
	ui.set_escaped(escaped_total, max_escaped_limit)
	_finished_in_wave += 1
	if escaped_total >= max_escaped_limit:
		_game_over("Banyak virus lolos!")

func _on_player_died() -> void:
	_game_over("Anda Terinfeksi!")

## --- 8. STATE MANAGEMENT (PAUSE & UI) ---

func _game_over(reason: String) -> void:
	if _is_game_over: return
	_is_game_over = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	ui.show_game_over(reason, score, wave)

func _toggle_pause() -> void:
	if get_tree().paused: _resume_game()
	else: _pause_game()

func _pause_game() -> void:
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	ui.show_pause(true)

func _resume_game() -> void:
	if _is_game_over: return
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	ui.show_pause(false)

func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _go_to_main_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func _quit_game() -> void:
	get_tree().quit()
