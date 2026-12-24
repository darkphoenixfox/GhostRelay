## The terminal screen (D-089), after the director's mockup: START opens it on
## the inventory; LB / RB switch MAP, NOTES, INVENTORY, SETTINGS. Laid out in a
## 1920 x 1080 frame scaled to fit the window. Everything shown comes from the
## sim (RoomSim: belt, gear, equipped, notes, visits, the cursors); the
## portrait is her own model, live; the maps are the rooms' floors placed as
## the editor's world map puts them; the item icons are their models.
extends CanvasLayer

signal settings_requested

const UI = preload("res://core/ui/ui.gd")
const ButtonHints = preload("res://game/view/button_hints.gd")
const Blueprint = preload("res://game/view/blueprint.gd")
const ItemKinds = preload("res://game/rooms/item_kinds.gd")
const RoomData = preload("res://game/rooms/room_data.gd")
const ActorView = preload("res://game/view/actor_view.gd")
const PickupWindow = preload("res://game/view/pickup_window.gd")
const NeonPanel = preload("res://game/view/neon_panel.gd")

const W := 1920.0
const H := 1080.0
const LINE := Color(0.36, 0.78, 0.92)
const STATUS_COLORS := {"FINE": LINE, "CAUTION": Color(0.98, 0.76, 0.25), "DANGER": Color(1.0, 0.3, 0.26)}
const LINE_DIM := Color(0.2, 0.45, 0.56)
const CELL := Color(0.62, 0.78, 0.88, 0.08)     # see-through, on the frosted glass (D-093)
const CELL_ON := Color(0.36, 0.82, 1.0, 0.24)
const TEXT := Color(0.85, 0.95, 1.0)
const SAY_TIME := 2.5

var _frame: Control
var _subject := Control.new()
var settings := preload("res://game/view/settings_menu.gd").new()
var _tabs: Array[Label] = []
var _pages: Array[Control] = []
# inventory
var _gear_cells: Array = []
var _belt_box: Control
var _belt_label: Label
var _belt_cells: Array = []
var _desc: RichTextLabel
var _say_t := 0.0
var _shown := ""               # the inventory last laid out, to redo only on change
# status
var _ecg: Line2D
var _status: Label            # FINE / CAUTION / DANGER, from her life points (D-109)
var _pulse: Label
var _ecg_t := 0.0
var _portrait_vp: SubViewport
var _portrait_actor: Node3D
var _portrait_cam: Camera3D
var _portrait_body := -1
var _portrait_rig: Skeleton3D
var _damage := Control.new()
# Cosmetic only. Each entry marks the midpoint of two joints as health drops.
const DAMAGE_ZONES := [
	["LeftArm", "LeftForeArm", 99],
	["Spine", "Spine1", 75],
	["RightUpLeg", "RightLeg", 50],
	["RightArm", "RightForeArm", 30],
	["LeftLeg", "LeftFoot", 15],
]
# maps
var _minimap: Control
var _bigmap: Control
var _minimap_title: Label
# notes
var _note_list: VBoxContainer
var _note_text: RichTextLabel
var _notes_shown := -1
var _note_at := -1
var _sim


func _init() -> void:
	layer = 5
	_frame = Control.new()
	_frame.size = Vector2(W, H)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_build_chrome()
	var map_page := Control.new()
	var notes_page := Control.new()
	var inv_page := Control.new()
	var settings_page := Control.new()
	for p in [map_page, notes_page, inv_page, settings_page]:
		p.size = Vector2(W, H)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_frame.add_child(p)
		_pages.append(p)
	_build_map(map_page)
	_build_notes(notes_page)
	_frame.add_child(_subject)
	_build_status(_subject)
	_build_inventory(inv_page)
	settings_page.add_child(settings)
	settings_page.visible = false
	visible = false


# --- building ----------------------------------------------------------------

func _ready() -> void:
	_portrait_actor = ActorView.new()
	_portrait_vp.add_child(_portrait_actor)
	_portrait_actor.setup("kunoichi")
	_portrait_actor._play("idle0", 0.0)
	_portrait_cam = Camera3D.new()
	_portrait_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_portrait_cam.size = 2.13
	_portrait_cam.position = Vector3(0, 0.85, 3)
	_portrait_vp.add_child(_portrait_cam)


func _update_portrait() -> void:
	# The unarmored body is instantiated on demand. Shade each body once.
	if _portrait_body != int(_sim.armored):
		_portrait_actor.show_armor(_sim.armored)
		_portrait_body = int(_sim.armored)
		for mesh in _portrait_actor.find_children("*", "MeshInstance3D", true, false):
			var mi := mesh as MeshInstance3D
			if mi.mesh == null or mi.mesh.get_surface_count() == 0:
				continue
			var current := mi.material_override as ShaderMaterial
			if current == null or current.shader != Blueprint.NORMALS:
				mi.material_override = Blueprint.source_material(mi)
		_portrait_rig = _portrait_actor.body.skeleton if _sim.armored else _portrait_actor._bare.find_child("Skeleton3D", true, false)
	_damage.queue_redraw()


func _draw_damage() -> void:
	if _portrait_rig == null:
		return
	var health: float = 100.0 * _sim.hp / _sim.MAX_HP
	for zone in DAMAGE_ZONES:
		if health > zone[2]:
			continue
		var point := Vector3.ZERO
		for i in 2:
			var bone := _portrait_rig.find_bone(ActorView.Body.BONE_PREFIX + zone[i])
			if bone < 0:
				return
			point += _portrait_rig.get_bone_global_pose(bone).origin * 0.5
		var center := _portrait_cam.unproject_position(_portrait_rig.global_transform * point)
		center *= _damage.size / Vector2(_portrait_vp.size)
		var severe: bool = health <= zone[2] - 35 or health <= 25
		var tint := Color("ff4034") if severe else Color("ff982b")
		var radius := 23.0 if severe else 19.0
		_damage.draw_circle(center, radius + 5.0, Color(tint, 0.13))
		_damage.draw_circle(center, radius, Color(tint, 0.38))
		_damage.draw_arc(center, radius, 0, TAU, 48, tint, 2.5, true)
		_damage.draw_circle(center, 4.0, tint)


func _build_chrome() -> void:
	# The window: neon-framed frosted glass over the room (D-093, the director's concept).
	var outer := NeonPanel.new()
	outer.position = Vector2(28, 28)
	outer.size = Vector2(W - 56, H - 56)
	_frame.add_child(outer)
	_frame.add_child(_label(tr("INV_HEADER"), 24, TEXT, Vector2(76, 88), Vector2(700, 40), HORIZONTAL_ALIGNMENT_LEFT))
	var rule := ColorRect.new()
	rule.color = LINE_DIM
	rule.position = Vector2(76, 136)
	rule.size = Vector2(W - 152, 2)
	_frame.add_child(rule)
	var tabs := [["INV_TAB_MAP", 882, 176], ["INV_TAB_NOTES", 1074, 192], ["INV_TAB_INVENTORY", 1282, 252], ["INV_TAB_SETTINGS", 1550, 234]]
	for t in tabs:
		var l := _label(tr(t[0]), 24, TEXT, Vector2(t[1], 56), Vector2(t[2], 60))
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_frame.add_child(l)
		_tabs.append(l)
		if t[0] == "INV_TAB_SETTINGS":
			l.mouse_filter = Control.MOUSE_FILTER_STOP
			l.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			l.gui_input.connect(_settings_click)
	# The tab buttons sit either side of the tabs they switch (D-120).
	for side in [["tab_l", 812], ["tab_r", 1796]]:
		var g := ButtonHints.new()
		g.setup([[[side[0]], ""]], 1)
		g.position = Vector2(side[1], 71)
		_frame.add_child(g)


func _settings_click(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not settings.editing_controls():
			settings_requested.emit()


func _build_status(page: Control) -> void:
	# The portrait: her own model, live, in the subject panel.
	_portrait_vp = SubViewport.new()
	_portrait_vp.size = Vector2i(480, 1200)
	_portrait_vp.own_world_3d = true
	_portrait_vp.transparent_bg = true
	_portrait_vp.msaa_3d = Viewport.MSAA_4X
	_frame.add_child(_portrait_vp)
	var portrait := _panel(Vector2(78, 166), Vector2(322, 838))
	page.add_child(portrait)
	var face := TextureRect.new()
	face.texture = _portrait_vp.get_texture()
	face.material = Blueprint.line_material(1.0)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.position = Vector2(5, 29)
	face.size = Vector2(312, 780)
	portrait.add_child(face)
	_damage.size = face.size
	_damage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_damage.draw.connect(_draw_damage)
	face.add_child(_damage)
	var panel := _panel(Vector2(416, 166), Vector2(370, 334))
	page.add_child(panel)
	panel.add_child(_label(tr("INV_CONDITION"), 23, TEXT, Vector2(22, 16), Vector2(320, 32), HORIZONTAL_ALIGNMENT_LEFT))
	_status = _label("", 24, LINE, Vector2(22, 70), Vector2(330, 36), HORIZONTAL_ALIGNMENT_LEFT)
	panel.add_child(_status)
	var graph := ColorRect.new()
	graph.color = Color(0.02, 0.08, 0.12, 0.9)
	graph.position = Vector2(24, 121)
	graph.size = Vector2(318, 124)
	graph.clip_contents = true
	panel.add_child(graph)
	_ecg = Line2D.new()
	_ecg.width = 3.0
	_ecg.default_color = LINE
	graph.add_child(_ecg)
	_pulse = _label("", 17, TEXT, Vector2(22, 264), Vector2(330, 28), HORIZONTAL_ALIGNMENT_LEFT)
	panel.add_child(_pulse)


func _build_map(page: Control) -> void:
	var panel := _panel(Vector2(78, 182), Vector2(1762, 820))
	page.add_child(panel)
	panel.add_child(_label(tr("INV_MAP_TITLE"), 24, TEXT, Vector2(30, 18), Vector2(800, 36), HORIZONTAL_ALIGNMENT_LEFT))
	_bigmap = _MapView.new()
	_bigmap.legend = true
	_bigmap.position = Vector2(30, 70)
	_bigmap.size = Vector2(1702, 720)
	panel.add_child(_bigmap)


func _build_notes(page: Control) -> void:
	var list := _panel(Vector2(843, 182), Vector2(420, 820))
	page.add_child(list)
	_note_list = VBoxContainer.new()
	_note_list.position = Vector2(20, 20)
	_note_list.size = Vector2(380, 780)
	_note_list.add_theme_constant_override("separation", 10)
	list.add_child(_note_list)
	var read := _panel(Vector2(1283, 182), Vector2(557, 820))
	page.add_child(read)
	_note_text = PickupWindowText.make(24)
	_note_text.position = Vector2(30, 30)
	_note_text.size = Vector2(497, 760)
	_note_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	read.add_child(_note_text)


func _build_inventory(page: Control) -> void:
	var eq := _panel(Vector2(822, 164), Vector2(1018, 216))
	page.add_child(eq)
	eq.add_child(_label(tr("INV_LOADOUT"), 24, TEXT, Vector2(24, 12), Vector2(360, 32), HORIZONTAL_ALIGNMENT_LEFT))
	for i in 2:
		var box := _cell(Vector2(24 + i * 494, 54), Vector2(476, 142))
		eq.add_child(box)
		var icon := _icon(Vector2(64, 4), Vector2(348, 134), box)
		box.add_child(_label(tr("INV_GUN" if i == 0 else "INV_SLOT_MELEE"), 17, TEXT, Vector2(14, 8), Vector2(140, 28), HORIZONTAL_ALIGNMENT_LEFT))
		var title := _label("", 17, TEXT, Vector2(154, 8), Vector2(308, 28), HORIZONTAL_ALIGNMENT_RIGHT)
		box.add_child(title)
		var rounds := _label("", 22, UI.WHITE, Vector2(14, 102), Vector2(140, 32), HORIZONTAL_ALIGNMENT_LEFT)
		box.add_child(rounds)
		var tag := _label("", 16, LINE, Vector2(270, 104), Vector2(192, 26), HORIZONTAL_ALIGNMENT_RIGHT)
		box.add_child(tag)
		var quick := ButtonHints.new()
		quick.position = Vector2(14, 47)
		box.add_child(quick)
		_gear_cells.append({"box": box, "icon": icon, "title": title, "rounds": rounds, "tag": tag, "quick": quick})
	var slots := _panel(Vector2(822, 398), Vector2(1018, 462))
	page.add_child(slots)
	_belt_label = _label("", 22, TEXT, Vector2(24, 13), Vector2(270, 36), HORIZONTAL_ALIGNMENT_LEFT)
	slots.add_child(_belt_label)
	var hints := ButtonHints.new()
	hints.setup([[["interact"], tr("INV_HINT_USE")], [["attack"], tr("INV_HINT_EXAMINE")],
		[["special"], tr("INV_HINT_DROP")], [["cancel"], tr("INV_HINT_EXIT")]], 4, 17)
	hints.position = Vector2(331, 12)
	slots.add_child(hints)
	_belt_box = Control.new()
	_belt_box.position = Vector2(24, 58)
	_belt_box.size = Vector2(970, 388)
	slots.add_child(_belt_box)
	var desc := _panel(Vector2(822, 878), Vector2(1018, 126))
	page.add_child(desc)
	desc.add_child(_label(tr("INV_DETAILS"), 22, TEXT, Vector2(24, 10), Vector2(440, 32), HORIZONTAL_ALIGNMENT_LEFT))
	var shortcut := ButtonHints.new()
	shortcut.setup([[["quick"], tr("INV_HINT_QUICK")]], 1, 16)
	shortcut.position = Vector2(778, 9)
	desc.add_child(shortcut)
	_desc = PickupWindowText.make(21)
	_desc.position = Vector2(24, 49)
	_desc.size = Vector2(970, 70)
	desc.add_child(_desc)
	var mini := _panel(Vector2(416, 520), Vector2(370, 484))
	_subject.add_child(mini)
	mini.add_child(_label(tr("INV_MINIMAP"), 20, TEXT, Vector2(20, 10), Vector2(330, 30), HORIZONTAL_ALIGNMENT_LEFT))
	_minimap_title = _label("", 17, LINE, Vector2(20, 40), Vector2(330, 30), HORIZONTAL_ALIGNMENT_LEFT)
	_minimap_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mini.add_child(_minimap_title)
	_minimap = _MapView.new()
	_minimap.position = Vector2(20, 82)
	_minimap.size = Vector2(330, 382)
	mini.add_child(_minimap)


# --- showing -----------------------------------------------------------------

func open(sim) -> void:
	_sim = sim
	_shown = ""
	_notes_shown = -1
	_say_t = 0.0
	for m in [_minimap, _bigmap]:
		m.load_world(sim)
	visible = true


## The room's name as the world map gives it (world.json), translated like other
## names from the data. A room without one shows its id made readable: the
## act's prefix dropped, words apart (lt_noodle_bar: "noodle bar").
func _room_name() -> String:
	return _minimap.room_label(str(_sim.room_id))


func change_floor(direction: int) -> bool:
	if _bigmap.levels.size() < 2:
		return false
	var index: int = _bigmap.levels.find(_bigmap.floor_name)
	_bigmap.load_world(_sim, _bigmap.levels[posmod(index + direction, _bigmap.levels.size())])
	return true


func close() -> void:
	if settings.is_visible_in_tree():
		Settings.save()
	visible = false
	_pages[3].visible = false
	layer = 5


## A word from the sim (menu_say): in the description bar for a while.
func say(text: String) -> void:
	_desc.text = text
	_say_t = SAY_TIME


func _process(dt: float) -> void:
	if not visible or _sim == null:
		_portrait_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_subject.visible = _sim.menu_tab in [1, 2]
	_portrait_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _subject.visible else SubViewport.UPDATE_DISABLED
	var vs := get_viewport().get_visible_rect().size
	var k := minf(vs.x / W, vs.y / H)
	_frame.scale = Vector2(k, k)
	_frame.position = (vs - Vector2(W, H) * k) / 2.0
	var here := _room_name().to_upper()   # its name from world.json, not its id (D-316)
	_minimap_title.text = here
	for i in _tabs.size():
		UI.set_color(_tabs[i], UI.WHITE if i == _sim.menu_tab else Color(0.7, 0.82, 0.88))
		_tabs[i].add_theme_stylebox_override("normal", _box(CELL_ON if i == _sim.menu_tab else CELL, LINE if i == _sim.menu_tab else LINE_DIM, 2, 10))
	if _pages[3].visible != (_sim.menu_tab == 3):
		if _sim.menu_tab == 3:
			layer = 30   # Esc can interrupt another panel
			settings.open()
		else:
			layer = 5
			Settings.save()
	for i in _pages.size():
		_pages[i].visible = i == _sim.menu_tab
	# Her condition (D-109): the word, its colour and the pulse follow her life points.
	var how: String = _sim.status()
	var tint: Color = STATUS_COLORS[how]
	_status.text = tr("INV_STATUS_" + how)
	UI.set_color(_status, tint)
	_pulse.text = tr("INV_PULSE") % [_sim.pulse(), tr("INV_VITALS_" + how)]
	_ecg.default_color = tint
	_ecg_t += dt * _sim.pulse() / 72.0
	if _subject.visible:
		_update_portrait()
		_draw_ecg()
	_minimap.set_her(_sim)
	_bigmap.set_her(_sim)
	match _sim.menu_tab:
		1:
			_show_notes()
		2:
			_show_inventory(dt)


func _show_inventory(dt: float) -> void:
	var key := str([_sim.belt, _sim.gear, _sim.equipped, _sim.ammo, _sim.spare, _sim.tube, _sim.slugs, _sim.quick])
	if key != _shown:
		_shown = key
		_lay_out()
	var page := 0
	for c in _belt_cells:
		if c.cursor == _sim.menu_at:
			page = c.page
	for c in _gear_cells + _belt_cells:
		c.box.visible = c.get("page", page) == page
		var on: bool = c.cursor == _sim.menu_at
		if on != c.get("selected"):
			c.selected = on
			c.box.add_theme_stylebox_override("panel", _box(CELL_ON if on else CELL, LINE if on else LINE_DIM, 3 if on else 1, 8 if on else 2))
		if on and not c.icon.is_empty() and ItemKinds.type(c.icon.kind) != "ranged":
			_spin(c.icon, true, dt)
	if _say_t > 0.0:
		_say_t -= dt
		return
	var kind: String = _sim.menu_kind()
	if kind == "":
		_desc.text = tr("INV_EMPTY")
	else:
		var d := ItemKinds.desc_key(kind)
		_desc.text = "%s — %s" % [tr(ItemKinds.name_key(kind)).to_upper(), ButtonHints.fill(tr(d)) if d != "" else ""]


func _rounds(kind: String) -> String:
	if kind == "" or ItemKinds.type(kind) != "ranged":
		return ""
	var slot := ItemKinds.slot(kind)
	return "%d | %d" % [_sim.loaded(slot), _sim.reserve(slot)]


func _lay_out() -> void:
	for i in 2:
		var c: Dictionary = _gear_cells[i]
		c.cursor = _sim.gun_cursor() if i == 0 else 2
		var kind: String = "" if c.cursor < 0 else _sim.gear[_sim.GEAR_SLOTS[c.cursor]]
		c.title.text = tr(ItemKinds.name_key(kind)).to_upper() if kind != "" else tr("INV_EMPTY")
		c.tag.text = tr("INV_IN_HAND") if kind != "" and _sim.equipped == _sim.GEAR_SLOTS[c.cursor] else ""
		c.rounds.text = _rounds(kind)
		_set_model(c.icon, kind)
		_quick_badge(c.quick, kind)
	for c in _belt_box.get_children():
		c.queue_free()
	_belt_cells.clear()
	_belt_label.text = tr("INV_BELT") % _sim.belt_used()
	for c in _sim.belt_cells():
		var w: float = 194 * c.units
		var box := _cell(Vector2(c.pos % 5, floori(c.pos / 5.0) % 2) * 194, Vector2(w, 194))
		_belt_box.add_child(box)
		var kind: String = c.kind
		var icon := {}
		if kind != "":
			icon = _icon(Vector2(2, 14), Vector2(w - 4, 155), box)
			_set_model(icon, kind)
			var title := _label(tr(ItemKinds.name_key(kind)).to_upper(), 16, TEXT, Vector2(7, 152), Vector2(w - 14, 40))
			title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			box.add_child(title)
			var amount := _rounds(kind)
			if c.stack >= 0 and _sim.belt[c.stack].count > 1:
				amount = "×%d" % _sim.belt[c.stack].count
			box.add_child(_label(amount, 21, UI.WHITE, Vector2(12, 7), Vector2(w - 62, 32), HORIZONTAL_ALIGNMENT_LEFT))
			var quick := ButtonHints.new()
			quick.position = Vector2(w - 43, 7)
			box.add_child(quick)
			_quick_badge(quick, kind)
		_belt_cells.append({"box": box, "icon": icon, "cursor": c.cursor, "page": floori(c.pos / 10.0)})


func _show_notes() -> void:
	if _notes_shown != _sim.notes.size() or _note_at != _sim.note_at:
		_notes_shown = _sim.notes.size()
		_note_at = _sim.note_at
		for c in _note_list.get_children():
			c.queue_free()
		if _sim.notes.is_empty():
			var none := _label(tr("INV_NOTES_NONE"), 24, LINE_DIM, Vector2.ZERO, Vector2(380, 120), HORIZONTAL_ALIGNMENT_LEFT)
			none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_note_list.add_child(none)
			_note_text.text = ""
			return
		for i in _sim.notes.size():
			var n: Dictionary = _sim.notes[i]
			var title := tr(str(n.get("subject", ItemKinds.name_key(n.get("title", ""))))).replace("_", " ").to_upper()
			var l := UI.label("%s // %s" % [title, _minimap.room_label(str(n.room)).to_upper()], 24,
				UI.WHITE if i == _sim.note_at else LINE_DIM, HORIZONTAL_ALIGNMENT_LEFT)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_note_list.add_child(l)
		_note_text.text = PickupWindow.markup(tr(str(_sim.notes[_sim.note_at].get("text", ""))))


func _draw_ecg() -> void:
	var pts := PackedVector2Array()
	var w := 318.0
	var mid := 62.0
	for i in 160:
		var x := i * w / 159.0
		var t := fposmod(_ecg_t * 1.2 - x / w * 2.0, 1.0)   # a beat a second, scrolling
		var y := 0.0
		if t < 0.04:
			y = -6.0 * sin(t / 0.04 * PI)
		elif t > 0.1 and t < 0.13:
			y = 10.0
		elif t >= 0.13 and t < 0.17:
			y = -46.0 * sin((t - 0.13) / 0.04 * PI)
		elif t >= 0.17 and t < 0.2:
			y = 14.0 * sin((t - 0.17) / 0.03 * PI)
		elif t > 0.32 and t < 0.44:
			y = -10.0 * sin((t - 0.32) / 0.12 * PI)
		pts.append(Vector2(x, mid + y))
	_ecg.points = pts


# --- pieces ------------------------------------------------------------------

## An item model in its own little world, turned when selected.
## A cell's D-pad badge (D-346): the shortcut its item is on, or nothing.
func _quick_badge(badge: Control, kind: String) -> void:
	var on := ""
	for d in _sim.quick:
		if kind != "" and _sim.quick[d] == kind:
			on = {"up": "quick_u", "left": "quick_l", "right": "quick_r"}[d]
	badge.setup([[[on], ""]] if on != "" else [], 1)


func _icon(at: Vector2, size: Vector2, parent: Control) -> Dictionary:
	var vp := SubViewport.new()
	vp.size = Vector2i(int(size.x), int(size.y))
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	parent.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.4, 0.45, 0.5)
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 0, 1.75)
	vp.add_child(cam)
	for r in [Vector3(-40, -35, 0), Vector3(-20, 160, 0)]:
		var dl := DirectionalLight3D.new()
		dl.rotation_degrees = r
		dl.light_energy = 1.2
		vp.add_child(dl)
	var tilt := Node3D.new()   # tipped toward the camera: a flat item shows its face
	tilt.rotation.x = 0.65
	vp.add_child(tilt)
	var pivot := Node3D.new()
	tilt.add_child(pivot)
	var tr_ := TextureRect.new()
	tr_.texture = vp.get_texture()
	tr_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr_.position = at
	tr_.size = size
	tr_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr_.material = Blueprint.line_material(1.0)   # the item as a blueprint drawing (D-155)
	parent.add_child(tr_)
	return {"vp": vp, "pivot": pivot, "kind": "", "yaw": 0.6}


const FIT := 0.8   # of the icon camera's view, top to bottom, a model fills at most


func _set_model(icon: Dictionary, kind: String) -> void:
	if icon.kind == kind:
		return
	icon.kind = kind
	var pivot: Node3D = icon.pivot
	for c in pivot.get_children():
		c.queue_free()
	var path := ItemKinds.model(kind)
	if path == "":
		return
	var m: Node3D = load(path).instantiate()
	pivot.add_child(m)
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = Blueprint.source_material(mi)
	var box: AABB = PickupWindow._bounds(m)
	# Sized by its corner-to-corner length, so no turn of it reaches past the picture's edge (D-181).
	var k := FIT / maxf(box.size.length(), 0.001)
	if ItemKinds.type(kind) == "ranged" and icon.vp.size.x > 2 * icon.vp.size.y:
		k *= 1.87 if ItemKinds.uses_slugs(kind) else 1.25
		icon.yaw = 1.06 if ItemKinds.uses_slugs(kind) else 1.22
	m.scale = Vector3.ONE * k
	m.position = -box.get_center() * k
	var shw: Dictionary = ItemKinds.show(kind, "inventory")   # the director's own framing (D-196)
	if str(shw.get("flat", "auto")) == "stand":   # a flat thing stood up, its top to the viewer
		var up := Basis(Vector3.RIGHT, PI * 0.5)
		m.transform = Transform3D(up.scaled(Vector3.ONE * k), -(up * box.get_center()) * k)
	m.transform = Transform3D(ItemKinds.show_basis(shw), Vector3.ZERO) * m.transform
	pivot.rotation = Vector3(0.0, icon.yaw, 0.0)


func _spin(icon: Dictionary, on: bool, dt: float) -> void:
	if on:
		icon.yaw += dt * 1.2
		(icon.pivot as Node3D).rotation = Vector3(0.0, icon.yaw, 0.0)


func _label(text: String, size: int, color: Color, at: Vector2, box: Vector2,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := UI.label(text, size, color, align)
	l.position = at
	l.size = box
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A panel inside the window: its own frosted glass and a thin neon edge.
func _panel(at: Vector2, size: Vector2) -> Control:
	var p := NeonPanel.new(NeonPanel.SMALL)
	p.position = at
	p.size = size
	return p


func _cell(at: Vector2, size: Vector2) -> Panel:
	var p := Panel.new()
	p.position = at
	p.size = size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _box(CELL, LINE_DIM, 2, 8))
	return p


static func _box(bg: Color, border: Color, w: int, r: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(w)
	s.set_corner_radius_all(r)
	s.corner_detail = 1   # straight cut corners (D-155)
	return s



## Rich text in the UI font (the reading markup's colours).
class PickupWindowText:
	static func make(size: int) -> RichTextLabel:
		var r := RichTextLabel.new()
		r.bbcode_enabled = true
		r.scroll_active = false
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var ps := UI.pixel_size(size)
		r.add_theme_font_override("normal_font", UI.FONT)
		r.add_theme_font_size_override("normal_font_size", ps)
		r.add_theme_color_override("default_color", TEXT)
		r.add_theme_constant_override("line_separation", ps / 3)
		return r


## A map of the rooms she has been in, placed as world.json places them, her
## room brighter, an arrow where she stands. The doors of those rooms are
## marked on their walls (D-308): open, locked for now, or sealed.
class _MapView extends Control:
	const DOOR_COLORS := {"open": Color(0.3, 0.55, 1.0), "locked": Color(1.0, 0.8, 0.2), "shut": Color(0.95, 0.25, 0.25)}
	var rooms := {}      # id -> PackedVector2Array of the floor in map space
	var doors: Array = []   # [map point a, map point b, state, changes floor]
	var legend := false     # the big map names the colours, and the floor
	var floor_name := ""    # the floor shown (world.json's level), "" for a place of one floor
	var her := Vector2.ZERO
	var her_dir := Vector2.DOWN
	var here := ""
	var _world := {}

	var levels: Array[String] = []
	const HERE := Color("58ffda")
	const PENDING := Color("ffc15a")
	var puzzles := {}
	var pending := {}
	var drops := {}
	const DROP_TINT := Color("ddaaff")
	var _drops := 0
	var exits: Array[String] = []

	func load_world(sim, selected = null) -> void:
		levels.clear()
		puzzles.clear()
		pending.clear()
		drops.clear()
		exits.clear()
		rooms.clear()
		doors.clear()
		var f := FileAccess.open("res://assets/rooms/world.json", FileAccess.READ)
		_world = (JSON.parse_string(f.get_as_text()) if f != null else {}).get("rooms", {})
		_drops = sim.drop_n
		set_her(sim)
		var seen: Array = sim.visits.keys()
		if not seen.has(sim.room_id):
			seen.append(sim.room_id)
		# One floor of one act at a time (D-311): the floors of a building, and the
		# acts' buildings, share map space, so the others would lie on top of it.
		var mine: Dictionary = _world.get(sim.room_id, {})
		for id in seen:
			var entry: Dictionary = _world.get(id, {})
			if entry.get("act") == mine.get("act"):
				var level := str(entry.get("level", ""))
				if not levels.has(level):
					levels.append(level)
		levels.sort()
		floor_name = selected if selected != null and levels.has(selected) else str(mine.get("level", ""))
		for id in seen:
			if not _world.has(id):
				continue
			var w: Dictionary = _world[id]
			if w.get("act", null) != mine.get("act", null) or str(w.get("level", "")) != floor_name:
				continue
			var room := RoomData.load_room(id)
			var poly := PackedVector2Array()
			for p in room.get("floor", []):
				poly.append(_to_map(id, Vector2(p[0], p[1])))
			rooms[id] = poly
			var spec := RoomData.spec(id)
			for goal in spec.get("map_goals", []):
				var key := str(goal).get_slice(":", 1)
				match str(goal).get_slice(":", 0):
					"flag":
						if not sim.vars.get(key, 0):
							puzzles[id] = true
					"item":
						if not sim.carries(key):
							puzzles[id] = true
					"door":
						for door in room.get("doors", []):
							if door.id == key and sim.door_state(id, door) == "locked":
								puzzles[id] = true
			if not sim.dropped.get(id, []).is_empty():
				drops[id] = true
			if puzzles.has(id) or _has_pickups(sim, id, room) or _has_unread(sim, id, room):
				pending[id] = true
			for d in room.get("doors", []):   # each door: a stretch of its wall, as wide as the doorway
				var dest: Dictionary = _world.get(d.get("to", ""), {})
				var changes: bool = dest.has("level") and dest.get("level") != w.get("level")
				var state: String = sim.door_state(id, d)
				var number := 0
				if legend and state != "shut" and not dest.is_empty() and not seen.has(d.to) and dest.get("act") == mine.get("act"):
					var label := room_label(d.to).get_slice(" (", 0)
					if changes:
						label += "  /  " + str(dest.level)
					if not exits.has(label):
						exits.append(label)
					number = exits.find(label) + 1
				_mark(id, room.floor, _middle(d.zone), _along(d.zone), state, changes, number)
			for pr in spec.get("props", []):   # a sealed way through is a prop (D-299)
				if str(pr.get("name", "")).begins_with("shut_"):
					_mark(id, room.floor, Vector2(pr.pos[0], pr.pos[2]), float(pr.size[0]), "shut")
		queue_redraw()

	static func _has_pickups(sim, id: String, room: Dictionary) -> bool:
		# An offer that empties its container is still available if declined.
		for event in room.get("events", []):
			var offered := false
			for action in event.get("do", []):
				if action.do == "offer":
					offered = true
				elif offered and action.do == "state" and action.get("state") == "empty" and action.has("mesh"):
					if sim.mesh_states.get(id + "/" + action.mesh, "") != "empty":
						return true
		if id == sim.room_id:
			return sim.items.any(func(it): return it.index < sim.DROP_INDEX)
		var taken: Array = sim.taken.get(id, [])
		for i in room.get("items", []).size():
			if not taken.has(i):
				return true
		return false

	static func _has_unread(sim, id: String, room: Dictionary) -> bool:
		for event in room.get("events", []):
			for action in event.get("do", []):
				if action.do != "read" or not action.get("note", true):
					continue
				var text := str(action.get("text", ""))
				var subject := str(action.get("subject", "")).strip_edges()
				if text != "" and not sim.notes.any(func(n): return n.room == id and n.text == text and n.get("subject", "") == subject):
					return true
		return false

	static func _middle(zone: Array) -> Vector2:
		var c := Vector2.ZERO
		for p in zone:
			c += Vector2(p[0], p[1])
		return c / maxf(zone.size(), 1)

	## The doorway's width: the zone's longer side.
	static func _along(zone: Array) -> float:
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for p in zone:
			lo = Vector2(minf(lo.x, p[0]), minf(lo.y, p[1]))
			hi = Vector2(maxf(hi.x, p[0]), maxf(hi.y, p[1]))
		return maxf(hi.x - lo.x, hi.y - lo.y)

	## A door at `at` (room space), `width` wide, on the nearest wall of the floor.
	func _mark(id: String, floor: Array, at: Vector2, width: float, state: String, changes := false, number := 0) -> void:
		var best := INF
		var a := Vector2.ZERO
		var b := Vector2.ZERO
		for i in floor.size():
			var p := Vector2(floor[i][0], floor[i][1])
			var q := Vector2(floor[(i + 1) % floor.size()][0], floor[(i + 1) % floor.size()][1])
			var on := Geometry2D.get_closest_point_to_segment(at, p, q)
			if on.distance_to(at) < best and p.distance_to(q) > 0.001:
				best = on.distance_to(at)
				var dir := (q - p).normalized()
				a = on - dir * width / 2.0
				b = on + dir * width / 2.0
		if best < INF:
			doors.append([_to_map(id, a), _to_map(id, b), state, changes, number])

	func room_label(id: String) -> String:
		var title := str(_world.get(id, {}).get("name", "")).strip_edges()
		if not title.is_empty():
			return tr(title)
		return (id.substr(3) if id.length() > 3 and id[2] == "_" else id).replace("_", " ").capitalize()

	# Find a clear patch inside the floor, including either arm of an L-shaped hall.
	# Try the centre first and keep text clear of the player and ladder icons.
	func _place(poly: PackedVector2Array, bounds: Rect2, extent: Vector2, blocked: Array) -> Rect2:
		if extent.x > bounds.size.x or extent.y > bounds.size.y:
			return Rect2()
		var best := Rect2()
		var score := INF
		const ORDER := [4, 3, 5, 2, 6, 1, 7, 0, 8]
		for i in ORDER:
			for j in ORDER:
				var offset := (Vector2(i, j) / 8.0 - Vector2(0.5, 0.5)) * (bounds.size - extent)
				if offset.length_squared() >= score:
					continue
				var box := Rect2(bounds.get_center() + offset - extent / 2, extent)
				var clear := true
				for obstacle in blocked:
					if box.intersects(obstacle):
						clear = false
						break
				if not clear:
					continue
				for pt in [box.position, box.end, Vector2(box.end.x, box.position.y), Vector2(box.position.x, box.end.y), box.get_center()]:
					if not Geometry2D.is_point_in_polygon(pt, poly):
						clear = false
						break
				if clear:
					score = offset.length_squared()
					best = box
					if score == 0:
						return best
		return best

	func _room_labels(k: float, off: Vector2) -> void:
		var font := ThemeDB.fallback_font
		var blocked := []
		if rooms.has(here):
			blocked.append(Rect2(her * k + off - Vector2(17, 17), Vector2(34, 34)))
		for dr in doors:
			if dr[4]:
				blocked.append(Rect2(_exit_pos(dr, k, off) - Vector2(14, 14), Vector2(28, 28)))
			if dr[3]:
				blocked.append(Rect2((dr[0] + dr[1]) * (k * .5) + off - Vector2(13, 13), Vector2(26, 26)))
		var index := 0
		for id in rooms:
			var poly := PackedVector2Array()
			for p in rooms[id]:
				poly.append(p * k + off)
			if poly.is_empty():
				continue
			var bounds := Rect2(poly[0], Vector2.ZERO)
			for p in poly:
				bounds = bounds.expand(p)
			if pending.has(id) or drops.has(id):
				var both := drops.has(id) and pending.has(id)
				var badge := _place(poly, bounds, Vector2(56 if both else 26, 28), blocked)
				# Reserve a side-by-side pair in small rooms with a numbered label.
				if not both and bounds.size.x < 90 and bounds.size.y < 90:
					var pair := _place(poly, bounds, Vector2(54, 28), blocked)
					if pair.has_area():
						badge.position = pair.position + Vector2(28, 1)
						badge.size = Vector2(26, 26)
				var point := badge.get_center() if badge.has_area() else bounds.position + Vector2(12, 12)
				if drops.has(id):
					if both and badge.has_area():
						point.x -= 15
					_drop_badge(point)
					if both:
						var other := point + (Vector2(30, 0) if badge.has_area() else Vector2(0, 27))
						_badge(other, "?", PENDING)
						blocked.append(Rect2(other - Vector2(14, 14), Vector2(28, 28)))
				else:
					_badge(point, "?", PENDING)
				blocked.append(Rect2(point - Vector2(14, 14), Vector2(28, 28)))
			var title := room_label(id)
			var tint := Color.WHITE if id == here else Color("daedf5")
			var placed := false
			var words := title.split(" ", false)
			for turn in 2:
				var available := (bounds.size.y if turn else bounds.size.x) - 14.0
				for ps in [22, 19, 16]:
					var lines := PackedStringArray()
					var line := ""
					for word in words:
						var candidate := word if line.is_empty() else line + " " + word
						if not line.is_empty() and font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, ps).x > available:
							lines.append(line)
							line = word
						else:
							line = candidate
					lines.append(line)
					if lines.size() > 4:
						continue
					var width := 0.0
					for row in lines:
						width = maxf(width, font.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, ps).x)
					var extent := Vector2(width + 8, (ps + 2) * lines.size() + 6)
					var box := _place(poly, bounds.grow(-3), extent if turn == 0 else Vector2(extent.y, extent.x), blocked)
					if not box.has_area():
						continue
					draw_set_transform(box.get_center(), -PI / 2 if turn else 0.0)
					var y: float = -extent.y / 2 + ps + 2
					for row in lines:
						draw_string(font, Vector2(-width / 2, y), row, HORIZONTAL_ALIGNMENT_CENTER, width, ps, tint)
						y += ps + 2
					draw_set_transform(Vector2.ZERO)
					placed = true
					break
				if placed:
					break
			if placed:
				continue
			# Narrow rooms use a numbered key in the margin.
			index += 1
			var pin := _place(poly, bounds, Vector2(22, 22), blocked)
			var marker := str(index)
			if not pin.has_area() and id == here:
				marker = "▶"
			else:
				var center := pin.get_center() if pin.has_area() else bounds.get_center()
				draw_circle(center, 11, Color("083350"))
				draw_string(font, center + Vector2(-12, 6), marker, HORIZONTAL_ALIGNMENT_CENTER, 24, 16, tint)
			draw_string(font, Vector2(14, 66 + 32 * index), marker + "   " + title, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, tint)

	func _exit_pos(dr: Array, k: float, off: Vector2) -> Vector2:
		return (dr[0] + dr[1]) * (k * .5) + off + (Vector2(26, 0) if dr[3] else Vector2.ZERO)

	func _badge(p: Vector2, text: String, tint: Color) -> void:
		draw_circle(p, 13, Color("051729"))
		draw_arc(p, 12, 0, TAU, 28, tint, 2, true)
		draw_string(ThemeDB.fallback_font, p + Vector2(-13, 6), text, HORIZONTAL_ALIGNMENT_CENTER, 26, 17, tint)

	func _drop_badge(p: Vector2) -> void:
		draw_circle(p, 14, Color("10192c"))
		draw_arc(p, 12, 0, TAU, 28, DROP_TINT, 2, true)
		draw_line(p + Vector2(0, -8), p + Vector2(0, 3), DROP_TINT, 2, true)
		draw_polyline(PackedVector2Array([p + Vector2(-5, -2), p + Vector2(0, 3), p + Vector2(5, -2)]), DROP_TINT, 2, true)
		draw_line(p + Vector2(-6, 6), p + Vector2(6, 6), DROP_TINT, 2, true)

	func _floor_icon(p: Vector2, color: Color) -> void:
		draw_circle(p, 12, Color("071828"))
		draw_arc(p, 11, 0, TAU, 28, color, 2, true)
		for x in [-4, 4]:
			draw_line(p + Vector2(x, -7), p + Vector2(x, 7), color, 2)
		for y in [-5, 0, 5]:
			draw_line(p + Vector2(-4, y), p + Vector2(4, y), color, 2)

	func set_her(sim) -> void:
		if _drops != sim.drop_n:
			_drops = sim.drop_n
			if rooms.has(sim.room_id):
				drops[sim.room_id] = true
				queue_redraw()
		var at := _to_map(sim.room_id, Vector2(sim.x, sim.z))
		var d := _to_map(sim.room_id, Vector2(sim.x + sim.fx, sim.z + sim.fz)) - at
		if at != her or d != her_dir or here != sim.room_id:
			her = at
			her_dir = d
			here = sim.room_id
			queue_redraw()

	func _to_map(id: String, p: Vector2) -> Vector2:
		var r: Dictionary = _world.get(id, {})
		var pos: Array = r.get("pos", [0, 0])
		var a := deg_to_rad(float(r.get("rot", 0)))
		return Vector2(pos[0] + p.x * cos(a) - p.y * sin(a), pos[1] + p.x * sin(a) + p.y * cos(a))

	func _draw() -> void:
		var grid := Color(0.2, 0.45, 0.56, 0.25)
		for i in range(0, int(size.x), 40):
			draw_line(Vector2(i, 0), Vector2(i, size.y), grid, 1.0)
		for j in range(0, int(size.y), 40):
			draw_line(Vector2(0, j), Vector2(size.x, j), grid, 1.0)
		if rooms.is_empty():
			return
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for id in rooms:
			for p in rooms[id]:
				lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
				hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
		var span := (hi - lo).max(Vector2(1, 1))
		# Keep both the floor label and the legend clear of edge doors.
		var k := minf((size.x - (660 if legend else 60)) / span.x, (size.y - (120 if legend else 60)) / span.y)
		var off := (size - span * k) / 2.0 - lo * k
		for id in rooms:
			var pts := PackedVector2Array()
			for p in rooms[id]:
				pts.append(p * k + off)
			var fill := Color(HERE, 0.34) if id == here else Color(0.36, 0.78, 0.92, 0.1)
			draw_colored_polygon(pts, fill)
			pts.append(pts[0])
			draw_polyline(pts, HERE if id == here else Color("609db4"), 5.0 if id == here else 2.0)
			if not legend and (pending.has(id) or drops.has(id)):
				var bounds := Rect2(pts[0], Vector2.ZERO)
				for p in pts:
					bounds = bounds.expand(p)
				var blocked := [Rect2(her * k + off - Vector2(13, 13), Vector2(26, 26))] if rooms.has(here) else []
				var box := _place(pts, bounds, Vector2(16, 16), blocked)
				if box.has_area():
					if drops.has(id):
						_drop_badge(box.get_center())
					if pending.has(id):
						var pt := box.get_center() + (Vector2(15, -8) if drops.has(id) else Vector2.ZERO)
						draw_circle(pt, 10, Color("051729"))
						draw_string(ThemeDB.fallback_font, pt + Vector2(-9, 6), "?", HORIZONTAL_ALIGNMENT_CENTER, 18, 17, PENDING)
		if legend:
			_room_labels(k, off)
		for dr in doors:
			draw_line(dr[0] * k + off, dr[1] * k + off, DOOR_COLORS[dr[2]], maxf(4.0, 0.35 * k))
		var has_levels := false
		for dr in doors:
			if dr[3]:
				has_levels = true
				_floor_icon((dr[0] + dr[1]) * (k * .5) + off, DOOR_COLORS[dr[2]])
		if legend:
			var white := Color("cef4ff")
			var font := ThemeDB.fallback_font
			if levels.size() > 1:
				draw_string(font, Vector2(14, 34), tr("INV_MAP_FLOORS"), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, white)
			if not exits.is_empty():
				var x := size.x - 308
				draw_string(font, Vector2(x, 83), tr("INV_MAP_EXITS"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, white)
				for i in exits.size():
					var p := Vector2(x + 13, 118 + i * 36)
					_badge(p, String.chr(65 + i), white)
					draw_string(font, p + Vector2(23, 6), exits[i], HORIZONTAL_ALIGNMENT_LEFT, 273, 18, white)
				for dr in doors:
					if dr[4]:
						_badge(_exit_pos(dr, k, off), String.chr(64 + dr[4]), DOOR_COLORS[dr[2]])
			if rooms.has(here):
				var key := Rect2(size.x - 524, size.y - 30, 23, 18)
				draw_rect(key, Color(HERE, 0.34))
				draw_rect(key, HERE, false, 2)
				draw_string(font, Vector2(size.x - 490, size.y - 14), tr("INV_MAP_HERE"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, white)
			_drop_badge(Vector2(size.x - 716, size.y - 21))
			draw_string(font, Vector2(size.x - 694, size.y - 14), tr("INV_MAP_DROP"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, white)
			_badge(Vector2(size.x - 308, size.y - 21), "?", PENDING)
			draw_string(font, Vector2(size.x - 285, size.y - 14), tr("INV_MAP_PUZZLE"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, white)
		if legend and floor_name != "":
			var ff := ThemeDB.fallback_font
			var fw := ff.get_string_size(floor_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
			draw_string(ff, Vector2(size.x - fw - 14, 34), floor_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(0.75, 0.88, 0.95))
		if legend:
			var font := ThemeDB.fallback_font
			var y := size.y - 14.0
			var x := 10.0
			for st in ["open", "locked", "shut"]:
				draw_line(Vector2(x, y - 7), Vector2(x + 26, y - 7), DOOR_COLORS[st], 6.0)
				var word := tr("INV_MAP_" + st.to_upper())
				draw_string(font, Vector2(x + 34, y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.75, 0.88, 0.95))
				x += 60.0 + font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			if has_levels:
				var tint := Color(0.75, 0.88, 0.95)
				_floor_icon(Vector2(x + 12, y - 7), tint)
				draw_string(font, Vector2(x + 34, y), tr("INV_MAP_LEVEL"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, tint)
		if not rooms.has(here):
			return
		var at := her * k + off
		var d := her_dir.normalized() if her_dir.length() > 0.001 else Vector2.DOWN
		var side := Vector2(-d.y, d.x)
		draw_colored_polygon(PackedVector2Array([at + d * 16, at - d * 10 + side * 10, at - d * 4, at - d * 10 - side * 10]), Color(0.5, 0.95, 1.0))
