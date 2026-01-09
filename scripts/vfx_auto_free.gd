extends Node3D
class_name VFXAutoFree

@export var lifetime: float = 0.6
@export var default_color: Color = Color(1,1,1)

@onready var particles: GPUParticles3D = $GPUParticles3D

func _ready() -> void:
	_apply_color(default_color)
	particles.emitting = true
	await get_tree().create_timer(lifetime).timeout
	queue_free()

func setup(color: Color) -> void:
	default_color = color
	_apply_color(color)

func _apply_color(c: Color) -> void:
	if particles == null:
		return
	var mat := particles.process_material
	if mat is ParticleProcessMaterial:
		(mat as ParticleProcessMaterial).color = c
