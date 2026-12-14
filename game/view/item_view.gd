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

const Library = preload("res://game/rooms/library.gd")

var index := -1
var mesh_id := ""             # a 3D mesh's id in its room ("" for an item)
var kind := ""
var _glint: StandardMaterial3D
var _t := 0.0
var _model: Node3D            # its own model
var _swap: Node3D             # another type's model standing in for it in a state (D-124)
var _state := "?"
var _look := "same"
var _anim: AnimationPlayer
var _layers := 1 | FIGHTER_LAYER


## An item lying in the room (D-057), or a 3D mesh standing in it (D-152: `it`
## then has "type" and "id"). A mesh has no glint; one with a footprint is lit
## as a fixed thing and has its own shadow on the floor (D-123).
func setup(it: Dictionary) -> void:
	index = it.index
	kind = it.kind
	var is_mesh: bool = it.has("type")
	mesh_id = str(it.get("id", "")) if is_mesh else ""
	position = Vector3(it.pos[0], it.pos[1], it.pos[2])
	rotation.y = deg_to_rad(float(it.get("yaw", 0)))
	var path := ItemKinds.model(kind)
	var block: Array = ItemKinds.block(kind)
	if path != "" and ResourceLoader.exists(path):
		var m: Node3D = load(path).instantiate()
		add_child(m)
		_model = m
		_anim = m.find_child("AnimationPlayer", true, false)
		if ItemKinds.lay(kind):   # on its side (a gun on a desk, D-141)
			var box: AABB = load("res://game/view/pickup_window.gd")._bounds(m)   # (loaded here: that script preloads this one)
			if box.size.z < box.size.x:   # thinner front to back (a magazine, D-165): tipped over backwards, flat on the floor
				m.rotation.x = -PI / 2.0
				m.position.y = box.size.z * 0.5
			else:
				m.rotation.z = PI / 2.0
				m.position.y = 0.018
		var fixed: bool = not block.is_empty()
		_layers = 1 | (FIXED_LAYER if fixed else FIGHTER_LAYER)
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).layers = _layers
			if fixed:
				(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if fixed:
			_ground_shade(block)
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
	q.visible = not is_mesh   # only what she can pick up glints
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


## A mesh in one of its type's states (D-152). The state's look: "same",
## "dark_glass" (the meshes named glass go dark, hiding what the model shows
## inside), "hidden", or another mesh type, whose model then stands in its
## place. The state's `anim` is a clip of the model: played once as the state
## is entered and held on its last frame, or round and round with `loop`.
## `enter` false puts a one-shot clip straight on its last frame (the room is
## shown as she left it).
func show_state(state: String, enter := true) -> void:
	if state == _state:
		return
	_state = state
	var def: Dictionary = Library.state(kind, state)
	_look = str(def.get("look", "same"))
	if _swap != null:
		_swap.queue_free()
		_swap = null
	if _model != null:
		_model.visible = _look != "hidden"
		for mi in _model.find_children("glass*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = _dark_glass() if _look == "dark_glass" else null
	if _look not in ["same", "dark_glass", "hidden"] and ItemKinds.model(_look) != "":
		_swap = load(ItemKinds.model(_look)).instantiate()
		add_child(_swap)
		for mi in _swap.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).layers = _layers
			if _layers & FIXED_LAYER:
				(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _model != null:
			_model.visible = false
	var clip := str(def.get("anim", ""))
	if _anim != null:
		if clip != "" and _anim.has_animation(clip):
			var loop: bool = def.get("loop", false)
			_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
			_anim.play(clip)
			if not enter and not loop:
				_anim.seek(_anim.get_animation(clip).length, true)
		else:
			_anim.stop()


## The look it is shown in, and the look a state would give it.
func look() -> String:
	return _look


func look_of(state: String) -> String:
	return str(Library.state(kind, state).get("look", "same"))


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
