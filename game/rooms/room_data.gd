## Rooms as scripts/tools/build_room.py wrote them (D-021): res://assets/rooms/<id>/room.json
## with a background and a depth image per camera beside it. Loaded once.
extends RefCounted

const DIR := "res://assets/rooms/%s/"

static var _cache := {}


static func load_room(id: String) -> Dictionary:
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
## The depth image always comes from the greybox build.
static func image(id: String, cam: String, depth: bool) -> String:
	if depth:
		return DIR % id + "cam_%s_depth.png" % cam
	var painted := DIR % id + "cam_%s_paint.png" % cam
	if ResourceLoader.exists(painted):
		return painted
	return DIR % id + "cam_%s.png" % cam


## The door sequence's paintings (D-053) for a room's n-th door (from 1):
## [door, frame, fit] (fit: the door's JSON, hinge and offset, D-055), or []
## when the director hasn't painted that door.
static func door_images(id: String, n: int) -> Array:
	var d := DIR % id + "%s_door_%d.png" % [id, n]
	var f := DIR % id + "%s_door_%d_frame.png" % [id, n]
	if not (ResourceLoader.exists(d) and ResourceLoader.exists(f)):
		return []
	var fit := {}
	var j := DIR % id + "%s_door_%d.json" % [id, n]
	if FileAccess.file_exists(j):
		fit = JSON.parse_string(FileAccess.get_file_as_string(j))
	return [d, f, fit]


## A camera's see-through glass (D-042): [mask, behind-depth] paths, or [] if
## the view shows none. The mask may be the director's (from the PSD's glass layer).
static func glass(id: String, cam: String) -> Array:
	var m := DIR % id + "cam_%s_glass.png" % cam
	var b := DIR % id + "cam_%s_behind.png" % cam
	if ResourceLoader.exists(m) and ResourceLoader.exists(b):
		return [m, b]
	return []
