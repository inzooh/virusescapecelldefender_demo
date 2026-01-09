extends Resource
class_name VirusType

@export_group("Identity")
@export var virus_name: String = "Normal"
@export var points: int = 10

@export_group("Stats")
@export var health: float = 20.0        # Menggunakan 'health' agar cocok dengan script virus
@export var move_speed: float = 3.5
@export var attack_damage: int = 10    # Damage serangan biasa

@export_group("Visuals")
@export var color_tint: Color = Color(1, 1, 1)

@export_group("Special Abilities (Red Virus)")
@export var is_exploder: bool = false
@export var explode_radius: float = 3.0
@export var explode_damage: int = 30
