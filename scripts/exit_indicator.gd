extends Node3D
class_name ExitIndicator

@export var mesh: MeshInstance3D
@export var base_color: Color = Color(0.1, 0.6, 1.0)
@export var alert_color: Color = Color(1.0, 0.2, 0.2)
@export var pulse_speed: float = 6.0

var _alert: bool = false
var _mat: StandardMaterial3D

func _ready() -> void:
	if mesh == null:
		mesh = get_node_or_null("MeshInstance3D")
	if mesh == null:
		return

	_mat = StandardMaterial3D.new()
	_mat.albedo_color = base_color
	_mat.emission_enabled = true
	_mat.emission = base_color * 0.8
	mesh.set_surface_override_material(0, _mat)

func set_alert(active: bool) -> void:
	_alert = active

func _process(_delta: float) -> void:
	if _mat == null:
		return
	if _alert:
		var t := (sin(Time.get_ticks_msec() / 1000.0 * pulse_speed) * 0.5 + 0.5)
		var c := base_color.lerp(alert_color, t)
		_mat.emission = c * 2.2
	else:
		_mat.emission = base_color * 0.8
