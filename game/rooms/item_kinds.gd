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
}

static var extra := {}   # more kinds, for tests only


static func _k(kind: String) -> Dictionary:
	return KINDS.get(kind, extra.get(kind, {}))


static func model(kind: String) -> String:
	return _k(kind).get("model", "")


static func name_key(kind: String) -> String:
	return _k(kind).get("name", kind)


static func desc_key(kind: String) -> String:
	return _k(kind).get("desc", "")


static func slot(kind: String) -> String:
	return _k(kind).get("slot", "belt")


static func size(kind: String) -> int:
	return clampi(int(_k(kind).get("size", 1)), 1, 2)


static func stack(kind: String) -> int:
	return maxi(int(_k(kind).get("stack", 1)), 1)
