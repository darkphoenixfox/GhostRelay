## The items that can lie about in rooms (D-057): each kind's model and the
## translation key of its name in the pickup window.
extends RefCounted

const KINDS := {
	"blodex": {"model": "res://assets/models/items/blodex.glb", "name": "ITEM_BLODEX"},
}


static func model(kind: String) -> String:
	return KINDS.get(kind, {}).get("model", "")


static func name_key(kind: String) -> String:
	return KINDS.get(kind, {}).get("name", kind)
