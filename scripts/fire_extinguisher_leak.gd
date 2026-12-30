class_name FireExtinguisherLeak
extends Node3D

enum SideMode {
	LEFT_SIDE,
	RIGHT_SIDE,
}

const MAT_CHROME: Material = preload("res://materials/exec_chrome.tres")
const MAT_HAZARD_YELLOW: Material = preload("res://materials/hazard_yellow.tres")

@export var side_mode: SideMode = SideMode.LEFT_SIDE
@export var anchor_x: float = 4.25

var _built: bool = false
var _plume_mat: StandardMaterial3D = null
var _push_local_dir: Vector3 = Vector3.RIGHT


func _ready() -> void:
	if not _built:
		_rebuild()


func setup(p_side: SideMode, p_anchor_x: float = 4.25) -> void:
	side_mode = p_side
	anchor_x = absf(p_anchor_x)
	if is_node_ready():
		_rebuild()


func _process(delta: float) -> void:
	if _plume_mat != null:
		_plume_mat.uv1_offset.y = fmod(_plume_mat.uv1_offset.y - delta * 6.5, 10.0)


func _rebuild() -> void:
	_built = true
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()

	var wall_sign: float = -1.0 if side_mode == SideMode.LEFT_SIDE else 1.0
	_push_local_dir = Vector3(-wall_sign, 0.0, 0.0)

	var red_mat := StandardMaterial3D.new()
	red_mat.albedo_color = Color(0.84, 0.10, 0.08, 1.0)
	red_mat.metallic = 0.45
	red_mat.roughness = 0.28

	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color(0.85, 0.68, 0.22, 1.0)
	brass_mat.metallic = 0.85
	brass_mat.roughness = 0.25

	var rubber_mat := StandardMaterial3D.new()
	rubber_mat.albedo_color = Color(0.10, 0.11, 0.13, 1.0)
	rubber_mat.roughness = 0.82

	var tank_x: float = wall_sign * anchor_x
	var blast_y: float = 0.78

	# Wall-mounted bracket + fallen/tilted leaking red fire extinguisher cylinder
	var tank_root := Node3D.new()
	tank_root.name = "ExtinguisherTank"
	tank_root.position = Vector3(tank_x, blast_y, 0.0)
	# Slightly tilted cylinder mounted low on wall/rack with nozzle pointing horizontally inward
	tank_root.rotation_degrees = Vector3(0.0, 0.0, wall_sign * 14.0)
	add_child(tank_root)

	var body := MeshInstance3D.new()
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = 0.16
	bcyl.bottom_radius = 0.16
	bcyl.height = 0.72
	body.mesh = bcyl
	body.material_override = red_mat
	tank_root.add_child(body)

	var dome := MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = 0.16
	dm.height = 0.22
	dome.mesh = dm
	dome.material_override = red_mat
	dome.position = Vector3(0.0, 0.36, 0.0)
	tank_root.add_child(dome)

	var collar := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.045
	cm.bottom_radius = 0.055
	cm.height = 0.14
	collar.mesh = cm
	collar.material_override = brass_mat
	collar.position = Vector3(0.0, 0.49, 0.0)
	tank_root.add_child(collar)

	var label_band := MeshInstance3D.new()
	var lbm := CylinderMesh.new()
	lbm.top_radius = 0.164
	lbm.bottom_radius = 0.164
	lbm.height = 0.18
	label_band.mesh = lbm
	label_band.material_override = MAT_HAZARD_YELLOW
	label_band.position = Vector3(0.0, 0.08, 0.0)
	tank_root.add_child(label_band)

	# Flared CO2 horn nozzle pointing horizontally across corridor
	var nozzle_pos := Vector3(tank_x + (-wall_sign) * 0.32, blast_y + 0.18, 0.0)
	var horn := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.04
	hm.bottom_radius = 0.10
	hm.height = 0.36
	horn.mesh = hm
	horn.material_override = rubber_mat
	horn.position = nozzle_pos
	horn.rotation_degrees.z = -wall_sign * 90.0
	add_child(horn)

	# Solid bump area on the metal extinguisher tank
	var tank_area := Area3D.new()
	tank_area.name = "TankHitArea"
	tank_area.collision_layer = 2
	tank_area.collision_mask = 1
	tank_area.position = Vector3(tank_x, blast_y, 0.0)
	tank_area.body_entered.connect(_on_tank_hit_entered)
	add_child(tank_area)

	var tcol := CollisionShape3D.new()
	var tbox := BoxShape3D.new()
	tbox.size = Vector3(0.55, 1.15, 0.55)
	tcol.shape = tbox
	tank_area.add_child(tcol)

	# Horizontal pressurized CO2 / Air Plume (scrolling translucent mist + particles)
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.11
	var ntex := NoiseTexture2D.new()
	ntex.width = 128
	ntex.height = 128
	ntex.seamless = true
	ntex.noise = noise

	_plume_mat = StandardMaterial3D.new()
	_plume_mat.albedo_color = Color(0.92, 0.97, 1.0, 0.52)
	_plume_mat.albedo_texture = ntex
	_plume_mat.emission_enabled = true
	_plume_mat.emission = Color(0.75, 0.90, 1.0, 1.0)
	_plume_mat.emission_energy_multiplier = 0.85
	_plume_mat.roughness = 0.85
	_plume_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_plume_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_plume_mat.uv1_scale = Vector3(2.0, 3.2, 1.0)

	var jet_len: float = 4.6
	var jet_center_x: float = nozzle_pos.x + (-wall_sign) * (jet_len * 0.5)
	var plume := MeshInstance3D.new()
	var pcyl := CylinderMesh.new()
	pcyl.top_radius = 0.54
	pcyl.bottom_radius = 0.09
	pcyl.height = jet_len
	pcyl.cap_top = false
	pcyl.cap_bottom = false
	plume.mesh = pcyl
	plume.material_override = _plume_mat
	plume.position = Vector3(jet_center_x, nozzle_pos.y, 0.0)
	plume.rotation_degrees.z = wall_sign * 90.0
	add_child(plume)

	# High-velocity horizontal CO2 gas mist particles
	var gp := GPUParticles3D.new()
	gp.name = "AirBlastParticles"
	gp.position = nozzle_pos
	gp.amount = 54
	gp.lifetime = 0.45
	gp.emitting = true

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(-wall_sign, 0.04, 0.0).normalized()
	pm.spread = 14.0
	pm.initial_velocity_min = 10.5
	pm.initial_velocity_max = 16.5
	pm.gravity = Vector3(0.0, 0.6, 0.0)
	pm.scale_min = 0.8
	pm.scale_max = 2.1
	gp.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.32, 0.32)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.95, 0.98, 1.0, 0.58)
	smat.emission_enabled = true
	smat.emission = Color(0.82, 0.94, 1.0, 1.0)
	smat.emission_energy_multiplier = 0.75
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	qm.material = smat
	gp.draw_pass_1 = qm
	add_child(gp)

	# Horizontal Air Blast push Area3D
	var blast_area := Area3D.new()
	blast_area.name = "AirBlastArea"
	blast_area.collision_layer = 2
	blast_area.collision_mask = 1
	blast_area.position = Vector3(jet_center_x, nozzle_pos.y, 0.0)
	blast_area.body_entered.connect(_on_air_blast_entered)
	add_child(blast_area)

	var bcol := CollisionShape3D.new()
	var bbox := BoxShape3D.new()
	bbox.size = Vector3(jet_len * 0.92, 0.95, 0.78)
	bcol.shape = bbox
	blast_area.add_child(bcol)


func _on_air_blast_entered(body: Node3D) -> void:
	if body.has_method("trigger_air_blast"):
		var world_push: Vector3 = global_transform.basis * _push_local_dir
		body.trigger_air_blast(global_position, world_push)


func _on_tank_hit_entered(body: Node3D) -> void:
	if body.has_method("on_hazard_hit"):
		body.on_hazard_hit(global_position, false)
