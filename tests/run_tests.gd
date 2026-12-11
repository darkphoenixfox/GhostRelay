## Headless tests. Run: scripts\test.ps1 (or scripts/test.sh).
## Sim tests drive game/sim/ directly; nothing here needs a window.
extends SceneTree

const Sim = preload("res://game/sim/sim.gd")
const Bot = preload("res://game/sim/bot.gd")
const Buttons = preload("res://game/sim/buttons.gd")
const Stage = preload("res://game/sim/stage.gd")
const CsvI18n = preload("res://core/util/csv_i18n.gd")
const Synth = preload("res://core/util/synth.gd")

var _checks := 0
var _failures := 0


func _initialize() -> void:
	test_all_scripts_compile()
	test_translation_keys()
	test_synth()
	test_chain_knocks_down()
	test_whiff_resets_chain()
	test_getup_invulnerable()
	test_special_costs_health()
	test_attacker_slots()
	test_lock_releases()
	test_stage_clears()
	test_determinism()
	test_body_parts()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


# --- Project ---------------------------------------------------------------

func _gd_files(dir: String, out: Array) -> void:
	for d in DirAccess.get_directories_at(dir):
		if d.begins_with("."):
			continue
		_gd_files(dir.path_join(d), out)
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))


func test_all_scripts_compile() -> void:
	var files: Array = []
	for root in ["res://core", "res://game", "res://tests"]:
		_gd_files(root, files)
	for f in files:
		var s := load(f) as GDScript
		check(s != null and s.can_instantiate(), "script compiles: " + f)


## Every tr("KEY") in the code has a row in core/locale/strings.csv (D-006).
func test_translation_keys() -> void:
	var data := CsvI18n.parse_file("res://core/locale/strings.csv")
	check(data.has("en"), "strings.csv has an en column")
	var en: Dictionary = data.get("en", {})
	var files: Array = []
	for root in ["res://core", "res://game"]:
		_gd_files(root, files)
	var re := RegEx.create_from_string("tr\\(\"([A-Z0-9_]+)\"\\)")
	for f in files:
		var text := FileAccess.get_file_as_string(f)
		for m in re.search_all(text):
			check(en.has(m.get_string(1)), "translation key %s (used in %s)" % [m.get_string(1), f])


func test_synth() -> void:
	var w := Synth.make([[440.0, 220.0, 0.1, "square", 0.3]])
	check(w != null and w.data.size() > 1000, "synth makes a sound")


# --- Sim -------------------------------------------------------------------

## A sim with one player at the start and one punk standing right in front of it.
func _duel() -> Array:
	var sim := Sim.new(3)
	var p = sim.players[0]
	p.x = 0.0
	p.z = 1.5
	p.facing = 1
	var e = sim._make("punk")
	e.team = 1
	e.intent = "wait"
	e.cooldown = 100000   # stands still: never engages
	e.x = 0.8
	e.z = 1.5
	e.wait_z = 1.5
	e.restrafe = 100000
	e.wait_gap = 0.8    # its waiting spot is where it stands
	sim.enemies.append(e)
	return [sim, p, e]


## Taps ATTACK every 6 ticks for `ticks` ticks.
func _mash(sim, ticks: int, mask: int = Buttons.ATTACK) -> void:
	for i in ticks:
		sim.step([mask if i % 6 < 2 else 0])


func test_chain_knocks_down() -> void:
	var d := _duel()
	var sim = d[0]
	var e = d[2]
	var states := {}
	for i in 90:
		sim.step([Buttons.ATTACK if i % 6 < 2 else 0])
		states[e.state] = true
		if e.state == "knock":
			break
	check(e.state == "knock", "kick, kick, spin kick knocks a punk down (got %s, hp %d)" % [e.state, e.hp])
	check(e.hp == 34 - 5 - 6 - 12, "the chain's damage is 5 + 6 + 12 (hp %d)" % e.hp)


func test_whiff_resets_chain() -> void:
	var sim := Sim.new(3)
	var p = sim.players[0]
	for i in 40:
		sim.step([Buttons.ATTACK if i % 6 < 2 else 0])
		check(p.state != "kick2" and p.state != "kick3", "a kick that hits nothing never chains")


func test_getup_invulnerable() -> void:
	var d := _duel()
	var sim = d[0]
	var e = d[2]
	var guard := 0
	while e.state != "getup" and guard < 400:
		sim.step([Buttons.ATTACK if guard % 6 < 2 else 0])
		guard += 1
	check(e.state == "getup", "the punk gets up after its knockdown")
	var hp: int = e.hp
	for i in 20:
		sim.step([Buttons.ATTACK if i % 6 < 2 else 0])
	check(e.hp == hp, "a punk getting up can't be hit (hp %d -> %d)" % [hp, e.hp])


func test_special_costs_health() -> void:
	var d := _duel()
	var sim = d[0]
	var p = d[1]
	var e = d[2]
	sim.step([Buttons.SPECIAL])
	for i in 40:
		sim.step([0])
	check(e.state in ["knock", "down"], "the special knocks down (got %s)" % e.state)
	check(p.hp == 100 - 6, "a special that hits costs 6 health (hp %d)" % p.hp)
	var sim2 := Sim.new(3)
	sim2.step([Buttons.SPECIAL])
	for i in 40:
		sim2.step([0])
	check(sim2.players[0].hp == 100, "a special that hits nothing is free")


func test_attacker_slots() -> void:
	var sim := Sim.new(5)
	sim.god = true
	var p = sim.players[0]
	for i in 6:
		var e = sim._make("punk")
		e.team = 1
		e.intent = "wait"
		e.side = 1 if i % 2 == 0 else -1
		e.x = p.x + e.side * (2.0 + i * 0.4)
		e.z = 0.4 + i * 0.4
		sim.enemies.append(e)
	var most := 0
	var swung := 0
	for i in 1200:
		sim.step([0])
		most = maxi(most, sim.attackers())
		for ev in sim.events:
			if ev.type == "windup":
				swung += 1
	check(most <= Sim.MAX_ATTACKERS, "at most %d enemies attack at once (saw %d)" % [Sim.MAX_ATTACKERS, most])
	check(swung >= 6, "waiting enemies take turns to attack (%d punches)" % swung)


func test_lock_releases() -> void:
	var sim := Sim.new(9)
	sim.god = true
	var locked_once := false
	for i in 6000:
		sim.step([Bot.input(sim, sim.players[0])])
		locked_once = locked_once or sim.locked
		if sim.lock_index >= 1:
			break
	check(locked_once, "the camera locks at the first fight")
	check(sim.lock_index >= 1 and not sim.locked, "the lock lets go once its groups are down")


func test_stage_clears() -> void:
	var sim := Sim.new(11)
	sim.god = true
	for i in 20000:
		sim.step([Bot.input(sim, sim.players[0])])
		if sim.phase != "play":
			break
	check(sim.phase == "clear", "the bot clears stage 1 (phase %s at tick %d, lock %d)" % [sim.phase, sim.tick, sim.lock_index])
	check(sim.score > Sim.STAGE_BONUS, "clearing scores the bonus (score %d)" % sim.score)


func test_determinism() -> void:
	var hashes: Array = []
	for run in 2:
		var sim := Sim.new(77)
		for i in 3000:
			sim.step([Bot.input(sim, sim.players[0])])
		hashes.append(sim.state_hash())
	check(hashes[0] == hashes[1], "same seed and inputs give the same game after 3000 ticks")


## Every character's parts share one skeleton, so any part fits any body (D-013).
func test_body_parts() -> void:
	var base := "res://assets/models/characters"
	for who in DirAccess.get_directories_at(base):
		var names: Array = []
		for part in ["torso", "head", "arm_l", "arm_r", "leg_l", "leg_r"]:
			var path := "%s/%s/%s.gltf" % [base, who, part]
			check(ResourceLoader.exists(path), "%s has a %s" % [who, part])
			if not ResourceLoader.exists(path):
				continue
			var scene: Node = load(path).instantiate()
			var sk := _find_skeleton(scene)
			check(sk != null, "%s %s is skinned to a skeleton" % [who, part])
			if sk != null:
				var bones: Array = []
				for i in sk.get_bone_count():
					bones.append(sk.get_bone_name(i))
				names.append(bones)
			scene.free()
		for b in names:
			check(b == names[0], "%s: every part has the same bones" % who)


func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _find_skeleton(c)
		if s != null:
			return s
	return null
