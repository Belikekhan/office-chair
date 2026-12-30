class_name BreakableWindow
extends Area3D

signal window_shattered

const MAT_GLASS: Material = preload("res://materials/window_shatter_glass.tres")

@export var jump_velocity: float = 4.8
@export var forward_boost: float = 5.2
@export var side_turn_deg: float = 0.0
@export var banner_text: String = "WINDOW SHATTERED! +2s"
@export var glass_width: float = 11.0
@export var glass_height: float = 2.6
@export var include_ceiling_glass: bool = false

var intact_root: Node3D
var _shattered: bool = false
var _shard_life: float = 0.0
var _shards: Array[MeshInstance3D] = []
var _shard_vels: Array[Vector3] = []
var _shard_spins: Array[Vector3] = []


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if not _shattered or _shard_life <= 0.0:
		return
	_shard_life -= delta
	for i: int in range(_shards.size()):
		var shard: MeshInstance3D = _shards[i]
		if not is_instance_valid(shard):
			continue
		_shard_vels[i].y -= 20.0 * delta
		shard.position += _shard_vels[i] * delta
		shard.rotation_degrees += _shard_spins[i] * delta
		if _shard_life < 0.45:
			shard.scale = Vector3.ONE * maxf(_shard_life / 0.45, 0.01)


func _on_body_entered(body: Node3D) -> void:
	if _shattered:
		return
	if not body.has_method("trigger_window_break"):
		return
	_shattered = true

	if intact_root != null and is_instance_valid(intact_root):
		intact_root.visible = false

	_spawn_glass_shards()
	body.trigger_window_break(jump_velocity, forward_boost, deg_to_rad(side_turn_deg), banner_text)
	window_shattered.emit()


func _spawn_glass_shards() -> void:
	_shard_life = 1.65
	var shard_mat := MAT_GLASS.duplicate() as StandardMaterial3D
	shard_mat.albedo_color = Color(0.78, 0.94, 1.0, 0.72)
	shard_mat.emission_energy_multiplier = 0.85

	var shard_mesh := BoxMesh.new()
	shard_mesh.size = Vector3(0.44, 0.38, 0.04)

	var total: int = 34 if include_ceiling_glass else 24
	for i: int in range(total):
		var mi := MeshInstance3D.new()
		mi.mesh = shard_mesh
		mi.material_override = shard_mat
		var sx: float = randf_range(-glass_width * 0.45, glass_width * 0.45)
		var sy: float = randf_range(0.25, glass_height)
		var sz: float = randf_range(-0.35, 0.35)
		if include_ceiling_glass and i >= 22:
			sy = glass_height + randf_range(-0.1, 0.35)
			sz = randf_range(-0.5, 2.8)
		mi.position = Vector3(sx, sy, sz)
		mi.rotation_degrees = Vector3(randf_range(0.0, 360.0), randf_range(0.0, 360.0), randf_range(0.0, 360.0))
		mi.scale = Vector3(randf_range(0.65, 1.45), randf_range(0.65, 1.45), 1.0)
		add_child(mi)

		var vx: float = sx * randf_range(0.45, 1.15) + randf_range(-3.0, 3.0)
		var vy: float = randf_range(1.5, 6.2) if sy < glass_height else randf_range(-2.5, 1.5)
		var vz: float = randf_range(-16.0, -7.5)
		_shards.append(mi)
		_shard_vels.append(Vector3(vx, vy, vz))
		_shard_spins.append(Vector3(randf_range(-360.0, 360.0), randf_range(-360.0, 360.0), randf_range(-360.0, 360.0)))
