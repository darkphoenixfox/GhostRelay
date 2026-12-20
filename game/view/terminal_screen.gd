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
var _pages_controls: Control
var _settings_summary: Label
var _tabs: Array[Label] = []
var _pages: Array[Control] = []
var _header: Label
# inventory
var _gear_cells: Array[Control] = []
var _gear_icons: Array = []
var _gear_names: Array[Label] = []
var _gear_tags: Array[Label] = []
var _gear_ammo: Array[Label] = []   # a gun's rounds: in it | spare (D-175)
var _belt_box: Control
var _belt_label: Label
var _belt_page: Label
var _belt_cells: Array = []    # [{box, icon, name, count}]
var _gear_quick: Array = []    # per gear slot: its D-pad badge (D-346)
var _quick_hint: Control
var _equip_icon: Dictionary
var _equip_name: Label
var _equip_desc: Label
var _desc: RichTextLabel
var _say_t := 0.0
var _shown := ""               # the inventory last laid out, to redo only on change
# status
var _ecg: Line2D
var _status: Label            # STATUS: FINE / CAUTION / DANGER, from her life points (D-109)
var _pulse: Label
var _ecg_t := 0.0
var _portrait_vp: SubViewport
var _portrait_actor: Node3D
var _portrait_cam: Camera3D
var _head := Vector3.ZERO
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
	_build_status()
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
	_build_inventory(inv_page)
	_build_settings(settings_page)
	visible = false


# --- building ----------------------------------------------------------------

## Her portrait is built once in the tree: her moves only bind there. The
## camera follows her head bone (her idle is a crouched guard).
func _ready() -> void:
	_portrait_actor = ActorView.new()
	_portrait_vp.add_child(_portrait_actor)
	_portrait_actor.setup("kunoichi")
	_portrait_actor.rotation.y = deg_to_rad(20)
	_portrait_cam = Camera3D.new()
	_portrait_cam.fov = 26.0
	_portrait_vp.add_child(_portrait_cam)


func _aim_portrait(dt: float) -> void:
	_portrait_actor.show_armor(_sim.armored)   # the body she has (D-121)
	var head: Vector3 = _portrait_actor.head_position() + Vector3(0, 0.06, 0)
	_head = head if _head == Vector3.ZERO else _head.lerp(head, minf(1.0, dt * 6.0))
	_portrait_cam.look_at_from_position(_head + Vector3(0.12, 0.02, 1.0), _head)


func _build_chrome() -> void:
	# The window: neon-framed frosted glass over the room (D-093, the director's concept).
	var outer := NeonPanel.new()
	outer.position = Vector2(28, 28)
	outer.size = Vector2(W - 56, H - 56)
	_frame.add_child(outer)
	_header = _label("", 24, TEXT, Vector2(76, 88), Vector2(700, 40), HORIZONTAL_ALIGNMENT_LEFT)
	_frame.add_child(_header)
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
	# What the buttons do: a panel of its own under her status, in the window's style.
	var controls := _panel(Vector2(400, 452), Vector2(386, 82))
	_pages_controls = controls
	_frame.add_child(controls)
	var hints := ButtonHints.new()
	hints.setup([[["interact"], tr("INV_HINT_USE")], [["attack"], tr("INV_HINT_EXAMINE")],
		[["special"], tr("INV_HINT_DROP")], [["cancel"], tr("INV_HINT_EXIT")]], 2)
	hints.position = Vector2(26, 7)
	controls.add_child(hints)


func _settings_click(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		settings_requested.emit()


func _build_settings(page: Control) -> void:
	var box := _panel(Vector2(843, 182), Vector2(997, 820))
	page.add_child(box)
	box.add_child(_label(tr("SET_TITLE"), 36, TEXT, Vector2(60, 70), Vector2(877, 60)))
	_settings_summary = _label("", 28, TEXT, Vector2(60, 226), Vector2(877, 310))
	_settings_summary.add_theme_constant_override("line_spacing", 24)
	box.add_child(_settings_summary)
	var hint := ButtonHints.new()
	hint.setup([[["interact"], tr("SET_HINT_SELECT")]], 1, 26)
	hint.position = Vector2(415, 650)
	box.add_child(hint)


func _build_status() -> void:
	# The portrait: her own model, live, in a ring.
	_portrait_vp = SubViewport.new()
	_portrait_vp.size = Vector2i(360, 360)
	_portrait_vp.own_world_3d = true
	_portrait_vp.transparent_bg = true
	_portrait_vp.msaa_3d = Viewport.MSAA_4X
	_frame.add_child(_portrait_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.45, 0.55)
	var we := WorldEnvironment.new()
	we.environment = env
	_portrait_vp.add_child(we)
	for l in [[Vector3(-25, 30, 0), 1.3, Color(1, 0.95, 0.9)], [Vector3(-10, 200, 0), 1.6, LINE]]:
		var dl := DirectionalLight3D.new()
		dl.rotation_degrees = l[0]
		dl.light_energy = l[1]
		dl.light_color = l[2]
		_portrait_vp.add_child(dl)
	var ring := Panel.new()
	ring.position = Vector2(96, 186)
	ring.size = Vector2(300, 300)
	ring.add_theme_stylebox_override("panel", _box(Color(0.04, 0.12, 0.18, 0.9), LINE, 4, 150))
	_frame.add_child(ring)
	var face := TextureRect.new()
	face.texture = _portrait_vp.get_texture()
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE   # before the size, or the texture's own size wins
	face.position = Vector2(100, 190)
	face.size = Vector2(292, 292)
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tc.a *= step(length(UV - vec2(0.5)), 0.5);\n\tCOLOR = c;\n}\n"
	mat.shader = sh
	face.material = mat
	_frame.add_child(face)
	var panel := _panel(Vector2(400, 222), Vector2(386, 222))
	_frame.add_child(panel)
	_status = _label("", 24, LINE, Vector2(42, 20), Vector2(330, 36), HORIZONTAL_ALIGNMENT_LEFT)
	panel.add_child(_status)
	var graph := ColorRect.new()
	graph.color = Color(0.02, 0.08, 0.12, 0.9)
	graph.position = Vector2(42, 62)
	graph.size = Vector2(318, 104)
	graph.clip_contents = true
	panel.add_child(graph)
	_ecg = Line2D.new()
	_ecg.width = 3.0
	_ecg.default_color = LINE
	graph.add_child(_ecg)
	_pulse = _label("", 12, TEXT, Vector2(42, 176), Vector2(330, 28), HORIZONTAL_ALIGNMENT_LEFT)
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
	var eq := _panel(Vector2(843, 182), Vector2(997, 190))
	page.add_child(eq)
	eq.add_child(_label(tr("INV_EQUIPPED_WEAPON"), 24, TEXT, Vector2(20, 10), Vector2(400, 36), HORIZONTAL_ALIGNMENT_LEFT))
	_equip_icon = _icon(Vector2(20, 0), Vector2(420, 190), eq)   # the panel, top to bottom (D-181)
	_equip_name = _label("", 24, TEXT, Vector2(450, 50), Vector2(530, 40), HORIZONTAL_ALIGNMENT_LEFT)
	eq.add_child(_equip_name)
	_equip_desc = _label("", 24, Color(0.7, 0.8, 0.86), Vector2(450, 96), Vector2(530, 80), HORIZONTAL_ALIGNMENT_LEFT)
	_equip_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	eq.add_child(_equip_desc)
	var slots := _panel(Vector2(843, 392), Vector2(997, 508))
	page.add_child(slots)
	const RoomSim = preload("res://game/rooms/room_sim.gd")
	const labels := {"handgun": "INV_SLOT_HANDGUN", "shotgun": "INV_SLOT_SHOTGUN", "melee": "INV_SLOT_MELEE"}
	for i in RoomSim.GEAR_SLOTS.size():
		var x := 26 + i * 322
		slots.add_child(_label(tr(labels[RoomSim.GEAR_SLOTS[i]]), 24, TEXT, Vector2(x, 14), Vector2(300, 36), HORIZONTAL_ALIGNMENT_LEFT))
		var cell := _cell(Vector2(x, 54), Vector2(300, 190))
		slots.add_child(cell)
		_gear_cells.append(cell)
		_gear_icons.append(_icon(Vector2.ZERO, Vector2(300, 190), cell))   # the whole card (D-181)
		var nm := _label("", 12, TEXT, Vector2(14, 10), Vector2(272, 26), HORIZONTAL_ALIGNMENT_LEFT)
		cell.add_child(nm)
		_gear_names.append(nm)
		var tag := _label("", 12, LINE, Vector2(14, 156), Vector2(272, 26), HORIZONTAL_ALIGNMENT_RIGHT)
		cell.add_child(tag)
		_gear_tags.append(tag)
		var rounds := _label("", 24, UI.WHITE, Vector2(14, 146), Vector2(160, 36), HORIZONTAL_ALIGNMENT_LEFT)
		cell.add_child(rounds)
		_gear_ammo.append(rounds)
		var qb := ButtonHints.new()
		qb.position = Vector2(300 - 44, 8)
		cell.add_child(qb)
		_gear_quick.append(qb)
	_belt_label = _label("", 24, TEXT, Vector2(26, 262), Vector2(600, 36), HORIZONTAL_ALIGNMENT_LEFT)
	slots.add_child(_belt_label)
	_belt_page = _label("", 23, LINE, Vector2(554, 262), Vector2(170, 36))
	slots.add_child(_belt_page)
	# The D-pad's shortcuts (D-346): how to set one, at the right of the belt's heading.
	_quick_hint = ButtonHints.new()
	_quick_hint.setup([[["quick"], tr("INV_HINT_QUICK")]], 1, 24)
	_quick_hint.position = Vector2(740, 262)
	slots.add_child(_quick_hint)
	_belt_box = Control.new()
	_belt_box.position = Vector2(26, 304)
	_belt_box.size = Vector2(945, 184)
	slots.add_child(_belt_box)
	var desc := _panel(Vector2(843, 916), Vector2(997, 88))
	page.add_child(desc)
	_desc = PickupWindowText.make(24)
	_desc.position = Vector2(24, 8)
	_desc.size = Vector2(950, 72)
	desc.add_child(_desc)
	var mini := _panel(Vector2(78, 540), Vector2(708, 464))
	page.add_child(mini)
	_minimap_title = _label("", 24, TEXT, Vector2(24, 12), Vector2(660, 36), HORIZONTAL_ALIGNMENT_LEFT)
	mini.add_child(_minimap_title)
	_minimap = _MapView.new()
	_minimap.position = Vector2(24, 56)
	_minimap.size = Vector2(660, 390)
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
	visible = false


## A word from the sim (menu_say): in the description bar for a while.
func say(text: String) -> void:
	_desc.text = text
	_say_t = SAY_TIME


func _process(dt: float) -> void:
	if not visible or _sim == null:
		_portrait_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_portrait_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var vs := get_viewport().get_visible_rect().size
	var k := minf(vs.x / W, vs.y / H)
	_frame.scale = Vector2(k, k)
	_frame.position = (vs - Vector2(W, H) * k) / 2.0
	var here := _room_name().to_upper()   # its name from world.json, not its id (D-316)
	_header.text = tr("INV_HEADER") % here
	_minimap_title.text = tr("INV_MINIMAP") % here
	_pages_controls.visible = _sim.menu_tab == 2
	for i in _tabs.size():
		UI.set_color(_tabs[i], UI.WHITE if i == _sim.menu_tab else Color(0.7, 0.82, 0.88))
		_tabs[i].add_theme_stylebox_override("normal", _box(CELL_ON if i == _sim.menu_tab else CELL, LINE if i == _sim.menu_tab else LINE_DIM, 2, 10))
	for i in _pages.size():
		_pages[i].visible = i == _sim.menu_tab
	# Her condition (D-109): the word, its colour and the pulse follow her life points.
	var how: String = _sim.status()
	var tint: Color = STATUS_COLORS[how]
	_status.text = tr("INV_STATUS") % tr("INV_STATUS_" + how)
	UI.set_color(_status, tint)
	_pulse.text = tr("INV_PULSE") % [_sim.pulse(), tr("INV_VITALS_" + how)]
	_ecg.default_color = tint
	_ecg_t += dt * _sim.pulse() / 72.0
	_aim_portrait(dt)
	_draw_ecg()
	_minimap.set_her(_sim)
	_bigmap.set_her(_sim)
	match _sim.menu_tab:
		1:
			_show_notes()
		2:
			_show_inventory(dt)
		3:
			var pixels := Settings.render_size()
			_settings_summary.text = "%s   %d × %d\n%s   %d%%\n%s   %d%%\n%s   %s" % [
				tr("SET_RESOLUTION"), pixels.x, pixels.y,
				tr("SET_SFX"), roundi(100.0 * Settings.sfx / Settings.STEPS),
				tr("SET_MUSIC"), roundi(100.0 * Settings.music / Settings.STEPS),
				tr("SET_PICK_WAIT"), tr("SET_ON" if Settings.pick_wait else "SET_OFF")]


func _show_inventory(dt: float) -> void:
	var key := str([_sim.belt, _sim.gear, _sim.equipped, _sim.ammo, _sim.spare, _sim.tube, _sim.slugs, _sim.quick])
	if key != _shown:
		_shown = key
		_lay_out()
	var n_gear: int = _sim.GEAR_SLOTS.size()
	for i in n_gear:
		_gear_cells[i].add_theme_stylebox_override("panel", _box(CELL_ON if _sim.menu_at == i else CELL, LINE if _sim.menu_at == i else LINE_DIM, 3 if _sim.menu_at == i else 2, 8))
		_spin(_gear_icons[i], _sim.menu_at == i, dt)
	var page: int = _belt_cells[clampi(_sim.menu_at - n_gear, 0, _belt_cells.size() - 1)].page
	var pages: int = _belt_cells.back().page + 1
	_belt_page.text = tr("INV_BELT_PAGE") % [page + 1, pages] if pages > 1 else ""
	for j in _belt_cells.size():
		_belt_cells[j].box.visible = _belt_cells[j].page == page
		if not _belt_cells[j].box.visible:
			continue
		var on: bool = _sim.menu_at == n_gear + j
		_belt_cells[j].box.add_theme_stylebox_override("panel", _box(CELL_ON if on else CELL, LINE if on else LINE_DIM, 3 if on else 2, 8))
		_spin(_belt_cells[j].icon, on, dt)
	_spin(_equip_icon, true, dt * 0.5)
	if _say_t > 0.0:
		_say_t -= dt
		return
	var kind: String = _sim.menu_kind()
	if kind == "":
		_desc.text = tr("INV_EMPTY")
	else:
		var d := ItemKinds.desc_key(kind)
		_desc.text = "%s — %s" % [tr(ItemKinds.name_key(kind)).to_upper(), ButtonHints.fill(tr(d)) if d != "" else ""]


func _lay_out() -> void:
	var n_gear: int = _sim.GEAR_SLOTS.size()
	for i in n_gear:
		var slot: String = _sim.GEAR_SLOTS[i]
		var kind: String = _sim.gear[slot]
		_gear_names[i].text = tr(ItemKinds.name_key(kind)).to_upper() if kind != "" else tr("INV_EMPTY")
		UI.set_color(_gear_names[i], TEXT if kind != "" else LINE_DIM)
		_gear_tags[i].text = tr("INV_IN_HAND") if _sim.equipped == slot and kind != "" else ""
		_gear_ammo[i].text = "%d | %d" % [_sim.loaded(slot), _sim.reserve(slot)] if kind != "" and ItemKinds.type(kind) == "ranged" else ""   # as the weapon panel shows it
		_set_model(_gear_icons[i], kind)
		_quick_badge(_gear_quick[i], kind)
	var held: String = _sim.gear.get(_sim.equipped, "") if _sim.equipped != "" else ""
	_set_model(_equip_icon, held)
	_equip_name.text = tr("INV_EQUIPPED_NAME") % tr(ItemKinds.name_key(held)).to_upper() if held != "" else tr("INV_EQUIPPED_NONE")
	_equip_desc.text = ButtonHints.fill(tr(ItemKinds.desc_key(held))) if held != "" and ItemKinds.desc_key(held) != "" else tr("INV_EQUIPPED_NONE_DESC") if held == "" else ""
	for c in _belt_box.get_children():
		c.queue_free()
	_belt_cells.clear()
	_belt_label.text = tr("INV_BELT") % _sim.belt_used()
	var keys := 0
	var page := 0
	var used := 0
	var unit: float = (945.0 + 14.0) / _sim.BELT_UNITS - 14.0
	var x := 0.0
	for c in _sim.belt_cells():
		if used + c.units > _sim.BELT_UNITS:
			page += 1
			x = 0.0
			used = 0
		used += c.units
		var w: float = unit * c.units + 14.0 * (c.units - 1)
		var box := _cell(Vector2(x, 0), Vector2(w, 184))
		_belt_box.add_child(box)
		var kind: String = _sim.belt[c.stack].kind if c.stack >= 0 else ""
		var icon := _icon(Vector2.ZERO, Vector2(w, 184), box)
		_set_model(icon, kind)
		var name := _label(tr(ItemKinds.name_key(kind)).to_upper() if kind != "" else tr("INV_EMPTY"), 12, TEXT if kind != "" else LINE_DIM, Vector2(6, 148), Vector2(w - 12, 28))
		name.clip_text = true
		box.add_child(name)
		var count := _label("x%d" % _sim.belt[c.stack].count if c.stack >= 0 and _sim.belt[c.stack].count > 1 else "", 24, UI.WHITE, Vector2(w - 90, 104), Vector2(80, 36), HORIZONTAL_ALIGNMENT_RIGHT)
		box.add_child(count)
		var qb := ButtonHints.new()
		qb.position = Vector2(w - 44, 8)
		box.add_child(qb)
		_quick_badge(qb, kind)
		if kind != "" and ItemKinds.type(kind) == "key":
			keys += 1
			name.add_theme_color_override("font_color", LINE)
		_belt_cells.append({"box": box, "icon": icon, "page": page})
		x += w + 14.0
	if keys > 0:
		_belt_label.text += "     " + tr("INV_KEY_STACKS") % keys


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
			var title := tr(ItemKinds.name_key(n.get("title", ""))).replace("_", " ").to_upper()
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
	var puzzles := {}
	var exits: Array[String] = []

	func load_world(sim, selected = null) -> void:
		levels.clear()
		puzzles.clear()
		exits.clear()
		rooms.clear()
		doors.clear()
		var f := FileAccess.open("res://assets/rooms/world.json", FileAccess.READ)
		_world = (JSON.parse_string(f.get_as_text()) if f != null else {}).get("rooms", {})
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
			if puzzles.has(id):
				var badge := _place(poly, bounds, Vector2(24, 24), blocked)
				var point := badge.get_center() if badge.has_area() else bounds.position + Vector2(12, 12)
				_badge(point, "!", Color("ffb64f"))
				blocked.append(Rect2(point - Vector2(14, 14), Vector2(28, 28)))
			var title := room_label(id)
			var tint := Color("96faff") if id == here else Color("daedf5")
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

	func _floor_icon(p: Vector2, color: Color) -> void:
		draw_circle(p, 12, Color("071828"))
		draw_arc(p, 11, 0, TAU, 28, color, 2, true)
		for x in [-4, 4]:
			draw_line(p + Vector2(x, -7), p + Vector2(x, 7), color, 2)
		for y in [-5, 0, 5]:
			draw_line(p + Vector2(-4, y), p + Vector2(4, y), color, 2)

	func set_her(sim) -> void:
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
			var fill := Color(0.36, 0.78, 0.92, 0.28 if id == here else 0.1)
			draw_colored_polygon(pts, fill)
			pts.append(pts[0])
			draw_polyline(pts, Color(0.36, 0.78, 0.92), 3.0 if id == here else 2.0)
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
			_badge(Vector2(size.x - 265, size.y - 21), "!", Color("ffb64f"))
			draw_string(font, Vector2(size.x - 242, size.y - 14), tr("INV_MAP_PUZZLE"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, white)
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
