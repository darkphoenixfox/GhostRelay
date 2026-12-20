## Replay a complete Act 1 controller run from New Game at 60 Hz.
## godot --headless --path . --script res://tests/play_lazaret.gd
## Each row of lazaret.inputs gives a duration in ticks and one Buttons mask.
extends SceneTree

const RoomSim = preload("res://game/rooms/room_sim.gd")


func _initialize() -> void:
	var sim := RoomSim.new("lz_tank_room", "start")
	sim.armored = bool(RoomSim.RoomData.start().armored)
	sim.mark_entry()
	sim.start_game()
	var visited := {}
	var tick := 0
	var last_cut := 0
	var last_cam := -1
	var quick_cuts := 0
	var rows := FileAccess.get_file_as_string("res://tests/lazaret.inputs")
	for line in rows.split("\n", false):
		var run := line.split(" ")
		for i in int(run[0]):
			var room := sim.room_id
			visited[room] = true
			sim.step([int(run[1])])
			tick += 1
			if room != sim.room_id:
				print(tick, " ", room, " -> ", sim.room_id, " HP ", sim.hp, " Blodex ", sim.count_of("blodex"))
				last_cam = -1
			elif sim.cam != last_cam:
				if last_cam >= 0 and tick - last_cut < 20:
					print("Rapid cut ", room, " ", last_cam, " -> ", sim.cam, " after ", tick - last_cut, " ticks")
					quick_cuts += 1
				last_cam = sim.cam
				last_cut = tick
	print("Rooms ", visited.size(), ", ticks ", tick, ", relays ", sim.relays, ", rapid cuts ", quick_cuts, ", shots ", sim.shot_n)
	var passed := visited.size() == 29 and sim.room_id == "lt_subway" and sim.relays == 0
	if not passed:
		push_error("Lazaret replay diverged at %s (%s, %s)" % [sim.room_id, sim.x, sim.z])
	quit(0 if passed else 1)
