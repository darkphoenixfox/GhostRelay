## Starts the game: the fixed-camera rooms (D-021), or with --gr-street the
## side-scrolling slice it grew from (D-001 to D-020), kept for its combat.
extends Node


func _ready() -> void:
	if not Config.flag("gr-street"):   # the loading screen first (D-148)
		var loading: Control = load("res://game/loading.gd").new()
		add_child(loading)
		await loading.done
		loading.queue_free()
	var path := "res://game/main.gd" if Config.flag("gr-street") else "res://game/rooms/room_main.gd"
	var game: Node = load(path).new()
	game.name = "Game"
	add_child(game)
