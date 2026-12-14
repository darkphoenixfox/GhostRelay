## The items that can lie about in rooms (D-057): each kind's model and the
## translation key of its name in the pickup window. Where she carries it
## (D-086): "slot" is the belt (5 units) or one of the handgun, melee and
## utility slots; on the belt an item takes "size" units (1 or 2), and items
## of the same kind stack, up to "stack" a stack. Kinds without "slot" are
## only read where they lie.
extends RefCounted

const KINDS := {
	"blodex": {"model": "res://assets/models/items/blodex.glb", "name": "ITEM_BLODEX", "desc": "DESC_BLODEX", "slot": "belt", "size": 1, "stack": 3},
	"keycard": {"model": "res://assets/models/items/keycard.glb", "name": "ITEM_KEYCARD", "desc": "DESC_KEYCARD", "slot": "belt", "size": 1, "stack": 1},
	"glass_phone": {"model": "res://assets/models/items/glass_phone.glb", "name": "ITEM_GLASS_PHONE", "desc": "DESC_GLASS_PHONE"},
	# The handgun (D-141): "rounds" is what its magazine holds, and it is found full.
	# "lay" lays its model on its side where it lies in a room.
	"handgun": {"model": "res://assets/models/items/handgun.glb", "name": "ITEM_HANDGUN", "desc": "DESC_HANDGUN", "found": "PICKUP_HANDGUN", "slot": "handgun", "rounds": 10, "lay": true},
	# The case her armor is locked in (D-121). "block" is its footprint [wide, deep] in metres:
	# it stands in her way, and she reaches it from its faces. Turn it by quarter turns only.
	"armor_case": {"model": "res://assets/models/items/armor_case.glb", "name": "ITEM_ARMOR_CASE", "desc": "DESC_ARMOR_CASE", "block": [1.23, 0.78]},
	# What the case holds. Taking it puts it on; it is never carried. "found" is its own pickup line.
	"armor": {"name": "ITEM_ARMOR", "desc": "DESC_ARMOR", "found": "PICKUP_ARMOR", "worn": true},
}

static var extra := {}   # more kinds, for tests only


static func _k(kind: String) -> Dictionary:
	return KINDS.get(kind, extra.get(kind, {}))


static func model(kind: String) -> String:
	return _k(kind).get("model", "")


static func name_key(kind: String) -> String:
	return _k(kind).get("name", kind)


## Whether taking it puts it on her (her armor) and it is never carried.
static func worn(kind: String) -> bool:
	return _k(kind).get("worn", false)


## The pickup window's line for it, if it has one of its own ("" = "Found a <name>...").
static func found_key(kind: String) -> String:
	return _k(kind).get("found", "")


## The floor a kind stands on and blocks, [wide, deep] in metres at yaw 0, or [].
static func block(kind: String) -> Array:
	return _k(kind).get("block", [])


## The rounds a gun's magazine holds (0 for anything else).
static func rounds(kind: String) -> int:
	return int(_k(kind).get("rounds", 0))


## Whether its model lies on its side in a room.
static func lay(kind: String) -> bool:
	return _k(kind).get("lay", false)


static func desc_key(kind: String) -> String:
	return _k(kind).get("desc", "")


static func slot(kind: String) -> String:
	return _k(kind).get("slot", "belt")


static func size(kind: String) -> int:
	return clampi(int(_k(kind).get("size", 1)), 1, 2)


static func stack(kind: String) -> int:
	return maxi(int(_k(kind).get("stack", 1)), 1)
