## The pickup window (D-057), as in the classic survival horror games: a
## neon-framed frosted-glass window over the room (D-095, the look of D-093),
## the item turning in its middle, and "Found a ... Pick it
## up?" waits for YES or NO. Left / right choose (the sim's RoomSim.pick_yes);
## the right stick turns the model, which is only for looking (view-only, it
## never reaches the sim). Untouched it spins slowly.
extends CanvasLayer

const ItemKinds = preload("res://game/rooms/item_kinds.gd")
const ItemView = preload("res://game/view/item_view.gd")
const UI = preload("res://core/ui/ui.gd")
const NeonPanel = preload("res://game/view/neon_panel.gd")
const ButtonHints = preload("res://game/view/button_hints.gd")
const VIEW := 0.82           # maximum default preview length
const FULL_SIZE_METRES := 0.85  # long guns and larger objects
const MAX_DIAGONAL := 0.92   # keep the entire rotation inside the mask
const CAM_DIST := 1.6
const TURN_SPEED := 2.4      # radians a second at full stick
const SPIN := 0.35           # slow idle spin while untouched
const SOFT := Color(0.72, 0.82, 0.88)   # the unchosen answer and the hint, readable on the glass
const CHOSEN := Color("4f9dff")         # the chosen answer: a deeper, stronger blue than the rest (D-206)

var _vp: SubViewport
var _pivot: Node3D
var _view: TextureRect
var _document := preload("res://game/view/document_view.gd").new()
var _panel: Control
var _text: Label
var _yes: Label
var _no: Label
var _third: Label
var _wait: Panel              # the bar that fills before YES / NO show (D-173)
var _wait_fill: Panel
var _read: RichTextLabel     # reading (D-085, D-088): what it shows, right of the model
var _close: Control          # reading: "(glyph) Exit", the device's own button (D-120, D-207)
var _kind := ""
const FLAT := 0.5             # a model this much thinner top to bottom than its other sides is a flat thing lying down
var _outfits: Array[Node3D] = []
var _outfit_hints: CenterContainer
var _yaw := 0.0
var _pitch := 0.0
var _side := 0.0              # the turn that shows the item's long side
var _yaw_v := 0.0
var _pitch_v := 0.0


func _init() -> void:
	layer = 6
	_panel = NeonPanel.new()
	_panel.anchor_left = 0.05
	_panel.anchor_right = 0.95
	_panel.anchor_top = 0.05
	_panel.anchor_bottom = 0.95
	add_child(_panel)
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, 1080)
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.35, 0.4)
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.position = Vector3(0, 0, CAM_DIST)
	_vp.add_child(cam)
	_light(Vector3(-40, -35, 0), 1.4)
	_light(Vector3(-10, 60, 0), 0.5)
	_light(Vector3(-20, 170, 0), 0.8)
	_pivot = Node3D.new()
	_vp.add_child(_pivot)
	_view = TextureRect.new()
	_view.texture = _vp.get_texture()
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.anchor_left = 0.0
	_view.anchor_right = 1.0
	_view.anchor_top = 0.08
	_view.anchor_bottom = 0.72
	add_child(_view)
	_view.add_child(_document)
	_document.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_document.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_document.hide()
	_text = UI.label("", 48)
	_text.anchor_left = 0.0
	_text.anchor_right = 1.0
	_text.anchor_top = 0.75
	_text.anchor_bottom = 0.82
	add_child(_text)
	_yes = UI.label(tr("PICKUP_YES"), 48)
	_no = UI.label(tr("PICKUP_NO"), 48)
	_third = UI.label(tr("OUTFIT_THIRD"), 48)
	_third.hide()
	add_child(_third)
	for pair in [[_yes, 0.3], [_no, 0.52]]:
		var l: Label = pair[0]
		l.anchor_left = pair[1]
		l.anchor_right = pair[1] + 0.18
		l.anchor_top = 0.85
		l.anchor_bottom = 0.92
		add_child(l)
	_wait = Panel.new()   # where YES / NO will be: it fills for the second before the window takes an answer (D-173)
	_wait.add_theme_stylebox_override("panel", _bar_box(Color(0.02, 0.1, 0.16, 0.6), Color(UI.CYAN, 0.7), 2))
	_wait.anchor_left = 0.36
	_wait.anchor_right = 0.64
	_wait.anchor_top = 0.87
	_wait.anchor_bottom = 0.9
	_wait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wait)
	_wait_fill = Panel.new()
	_wait_fill.add_theme_stylebox_override("panel", _bar_box(UI.CYAN, UI.CYAN, 0))
	_wait_fill.anchor_bottom = 1.0
	_wait_fill.offset_left = 5
	_wait_fill.offset_top = 5
	_wait_fill.offset_bottom = -5
	_wait_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wait.add_child(_wait_fill)
	_read = RichTextLabel.new()
	_read.bbcode_enabled = true
	_read.fit_content = false
	_read.scroll_active = false
	_read.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_read.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var ps := UI.pixel_size(36)
	for f in ["normal_font", "italics_font"]:
		_read.add_theme_font_override(f, UI.FONT)
	for f in ["normal_font_size", "italics_font_size"]:
		_read.add_theme_font_size_override(f, ps)
	_read.add_theme_color_override("default_color", UI.WHITE)
	_read.add_theme_color_override("font_shadow_color", UI.DARK)
	_read.add_theme_constant_override("shadow_offset_x", ps / 12)
	_read.add_theme_constant_override("shadow_offset_y", ps / 12)
	_read.add_theme_constant_override("line_separation", ps / 3)
	_read.anchor_left = 0.5
	_read.anchor_right = 0.93
	_read.anchor_top = 0.12
	_read.anchor_bottom = 0.82
	add_child(_read)
	_close = CenterContainer.new()
	_close.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hint := ButtonHints.new()
	hint.setup([[["interact"], tr("READ_EXIT")]], 1, 30)
	_close.add_child(hint)
	_close.anchor_left = 0.0
	_close.anchor_right = 1.0
	_close.anchor_top = 0.84
	_close.anchor_bottom = 0.9
	add_child(_close)
	_outfit_hints = CenterContainer.new()
	var hints := ButtonHints.new()
	hints.setup([[["interact"], tr("SET_HINT_SELECT")], [["cancel"], tr("INV_HINT_BACK")]], 2, 30)
	_outfit_hints.add_child(hints)
	_outfit_hints.anchor_left = 0
	_outfit_hints.anchor_right = 1
	_outfit_hints.anchor_top = .875
	_outfit_hints.anchor_bottom = .93
	_outfit_hints.hide()
	add_child(_outfit_hints)
	visible = false


func _light(rot_deg: Vector3, energy: float) -> void:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = rot_deg
	l.light_energy = energy
	_vp.add_child(l)


## Opens on an item kind: its model, centred and scaled to fit. `look` is how
## the thing looks in the room just now (item_view.gd, D-124), so an emptied
## case is not shown with its armor still inside (D-149).
func open(kind: String, look: String = "same", anim: String = "") -> void:
	_outfit_hints.hide()
	_outfits.clear()
	_pivot.rotation = Vector3.ZERO
	_kind = kind
	_document.hide()
	for c in _pivot.get_children():
		c.queue_free()
	var path := ItemKinds.model(kind)
	# With no model, its picture from the Library (D-156) is shown in the model's place.
	var picture := ItemKinds.picture(kind) if path == "" else ""
	_view.texture = load(picture) if picture != "" and ResourceLoader.exists(picture) else _vp.get_texture()
	if look not in ["same", "dark_glass", "hidden"] and ItemKinds.model(look) != "":
		path = ItemKinds.model(look)
	if path != "" and look != "hidden" and ResourceLoader.exists(path):
		var m: Node3D = load(path).instantiate()
		_pivot.add_child(m)
		if anim != "":
			var player := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if player != null and player.has_animation(anim):
				player.play(anim)
				player.seek(player.get_animation(anim).length, true)
				player.pause()
		if look == "dark_glass":
			for mi in m.find_children("glass*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = ItemView._dark_glass()
		var box := _bounds(m)
		var longest := maxf(box.size.x, maxf(box.size.y, box.size.z))
		var shw: Dictionary = ItemKinds.show(kind, "dialog")   # the director's own framing (D-196)
		# A corner can turn towards the camera. Bound the rotating sphere
		# after accounting for the artist's zoom in show_basis below.
		var zoom := absf(float(shw.get("zoom", 1.0)))
		# Compress real lengths with a cube root. Small items still get
		# half the long-gun size before the designer's dialog zoom.
		var relative := clampf(pow(longest / FULL_SIZE_METRES, 1.0 / 3.0), 0.5, 1.0)
		var k := minf(VIEW * relative / maxf(longest, 0.001),
				MAX_DIAGONAL / maxf(box.size.length() * zoom, 0.001))
		m.scale = Vector3.ONE * k
		m.position = -box.get_center() * k
		_side = PI * 0.5 if box.size.z > box.size.x else 0.0
		var flat := str(shw.get("flat", "auto"))
		if flat == "stand" or (flat == "auto" and box.size.y < FLAT * minf(box.size.x, box.size.z)):
			# A flat thing lying down (a card, a phone): stood up with its top to
			# the viewer and its long side across, not seen edge on (director, D-165).
			var up := Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, _side)
			m.transform = Transform3D(up.scaled(Vector3.ONE * k), -(up * box.get_center()) * k)
			_side = 0.0
		m.transform = Transform3D(ItemKinds.show_basis(shw), Vector3.ZERO) * m.transform
	_yaw = _side    # level with the floor, its long side to the viewer (director); it turns from there
	_pitch = 0.0
	_yaw_v = 0.0
	_pitch_v = 0.0
	_text.text = tr(ItemKinds.found_key(kind)) if ItemKinds.found_key(kind) != "" else tr("PICKUP_FOUND").replace("%s", tr(ItemKinds.name_key(kind)))
	_mode(false)
	visible = true


## Show both suits at equal scale. Each turns about its own centre.
func open_outfits(alternate: String, third := "") -> void:
	open("")
	_text.text = tr("OUTFIT_SELECT")
	_text.anchor_top = .075
	_text.anchor_bottom = .14
	_view.anchor_top = .15
	_view.anchor_bottom = .78
	_view.texture = _vp.get_texture()
	_outfit_hints.show()
	var folders := ["kunoichi", alternate]
	if third != "":
		folders.append(third)
		_vp.size = Vector2i(1620, 1080)
		_third.show()
	var labels := [_yes, _no, _third]
	for folder in folders:
		var stand := Node3D.new()
		_pivot.add_child(stand)
		var offset := float(_outfits.size()) - (folders.size() - 1) * .5
		stand.position.x = offset * .572
		var label: Label = labels[_outfits.size()]
		label.anchor_left = .414 + offset * .176
		label.anchor_right = .586 + offset * .176
		label.anchor_top = .795
		label.anchor_bottom = .87
		_outfits.append(stand)
		var path := "res://assets/models/characters/%s/full.gltf" % folder
		if not folder.is_valid_identifier() or not ResourceLoader.exists(path):
			continue
		var model: Node3D = load(path).instantiate()
		stand.add_child(model)
		model.scale = Vector3.ONE * .60
		model.position.y = -.51
	_yaw = 0
	_pitch = 0


## Opens on something to read where it lies (D-085): the device turns above
## what it shows; INTERACT closes it.
func open_read(kind: String, text: String, look: String = "same", anim: String = "", notice := {}) -> void:
	open(kind, look, anim)
	preload("res://game/view/notice_display.gd").apply(_pivot, notice)
	_read.text = markup(text)
	_mode(true)
	if ItemKinds.model(kind) == "" and ItemKinds.picture(kind) == "" and ItemKinds.model(look) == "":
		if kind == "":
			_view.hide()
			_read.anchor_left = .07
			_read.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			_view.texture = null
			_document.present(kind, text)


## Asks a YES / NO question (D-201): the thing the event is about turns on the
## left (if it has a model) and the question stands beside it, YES / NO below.
func open_ask(kind: String, text: String, look: String = "same", anim: String = "") -> void:
	open(kind, look, anim)
	_read.text = markup(text)
	_mode(true)
	var bare := ItemKinds.model(kind) == "" and ItemKinds.picture(kind) == "" and (look in ["same", "dark_glass", "hidden"] or ItemKinds.model(look) == "")
	_view.visible = not bare
	_read.anchor_left = 0.07 if bare else 0.5   # nothing to show: the question across the window
	_read.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if bare else HORIZONTAL_ALIGNMENT_LEFT
	_yes.visible = true
	_no.visible = true
	_wait.visible = true
	_close.visible = false


func open_prompt(question: String) -> void:
	open_ask("", question)
	_panel.anchor_left = 0.24
	_panel.anchor_right = 0.76
	_panel.anchor_top = 0.73
	_read.anchor_left = 0.26
	_read.anchor_right = 0.74
	_read.anchor_top = 0.75
	_read.anchor_bottom = 0.85


## The editor's text as shown (D-088): _between underscores_ is what is written
## on the thing itself, in cyan (the pixel font has no italics).
static func markup(text: String) -> String:
	var out := ""
	var on := false
	for part in text.replace("[", "[lb]").split("_"):
		out += part + ("[/color]" if on else "[color=#3ef0ff]")
		on = not on
	return out.trim_suffix("[color=#3ef0ff]" if on else "[/color]")


func _mode(read: bool) -> void:
	_panel.anchor_left = 0.05
	_panel.anchor_right = 0.95
	_panel.anchor_top = 0.05
	_read.anchor_right = 0.93
	_read.anchor_top = 0.12
	_read.anchor_bottom = 0.82
	_text.anchor_top = .75
	_text.anchor_bottom = .82
	_third.hide()
	_vp.size = Vector2i(1080, 1080)
	for pair in [[_yes, .30], [_no, .52]]:
		pair[0].anchor_left = pair[1]
		pair[0].anchor_right = pair[1] + .18
		pair[0].anchor_top = .85
		pair[0].anchor_bottom = .92
	_view.visible = true
	_read.anchor_left = 0.5
	_read.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_view.anchor_right = 0.5 if read else 1.0   # reading: the model on the left, its text on the right
	_view.anchor_top = 0.12 if read else 0.08
	_view.anchor_bottom = 0.82 if read else 0.72
	_text.visible = not read
	_yes.visible = not read
	_no.visible = not read
	_wait.visible = not read
	_read.visible = read
	_close.visible = read


func close() -> void:
	if not _outfits.is_empty():
		for stand in _outfits:
			stand.queue_free()
		_outfits.clear()
	visible = false


## Each frame while open: the YES / NO highlight from the sim, the model
## turned by the right stick of any pad.
## The bar's frame and its fill: corners cut like the rest of the UI's boxes (D-155).
static func _bar_box(bg: Color, border: Color, w: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(w)
	s.set_corner_radius_all(8)
	s.corner_detail = 1
	return s


func show_choice(yes: bool, dt: float, ready := 1.0, suit_index := 0) -> void:
	if not visible:
		return
	_wait.modulate.a = 1.0 if ready < 1.0 else 0.0   # (alpha, so nothing in the layout jumps)
	_wait_fill.anchor_right = clampf(ready, 0.0, 1.0)
	_wait_fill.offset_right = -5.0 * clampf(ready, 0.0, 1.0)   # (inside the frame at the full end too)
	_yes.modulate.a = 0.0 if ready < 1.0 else 1.0
	_no.modulate.a = _yes.modulate.a
	_third.modulate.a = _yes.modulate.a
	var labels := [_yes, _no, _third]
	var titles := [tr("PICKUP_YES"), tr("PICKUP_NO")] if _outfits.is_empty() else [tr("OUTFIT_FIRST"), tr("OUTFIT_SECOND"), tr("OUTFIT_THIRD")]
	var selected := int(not yes) if _outfits.is_empty() else suit_index
	for i in titles.size():
		UI.set_color(labels[i], CHOSEN if i == selected else SOFT)
		labels[i].text = ("> %s <" if i == selected else "%s") % titles[i]
	var sx := 0.0
	var sy := 0.0
	for d in Input.get_connected_joypads():
		var ax := Input.get_joy_axis(d, JOY_AXIS_RIGHT_X)
		var ay := Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y)
		if absf(ax) > 0.2:
			sx = ax
		if absf(ay) > 0.2:
			sy = ay
	var want_y := sx * TURN_SPEED if sx != 0.0 or sy != 0.0 else (SPIN if _outfits.is_empty() else 0.0)
	_yaw_v = lerpf(_yaw_v, want_y, minf(1.0, dt * 8.0))
	_pitch_v = lerpf(_pitch_v, sy * TURN_SPEED, minf(1.0, dt * 8.0))
	_yaw += _yaw_v * dt
	_pitch = clampf(_pitch + _pitch_v * dt, -1.3, 1.3)
	if _outfits.is_empty():
		_pivot.rotation = Vector3(_pitch, _yaw, 0.0)
	else:
		for stand in _outfits:
			stand.rotation = Vector3(_pitch, _yaw, 0.0)


static func _bounds(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var b: AABB = m.transform * m.get_aabb()
		var p := m.get_parent()
		while p != n and p is Node3D:
			b = (p as Node3D).transform * b
			p = p.get_parent()
		box = b if first else box.merge(b)
		first = false
	return box
