## One body on the street, a player's or an enemy's. Data only: game/sim/sim.gd
## moves it and game/sim/enemy_ai.gd thinks for it. Units are metres and ticks
## (60 a second). x runs along the street, z is depth on the belt (0 = the kerb
## nearest the camera), y is height.
extends RefCounted

var id := 0
var team := 0               # 0 = players, 1 = enemies
var kind := "player"
var player := -1            # 0 or 1 for a player's body
var active := true          # false while an enemy waits off screen to come on
var x := 0.0
var z := 0.0
var y := 0.0
var vx := 0.0
var vz := 0.0
var vy := 0.0
var facing := 1
var state := "idle"         # idle walk jump jump_kick jab1 jab2 hook special hurt knock down getup dead
var t := 0                  # ticks in this state
var hp := 100
var hp_max := 100
var hitstop := 0            # frozen ticks left (the impact pause)
var invuln := 0             # ticks left that nothing can hurt it
var stun := 0               # ticks a hurt lasts
var chain := 0              # the next hit in the jab chain: 0 jab1, 1 jab2, 2 hook
var chain_t := 0            # ticks left to carry the chain on from idle
var connected := false      # this attack has hit something
var hit_ids: Array = []     # whom this attack has hit (each once)
var buffered := false       # ATTACK pressed during an attack: the next chain hit follows
var air_attack_used := false
var juggles := 0            # hits taken while knocked into the air
var dead := false
var gone := false           # its KO is over: the view removes it
var last_hurt := -100000    # the tick it was last hit (the view's enemy bar)

# The enemy's brain (enemy_ai.gd).
var intent := "enter"       # enter | wait | engage
var engaged_t := 0
var waited := 0
var cooldown := 0
var wait_z := 1.5
var wait_gap := 3.2
var restrafe := 0
var delay := 0              # ticks before it comes on
var side := 1               # where it comes on from: 1 right, -1 left


func airborne() -> bool:
	return state == "jump" or state == "jump_kick" or state == "knock"


func free_to_act() -> bool:
	return state == "idle" or state == "walk"


func alive() -> bool:
	return not dead and not gone
