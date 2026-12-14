## A blueprint drawing of any model (D-155): bright glowing lines, made from the
## model itself, so every item has one with nothing drawn by hand.
##   var b := Blueprint.new()
##   b.show_model("res://assets/models/items/handgun.glb")
## It draws the model from its side, fitted to the rect.
extends TextureRect

const NORMALS = preload("res://game/view/shaders/blueprint_normals.gdshader")
const LINES = preload("res://game/view/shaders/blueprint.gdshader")
const PX := Vector2i(900, 720)   # the picture the lines are found in
const FIT := 0.92

var _vp: SubViewport
var _cam: Camera3D
var _pivot: Node3D
var _path := "-"


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_vp = SubViewport.new()
	_vp.size = PX
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.position = Vector3(0, 0, 10)
	_cam.far = 40.0
	_vp.add_child(_cam)
	_pivot = Node3D.new()
	_vp.add_child(_pivot)
	texture = _vp.get_texture()
	var m := ShaderMaterial.new()
	m.shader = LINES
	m.set_shader_parameter("width", 2.4)
	material = m


func show_model(path: String) -> void:
	if path == _path:
		return
	_path = path
	for c in _pivot.get_children():
		c.queue_free()
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	if path == "" or not ResourceLoader.exists(path):
		return
	var m: Node3D = load(path).instantiate()
	_pivot.add_child(m)
	var box := AABB()
	var first := true
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var inst := mi as MeshInstance3D
		var b: AABB = _to(m, inst) * inst.get_aabb()
		box = b if first else box.merge(b)
		first = false
		inst.material_override = source_material(inst)
	m.position = -box.get_center()
	var side := box.size.x
	if box.size.z > box.size.x:   # its long side to the viewer
		_pivot.rotation.y = PI * 0.5
		side = box.size.z
	else:
		_pivot.rotation.y = 0.0
	var aspect := float(PX.x) / PX.y
	_cam.size = maxf(box.size.y, side / aspect) / FIT   # (the height seen, in the model's units)


## The material a model's mesh wears to be drawn as a blueprint.
static func source_material(inst: MeshInstance3D) -> ShaderMaterial:
	var src := inst.get_active_material(0)
	var mat := ShaderMaterial.new()
	mat.shader = NORMALS
	if src is BaseMaterial3D and src.albedo_texture != null:
		mat.set_shader_parameter("tex", src.albedo_texture)
	return mat


## The material that turns a picture of such a model into glowing lines.
static func line_material(width: float = 1.6) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = LINES
	m.set_shader_parameter("width", width)
	return m


## `n`'s transform seen from `root`.
static func _to(root: Node3D, n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var at: Node = n
	while at != root and at is Node3D:
		t = (at as Node3D).transform * t
		at = at.get_parent()
	return t
