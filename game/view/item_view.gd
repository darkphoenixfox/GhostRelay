## An item lying in a room (D-057): its model, drawn live over the backdrop
## (depth-tested against the painted room), with a soft pulsing glint so it
## catches the eye, as pickups do in the classic survival horror games.
extends Node3D

const ItemKinds = preload("res://game/rooms/item_kinds.gd")
const FIGHTER_LAYER := 2      # lit by the room lights and the studio rig
## Things that stand still and block (D-123). The room lights that light the
## characters are aimed at her, so anything they light changes as she walks,
## and its shadow swings round. A fixed thing has its own layer: fixed lights
## at the room lights' places light it, and it casts no moving shadow.
const FIXED_LAYER := 1024
const SHADE_SOFT := 0.3       # m its ground shadow reaches past its footprint
const SHADE_DARK := 0.55      # how dark that shadow is at its foot
const GLINT_SIZE := 0.15
const PULSE := 1.6            # glint pulses a second

var index := -1
var _glint: StandardMaterial3D
var _t := 0.0
var _model: Node3D            # its own model
var _swap: Node3D             # another kind's model standing in for it in a state (D-124)
var _look := {}
var _state := ""
var _layers := 1 | FIGHTER_LAYER


func setup(it: Dictionary) -> void:
	index = it.index
	position = Vector3(it.pos[0], it.pos[1], it.pos[2])
	rotation.y = deg_to_rad(float(it.get("yaw", 0)))
	var path := ItemKinds.model(it.kind)
	if path != "":
		var m: Node3D = load(path).instantiate()
		add_child(m)
		_model = m
		if ItemKinds.lay(it.kind):   # on its side (a gun on a desk, D-141)
			m.rotation.z = PI / 2.0
			m.position.y = 0.018
		_look = it.get("look", {})
		var fixed: bool = not ItemKinds.block(it.kind).is_empty()
		_layers = 1 | (FIXED_LAYER if fixed else FIGHTER_LAYER)
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).layers = 1 | (FIXED_LAYER if fixed else FIGHTER_LAYER)
			if fixed:
				(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if fixed:
			_ground_shade(ItemKinds.block(it.kind))
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * GLINT_SIZE
	q.mesh = qm
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glint = StandardMaterial3D.new()
	_glint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_glint.no_depth_test = false
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.9, 0.85, 1.0))
	grad.set_color(1, Color(1.0, 0.5, 0.5, 0.0))
	g.gradient = grad
	_glint.albedo_texture = g
	q.material_override = _glint
	q.position = Vector3(0, 0.02, 0)
	if not ItemKinds.block(it.kind).is_empty():   # a big thing needs no glint at its feet (D-121)
		q.visible = false
	add_child(q)


## A fixed thing's shadow on the floor (D-123): a soft dark patch under and
## around its footprint, the same wherever she stands.
func _ground_shade(b: Array) -> void:
	var w: float = b[0] + SHADE_SOFT * 2.0
	var d: float = b[1] + SHADE_SOFT * 2.0
	var px := 64.0 / maxf(w, d)   # pixels a metre
	var img := Image.create(int(w * px), int(d * px), false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var ox := maxf(absf((x + 0.5) / px - w / 2.0) - b[0] / 2.0, 0.0)
			var oy := maxf(absf((y + 0.5) / px - d / 2.0) - b[1] / 2.0, 0.0)
			var k := clampf(1.0 - sqrt(ox * ox + oy * oy) / SHADE_SOFT, 0.0, 1.0)
			img.set_pixel(x, y, Color(0, 0, 0, SHADE_DARK * k * k))
	var q := MeshInstance3D.new()
	var qm := PlaneMesh.new()
	qm.size = Vector2(w, d)
	q.mesh = qm
	q.position.y = 0.012
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = ImageTexture.create_from_image(img)
	q.material_override = mat
	add_child(q)


## How it looks in each state (D-124), from the item's `look` in the editor:
## {"opened": <look>, "emptied": <look>}. A look is "same", "dark_glass" (the
## meshes named glass go dark, hiding what the model shows inside), "hidden",
## or an item kind, whose model then stands in its place. `state` is "",
## "opened" or "emptied"; emptied falls back on opened's look, then the plain one.
func show_state(state: String) -> void:
	if state == _state:
		return
	_state = state
	var want := look_in(state)
	if _swap != null:
		_swap.queue_free()
		_swap = null
	if _model != null:
		_model.visible = want != "hidden"
		for mi in _model.find_children("glass*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = _dark_glass() if want == "dark_glass" else null
	if want not in ["same", "dark_glass", "hidden"] and ItemKinds.model(want) != "":
		_swap = load(ItemKinds.model(want)).instantiate()
		add_child(_swap)
		for mi in _swap.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).layers = _layers
			if _layers & FIXED_LAYER:
				(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _model != null:
			_model.visible = false


## The look it takes in a state.
func look_in(state: String) -> String:
	if state == "emptied":
		return _look.get("emptied", _look.get("opened", "same"))
	if state == "opened":
		return _look.get("opened", "same")
	return "same"


func shown_state() -> String:
	return _state


static func _dark_glass() -> StandardMaterial3D:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.01, 0.02, 0.04)   # fully opaque (D-149): nothing of the inside shows
	dark.roughness = 0.1
	dark.metallic = 0.3
	return dark


func _process(dt: float) -> void:
	_t += dt
	var p := 0.5 + 0.5 * sin(_t * TAU * PULSE / 2.0)
	_glint.albedo_color = Color(1, 1, 1, lerpf(0.15, 0.7, p * p))
