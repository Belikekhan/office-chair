class_name ChunkManager
extends Node3D

const OfficeChunkScript = preload("res://scripts/office_chunk.gd")

const POOL_SIZE: int = 8
const SAFE_CHUNKS_COUNT: int = 2
const CHUNK_SCENE: PackedScene = preload("res://scenes/OfficeChunk.tscn")
const RECYCLE_Z_THRESHOLD: float = 32.0

var _chunks: Array[OfficeChunkScript] = []
var _chunks_spawned: int = 0


func _ready() -> void:
	_init_pool()


func _init_pool() -> void:
	for i: int in range(POOL_SIZE):
		var chunk: OfficeChunkScript = CHUNK_SCENE.instantiate() as OfficeChunkScript
		chunk.position = Vector3(0.0, 0.0, 10.0 - float(i) * OfficeChunkScript.CHUNK_LENGTH)
		add_child(chunk)
		var is_safe: bool = i < SAFE_CHUNKS_COUNT
		chunk.populate(is_safe, 0.0)
		_chunks.append(chunk)
		_chunks_spawned += 1


func advance(speed: float, delta: float, difficulty: float) -> void:
	var dz: float = speed * delta
	for chunk: OfficeChunkScript in _chunks:
		chunk.position.z += dz

	# Recycle any chunk that has scrolled completely behind the camera
	for chunk: OfficeChunkScript in _chunks:
		if chunk.position.z > RECYCLE_Z_THRESHOLD:
			var front_z: float = _get_frontmost_z()
			chunk.position.z = front_z - OfficeChunkScript.CHUNK_LENGTH
			chunk.populate(false, difficulty)
			_chunks_spawned += 1


func _get_frontmost_z() -> float:
	var min_z: float = INF
	for chunk: OfficeChunkScript in _chunks:
		if chunk.position.z < min_z:
			min_z = chunk.position.z
	return min_z
