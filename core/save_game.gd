## The saved game (D-288): one file, written when she syncs with a relay node
## (the event action "sync"). The title offers Continue while there is one.
## Dev, screenshot and test runs (any dev flag, or headless) neither read nor
## write it, as for the settings (D-009).
extends RefCounted

const PATH := "user://save.json"
const DEV_FLAGS := ["press", "screenshot", "gr-room", "gr-play", "gr-street"]

## The title chose Continue: the rooms load the save instead of a new game.
static var continuing := false


static func allowed() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	for f in DEV_FLAGS:
		if Config.flag(f):
			return false
	return true


static func exists() -> bool:
	return allowed() and FileAccess.file_exists(PATH)


static func write(state: Dictionary) -> void:
	if not allowed():
		return
	_write_file(PATH, state)


static func _write_file(path: String, state: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(state))
		f.close()


static func read() -> Dictionary:
	if not exists():
		return {}
	return _read_file(PATH)


static func _read_file(path: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}
