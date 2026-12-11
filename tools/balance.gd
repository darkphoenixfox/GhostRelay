## Headless balance check: the bot plays stage 1 without god mode, several seeds.
##   godot --headless --path . --script res://tools/balance.gd
extends SceneTree

const Sim = preload("res://game/sim/sim.gd")
const Bot = preload("res://game/sim/bot.gd")


func _initialize() -> void:
	for s in [1, 2, 3, 4, 5, 6]:
		var sim := Sim.new(s)
		var hits := 0
		for i in 30000:
			sim.step([Bot.input(sim, sim.players[0])])
			for ev in sim.events:
				if ev.type == "hit" and ev.to == sim.players[0].id:
					hits += 1
			if sim.phase != "play" and sim.phase_t > 10:
				break
		print("seed %d: %s at %.0f s, hp %d, hits taken %d, lock %d, score %d" % [s, sim.phase, sim.tick / 60.0, sim.players[0].hp, hits, sim.lock_index, sim.score])
	quit()
