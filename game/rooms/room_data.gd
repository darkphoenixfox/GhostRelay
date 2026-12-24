## Rooms as scripts/tools/build_room.py wrote them (D-021): res://assets/rooms/<id>/room.json
## with a background and a depth image per camera beside it. Loaded once.
extends RefCounted


## A pickup moved out of a room closes the gap in its old item indices.
## The destination appended it, so no existing destination index changes.
static func migrate_pickups(taken: Dictionary) -> void:
	var moves: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/rooms/pickup_moves_v2.json"))
	for entry in moves:
		var old: Array = taken.get(entry.from, [])
		var index := int(entry.index)
		if old.has(index):
			old.erase(index)
			if not taken.has(entry.to):
				taken[entry.to] = []
			taken[entry.to].append(int(entry.new_index))
		for i in old.size():
			if old[i] > index:
				old[i] -= 1

const DIR := "res://assets/rooms/%s/"

static var _cache := {}
## Rooms that stand in for the real ones (D-065): the tests use frozen copies,
## so the director editing a room in the editor can't break them.
static var fixtures := {}


static func invalidate(id: String) -> void:
	_cache.erase(id)
	_specs.erase(id)


static func load_room(id: String) -> Dictionary:
	if fixtures.has(id):
		return fixtures[id]
	if not _cache.has(id):
		var text := FileAccess.get_file_as_string(DIR % id + "room.json")
		var data = JSON.parse_string(text)
		if typeof(data) != TYPE_DICTIONARY:
			push_error("room %s: no room.json" % id)
			return {}
		_cache[id] = data
	return _cache[id]


## The background a camera shows: the director's painted version
## (cam_<cam>_paint.png) when there is one, else the greybox render (D-031).
## Compiled paintings carry their own depth, independent of greybox exports.
## `set` is a painting set an event switched the room to (D-152): its pictures
## are cam_<cam>_paint_<set>.png; a camera without one shows its usual painting.
static func image(id: String, cam: String, depth: bool, set := "") -> String:
	if depth:
		var compiled := DIR % id + "cam_%s_art_depth.png" % cam
		if painted(id, cam) and ResourceLoader.exists(compiled):
			return compiled
		return DIR % id + "cam_%s_depth.png" % cam
	if set != "" and ResourceLoader.exists(DIR % id + "cam_%s_paint_%s.png" % [cam, set]):
		return DIR % id + "cam_%s_paint_%s.png" % [cam, set]
	var painted := DIR % id + "cam_%s_paint.png" % cam
	if ResourceLoader.exists(painted):
		return painted
	return DIR % id + "cam_%s.png" % cam


## Every picture a room shows (D-148): its cameras' backgrounds, depth, glass
## and masks, and its doors. A camera's greybox render is left out when the
## director has painted over it. Loaded together as she comes in, so a camera
## cut or a door does not stop the game to load one.
static func room_images(id: String) -> Array:
	var out := []
	var names := ResourceLoader.list_directory(DIR % id)
	for n in names:
		if n.get_extension() != "png":
			continue
		var base := n.get_basename()
		if base.begins_with("cam_") and base.count("_") == 1 and names.has(base + "_paint.png"):
			continue
		out.append(DIR % id + n)
	return out


## The room the game opens on: the one with a spawn called "start" (D-065),
## set in the editor. "lz_hall" if none has one.
static func start_room() -> String:
	var dirs := DirAccess.get_directories_at("res://assets/rooms")
	dirs.sort()
	for id in dirs:
		if FileAccess.file_exists(DIR % id + "room.json") and load_room(id).get("spawns", {}).has("start"):
			return id
	return "lz_hall"


## How a new game starts (D-124), from the editor's world file: {"armored": bool}.
## Without the setting she starts with her armor.
static func start() -> Dictionary:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/rooms/world.json"))
	var s = data.get("start", {}) if typeof(data) == TYPE_DICTIONARY else {}
	return {"armored": bool(s.get("armored", true)) if typeof(s) == TYPE_DICTIONARY else true}


## Whether the director has painted this camera's background. Without a
## painting the room is drawn live as a greybox (D-065).
## The room's fake environment map (D-160, scripts/tools/room_env.py), or null.
static func env(id: String) -> Texture2D:
	var p := DIR % id + "env.png"
	return load(p) if ResourceLoader.exists(p) else null


static func painted(id: String, cam: String) -> bool:
	return ResourceLoader.exists(DIR % id + "cam_%s_paint.png" % cam)


## Whether a camera has a picture to show as its backdrop (D-307): its painting,
## or else the lit greybox render the editor or build_room.py exported, with
## its depth. Without one it is drawn live (D-065).
static func pictured(id: String, cam: String) -> bool:
	if painted(id, cam):
		return true
	return ResourceLoader.exists(DIR % id + "cam_%s.png" % cam) and ResourceLoader.exists(DIR % id + "cam_%s_depth.png" % cam)


static var _specs := {}


## The room's editor spec (spec.json): the greybox's colours (D-065). {} if missing.
static func spec(id: String) -> Dictionary:
	if not _specs.has(id):
		var data = JSON.parse_string(FileAccess.get_file_as_string(DIR % id + "spec.json"))
		_specs[id] = data if typeof(data) == TYPE_DICTIONARY else {}
	return _specs[id]


## The door sequence's paintings (D-053) for a room's n-th door (from 1):
## [door, frame, fit] (fit: the door's JSON, hinge and offset, D-055), or []
## when the director hasn't painted that door.
## D-075: door_<door id>.png and _frame.png, with the door's "look" from
## room.json ({type, offset, hinge}); else the D-053 names by the door's place
## in the list, with their <room>_door_<n>.json fit (a swinging door).
static func door_images(id: String, n: int, door: Dictionary = {}) -> Array:
	var look: Dictionary = door.get("look", {})
	if door.has("id"):
		var d2 := DIR % id + "door_%s.png" % door.id
		var f2 := DIR % id + "door_%s_frame.png" % door.id
		if ResourceLoader.exists(d2) and ResourceLoader.exists(f2):
			return [d2, f2, look]
	var d := DIR % id + "%s_door_%d.png" % [id, n]
	var f := DIR % id + "%s_door_%d_frame.png" % [id, n]
	if not (ResourceLoader.exists(d) and ResourceLoader.exists(f)):
		return []
	var fit := {}
	var j := DIR % id + "%s_door_%d.json" % [id, n]
	if FileAccess.file_exists(j):
		fit = JSON.parse_string(FileAccess.get_file_as_string(j))
	if not look.is_empty():
		fit = look   # set in the editor, painted before D-075
	return [d, f, fit]


## The door painting for the other side of `door` (D-082): in the room it
## leads to, the door that leads back here (the one nearest her arrival spawn,
## if several do), or "" when that side isn't painted.
## A filmed door (D-300): door_<id>.ogv when this side's look is "video", else "".
static func door_video(id: String, door: Dictionary) -> String:
	if str(door.get("look", {}).get("type", "")) != "video" or not door.has("id"):
		return ""
	var p := DIR % id + "door_%s.ogv" % door.id
	return p if ResourceLoader.exists(p) else ""


static func door_back(id: String, door: Dictionary) -> String:
	var to: String = door.get("to", "")
	if to == "" or not FileAccess.file_exists(DIR % to + "room.json"):
		return ""
	var there := load_room(to)
	var sp: Array = there.get("spawns", {}).get(door.get("spawn", ""), [0.0, 0.0])
	var best: Dictionary = {}
	var best_d := INF
	var n := 0
	var best_n := 0
	for d in there.get("doors", []):
		n += 1
		if d.get("to", "") != id:
			continue
		var cx := 0.0
		var cz := 0.0
		for p in d.zone:
			cx += p[0]
			cz += p[1]
		var dist := Vector2(cx / d.zone.size(), cz / d.zone.size()).distance_to(Vector2(sp[0], sp[1]))
		if dist < best_d:
			best_d = dist
			best = d
			best_n = n
	# Don't flash the other room's bolt as the obstructed leaf passes edge-on.
	if best.is_empty() or best.get("bolt", "") == "release":
		return ""
	var imgs := door_images(to, best_n, best)
	return imgs[0] if not imgs.is_empty() else ""


## A camera's see-through glass (D-042): [mask, behind-depth] paths, or [] if
## the view shows none. The mask may be the director's (from the PSD's glass layer).
static func glass(id: String, cam: String) -> Array:
	var m := DIR % id + "cam_%s_glass.png" % cam
	var b := DIR % id + "cam_%s_behind.png" % cam
	if ResourceLoader.exists(m) and ResourceLoader.exists(b):
		return [m, b]
	return []


## A camera's reflection mask (D-101), cam_<cam>_reflect.png: a greyscale
## picture the size of the painting, black where the picture is matt, lighter
## the more it reflects the characters. "" when the camera has none.
static func reflect(id: String, cam: String) -> String:
	var m := DIR % id + "cam_%s_reflect.png" % cam
	return m if ResourceLoader.exists(m) else ""


## A reflective surface's values when the room's spec doesn't set them (D-104);
## the editor's sliders show the same (REFLECT_FIELDS in editor/shared/schema.ts).
const REFLECT_DEFAULTS := {"strength": 0.5, "blur": 1.5, "rise": 5.0, "fade": 1.6, "grime": 1.6, "bend": 14.0, "tint": 0.4, "cover": 0.85}
const REFLECT_MAX := 4


## A camera's reflective surfaces (D-104), up to REFLECT_MAX: those of the
## room's spec ("reflect": [{id, strength, blur, ...}]; "floor" is always one)
## with a mask or explicit depthFloor coverage. The floor mask is cam_<cam>_reflect.png,
## any other's cam_<cam>_reflect_<id>.png. Each: {id, mask, a, b}, with a and b
## the values as backdrop.gdshader takes them.
static func reflect_layers(id: String, cam: String) -> Array:
	var surfaces: Array = spec(id).get("reflect", [])
	if not surfaces.any(func(s): return s.get("id", "") == "floor"):
		surfaces = [{"id": "floor"}] + surfaces
	var out: Array = []
	for s in surfaces:
		var sid := str(s.get("id", ""))
		var m := DIR % id + ("cam_%s_reflect.png" % cam if sid == "floor" else "cam_%s_reflect_%s.png" % [cam, sid])
		if not ResourceLoader.exists(m):
			if sid != "floor" or not s.get("depthFloor", false):
				continue
			m = ""   # Explicit floor plane, coverage from the camera depth.
		if out.size() >= REFLECT_MAX or float(s.get("strength", 0.5)) <= 0.0:
			continue
		var v := func(k: String) -> float: return float(s.get(k, REFLECT_DEFAULTS[k]))
		out.append({"id": sid, "mask": m,
			"a": Vector4(v.call("strength"), v.call("blur"), v.call("rise"), v.call("fade")),
			"b": Vector4(v.call("grime"), v.call("bend"), v.call("tint"), v.call("cover"))})
	return out


## Forgets a room's spec if its file changed since it was read, so the next
## spec() reads it again: the editor's reflection sliders show in a running
## game on Save (D-104). True when it changed.
static var _spec_times := {}
static func spec_changed(id: String) -> bool:
	var t := FileAccess.get_modified_time(DIR % id + "spec.json")
	var was: int = _spec_times.get(id, t)
	_spec_times[id] = t
	if t != was:
		_specs.erase(id)
	return t != was


## The director's own glass mask for a camera (D-100), cam_<cam>_glassmask.png:
## a greyscale picture the size of the painting, black where there is no glass,
## lighter the more see-through. "" when the camera has none.
static func glass_paint(id: String, cam: String) -> String:
	var m := DIR % id + "cam_%s_glassmask.png" % cam
	return m if ResourceLoader.exists(m) else ""
