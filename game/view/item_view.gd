## An item lying in a room (D-057): its model, drawn live over the backdrop
## (depth-tested against the painted room), with a white glint of light on
## metal (D-171) so it catches the eye, as pickups do in the classic survival horror games.
extends Node3D

const ItemKinds = preload("res://game/rooms/item_kinds.gd")
const FIGHTER_LAYER := 2      # lit by the room lights and the studio rig
## Upright props get a separate light layer and a soft floor contact patch.
const ContactShadow = preload("res://game/view/contact_shadow.gd")
const FIXED_LAYER := 1024
const SHADE_SOFT := 0.3       # m its ground shadow reaches past its footprint
const SHADE_DARK := 0.55      # how dark that shadow is at its foot
const GLINT_SIZE := 0.42      # m the glare's longest rays span (D-171)
const GLINT_EVERY := 2.6      # s from one glare to the next
const GLINT_LASTS := 0.9      # s a glare takes to open and close
const GLINT_TURN := 0.5       # rad it turns while it does

const Library = preload("res://game/rooms/library.gd")

var index := -1
var mesh_id := ""             # a 3D mesh's id in its room ("" for an item)
var kind := ""
var _glint: ShaderMaterial
var _t := 0.0
const StripCurtain = preload("res://game/view/strip_curtain.gd")
var curtain: StripCurtain
var _rig: Skeleton3D
var _model: Node3D            # its own model
var _swap: Node3D             # another type's model standing in for it in a state (D-124)
var _state := "?"
var _look := "same"
var _anim: AnimationPlayer
var _layers := 1 | FIGHTER_LAYER
## Casts no shadow from the room lights: a fixed thing (it has its own, D-123),
## or one resting above the floor on painted furniture, whose shadow would
## fall through it onto the floor and slide about as she moves (D-231).
var _shadowless := false
const RAISED := 0.05   # m above the floor: on something


func pose_ragdoll(rag) -> void:
	if _rig == null:
		_rig = _model.find_children("*", "Skeleton3D", true, false)[0]
	rag.pose(_rig, transform)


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
	if it.has("scale"):   # a placed mesh's size (D-195): its model, its floor shadow and its block alike
		scale = Vector3(it.scale[0], it.scale[1], it.scale[2])
	var pickup_scale := 1.0
	if not is_mesh and (ItemKinds.type(kind) == "ammo" or ItemKinds.heal(kind) > 0):
		pickup_scale = 1.1
		scale *= pickup_scale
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
		_shadowless = fixed or position.y > RAISED
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).layers = _layers
			if _shadowless:
				(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if kind in ["pvc_strips", "pvc_clear", "pvc_torn"]:
			curtain = StripCurtain.new(m, kind != "pvc_strips", mesh_id == "wash_barrier", kind == "pvc_clear")
		if fixed:
			_ground_shade(block)
			_reflect_room(m, ItemKinds.tint(kind))
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	# The billboard shader replaces the model basis, so size the quad explicitly.
	qm.size = Vector2.ONE * GLINT_SIZE * pickup_scale
	q.mesh = qm
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glint = ShaderMaterial.new()
	_glint.shader = _glint_shader()
	q.material_override = _glint
	q.position = Vector3(0, 0.02, 0)
	if _model != null:   # on the middle of the thing, wherever its model's origin is (D-171)
		q.position = _model.transform * load("res://game/view/pickup_window.gd")._bounds(_model).get_center()
	q.visible = not is_mesh   # only what she can pick up glints
	_t = fmod(absf(position.x * 1.7 + position.z * 2.3), GLINT_EVERY)   # two items don't flash together
	add_child(q)


## The glint (D-171): light caught on metal. A small white core with a soft
## halo, and every few seconds a four-pointed glare that opens, turns a little
## and closes. Drawn facing the camera and a little towards it, so the floor
## the item lies on does not cut it in half.
static var _shader: Shader
static func _glint_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform float flash = 0.0;   // 0..1: how far the glare is open
uniform float spin = 0.0;
uniform float pull = 0.12;   // m towards the camera
void vertex() {
	vec3 c = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz;
	c *= 1.0 - pull / max(length(c), 0.5);
	MODELVIEW_MATRIX = mat4(vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(c, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
}
float ray(vec2 p, float reach) {
	float along = clamp(1.0 - abs(p.x) / reach, 0.0, 1.0);
	float w = 0.006 + 0.03 * along * along;
	return exp(-(p.y * p.y) / (w * w)) * along * along;
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float cs = cos(spin);
	float sn = sin(spin);
	vec2 a = vec2(p.x * cs - p.y * sn, p.x * sn + p.y * cs);
	vec2 d = vec2(a.x + a.y, a.x - a.y) * 0.7071;
	float reach = 0.15 + 0.85 * flash;
	float star = ray(a, reach) + ray(a.yx, reach * 0.8) + 0.45 * (ray(d, reach * 0.4) + ray(d.yx, reach * 0.4));
	float core = exp(-r * r * 260.0) * (0.35 + 0.65 * flash);
	float halo = exp(-r * r * 14.0) * (0.05 + 0.2 * flash);
	float v = (star * flash + core + halo) * smoothstep(1.0, 0.7, r);
	ALBEDO = vec3(1.0);
	ALPHA = clamp(v, 0.0, 1.0);
}
"""
	return _shader


## A fixed thing's shadow on the floor (D-123): a soft dark patch under and
## around its footprint, the same wherever she stands.
var _shade: MeshInstance3D   # the floor shadow, when it has one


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
	_shade = q


## Its model casts a shadow, or doesn't (a fixed thing's shadow is painted, D-123;
## one that has fallen over casts its own, D-271).
func cast_shadows(on: bool) -> void:
	if _model == null or _casting == on:
		return
	_casting = on
	for mi in _model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on or not _shadowless else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


var _casting := false


## Offset the soft patch a little away from the lamps. Transform the offset
## back to prop space so a turned or scaled prop still follows the room.
func ground_light(strength: float) -> void:
	if _shade == null or not _shade.visible:
		return
	var lean := ContactShadow.lean_at(position) * 0.075
	var local := transform.basis.inverse() * Vector3(lean.x, 0, lean.y)
	_shade.position = Vector3(local.x, 0.012, local.z)
	var mat := _shade.material_override as StandardMaterial3D
	mat.albedo_color.a = strength


## Hide the contact patch while a fallen mesh casts its own shadow (D-271).
func show_shade(on: bool) -> void:
	if _shade != null:
		_shade.visible = on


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
			if _shadowless:
				(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _layers & FIXED_LAYER:
			_reflect_room(_swap, ItemKinds.tint(_look))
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


## The room on a fixed prop's metal (D-323): every opaque material of the model
## gets a pass that reflects the room's environment map. One copy per material,
## so the room sets its map once (set_env).
const PROP_ENV = preload("res://game/view/shaders/prop_env.gdshader")
const PROP_ENV_STRENGTH := 2.2
static var _env_mats := {}      # [base material, tint] -> the same with the reflection pass
static var _env_passes: Array = []
static var _env: Texture2D


static func set_env(tex: Texture2D) -> void:
	_env = tex
	for m in _env_passes:
		(m as ShaderMaterial).set_shader_parameter("env", tex)


static func _reflect_room(model: Node, tint: Color) -> void:
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var base := mi.get_active_material(i) as BaseMaterial3D
			if base == null or base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue   # glass keeps its own look
			var key := [base, tint]
			if not _env_mats.has(key):
				var top := ShaderMaterial.new()
				top.shader = PROP_ENV
				top.set_shader_parameter("albedo_tex", base.albedo_texture)
				top.set_shader_parameter("albedo_color", base.albedo_color)
				top.set_shader_parameter("orm_tex", base.metallic_texture)
				top.set_shader_parameter("metal_k", base.metallic)
				top.set_shader_parameter("rough_k", base.roughness)
				top.set_shader_parameter("env", _env)
				top.set_shader_parameter("strength", PROP_ENV_STRENGTH)
				_env_passes.append(top)
				var with: BaseMaterial3D = base.duplicate()
				with.albedo_color *= tint   # its type's grade, to sit with the paintings (D-323)
				top.set_shader_parameter("albedo_color", with.albedo_color)
				with.next_pass = top
				_env_mats[key] = with
			mi.set_surface_override_material(i, _env_mats[key])


static func _dark_glass() -> StandardMaterial3D:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.01, 0.02, 0.04)   # fully opaque (D-149): nothing of the inside shows
	dark.roughness = 0.1
	dark.metallic = 0.3
	return dark


func _process(dt: float) -> void:
	_t = fmod(_t + dt, GLINT_EVERY)
	var u := clampf(_t / GLINT_LASTS, 0.0, 1.0)
	var open := sin(u * PI)
	_glint.set_shader_parameter("flash", open * open)
	_glint.set_shader_parameter("spin", (u - 0.5) * GLINT_TURN)
