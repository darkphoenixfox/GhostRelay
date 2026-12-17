## BugReport autoload (D-283): F7 reports an issue from inside the game.
## The key takes a screenshot of that frame at once, pauses everything (the
## tree and the sound), and opens a window over it: the screenshot to mark up
## with rectangles and arrows, a box to say what is wrong, and Send. A report is
## one zip in `reports/` next to the game (the project folder when it runs from
## source, the exe's folder in a build): the screenshot as it was, with the
## marks, the room's picture without the HUD, the session's log, and
## report.json with the text, the marks and the game's state (D-284, D-285).
## Desktop only: a browser build has nowhere next to the game to write.
extends Node

const UI = preload("res://core/ui/ui.gd")
const NeonPanel = preload("res://game/view/neon_panel.gd")

const KEY := KEY_F7
const LAYER := 120               # over everything, the fade-in (50) and the settings menu (30) too
const MARKS := [UI.RED, UI.YELLOW, UI.CYAN]
const TOAST_S := 3.0             # s the "saved" line stays after a send

var _shot: Image                 # the frame F7 caught
var _world_shot: Image           # the room's picture alone, without the HUD (rooms only)
var _game: Dictionary            # what the game was doing then (_context)
var _layer: CanvasLayer
var _canvas: Canvas
var _text: TextEdit
var _toast: Label
var _was_paused := false
var _was_mouse := Input.MOUSE_MODE_VISIBLE
var _audio_mode := Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		set_process_input(false)


func is_open() -> bool:
	return _layer != null


func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY and not is_open():
		get_viewport().set_input_as_handled()
		open()
	elif is_open() and k.keycode in [KEY_ENTER, KEY_KP_ENTER] and k.ctrl_pressed:
		get_viewport().set_input_as_handled()
		_send()


## Catches the last drawn frame and opens the report window over a paused game.
func open() -> void:
	_shot = get_viewport().get_texture().get_image()
	_shot.convert(Image.FORMAT_RGBA8)
	var game := get_node_or_null("/root/Main/Game")
	var vp = game.get("_vp") if game != null else null
	_world_shot = (vp as SubViewport).get_texture().get_image() if vp is SubViewport else null
	_was_paused = get_tree().paused
	_game = _context()
	get_tree().paused = true
	var audio := get_node_or_null("/root/Audio")
	if audio != null:   # the Audio autoload always runs (D-154); pausable, its players pause with the tree
		_audio_mode = audio.process_mode
		audio.process_mode = Node.PROCESS_MODE_PAUSABLE
	_was_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()
	_text.grab_focus()


func close() -> void:
	if not is_open():
		return
	_layer.queue_free()
	_layer = null
	_canvas = null
	_text = null
	_shot = null
	_world_shot = null
	_game = {}
	var audio := get_node_or_null("/root/Audio")
	if audio != null:
		audio.process_mode = _audio_mode
	Input.mouse_mode = _was_mouse
	get_tree().paused = _was_paused


# --- the window ---

func _build() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = LAYER
	add_child(_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(dim)
	var panel := NeonPanel.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.anchor_left = 0.04
	panel.anchor_right = 0.96
	panel.anchor_top = 0.04
	panel.anchor_bottom = 0.96
	panel.offset_left = 0
	panel.offset_right = 0
	panel.offset_top = 0
	panel.offset_bottom = 0
	_layer.add_child(panel)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 44)
	panel.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	margin.add_child(col)

	# The title and the tools.
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	col.add_child(bar)
	var title := UI.label(tr("BUG_TITLE"), 36, UI.CYAN, HORIZONTAL_ALIGNMENT_LEFT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	_canvas = Canvas.new()
	_canvas.shot = ImageTexture.create_from_image(_shot)
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_stretch_ratio = 4.0
	var tools := ButtonGroup.new()
	var rect := _button(tr("BUG_RECT"), tools)
	rect.button_pressed = true
	rect.pressed.connect(func(): _canvas.tool = "rect")
	bar.add_child(rect)
	var arrow := _button(tr("BUG_ARROW"), tools)
	arrow.pressed.connect(func(): _canvas.tool = "arrow")
	bar.add_child(arrow)
	var colours := ButtonGroup.new()
	for c in MARKS:
		var sw := _swatch(c, colours)
		sw.button_pressed = c == MARKS[0]
		sw.pressed.connect(func(): _canvas.colour = c)
		bar.add_child(sw)
	var undo := _button(tr("BUG_UNDO"))
	undo.pressed.connect(func(): _canvas.undo())
	bar.add_child(undo)
	var clear := _button(tr("BUG_CLEAR"))
	clear.pressed.connect(func(): _canvas.clear())
	bar.add_child(clear)

	col.add_child(_canvas)

	_text = TextEdit.new()
	_text.placeholder_text = tr("BUG_PLACEHOLDER")
	_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.custom_minimum_size = Vector2(0, 150)
	_text.add_theme_font_override("font", UI.FONT)
	_text.add_theme_font_size_override("font_size", 24)
	_text.add_theme_stylebox_override("normal", _box(Color(0.02, 0.05, 0.1, 0.85), UI.GREY))
	_text.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), UI.CYAN))
	col.add_child(_text)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 16)
	col.add_child(foot)
	var hint := UI.label(tr("BUG_HINT"), 18, UI.GREY, HORIZONTAL_ALIGNMENT_LEFT)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(hint)
	var cancel := _button(tr("BUG_CANCEL"))
	cancel.pressed.connect(close)
	foot.add_child(cancel)
	var send := _button(tr("BUG_SEND"))
	send.add_theme_color_override("font_color", UI.YELLOW)
	send.pressed.connect(_send)
	foot.add_child(send)


func _button(text: String, group: ButtonGroup = null) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", UI.FONT)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_stylebox_override("normal", _box(Color(0.02, 0.1, 0.16, 0.9), UI.GREY))
	b.add_theme_stylebox_override("hover", _box(Color(0.04, 0.18, 0.26, 0.95), UI.CYAN))
	b.add_theme_stylebox_override("pressed", _box(Color(0.06, 0.3, 0.4, 1.0), UI.CYAN))
	b.add_theme_stylebox_override("hover_pressed", _box(Color(0.06, 0.3, 0.4, 1.0), UI.CYAN))
	if group != null:
		b.toggle_mode = true
		b.button_group = group
	return b


func _swatch(c: Color, group: ButtonGroup) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = group
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(48, 48)
	b.add_theme_stylebox_override("normal", _box(c.darkened(0.35), Color(0, 0, 0, 0)))
	b.add_theme_stylebox_override("hover", _box(c.darkened(0.15), UI.WHITE))
	b.add_theme_stylebox_override("pressed", _box(c, UI.WHITE))
	b.add_theme_stylebox_override("hover_pressed", _box(c, UI.WHITE))
	return b


static func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(2)
	s.set_content_margin_all(10)
	s.content_margin_left = 18
	s.content_margin_right = 18
	return s


# --- saving ---

## The folder reports go in: `reports/` in the project when it runs from
## source, else beside the exe; user://reports if that can't be written.
static func folder() -> String:
	var base := ProjectSettings.globalize_path("res://") if OS.has_feature("editor") or not OS.has_feature("template") \
		else OS.get_executable_path().get_base_dir()
	var dir := base.path_join("reports")
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		dir = ProjectSettings.globalize_path("user://reports")
		DirAccess.make_dir_recursive_absolute(dir)
	if not FileAccess.file_exists(dir.path_join(".gdignore")):   # in the project, Godot must not import the pictures
		var f := FileAccess.open(dir.path_join(".gdignore"), FileAccess.WRITE)
		if f != null:
			f.close()
	return dir


func _send() -> void:
	if not is_open():
		return
	var stamp := Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_")
	var path := folder().path_join(stamp + ".zip")
	var n := 2
	while FileAccess.file_exists(path):   # two in the same second
		path = folder().path_join("%s_%d.zip" % [stamp, n])
		n += 1
	var files := {"screenshot.png": _shot.save_png_to_buffer()}
	if not _canvas.marks.is_empty():
		files["annotated.png"] = _canvas.burn(_shot).save_png_to_buffer()
	if _world_shot != null:
		files["world.png"] = _world_shot.save_png_to_buffer()
	var session_log := _log()
	if not session_log.is_empty():
		files["log.txt"] = session_log
	var report := {
		"description": _text.text.strip_edges(),
		"time": Time.get_datetime_string_from_system(false, true),
		"files": files.keys(),
		"marks": _canvas.marks.map(func(m): return {"kind": m.kind, "from": [roundi(m.a.x), roundi(m.a.y)],
			"to": [roundi(m.b.x), roundi(m.b.y)], "colour": m.colour.to_html(false)}),
		"game": _game,
	}
	files["report.json"] = JSON.stringify(report, "  ", false).to_utf8_buffer()
	var zip := ZIPPacker.new()
	if zip.open(path) != OK:
		push_error("BugReport: can't write %s" % path)
		close()
		_show_toast(tr("BUG_FAILED") % path)
		return
	for name in files:
		zip.start_file(name)
		zip.write_file(files[name])
		zip.close_file()
	zip.close()
	print("BugReport: saved to %s" % path)
	close()
	_show_toast(tr("BUG_SAVED") % path)


## This session's log (Godot's file log): the errors and warnings leading up to it.
static func _log() -> PackedByteArray:
	var path := str(ProjectSettings.get_setting("debug/file_logging/log_path", "user://logs/godot.log"))
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


# --- what the game was doing (read only: the sims are never touched, D-005) ---

## Everything worth knowing about the moment F7 was pressed, taken then.
func _context() -> Dictionary:
	var out := {
		"build": _build_info(),
		"settings": _pick(get_node_or_null("/root/Settings"), ["sfx", "music", "shine", "pick_wait", "tank"]),
		"render": _render_info(),
		"paused_before": _was_paused,
	}
	var game := get_node_or_null("/root/Main/Game")
	var sim = game.get("sim") if game != null else null
	if sim == null:
		out["mode"] = "title" if game == null else "loading"
	elif sim.get("room_id") != null:
		out["mode"] = "rooms"
		_room_info(out, game, sim)
	else:
		out["mode"] = "street"
		out["street"] = _pick(sim, ["tick", "phase", "phase_t", "score", "cam_x", "locked", "lock_index", "group_index", "god"])
		out["players"] = sim.players.map(func(p): return _pick(p, ["x", "y", "z", "hp", "hp_max", "state", "t", "facing", "stun"]))
		out["enemies"] = sim.enemies.map(func(e): return _pick(e, ["id", "kind", "active", "x", "y", "z", "hp", "hp_max", "state", "t", "facing", "stun"]))
	return out


func _build_info() -> Dictionary:
	var out := {
		"engine": Engine.get_version_info().string,
		"debug": OS.is_debug_build(),
		"os": "%s %s" % [OS.get_name(), OS.get_version()],
		"cpu": OS.get_processor_name(),
		"gpu": "%s (%s)" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()],
		"renderer": str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "")),
		"flags": OS.get_cmdline_user_args(),
	}
	var commit := _commit()
	if commit != "":
		out["commit"] = commit
	return out


func _render_info() -> Dictionary:
	var win := get_window()
	return {
		"window": [win.size.x, win.size.y],
		"screen": [DisplayServer.screen_get_size(win.current_screen).x, DisplayServer.screen_get_size(win.current_screen).y],
		"fullscreen": win.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN],
		"fps": Performance.get_monitor(Performance.TIME_FPS),
		"frame_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01),
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"objects": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"video_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"memory_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
	}


func _room_info(out: Dictionary, game: Node, sim) -> void:
	var cams: Array = sim.room.get("cameras", [])
	out["room"] = {
		"id": sim.room_id,
		"shown": str(game.get("_shown")),   # room:camera on screen
		"camera": cams[sim.cam] if sim.cam >= 0 and sim.cam < cams.size() else sim.cam,
		"forced_cam": sim.get("forced_cam"),
		"tick": sim.tick,
		"visits": sim.get("visits"),
		"music": sim.get("music"),
	}
	out["player"] = _pick(sim, ["x", "z", "fx", "fz", "hp", "armored", "god", "tank", "control", "moving", "running",
		"move_speed", "action", "action_t", "queued", "dodge", "dodge_t", "perfect", "focus_t", "hurt", "freeze",
		"dead_t", "danger_hits", "strafe", "aiming", "aim_at", "equipped", "gear", "belt", "ammo", "spare", "mags",
		"areas_in", "melee_target", "guard_index"])
	out["screen"] = _pick(sim, ["menu", "menu_tab", "panel", "pickup", "offer", "ask", "reading", "message",
		"cinematic", "programs", "program", "wave_n", "wave_t", "wave_menu", "door_t", "warp_t", "warp"])
	var px: float = sim.x
	var pz: float = sim.z
	out["enemies"] = sim.enemies.map(func(e):
		var d := _pick(e, ["index", "id", "kind", "base", "look", "x", "z", "fx", "fz", "hp", "max_hp", "dead",
			"intent", "hold", "aggro", "sees", "stun", "attack_t", "cool", "floor_t", "asleep", "ground_hp", "getups",
			"freeze", "beat_n", "flank"])
		d["dist"] = snappedf(Vector2(e.x - px, e.z - pz).length(), 0.01)
		return d)
	out["items"] = sim.items.map(func(i): return _pick(i, ["index", "kind", "id", "pos"]))
	out["meshes"] = sim.meshes.map(func(m):
		var d := _pick(m, ["index", "id", "type", "kind", "pos"])
		if sim.has_method("mesh_state"):
			d["state"] = sim.mesh_state(m)
		var moved = sim.mesh_at.get("%s/%s" % [sim.room_id, m.get("index", "")])
		if moved != null:
			d["moved_to"] = _plain(moved)
		return d)
	out["events"] = _pick(sim, ["vars", "fired", "timers", "door_locks", "mesh_states", "enemy_on", "killed", "taken",
		"queue", "later"])


## The fields of an object or dictionary that it has, as plain JSON values.
static func _pick(from, keys: Array) -> Dictionary:
	var out := {}
	if from == null:
		return out
	for k in keys:
		var v = from.get(k) if from is Object else (from as Dictionary).get(k)
		if v != null:
			out[k] = _plain(v)
	return out


static func _plain(v):
	match typeof(v):
		TYPE_FLOAT:
			return snappedf(v, 0.001)
		TYPE_VECTOR2, TYPE_VECTOR2I:
			return [_plain(float(v.x)), _plain(float(v.y))]
		TYPE_VECTOR3, TYPE_VECTOR3I:
			return [_plain(float(v.x)), _plain(float(v.y)), _plain(float(v.z))]
		TYPE_COLOR:
			return v.to_html()
		TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_INT32_ARRAY:
			return Array(v).map(func(x): return _plain(x))
		TYPE_DICTIONARY:
			var d := {}
			for k in v:
				d[str(k)] = _plain(v[k])
			return d
		TYPE_OBJECT:
			return str(v)
	return v


## The checked-out commit when the game runs from source ("" in a build).
static func _commit() -> String:
	if OS.has_feature("template"):
		return ""
	var git := ProjectSettings.globalize_path("res://").path_join(".git")
	var head := FileAccess.get_file_as_string(git.path_join("HEAD")).strip_edges()
	if head.begins_with("ref: "):
		var ref := head.substr(5)
		var sha := FileAccess.get_file_as_string(git.path_join(ref)).strip_edges()
		return "%s (%s)" % [sha.substr(0, 10), ref.get_file()] if sha != "" else ref.get_file()
	return head.substr(0, 10)


func _show_toast(text: String) -> void:
	if _toast != null:
		_toast.get_parent().queue_free()
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	add_child(layer)
	_toast = UI.label(text, 18, UI.CYAN, HORIZONTAL_ALIGNMENT_LEFT)
	_toast.position = Vector2(24, 1080 - 60)
	layer.add_child(_toast)
	var t := create_tween()
	t.tween_interval(TOAST_S)
	t.tween_property(_toast, "modulate:a", 0.0, 0.5)
	t.tween_callback(func():
		layer.queue_free()
		_toast = null)


## The screenshot, fitted to its box, and the marks drawn on it. Marks are kept
## in the screenshot's pixels, so they are the same in the window and the file.
class Canvas extends Control:
	const HEAD := 0.035           # an arrow's head, as a share of the picture's height
	const LINE := 0.004           # a mark's line, as a share of the picture's height

	var shot: Texture2D
	var tool := "rect"
	var colour: Color = UI.RED
	var marks: Array = []         # {kind, a, b, colour}, a and b in screenshot pixels
	var _drag = null              # the mark being drawn

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_CROSS
		clip_contents = true

	func undo() -> void:
		if not marks.is_empty():
			marks.pop_back()
			queue_redraw()

	func clear() -> void:
		marks.clear()
		queue_redraw()

	## Where the picture sits in the box (kept in shape, centred).
	func _fit() -> Rect2:
		var s := shot.get_size()
		var k := minf(size.x / s.x, size.y / s.y)
		var at := (size - s * k) / 2.0
		return Rect2(at, s * k)

	func _to_shot(p: Vector2) -> Vector2:
		var r := _fit()
		return ((p - r.position) / r.size * shot.get_size()).clamp(Vector2.ZERO, shot.get_size())

	func _gui_input(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var p := _to_shot(mb.position)
				_drag = {"kind": tool, "a": p, "b": p, "colour": colour}
			elif _drag != null:
				if _drag.a.distance_to(_drag.b) > shot.get_size().y * 0.01:
					marks.append(_drag)
				_drag = null
			queue_redraw()
			accept_event()
		elif mb != null and mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			undo()
			accept_event()
		elif event is InputEventMouseMotion and _drag != null:
			_drag.b = _to_shot(event.position)
			queue_redraw()
			accept_event()

	func _draw() -> void:
		var r := _fit()
		draw_texture_rect(shot, r, false)
		draw_rect(r, UI.GREY, false, 2.0)
		var k := r.size.y / shot.get_size().y
		var all := marks.duplicate()
		if _drag != null:
			all.append(_drag)
		for m in all:
			for seg in Canvas.segments(m, shot.get_size()):
				draw_line(r.position + seg[0] * k, r.position + seg[1] * k, m.colour, maxf(2.0, Canvas.width(shot.get_size()) * k), true)

	## A mark as line segments in screenshot pixels: a rectangle's four sides,
	## or an arrow's shaft and the two strokes of its head.
	static func segments(m: Dictionary, s: Vector2) -> Array:
		var a: Vector2 = m.a
		var b: Vector2 = m.b
		if m.kind == "rect":
			var c := Vector2(b.x, a.y)
			var d := Vector2(a.x, b.y)
			return [[a, c], [c, b], [b, d], [d, a]]
		var back := (a - b).normalized() * s.y * HEAD
		return [[a, b], [b, b + back.rotated(0.45)], [b, b + back.rotated(-0.45)]]

	static func width(s: Vector2) -> float:
		return maxf(3.0, s.y * LINE)

	## The screenshot with the marks drawn into it, for the file.
	func burn(img: Image) -> Image:
		var out := img.duplicate() as Image
		var s := Vector2(out.get_size())
		var w := roundi(Canvas.width(s))
		for m in marks:
			for seg in Canvas.segments(m, s):
				var a: Vector2 = seg[0]
				var b: Vector2 = seg[1]
				var steps := maxi(1, ceili(a.distance_to(b)))
				for i in steps + 1:
					var p := a.lerp(b, float(i) / steps)
					out.fill_rect(Rect2i(roundi(p.x) - w / 2, roundi(p.y) - w / 2, w, w), m.colour)
		return out
