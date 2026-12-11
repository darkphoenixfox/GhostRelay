## Hit effects (D-008): a burst of sparks and a flash at the point of impact.
## CPUParticles3D, as PinGames learnt that small GPU emitters can stall in a
## SubViewport.
extends Node3D

var _spark_mats := {}
var _flash_mesh: QuadMesh


func _ready() -> void:
	_flash_mesh = QuadMesh.new()
	_flash_mesh.size = Vector2(0.7, 0.7)


func _spark_mat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _spark_mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 3.0
		_spark_mats[key] = m
	return _spark_mats[key]


func hit(at: Vector3, heavy: bool, c: Color) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 18 if heavy else 10
	p.lifetime = 0.3 if heavy else 0.22
	p.direction = Vector3(0, 0.4, 0.3)
	p.spread = 180.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 7.0 if heavy else 5.0
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var b := BoxMesh.new()
	b.size = Vector3(0.07, 0.07, 0.07)
	b.material = _spark_mat(c)
	p.mesh = b
	p.position = at
	add_child(p)
	p.emitting = true
	# The flash: a camera-facing square, bigger for a heavy hit.
	var f := MeshInstance3D.new()
	f.mesh = _flash_mesh
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.billboard_keep_scale = true
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.albedo_color = Color(1, 1, 1, 0.95)
	fm.emission_enabled = true
	fm.emission = c
	fm.emission_energy_multiplier = 4.0
	f.material_override = fm
	f.position = at + Vector3(0, 0, 0.2)
	var s := 1.6 if heavy else 1.0
	f.scale = Vector3.ONE * s * 0.4
	add_child(f)
	var tw := f.create_tween()
	tw.tween_property(f, "scale", Vector3.ONE * s, 0.06)
	tw.parallel().tween_property(fm, "albedo_color:a", 0.0, 0.12)
	tw.tween_callback(f.queue_free)
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


## Dust where a body hits the ground.
func thud(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 12
	p.lifetime = 0.45
	p.direction = Vector3(0, 1, 0)
	p.spread = 80.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0, -2, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.6, 0.02, 0.2)
	var b := BoxMesh.new()
	b.size = Vector3(0.1, 0.1, 0.1)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.35, 0.33, 0.42)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b.material = m
	p.mesh = b
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)
