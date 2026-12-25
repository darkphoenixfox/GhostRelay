## Run with --headless --script res://scripts/tools/sample_officer_baton.gd
## after reimporting the rig to sample its equipped baton for the sim.
extends SceneTree

const Officer = preload("res://game/rooms/containment_officer.gd")
const View = preload("res://game/view/zombie_view.gd")
const Zombie = preload("res://game/rooms/zombie.gd")

func _initialize() -> void:
	call_deferred("_sample")


func _sample() -> void:
	var view := View.new()
	view.base = "containment_officer"
	root.add_child(view)
	view._sway.active = false
	view._flinch.active = false
	var enemy := Zombie.new({"kind": "containment_officer", "pos": [0.0, 0.0]})
	enemy.move = Officer.BATON_STRIKE
	view._player.play("baton_strike")
	view._player.pause()
	for tick in range(Officer.BATON_FIRST_TICK - 1, Officer.BATON_LAST_TICK + 1):
		view._player.seek(enemy.clip_pos(tick), true)
		await process_frame
		var pommel := view._baton.to_global(Vector3(0, -.92, 0))
		var tip := view._baton.to_global(Vector3(0, .94, 0))
		print("[Vector2(%.3f, %.3f), Vector2(%.3f, %.3f)]," % [pommel.x, pommel.z, tip.x, tip.z])
	quit()
