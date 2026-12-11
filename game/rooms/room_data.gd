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


static func image(id: String, cam: String, depth: bool) -> String:
	return DIR % id + ("cam_%s_depth.png" % cam if depth else "cam_%s.png" % cam)
