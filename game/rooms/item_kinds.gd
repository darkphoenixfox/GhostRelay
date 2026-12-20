## What the game asks about an item or a mesh type by its id. The answers come
## from the Library (D-152, res://assets/library.json), set in the editor;
## nothing about a kind is written here.
## Where she carries an item (D-086) follows its type: the belt (5 units, "size"
## units each, "stack" a stack), the handgun or melee slot, or nowhere.
extends RefCounted

const Library = preload("res://game/rooms/library.gd")

## More item kinds, for tests only: {id: {...}}. Each may give "slot" outright.
static var extra := {}:
	set(v):
		extra = v
		var all: Dictionary = Library.extra.duplicate()
		all["items"] = v
		Library.extra = all


static func _k(kind: String) -> Dictionary:
	return Library.thing(kind)


## How its model is shown in a window (D-196): "dialog" (pickup, examine,
## read) or "inventory". {turn, tilt, roll (degrees), zoom, flat}; {} = as fitted.
static func show(kind: String, where: String) -> Dictionary:
	var s = _k(kind).get("show", {})
	return s.get(where, {}) if s is Dictionary else {}


## That setting as a turn and size, applied over the fitted model: tilt about
## x, turn about y, roll about z (Godot's YXZ order, as the editor's preview).
static func show_basis(shw: Dictionary) -> Basis:
	var e := Vector3(deg_to_rad(float(shw.get("tilt", 0.0))), deg_to_rad(float(shw.get("turn", 0.0))), deg_to_rad(float(shw.get("roll", 0.0))))
	return Basis.from_euler(e).scaled(Vector3.ONE * float(shw.get("zoom", 1.0)))


static func type(kind: String) -> String:
	return str(_k(kind).get("type", ""))


static func model(kind: String) -> String:
	return Library.model_path(_k(kind))


## Its picture (D-156): what its window shows when it has no model. "" for none.
static func picture(kind: String) -> String:
	var f := str(_k(kind).get("picture", ""))
	return "res://assets/scenes/" + f if f != "" else ""


static func name_key(kind: String) -> String:
	return str(_k(kind).get("name", kind))


## Whether taking it puts it on her (her armor) and it is never carried.
static func worn(kind: String) -> bool:
	return type(kind) == "armor"


## The pickup window's line for it, if it has one of its own ("" = "Found a <name>...").
static func found_key(kind: String) -> String:
	return str(_k(kind).get("found", ""))


## The floor a kind stands on and blocks, [wide, deep] in metres at yaw 0, or [].
static func block(kind: String) -> Array:
	var b = _k(kind).get("block", [])
	return b if typeof(b) == TYPE_ARRAY and b.size() == 2 else []


## A colour its model's own is multiplied by (D-323), to sit with the paintings: white by default.
static func tint(kind: String) -> Color:
	var t = _k(kind).get("tint", [])
	return Color(float(t[0]), float(t[1]), float(t[2])) if typeof(t) == TYPE_ARRAY and t.size() == 3 else Color.WHITE


## More floor it blocks (D-322): outlines [[x, z], ...] in metres at yaw 0 (a door swung open), or [].
static func blocks(kind: String) -> Array:
	var b = _k(kind).get("blocks", [])
	return b if typeof(b) == TYPE_ARRAY else []


## The rounds a gun's magazine holds, or an ammo item gives (0 for anything else).
static func rounds(kind: String) -> int:
	return int(_k(kind).get("rounds", 0))


## The life a shot of this gun takes off an enemy.
static func damage(kind: String) -> int:
	return int(_k(kind).get("damage", 1))


## The life points it gives back when used (0: it does not heal).
static func heal(kind: String) -> int:
	return int(_k(kind).get("heal", 0))


## A document's text.
static func text(kind: String) -> String:
	return str(_k(kind).get("text", ""))


## Whether its model lies on its side in a room.
static func lay(kind: String) -> bool:
	return bool(_k(kind).get("lay", false))


static func desc_key(kind: String) -> String:
	return str(_k(kind).get("desc", ""))


## "belt", "handgun", "melee", "shotgun", or "" for what is never carried.
static func slot(kind: String) -> String:
	if type(kind) == "ranged" and uses_slugs(kind):
		return "shotgun"
	var k := _k(kind)
	if k.has("slot"):
		return str(k.slot)
	return str(Library.TYPE_SLOT.get(str(k.get("type", "")), "belt"))


static func size(kind: String) -> int:
	return clampi(int(_k(kind).get("size", 1)), 1, 2)


static func stack(kind: String) -> int:
	return maxi(int(_k(kind).get("stack", 1)), 1)


static func uses_slugs(kind: String) -> bool:
	return _k(kind).get("ammo_family", "") == "slug"


## The matching pickup for dropped ammunition.
static func ammo_kind(slugs := false) -> String:
	for id in Library.ids("items"):
		if type(str(id)) == "ammo" and uses_slugs(str(id)) == slugs:
			return str(id)
	return ""
