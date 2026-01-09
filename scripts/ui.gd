extends CanvasLayer
class_name UI

signal resume_requested
signal restart_requested
signal main_menu_requested
signal quit_requested

# Menggunakan Scene Unique Names (%) - Pastikan sudah di-klik kanan di Editor!
@onready var hp_bar: ProgressBar = %HPBar
@onready var hp_label: Label = %HPLabel
@onready var score_label: Label = %ScoreLabel
@onready var wave_label: Label = %WaveLabel
@onready var escaped_label: Label = %EscapedLabel
@onready var message_label: Label = %MessageLabel

@onready var pause_panel: Panel = %PausePanel
@onready var gameover_panel: Panel = %GameOverPanel
@onready var gameover_reason: Label = %GameOverReason
@onready var gameover_stats: Label = %GameOverStats

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Koneksi signal tombol menggunakan Unique Names
	%ResumeButton.pressed.connect(func(): resume_requested.emit())
	%PauseRestartButton.pressed.connect(func(): restart_requested.emit())
	%PauseMainMenuButton.pressed.connect(func(): main_menu_requested.emit())
	%PauseQuitButton.pressed.connect(func(): quit_requested.emit())

	%GameOverRestartButton.pressed.connect(func(): restart_requested.emit())
	%GameOverMainMenuButton.pressed.connect(func(): main_menu_requested.emit())

	show_pause(false)
	hide_game_over()
	message_label.visible = false

func set_player_health(current: int, max_val: int) -> void:
	hp_bar.max_value = max_val
	hp_bar.value = current
	hp_label.text = "HP: %d/%d" % [current, max_val]

func set_score(value: int) -> void:
	score_label.text = "Score: %d" % value

func set_wave(value: int) -> void:
	wave_label.text = "Wave: %d" % value

func set_escaped(value: int, max_val: int) -> void:
	escaped_label.text = "Escaped: %d/%d" % [value, max_val]

var _message_token: int = 0
func show_message(text: String) -> void:
	_message_token += 1
	var token := _message_token
	message_label.text = text
	message_label.visible = true
	await get_tree().create_timer(1.2).timeout
	if token == _message_token:
		message_label.visible = false

# FIX: Ganti 'visible' menjadi 'p_visible' untuk menghindari shadowing
func show_pause(p_visible: bool) -> void:
	pause_panel.visible = p_visible

func show_game_over(reason: String, p_score: int, p_wave: int) -> void:
	gameover_reason.text = reason
	gameover_stats.text = "Score: %d\nWave: %d" % [p_score, p_wave]
	gameover_panel.visible = true
	pause_panel.visible = false

func hide_game_over() -> void:
	gameover_panel.visible = false
