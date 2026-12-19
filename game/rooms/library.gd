## The Library (D-152): everything the rooms place, defined once for the whole
## game in res://assets/library.json and edited in the design editor.
##   items       what she can pick up: {type, name, desc, model, ...}
##   meshes      3D models that stand in rooms: {name, desc, model, block, states}
##   enemies     enemy types: {base, hp, damage, getups, ground_hp, speed}
##   cinematics  pictures and videos shown by events: {kind, file, ...}
##   panels      puzzle screens opened by events: {type: "keypad", code}
##   programs    the neural training's combat programs (D-257), in menu order:
##               {name, room, spawn, enemies: [room enemy entries], items: [room item entries]}
##   particles   particle presets for the rooms' emitters (D-202): {sprite, blend, amount, ...}
##   events      events that hold in every room
## Names and descriptions are translation keys, or plain text written in the
## editor (tr() gives an unknown text back as it is).
extends RefCounted

const FILE := "res://assets/library.json"
const SECTIONS := ["items", "meshes", "enemies", "cinematics", "panels", "programs", "particles"]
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


static func program(id: String) -> Dictionary:
	return entry("programs", id)


## A cinematic's timeline in ticks (D-226): [pan, blur, down]. A scroll with a
## second picture (`then`) pans up, blurs out over `blur` seconds, changes
## picture, sharpens over as long again, then pans back down over `down`.
## Without one, blur and down are 0. Both the sim and the view read this.
const CINE_BLUR := 0.35
const CINE_DOWN := 1.5
static func cine_phases(def: Dictionary) -> Array:
	if def.get("kind", "") == "comic":
		return [comic_times(def)[-1], 0, 0]
	var pan := maxi(int(float(def.get("seconds", 5.0)) * 60.0), 1)
	if def.get("kind", "scroll") != "scroll" or str(def.get("then", "")) == "":
		return [pan, 0, 0]
	return [pan, maxi(int(float(def.get("blur", CINE_BLUR)) * 60.0), 1), maxi(int(float(def.get("down", CINE_DOWN)) * 60.0), 1)]


## A comic page (D-227): its panels come in one after another. Each slides
## in over COMIC_SLIDE seconds and plays for its seconds before the next comes;
## after the last, the whole page holds for `hold` seconds. Returns the tick
## each panel comes in, then the tick it ends.
const COMIC_SLIDE := 0.7
const COMIC_HOLD := 2.0
const COMIC_INKED := 2.3   # s a finished page stays before a new one: its last panel's ink (0.8 s) and a look at it (director)
const COMIC_FLIP := 0.5   # s the page before takes to fade out (D-229, director: a fade, not a page turn)
static func comic_times(def: Dictionary) -> Array:
	var out := []
	var t := 0
	var first := true
	for p in def.get("panels", []):
		if p.has("at"):   # at the video's own time (D-327): s from the start, the page before fading as it comes
			t = roundi(float(p.at) * 60.0)
			first = false
			out.append(t)
			t += roundi((float(p.get("seconds", 5.0)) + float(p.get("after", 0.0))) * 60.0)
			continue
		if p.get("page", false) and not first:   # the page before is seen inked, then fades out (D-229)
			t += roundi((COMIC_INKED + COMIC_FLIP) * 60.0)
		first = false
		out.append(t)
		t += roundi((COMIC_SLIDE + float(p.get("seconds", 5.0)) + float(p.get("after", 0.0))) * 60.0)   # (after: inked, before the next, D-249)
	out.append(t + roundi(float(def.get("hold", COMIC_HOLD)) * 60.0))
	return out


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
