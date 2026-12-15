## The Library (D-152): everything the rooms place, defined once for the whole
## game in res://assets/library.json and edited in the design editor.
##   items       what she can pick up: {type, name, desc, model, ...}
##   meshes      3D models that stand in rooms: {name, desc, model, block, states}
##   enemies     enemy types: {base, hp, damage, getups, ground_hp, speed}
##   cinematics  pictures and videos shown by events: {kind, file, ...}
##   panels      puzzle screens opened by events: {type: "keypad", code}
##   particles   particle presets for the rooms' emitters (D-202): {sprite, blend, amount, ...}
##   events      events that hold in every room
## Names and descriptions are translation keys, or plain text written in the
## editor (tr() gives an unknown text back as it is).
extends RefCounted

const FILE := "res://assets/library.json"
const SECTIONS := ["items", "meshes", "enemies", "cinematics", "panels", "particles"]
## Where each item type is carried (D-086): a gear slot, the belt, or nowhere
## ("": armor is worn, ammo joins her spare rounds, a document goes to NOTES).
const TYPE_SLOT := {"ranged": "handgun", "melee": "melee", "armor": "", "single_use": "belt", "key": "belt", "ammo": "", "document": ""}

static var _data := {}
## More entries, laid over the file's: for tests. {section: {id: {...}}}, and "events": [...].
static var extra := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		_data = d if typeof(d) == TYPE_DICTIONARY else {}
		for s in SECTIONS:
			if typeof(_data.get(s)) != TYPE_DICTIONARY:
				_data[s] = {}
		if typeof(_data.get("events")) != TYPE_ARRAY:
			_data["events"] = []
	return _data


## Reads the file again (the editor saved it while the game runs).
static func reload() -> void:
	_data = {}


static func entry(section: String, id: String) -> Dictionary:
	var e = extra.get(section, {}).get(id)
	if typeof(e) == TYPE_DICTIONARY:
		return e
	e = data()[section].get(id)
	return e if typeof(e) == TYPE_DICTIONARY else {}


static func ids(section: String) -> Array:
	var out: Array = data()[section].keys()
	for k in extra.get(section, {}):
		if not out.has(k):
			out.append(k)
	return out


static func item(id: String) -> Dictionary:
	return entry("items", id)


static func mesh(id: String) -> Dictionary:
	return entry("meshes", id)


static func enemy(id: String) -> Dictionary:
	return entry("enemies", id)


static func cinematic(id: String) -> Dictionary:
	return entry("cinematics", id)


static func panel(id: String) -> Dictionary:
	return entry("panels", id)


static func particles(id: String) -> Dictionary:
	return entry("particles", id)


## The events that hold in every room.
static func events() -> Array:
	return data()["events"] + extra.get("events", [])


## An item or a mesh type by id: whatever can be shown, named and described.
static func thing(id: String) -> Dictionary:
	var it := item(id)
	return it if not it.is_empty() else mesh(id)


## A model's path as the game loads it ("" for none).
static func model_path(def: Dictionary) -> String:
	var m := str(def.get("model", ""))
	if m == "":
		return ""
	return m if m.begins_with("res://") else "res://" + m


## A mesh type's states, in order; the first is how it starts. Every mesh has at least one.
static func states(mesh_id: String) -> Array:
	var st: Array = mesh(mesh_id).get("states", [])
	return st if not st.is_empty() else [{"id": "default"}]


static func state(mesh_id: String, state_id: String) -> Dictionary:
	for s in states(mesh_id):
		if s.get("id", "") == state_id:
			return s
	return {}
