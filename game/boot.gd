## Starts the game: the fixed-camera rooms (D-021), or with --gr-street the
## side-scrolling slice it grew from (D-001 to D-020), kept for its combat.
## The rooms open on the title (D-209): the logo, Start, modern or tank
## controls. --gr-play skips it, and so do test runs unless --gr-title.
extends Node


func _ready() -> void:
	# The title (D-209). Test runs (--press, --screenshot) skip it, as --gr-play does,
	# unless --gr-title asks for it: then the dev presses and screenshot run on it.
	var test_run := Config.flag("press") or Config.flag("screenshot")
	var titled := Config.flag("gr-title") or not (Config.flag("gr-play") or test_run)
	if not Config.flag("gr-street") and titled:
		var title: Control = load("res://game/title.gd").new()
		add_child(title)
		if Config.flag("gr-title"):
			add_child(load("res://core/dev.gd").new())   # (on boot: it outlives the title)
		await title.done
		title.queue_free()
	if not Config.flag("gr-street"):   # the loading screen first (D-148)
		var loading: Control = load("res://game/loading.gd").new()
		add_child(loading)
		await loading.done
		loading.queue_free()
	var path := "res://game/main.gd" if Config.flag("gr-street") else "res://game/rooms/room_main.gd"
	var game: Node = load(path).new()
	game.name = "Game"
	add_child(game)
