## Starts the game: the fixed-camera rooms (D-021), or with --gr-street the
## side-scrolling slice it grew from (D-001 to D-020), kept for its combat.
## The rooms open on the title (D-209): the logo, Start, modern or tank
## controls. --gr-play skips it, and so do test runs unless --gr-title.
extends Node

const FADE_IN := 1.0         # s the first room fades in from black after loading (D-211)
const FADE_WAIT := 3         # frames drawn under the black first, so the fade doesn't stutter on them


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
	if not Config.flag("gr-street") and not ((Config.flag("press") or Config.flag("screenshot")) and not Config.flag("gr-title")):
		_fade_in()


## The game comes up out of black (D-211): a black layer over everything that fades away.
func _fade_in() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(black)
	add_child(layer)
	for i in FADE_WAIT:
		await get_tree().process_frame
	var tw := create_tween()
	tw.tween_property(black, "modulate:a", 0.0, FADE_IN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	layer.queue_free()
