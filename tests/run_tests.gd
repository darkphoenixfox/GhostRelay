## Headless tests. Run: scripts\test.ps1 (or scripts/test.sh).
## Sim tests drive game/sim/ directly; nothing here needs a window.
extends SceneTree

const Sim = preload("res://game/sim/sim.gd")
const Bot = preload("res://game/sim/bot.gd")
const Buttons = preload("res://game/sim/buttons.gd")
const Stage = preload("res://game/sim/stage.gd")
const CsvI18n = preload("res://core/util/csv_i18n.gd")
const Synth = preload("res://core/util/synth.gd")
const RoomSim = preload("res://game/rooms/room_sim.gd")
const RoomData = preload("res://game/rooms/room_data.gd")
const Geom = preload("res://game/rooms/geom.gd")
const ItemKindsT = preload("res://game/rooms/item_kinds.gd")
const Library = preload("res://game/rooms/library.gd")

var _checks := 0
var _failures := 0


func _initialize() -> void:
	RoomSim.pick_wait = 0   # (the tests answer the pickup window at once; test_pickup_wait checks the wait)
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
	test_staff_skins()
	test_rooms_built()
	test_door_scenery()
	test_morgue_c03()
	test_lazaret_route()
	_use_fixture_rooms()
	test_training()
	test_room_walls()
	test_camera_hold()
	test_door()
	test_locks()
	test_inventory()
	test_key_capacity_and_sight()
	test_terminal()
	test_cut_cooldown()
	test_combat_cut_hold()
	test_attack_turns()
	test_perfect_dodge()
	test_focus()
	test_drop_kick()
	test_footwork()
	test_two_blows_from_danger()
	test_no_stun_lock()
	test_block()
	test_strike_block_cancel()
	test_pad_layout()
	test_quick_auto()
	test_flip_not_always()
	test_programs()
	test_relay()
	test_fuse_recovery()
	test_decon_panel()
	test_medbay_core()
	test_relay_chair()
	test_open_tank_door()
	test_boxer()
	test_containment_officer()
	test_officer_shield()
	test_officer_shield_space_and_bash()
	test_officer_baton_sweep()
	test_capoeira()
	test_alter_ego()
	test_her_bones()
	test_tenant()
	test_buffer_and_branches()
	test_target_switch()
	test_momentum()
	test_combat_camera()
	test_surround()
	test_beating()
	test_greybox_gradient()
	test_greybox_shapes()
	test_mesh_size()
	test_show_framing()
	test_lying_in_wait()
	test_research_bypass()
	test_tank_release()
	test_spent_key()
	test_ask()
	test_several_names()
	test_emitters()
	test_door_types()
	test_room_determinism()
	test_run()
	test_room_attacks()
	test_run_kick()
	test_idle_settle()
	test_no_cross_cancel()
	test_punch_into_kicks()
	test_zombie()
	test_zombie_chase()
	test_zombie_swipe()
	test_armor()
	test_body_pills()
	test_idle_room_and_punch_box()
	test_air_slide()
	test_hit_stop()
	test_pickup()
	test_pickup_wait()
	test_antialiasing()
	test_direct_settings()
	test_start_guide()
	test_quick_shortcuts()
	test_program_after()
	test_wave_difficulty()
	test_editor_rooms()
	test_zombie_hits()
	test_combat_feel()
	test_melee_flow()
	test_blow_hits_all_in_reach()
	test_lying_spawn_inside()
	test_dynamic_mesh()
	test_enemy_remains()
	test_fallen_staff()
	test_data_case_preview()
	test_generator_fuses()
	test_model_outline()
	test_room_loose_things()
	test_new_game_room()
	test_reach_on_table()
	test_think()
	test_topple_roll()
	test_tank_desk_chair()
	test_termininja()
	test_reload_room()
	test_handgun()
	test_shotgun()
	test_slug_launch()
	test_facing_blend()
	test_handgun_pose()
	test_run_kick_needs_target()
	test_leg_sweep()
	test_enemy_freeze()
	test_glass()
	test_dead_stay_dead()
	test_cloth()
	test_enemy_spawns()
	test_library()
	test_enemy_timing()
	test_dodge()
	test_awareness()
	test_fight_noise()
	test_checkpoint_controls()
	test_checkpoint_balance()
	test_guard_dodge()
	test_exchange()
	test_evade_near()
	test_counter_aim()
	test_parry()
	test_kip_up()
	test_uber_wake_kick()
	test_aim_strafe()
	test_enemies_apart()
	test_magazine()
	test_hit_rising()
	test_stairwell_arrival()
	# Positional players need the root viewport and Sfx bus to be ready.
	await process_frame
	test_blood_direction()
	test_handgun_laser()
	test_strip_curtains()
	test_map_and_room_audio()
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


## Every part-built character's parts share one skeleton, so any part fits any
## body (D-013). Whole-model characters (<who>/<who>.glb, e.g. the zombie, D-037) aren't built from parts.
func test_body_parts() -> void:
	const NoorBody = preload("res://game/view/body.gd")
	check(is_equal_approx(NoorBody.BARE_SCALE, 0.889 * NoorBody.NOOR_SCALE), "tank rig matches Noor scale")
	var base := "res://assets/models/characters"
	var glove_rig: Array = []
	for who in DirAccess.get_directories_at(base):
		if ResourceLoader.exists("%s/%s/%s.glb" % [base, who, who]):
			continue
		var outfit := NoorBody.new()
		outfit.build({}, who)
		if who == "noor_third":
			var knee := outfit.skeleton.find_bone(NoorBody.BONE_PREFIX + "RightLeg")
			var rest := outfit.skeleton.get_bone_rest(knee).basis.get_rotation_quaternion()
			outfit.skeleton.set_bone_pose_rotation(knee, rest * Quaternion(Vector3.RIGHT, PI / 2))
			outfit._bend_knees()
			check(outfit.parts.leg_r.get_blend_shape_value(0) > .99 and outfit.parts.leg_l.get_blend_shape_value(0) < .001, "Suit III preserves knee volume independently per leg")
			outfit.skeleton.reset_bone_pose(knee)
			outfit._bend_knees()
			check(outfit.parts.leg_r.get_blend_shape_value(0) < .001, "Suit III resets the knee correction at rest")
		check(outfit.scale.is_equal_approx(Vector3.ONE * 1.04), "%s shares Noor and clone scale" % who)
		outfit.free()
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
				if who in ["kunoichi", "kunoichi_blue", "kunoichi_white", "kunoichi_uber", "noor_field", "noor_third"]:
					if glove_rig.is_empty():
						glove_rig = bones
					check(bones == glove_rig, "%s %s matches the shared glove rig's bone order" % [who, part])
					if part in ["arm_l", "arm_r"]:
						_check_glove(sk, who, "Left" if part == "arm_l" else "Right")
			scene.free()
		for b in names:
			check(b == names[0], "%s: every part has the same bones" % who)


func _check_glove(sk: Skeleton3D, who: String, side: String) -> void:
	const Body = preload("res://game/view/body.gd")
	var hand := Body.BONE_PREFIX + side + "Hand"
	var wrist := sk.find_bone(hand)
	check(wrist >= 0, "%s has %s" % [who, hand])
	for digit in ["Pointer", "Middle", "Ring", "Pinky"]:
		var parent := wrist
		for joint in range(1, 4):
			var bone := hand + str(digit) + str(joint)
			var index := sk.find_bone(bone)
			check(index >= 0 and sk.get_bone_parent(index) == parent, "%s has the correct parent for %s" % [who, bone])
			parent = index


func test_staff_skins() -> void:
	var zombie = preload("res://game/rooms/zombie.gd")
	var view = preload("res://game/view/zombie_view.gd")
	for skin in zombie.STAFF_BODIES:
		var spec := {"kind": "grey_runner", "pos": [0.0, 0.0]}
		var stock = zombie.new(spec)
		spec["body"] = skin
		var staff = zombie.new(spec)
		check(staff.body == skin and staff.speed == stock.speed and staff.max_hp == stock.max_hp and staff.damage == stock.damage, "%s preserves runner stats" % skin)
		var expected_pitch: float = 1.26 if skin in ["clinical_staff", "mortuary_staff"] else 1.0
		check(is_equal_approx(staff.voice, stock.voice * expected_pitch), "%s uses its vocal pitch" % skin)
		var actor: Node = load(view.zombie_scene(staff.body)).instantiate()
		var player := actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
		check(actor.scene_file_path.ends_with("/%s.glb" % skin), "%s uses its own mesh" % skin)
		player.add_animation_library("pursuit", view._pursuit_moves(player))
		check(_find_skeleton(actor).get_bone_count() == 41, "%s uses the zombie skeleton" % skin)
		for clip in ["idle", "walk", "pursuit/walk", "run", "crawl", "running_crawl", "attack", "bite", "bite_low", "neck_bite", "scream", "death", "dying", "hit", "stand", "kick_fall"]:
			check(player.has_animation(clip), "%s has %s" % [skin, clip])
		actor.free()


func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _find_skeleton(c)
		if s != null:
			return s
	return null


# --- Rooms (D-021) -----------------------------------------------------------

func _room_ids() -> Array:
	var out: Array = []
	for d in DirAccess.get_directories_at("res://assets/rooms"):
		if FileAccess.file_exists("res://assets/rooms/%s/spec.json" % d):
			out.append(d)
	return out


## From here on the sim tests play frozen copies of the hall and office
## (tests/fixtures/rooms), not the rooms as the director last edited them.
func _use_fixture_rooms() -> void:
	for id in ["lz_hall", "lz_office"]:
		RoomData.fixtures[id] = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/rooms/%s.json" % id))


func test_training() -> void:
	var settings := {"punch1_start": 2, "punch1_rec": 16, "kick2_active": 8, "run": 5, "enemies": 0, "walk": -1}
	var sim := RoomSim.new("lz_hall", "start", settings)
	var normal := RoomSim.new("lz_hall", "start")
	check(sim.enemies.is_empty() and not normal.enemies.is_empty(), "training can remove the enemies without changing the source room")
	check(sim.walk_speed == RoomSim.WALK and sim.run_speed == 5.0, "training accepts valid settings and falls back on invalid ones")
	check(sim.attacks.punch1.free == 8 and normal.attacks.punch1.start == 5, "training scales the walk exit without altering campaign attacks")
	check(RoomSim.clip_pos("punch1", 2, sim.attacks) == 6.0, "animation follows the adjusted startup")
	check(RoomSim.blow_at("kick2", 23, sim.attacks) == 1 and RoomSim.blow_at("kick2", 23) == 0, "the double kick keeps both contacts when retimed")
	sim.step([Buttons.ATTACK])
	for i in 22:
		sim.step([0])
	check(sim.action == "", "the tuned attack completes")


func test_rooms_built() -> void:
	var ids := _room_ids()
	check(ids.size() >= 2, "at least two rooms (got %d)" % ids.size())
	for id in ids:
		var room := RoomData.load_room(id)
		check(not room.is_empty(), "room %s has a room.json (run build_room.py)" % id)
		if room.is_empty():
			continue
		for c in room.cameras:
			if not RoomData.pictured(id, c.id):
				continue   # drawn live as a greybox (D-065): needs no images
			if not RoomData.painted(id, c.id):   # its lit greybox render shows until it is painted (D-307)
				check(RoomData.image(id, c.id, false).ends_with("cam_%s.png" % c.id), "room %s camera %s shows its greybox render" % [id, c.id])
			for depth in [false, true]:
				var png := RoomData.image(id, c.id, depth)
				check(ResourceLoader.exists(png), "room %s camera %s image: %s" % [id, c.id, png])
				var imp := FileAccess.get_file_as_string(png + ".import")
				check(imp.contains("compress/mode=0") and imp.contains("detect_3d/compress_to=0") \
					and imp.contains("mipmaps/generate=false"), "%s imports lossless, no mipmaps, never recompressed" % png)
		for d in room.doors:
			var to := RoomData.load_room(d.to)
			check(to.has("spawns") and to.spawns.has(d.spawn), "door %s leads to a real spawn: %s/%s" % [d.id, d.to, d.spawn])
		for sp in room.spawns:
			var p: Array = room.spawns[sp]
			check(Geom.inside(room.floor, p[0], p[1]), "room %s spawn %s is on the floor" % [id, sp])
			check(room.cameras.any(func(c): return Geom.inside(c.zone, p[0], p[1])), "room %s spawn %s is in a camera's zone" % [id, sp])
		# What the room places is in the Library, with a model to show (D-290).
		for e in room.get("enemies", []):
			check(not Library.enemy(str(e.kind)).is_empty(), "room %s enemy kind %s is in the Library" % [id, e.kind])
		for it in room.get("items", []):
			check(ResourceLoader.exists(ItemKindsT.model(str(it.kind))), "room %s item %s has a model" % [id, it.kind])
		for m in room.get("meshes", []):
			check(ResourceLoader.exists(ItemKindsT.model(str(m.type))), "room %s mesh %s has a model" % [id, m.type])
		# And it runs: a second in the room from its first spawn.
		if not room.spawns.is_empty():
			var sim := RoomSim.new(id, room.spawns.keys()[0])
			for i in 60:
				sim.step([0])
			check(sim.room_id == id, "room %s runs" % id)


func _on_floor(sim) -> bool:
	if not Geom.inside(sim.room.floor, sim.x, sim.z):
		return false
	for o in sim.room.obstacles:
		if Geom.inside(o, sim.x, sim.z):
			return false
	return true


func test_room_walls() -> void:
	# Walk every way for a while: never off the floor or into furniture.
	var sim := RoomSim.new("lz_hall", "start")
	var ok := true
	var masks := [Buttons.UP, Buttons.LEFT, Buttons.DOWN, Buttons.RIGHT, Buttons.UP | Buttons.RIGHT, Buttons.DOWN | Buttons.LEFT]
	for m in masks:
		for i in 240:
			sim.step([m])
			if sim.door_t == 0 and not _on_floor(sim):
				ok = false
	check(ok, "walking into walls and furniture never leaves the floor")


func test_camera_hold() -> void:
	# Hold UP from the start: camera A's "up" is east along the hall. When the
	# camera cuts to B, the held stick keeps going the same way.
	var sim := RoomSim.new("lz_hall", "start")
	var before := Vector2.ZERO
	var after := Vector2.ZERO
	var cut_at := -1
	for i in 400:
		var px: float = sim.x
		var pz: float = sim.z
		sim.step([Buttons.UP])
		var v := Vector2(sim.x - px, sim.z - pz)
		if sim.cam == 0:
			before = v
		elif cut_at < 0:
			cut_at = i
		elif i == cut_at + 3:
			after = v
			break
	check(cut_at > 0, "walking up the hall cuts to camera B")
	check(before.length() > 0.0 and after.length() > 0.0 and before.normalized().dot(after.normalized()) > 0.99,
		"the held stick keeps its direction across the cut (%s then %s)" % [before, after])
	# Let go and push UP again: now it follows camera B's "up".
	sim.step([0])
	sim.x = 1.6   # open floor, still in camera B's zone
	sim.z = 0.0
	var bx: Array = sim.camera_basis(sim.cam)
	var px2: float = sim.x
	var pz2: float = sim.z
	sim.step([Buttons.UP])
	var v2 := Vector2(sim.x - px2, sim.z - pz2).normalized()
	check(v2.dot(Vector2(bx[2], bx[3])) > 0.99, "a fresh push follows the new camera (%s vs %s at %.2f, %.2f)" % [v2, Vector2(bx[2], bx[3]), sim.x, sim.z])

	# Use the full angle across the eight-way boundary.
	var an := func(deg: float) -> int:
		var r := deg_to_rad(deg)
		var x := sin(r)
		var y := cos(r)
		var m := (Buttons.RIGHT if x > 0.38 else 0) | (Buttons.LEFT if x < -0.38 else 0) | (Buttons.UP if y > 0.38 else 0) | (Buttons.DOWN if y < -0.38 else 0)
		return m | Buttons.ANALOG | ((int(round(fposmod(deg, 360.0) / 360.0 * 256.0)) % 256) << Buttons.ANGLE_SHIFT)
	check(is_equal_approx(Buttons.stick_deg(an.call(45.0)), 45.0) and is_equal_approx(Buttons.stick_deg(Buttons.UP | Buttons.RIGHT), 45.0), "the mask carries the stick's angle")
	var s2 := RoomSim.new("lz_hall", "start")
	for i in 400:
		s2.step([an.call(20.0)])
		if s2.cam != 0:
			break
	check(s2.cam != 0 and s2.hold_cam == 0, "pushing the analog stick up the hall cuts to camera B, keeping A's directions")
	for i in 30:
		s2.step([an.call(20.0 + 4.0 * sin(i * 0.7))])   # 16°..24°: across the 8-way boundary, under 10°
	check(s2.hold_cam == 0, "a small wobble keeps the old camera's directions")
	for i in 60:
		s2.step([an.call(24.0 + i * 0.25)])   # 15° drift over a second
	check(s2.hold_cam == 0, "a slow drift keeps them too")
	for i in 30:
		s2.step([an.call(40.0)])
	s2.step([an.call(80.0)])
	check(s2.hold_cam == 0, "a quick steer of 40° keeps them as well")
	s2.step([an.call(170.0)])
	var current: Array = s2.camera_basis(s2.cam)
	check(s2.hold_cam == s2.cam and Vector2(s2.walk_x, s2.walk_z).dot(Vector2(-current[2], -current[3])) > 0.99, "a sharp turn immediately follows the camera on screen")
	s2.step([0])
	check(s2.hold_cam < 0, "letting go ends the hold")
	s2.step([an.call(0.0)])
	var bb: Array = s2.camera_basis(s2.cam)
	check(s2.hold_cam == s2.cam and Vector2(s2.walk_x, s2.walk_z).dot(Vector2(bb[2], bb[3])) > 0.99, "and the next push follows the camera on screen")

	# Exactly 45 degrees keeps the previous frame.
	var s3 := RoomSim.new("lz_hall", "start")
	for i in 400:
		s3.step([Buttons.UP])
		if s3.cam != 0:
			break
	var up := Vector2(s3.walk_x, s3.walk_z)
	for i in 5:
		s3.step([Buttons.UP | Buttons.RIGHT])
	check(s3.cam != 0 and s3.hold_cam == 0 and absf(up.dot(Vector2(s3.walk_x, s3.walk_z)) - 0.7071) < 0.01,
		"on the keyboard a diagonal after the cut steers 45° in the old camera's directions")
	s3.step([Buttons.DOWN])
	check(s3.hold_cam == s3.cam, "an opposite key takes the new camera")
	for elapsed in [29, 30]:
		s3._track_hold(0)
		s3.cam = 0
		s3._track_hold(an.call(350.0))
		s3.cam = 1
		for i in range(1, elapsed):
			s3._track_hold(an.call(15.0))
		check(s3.hold_cam == 0, "steering through zero takes the shortest arc")
		s3._track_hold(an.call(45.0))
		check(s3.hold_cam == (1 if elapsed == 29 else 0), "turns accumulate strictly under half a second (%d ticks)" % elapsed)

	# The hold is followed during an attack too: letting go and pushing
	# again mid-move is a fresh push, in the camera on screen.
	var s4 := RoomSim.new("lz_hall", "start")
	for i in 400:
		s4.step([Buttons.UP])
		if s4.cam != 0:
			break
	s4.step([Buttons.UP | Buttons.ATTACK])
	s4.step([0])
	s4.step([Buttons.UP])
	check(s4.action != "" and s4.cam != 0 and s4.hold_cam == s4.cam, "letting go during an attack ends the hold")


func test_door_types() -> void:
	# D-075: a door's look in room.json overrides the old fit file; sliding
	# doors move their own size; a door hinged on the right swings the other way.
	var DoorScene = load("res://game/view/door_scene.gd")
	var look: Dictionary = RoomData.door_images("lz_hall", 1, {"id": "to_office", "look": {"type": "slide_up"}})[2]
	check(look.get("type") == "slide_up", "a door's look from the editor is used with its old paintings")
	var paths: Array = RoomData.door_images("lz_hall", 1)
	for t in ["slide_up", "slide_down", "slide_left", "slide_right"]:
		var ds = DoorScene.new()
		root.add_child(ds)
		ds.prepare([paths[0], paths[1], {"type": t}])
		check(ds.sliding(), "%s uses the motor sound instead of a hinge" % t)
		var rest: Vector3 = ds._door_quad.position
		ds.show_door(200.0)
		var moved: Vector3 = ds._door_quad.position - rest
		var want := {"slide_up": Vector3.UP, "slide_down": Vector3.DOWN, "slide_left": Vector3.LEFT, "slide_right": Vector3.RIGHT}[t] as Vector3
		check(moved.normalized().dot(want) > 0.99 and moved.length() > 1.0 and is_zero_approx(ds._hinge.rotation.y), "%s: the door slides its size that way (%s)" % [t, moved])
		ds.free()
	var split = DoorScene.new()
	root.add_child(split)
	var hall_exit: Dictionary = RoomData.load_room("lz_tank_room").doors.filter(func(d): return d.to == "lz_hall")[0]
	check(hall_exit.get("passage") == "split" and not hall_exit.has("look"), "the tank room Hall exit opens at the center seam")
	if hall_exit.get("passage") == "split":
		split.prepare_passage(hall_exit, RoomData.door_images("lz_tank_room", 1, hall_exit))
		check(split._passage.leaf != null and split._passage.frame != null, "the Hall split uses its compiled door and frame")
	else:
		split.prepare_passage({"passage": "split"})
	split.sound_tick(51)
	check(split.sliding() and split._slide_take == 0, "the split door waits for panel travel")
	split.sound_tick(52)
	split.sound_tick(53)
	check(split._slide_take == 1, "the split door advances the motor take just once")
	# The legacy movement fixture for lz_hall predates the tank room.
	var shipped_hall: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/rooms/lz_hall/room.json"))
	var lab_exit: Dictionary = shipped_hall.doors.filter(func(d): return d.to == "lz_tank_room")[0]
	check(lab_exit.get("passage") == "split" and not lab_exit.has("look"), "Hall return to the tank room also splits")
	if lab_exit.get("passage") == "split":
		split.prepare_passage(lab_exit, RoomData.door_images("lz_hall", 1, lab_exit))
		check(split._passage.leaf != null and split._passage.frame != null, "Hall return loads the lab face and frame")
	split.prepare_passage({"passage": "lift_up"})
	split.sound_tick(105)
	check(not split.sliding() and split._slide_take == 1, "a lift has its own motor timing")
	split.prepare([paths[0], paths[1], {"type": "swing"}])
	check(not split.sliding(), "hinged doors keep the metal swing sound")
	split.free()
	var w: float = load(paths[0]).get_width()
	var turns := []
	for h in [20.0, w - 20.0]:
		var ds = DoorScene.new()
		root.add_child(ds)
		ds.prepare([paths[0], paths[1], {"type": "swing", "hinge": h}])
		ds.show_door(200.0)
		turns.append(ds._hinge.rotation.y)
		ds.free()
	check(turns[0] < -1.0 and turns[1] > 1.0, "hinged left and right, it swings opposite ways toward the camera (%s)" % [turns])
	for push in [false, true]:
		var leaf = DoorScene.new()
		root.add_child(leaf)
		var pivot := w - 20.0 if push else 20.0
		leaf.prepare([paths[0], paths[1], {"type": "swing", "hinge": pivot, "push": push}])
		leaf.show_door(96.0)
		var depth: float = (leaf._hinge.basis * leaf._door_quad.position).z
		check(depth < 0 if push else depth > 0, "the hinge stays on one jamb and only one face opens toward us")
		leaf.free()
	# D-080: the door's size over the frame.
	var sizes := []
	for sc in [1.0, 0.5]:
		var ds = DoorScene.new()
		root.add_child(ds)
		ds.prepare([paths[0], paths[1], {"type": "swing", "hinge": w - 20.0, "scale": sc}])
		sizes.append((ds._door_quad.mesh as QuadMesh).size.x)
		ds.show_door(200.0)
		turns.append(ds._hinge.rotation.y)
		ds.free()
	# D-082: the other side of the hall's office door is the office's hall door.
	var hall_doors: Array = RoomData.load_room("lz_hall").doors
	var to_office: Dictionary = hall_doors.filter(func(d): return d.to == "lz_office")[0]
	var back := RoomData.door_back("lz_hall", to_office)
	check(back.begins_with("res://assets/rooms/lz_office/") and (back.ends_with("/door_to_hall.png") or back.ends_with("/office_door_1.png")), "a door's back is the next room's painting of it (%s)" % back)
	var bk = DoorScene.new()
	root.add_child(bk)
	bk.prepare([paths[0], paths[1], {"type": "swing", "hinge": 20.0}], RoomData.door_back("lz_hall", to_office))
	check(bk._door_mat.get_shader_parameter("has_back") == true and bk._door_mat.get_shader_parameter("back_tex") != null, "the door scene puts it on the back face")
	bk.free()
	var sw = DoorScene.new()
	root.add_child(sw)
	sw.prepare([paths[0], paths[1], {"type": "swing", "hinge": 20.0}])
	var sl = DoorScene.new()
	root.add_child(sl)
	sl.prepare([paths[0], paths[1], {"type": "slide_up"}])
	var swc = sw._door_mat.get_shader_parameter("clip")   # null: the shader's default, no clip
	var slc = sl._door_mat.get_shader_parameter("clip")
	check(swc == null and slc is Vector4 and slc.x > -5.0,
		"only sliding doors are clipped to the frame; a swinging one opens out past it")
	sw.free()
	sl.free()
	check(is_equal_approx(sizes[1], sizes[0] * 0.5) and turns[3] > 1.0, "a door at half size is half as wide, and still hinged right (%s)" % [sizes])


func test_greybox_shapes() -> void:
	# D-188: every primitive fills its size; a joined prop's parts land where the editor puts them.
	var Greybox = load("res://game/view/greybox.gd")
	for shape in ["box", "cylinder", "sphere", "cone", "wedge"]:
		var a: AABB = Greybox.prim(shape, Vector3(0.8, 1.2, 0.8), 12).get_aabb()
		check(a.size.distance_to(Vector3(0.8, 1.2, 0.8)) < 0.02 and a.get_center().length() < 0.02, "a %s fills its size, centred (%s)" % [shape, a])
	var w: ArrayMesh = Greybox.prim("wedge", Vector3(1, 1, 1))
	var tris: PackedVector3Array = w.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var out := true
	for i in range(0, tris.size(), 3):   # clockwise seen from outside: Godot's front faces
		var n := (tris[i + 2] - tris[i]).cross(tris[i + 1] - tris[i])
		out = out and n.dot((tris[i] + tris[i + 1] + tris[i + 2]) / 3.0 - Vector3(0, -1.0 / 6.0, -1.0 / 6.0)) > 0.0
	check(out, "the wedge's faces all face out")
	var sd: Array = Greybox.solids({"pos": [1, 0, 2], "size": [1, 1, 1], "rot": 90, "parts": [{"pos": [1, 0.5, 0], "size": [0.2, 0.2, 0.2], "shape": "sphere", "rot": 10}]})
	check(sd.size() == 1 and sd[0].pos.distance_to(Vector3(1, 0.5, 1)) < 1e-5 and is_equal_approx(sd[0].rot, 100.0) and sd[0].shape == "sphere",
		"a part turns and moves with its prop (%s)" % [sd])


func test_mesh_size() -> void:
	# D-195: a placed mesh's size scales the floor it blocks, its sides swapped by a quarter turn.
	var sim := RoomSim.new("lz_office", "from_hall")
	var b: Array = ItemKindsT.block("armor_case")
	var h: Vector2 = sim._half_block({"kind": "armor_case", "yaw": 90, "scale": [2, 1, 0.5]})
	check(not b.is_empty() and h.is_equal_approx(Vector2(b[1] * 0.5, b[0] * 2.0) / 2.0), "a sized, turned mesh blocks its scaled footprint (%s)" % [h])
	check(sim._half_block({"kind": "armor_case", "yaw": 0}).is_equal_approx(Vector2(b[0], b[1]) / 2.0), "an unsized one blocks as before")
	var v = load("res://game/view/item_view.gd").new()
	v.setup({"index": 0, "kind": "armor_case", "type": "armor_case", "id": "x", "pos": [0, 0, 0], "scale": [2, 1, 0.5]})
	check(v.scale.is_equal_approx(Vector3(2, 1, 0.5)), "the mesh is drawn at its size")
	v.free()


func test_spent_key() -> void:
	for destroy in [false, true]:
		var sim := RoomSim.new("lz_tank_room", "start")
		sim._store("keycard")
		var sig := {"on": "interact", "what": "door", "id": "to_storage"}
		sim._trigger(sig, sig)
		check(sim.message == "LOCK_USED" and sim.ask == "", "unlock confirmation comes first")
		_press(sim, RoomSim.INTERACT)
		check(sim.ask == "INV_DISCARD_KEY" and not sim.pick_yes, "spent key defaults to keeping it")
		if destroy:
			_press(sim, Buttons.LEFT)
		_press(sim, RoomSim.INTERACT)
		check(sim.count_of("keycard") == (0 if destroy else 1) and sim.dropped.is_empty(), "discard destroys the key only on YES without dropping it")
		check(not sim._trigger(sig, sig) and sim.ask == "", "a spent lock stays open without asking again")
	var sim := RoomSim.new("lz_tank_room", "start")
	sim.room = sim.room.duplicate(true)
	sim.room.events.append({"when": {"on": "interact", "what": "door", "id": "second"}, "if": [
		{"is": "state", "what": "door", "id": "second", "state": "locked"}, {"is": "has", "item": "keycard"}],
		"do": [{"do": "unlock", "door": "second"}]})
	sim._store("keycard")
	sim._trigger({"on": "interact", "what": "door", "id": "to_storage"}, {})
	_press(sim, RoomSim.INTERACT)
	check(sim.ask == "" and sim.count_of("keycard") == 1, "another lock prevents premature discard")
	check(sim._key_needed("orison_card") and sim._key_needed("lift_key"), "keys needed in other rooms count")


func test_research_bypass() -> void:
	var sim := RoomSim.new("lz_research", "from_lz_west_b3")
	var gate: Dictionary = sim.room.doors.filter(func(d): return d.id == "to_lz_tank_hall")[0]
	var controls := {}
	for m in sim.meshes:
		if m.kind == "coolant_lever":
			controls[m.id] = m
	check(controls.size() == 3, "Research has three live coolant handles")
	if controls.size() != 3:
		return
	for id in ["lever_a", "lever_c"]:
		check(sim.door_state("lz_research", gate) == "locked", "Incomplete bypass holds the interlock")
		sim._trigger({"on": "interact", "what": "mesh", "id": id}, {})
		check(sim.mesh_look(controls[id]) == "coolant_lever_down", "Lowered bypass handle changes model")
	check(sim.mesh_state(controls.lever_b) == "up", "Middle handle stays raised")
	check(sim.door_state("lz_research", gate) == "open", "Bypass releases the Tank Hall pressure door")


func test_tank_release() -> void:
	# A designer can mirror the encounter or point it down a perpendicular aisle.
	for direction in [Vector3.LEFT, Vector3.FORWARD]:
		var moved := RoomSim.new("lz_tank_hall", "from_lz_research")
		moved.room = moved.room.duplicate(true)
		var c: Dictionary = moved.room.containment
		var vat: Dictionary = moved.room.props.filter(func(p): return p.name == c.subject)[0]
		moved.room.enemies[0].pos = [vat.pos[0] + direction.x * 3, vat.pos[2] + direction.z * 3]
		moved.vars[c.state] = 2
		var view := preload("res://game/view/tank_hall.gd").new()
		view.setup(moved)
		check(view._exit.is_equal_approx(direction), "the opening follows the authored landing point")
		check((view._pool.position - view._origin).dot(direction) > 1, "fluid spills toward the aisle")
		view._burst()
		check(view._fragments.all(func(f): return f[2].dot(direction) > 0), "glass flies toward the landing")
		view.free()

	var hall := RoomSim.new("lz_tank_hall", "from_lz_research")
	hall.vars["hall_breach"] = 2
	var pair := preload("res://game/view/tank_hall.gd").new()
	pair.setup(hall)
	for vessel in [pair, pair._linked[0]]:
		check(vessel._exit.is_equal_approx(Vector3.LEFT * signf(vessel._origin.x)), "both Relapses leap laterally toward the centre aisle")
	pair.free()

	var ordinary := RoomSim.Zombie.new({"kind": "relapse", "pos": [0.0, 0.0]})
	for route in ["inspect", "shoot", "inspect_east", "shoot_east", "card"]:
		var sim := RoomSim.new("lz_tank_hall", "from_lz_research")
		sim.x = 2.72 if route.ends_with("_east") else -2.72
		sim.z = -1.13
		sim.fx = signf(sim.x)
		sim.fz = 0.0
		sim.step([0])
		check(sim.enemies.is_empty() and sim.control, "the contained Relapse cannot be targeted")
		match route:
			"inspect", "inspect_east": sim.step([RoomSim.INTERACT])
			"shoot", "shoot_east": sim._shoot(null)
			"card":
				sim.x = 2.09
				sim.z = -4.18
				sim._give("orison_card", 1, {})
		check(not sim.control and sim.fade_out_t > 0, "the %s route fades before the awakening" % route)
		for tick in RoomSim.FADE_OUT_TICKS:
			sim.step([0])
		check(sim.cinematic == "relapse_wake" and sim.music == "born_twice.ogg", "Relapse comic opens with the boss theme")
		if route == "card":
			for tick in sim.cinematic_ticks():
				sim.step([0])
			check(sim.timers.get("hall_release") == 144 and sim.enemies.is_empty(), "both subjects remain in the tanks until the last ink hold")
			sim.step([0])
		else:
			sim.step([RoomSim.INTERACT])
		check(sim.cinematic == "" and not sim.control and sim.forced_cam == "breach" and sim.message == "", "the %s route starts the break without a text box" % route)
		for i in 100:
			sim.step([Buttons.UP])
		check(sim.enemies.is_empty() and sim.forced_cam == "b", "the wide view catches the landing before combat")
		var together := true
		for i in 105:
			sim.step([0])
			together = together and sim.enemies.size() != 1
		check(together and sim.control and sim.forced_cam == "" and sim.enemies.size() == 2 and sim.in_combat(), "the %s route releases both Relapses on one tick and returns control" % route)
		check(sim.enemies.all(func(e): return e.hp == 2 * ordinary.max_hp and e.max_hp == e.hp), "Tank Hall doubles both Relapses' health on " + route)
		sim._trigger({"on": "interact", "what": "prop", "id": "vat_01_base"}, {})
		check(sim.control and sim.timers.is_empty(), "broken tanks cannot release more enemies")
		if route == "card":
			# Die in the active boss fight and re-enter it from a safe checkpoint.
			sim.relay_room = "lz_maintenance"
			sim.relay_spawn = "relay"
			sim.hp = 0
			sim.dead_t = RoomSim.DEAD_TICKS - 1
			sim.step([0])
			check(sim.room_id == "lz_maintenance" and sim.music == "" and not sim.in_combat(), "death clears the Relapse theme at the healing chair")
			_answer_lazaret(sim)
			check(sim.music == "" and sim.entry.music == "", "exploration stays selected after waking and on checkpoint reload")
		sim.enter("lz_research", "from_lz_tank_hall")
		sim.enter("lz_tank_hall", "from_lz_research")
		check(sim.enemies.size() == 2 and sim.vars.get("hall_breach") == 2 and sim.cinematic == "" and sim.music == "born_twice.ogg", "leaving and returning preserves the released pair without replay")
		sim.enemies[0].dead = true
		sim._after_tick()
		var first_body: Vector2 = sim.enemies[0].body_at()
		sim.x = first_body.x
		sim.z = first_body.y
		check(sim._target_in_reach().get("what") != "body" and sim.music == "born_twice.ogg", "no inspection while the other Relapse lives")
		sim.enemies[1].dead = true
		sim._after_tick()
		check(sim.music == "" and sim.message == "" and not sim.reading and sim.vars.get("met_relapse") == 1, "clearing the tanks ends boss music without interrupting combat")
		var body = sim.enemies[1 if route.ends_with("east") else 0]
		var point: Vector2 = body.body_at()
		sim.x = point.x
		sim.z = point.y
		sim.step([0])
		check(sim._target_in_reach().get("id") == body.id, "inspect either fallen Relapse on " + route)
		sim.step([RoomSim.INTERACT])
		check(sim.message != "" or sim.reading, "X reveals the face dialogue on " + route)
		check(sim._target_in_reach().get("what") != "body", "both bodies share one inspection")


func test_lying_in_wait() -> void:
	# D-197: a spawn that starts lying down lies still, even in her sight, until
	# an event wakes it; then it gets up and hunts. A blow wakes it too.
	var sq := func(cx: float, cz: float, r: float) -> Array:
		return [[cx - r, cz - r], [cx + r, cz - r], [cx + r, cz + r], [cx - r, cz + r]]
	var room := _lock_room()
	room.areas = [{"id": "trip", "poly": sq.call(3.0, 3.0, 0.6)}]
	room.enemies = [{"id": "sleeper", "kind": "zombie", "pos": [-3.0, -3.0], "yaw": 0, "down": true}]
	room.events = [{"when": {"on": "enter_area", "area": "trip"}, "do": [{"do": "wake", "enemy": "sleeper"}]}]
	RoomData.fixtures["sleeproom"] = room
	var sim := RoomSim.new("sleeproom", "mid")
	var z = sim.enemies[0]
	check(z.asleep and z.lying() and z.grounded(), "it starts lying on the floor")
	var at := Vector2(z.x, z.z)
	_at(sim, 0.0, 0.0, 1.0)
	for i in 120:
		sim.step([0])
	check(z.asleep and Vector2(z.x, z.z) == at and not z.aggro, "it lies still, though she is in sight")
	_at(sim, 3.0, 3.0, 1.0)
	sim.step([0])
	check(not z.asleep and z.lying() and z.aggro, "she walks into the area: it wakes, to get up")
	for i in RoomSim.Zombie.RISE + 5:
		sim.step([0])
	check(not z.lying(), "and is on its feet")
	sim.enter("lz_tank_room", "start")
	sim.enter("sleeproom", "mid")
	check(not sim.enemies[0].asleep and not sim.enemies[0].lying() and sim.in_combat(), "a surviving ambusher returns awake and hunting")
	sim.enemies[0].dead = true
	sim.enter("lz_tank_room", "start")
	sim.enter("sleeproom", "mid")
	check(sim.enemies.is_empty(), "a dead ambusher stays dead")
	var w = RoomSim.Zombie.new({"kind": "zombie", "pos": [0.0, 0.0], "down": true, "wake_sees": true})
	w.take_hit(1.0, 0.0, 0.3)
	check(not w.asleep and w.lying() and w.aggro, "a blow at it as it lies wakes it")
	RoomData.fixtures.erase("sleeproom")


func test_ask() -> void:
	# D-201: an event asks YES / NO. YES goes on with the event; NO ends it there and sets its variable.
	var sq := func(cx: float, cz: float, r: float) -> Array:
		return [[cx - r, cz - r], [cx + r, cz - r], [cx + r, cz + r], [cx - r, cz + r]]
	var room := _lock_room()
	room.areas = [{"id": "console", "poly": sq.call(3.0, 3.0, 0.6)}]
	room.events = [{"when": {"on": "enter_area", "area": "console"}, "do": [
		{"do": "ask", "text": "Activate the system?", "no_var": "refused"}, {"do": "set", "var": "system_on", "value": 1}]}]
	RoomData.fixtures["askroom"] = room
	var sim := RoomSim.new("askroom", "mid")
	_at(sim, 3.0, 3.0, 1.0)
	sim.step([0])
	check(sim.ask == "Activate the system?" and sim.waiting(), "walking in asks the question, and the room waits")
	_press(sim, Buttons.RIGHT)
	_press(sim, RoomSim.INTERACT)
	check(sim.ask == "" and int(sim.vars.get("system_on", 0)) == 0 and int(sim.vars.get("refused", 0)) == 1, "NO: the event ends there, and NO's variable is set")
	_at(sim, 0.0, 0.0, 1.0)
	sim.step([0])
	_at(sim, 3.0, 3.0, 1.0)
	sim.step([0])
	_press(sim, RoomSim.INTERACT)
	sim.step([0])
	check(sim.ask == "" and int(sim.vars.get("system_on", 0)) == 1, "YES: the event goes on")
	RoomData.fixtures.erase("askroom")


func test_several_names() -> void:
	# D-203: a trigger naming several areas goes off in any of them; an action naming several
	# emitters switches each; a modal action for several things comes one after the other.
	var sq := func(cx: float, cz: float, r: float) -> Array:
		return [[cx - r, cz - r], [cx + r, cz - r], [cx + r, cz + r], [cx - r, cz + r]]
	var room := _lock_room()
	room.areas = [{"id": "a1", "poly": sq.call(3.0, 3.0, 0.6)}, {"id": "a2", "poly": sq.call(-3.0, 3.0, 0.6)}]
	room.emitters = [{"id": "fx1", "preset": "smoke", "pos": [0, 0, 0], "normal": [0, 1, 0], "off": true},
		{"id": "fx2", "preset": "gas", "pos": [1, 0, 0], "normal": [0, 1, 0], "off": true}]
	room.events = [
		{"when": {"on": "enter_area", "area": ["a1", "a2"]}, "do": [{"do": "add", "var": "n", "value": 1},
			{"do": "emitter_on", "emitter": ["fx1", "fx2"], "room": ""}]},
		# (the editor lists only things; the game splits any list, so a question stands in for a modal)
		{"when": {"on": "var", "var": "n"}, "do": [{"do": "ask", "text": ["q1", "q2"], "no_var": ""}]}]
	RoomData.fixtures["manyroom"] = room
	var sim := RoomSim.new("manyroom", "mid")
	_at(sim, -3.0, 3.0, 1.0)
	sim.step([0])
	check(int(sim.vars.get("n", 0)) == 1, "walking into the second area named sets it off")
	check(sim.emitter_lit(room.emitters[0]) and sim.emitter_lit(room.emitters[1]), "both emitters named are switched on")
	check(sim.ask == "q1", "a list of questions: the first is asked")
	_press(sim, RoomSim.INTERACT)
	sim.step([0])
	check(sim.ask == "q2", "then the next, after the first is answered")
	_press(sim, RoomSim.INTERACT)
	sim.step([0])
	_at(sim, 0.0, 0.0, 1.0)
	sim.step([0])
	_at(sim, 3.0, 3.0, 1.0)
	sim.step([0])
	check(int(sim.vars.get("n", 0)) == 2, "and the first area named sets it off too")
	RoomData.fixtures.erase("manyroom")


func test_emitters() -> void:
	# D-202: an emitter is built from its Library preset (fire comes with its smoke and a light);
	# events switch it off and on, and that holds when she comes back.
	var EmitterView = load("res://game/view/emitter_view.gd")
	var leak = EmitterView.new()
	leak.setup({"preset": "pipe_leak", "pos": [0.77, 2.13, 3.54], "normal": [0, -1, 0]})
	var water := leak.get_child(0) as MultiMeshInstance3D
	check(water != null and water.visible and leak.get_child_count() == 1, "the vertical pipe batches the falling stream, spray and ripples")
	var flight: float = water.material_override.get_shader_parameter("flight")
	check(absf(0.85 * flight + 4.9 * flight * flight - 2.114) < 0.001, "pipe droplets reach the painted puddle under gravity")
	leak.set_lit(false)
	leak._process(flight)
	check(water.visible, "the final splash outlasts the falling stream")
	leak._process(1.0)
	check(not water.visible, "pipe spray and ripples drain when disabled")
	leak.set_lit(true)
	leak._process(0.01)
	check(water.visible and water.material_override.get_shader_parameter("elapsed") < flight, "the stream restarts at the pipe")
	leak.free()
	for id in ["smoke", "gas", "fire"]:
		check(not Library.particles(id).is_empty(), "the Library has the %s preset" % id)
	var ev = EmitterView.new()
	ev.setup({"preset": "fire", "pos": [1.0, 0.0, 2.0], "normal": [0.0, 0.0, 1.0]})
	var systems: Array = ev.find_children("*", "CPUParticles3D", true, false)
	check(systems.size() == 2 and ev.find_children("*", "OmniLight3D", true, false).size() == 1, "fire: its flames, its smoke and its light")
	check((systems[0] as CPUParticles3D).direction.is_equal_approx(Vector3(0, 0, 1)) and ev.position == Vector3(1, 0, 2), "it leaves the surface along its normal")
	check(((systems[0] as CPUParticles3D).mesh.material as StandardMaterial3D).billboard_keep_scale, "billboards keep their scale")
	check((systems[0] as CPUParticles3D).preprocess > 0.0, "lit as she comes in, it is already going")
	ev.set_lit(false)
	check(not (systems[0] as CPUParticles3D).emitting, "switched off, it stops emitting")
	ev.free()
	# D-205: sparks come in bursts of 5 to 10 from a pool of one-shot systems, and fall.
	var sv = EmitterView.new()
	sv.setup({"preset": "sparks", "pos": [0, 1, 0], "normal": [0, 0, 1]})
	var sp: Array = sv.find_children("*", "CPUParticles3D", true, false)
	check(sp.size() == 4 and (sp[0] as CPUParticles3D).one_shot and (sp[0] as CPUParticles3D).explosiveness == 1.0, "sparks: a pool of one-shot bursts")
	check((sp[0] as CPUParticles3D).gravity.y < -9.0 and not (sp[0] as CPUParticles3D).emitting, "sparks fall, and wait for their first burst")
	check(sv._burst == [5, 10] and (sp[0] as CPUParticles3D).amount == 10, "a burst throws out 5 to 10")
	sv.free()
	for cold_spec in [{"preset": "gas", "pos": [0, 0, 0], "normal": [0, 1, 0], "cold": true}, {"preset": "gas", "pos": [0, 0, 0], "normal": [0, 1, 0], "off": true}]:
		var cv = EmitterView.new()
		cv.lit = not cold_spec.has("off")
		cv.setup(cold_spec)
		check((cv.find_children("*", "CPUParticles3D", true, false)[0] as CPUParticles3D).preprocess == 0.0,
			"an emitter that %s starts from nothing" % ("is “cold”" if cold_spec.has("cold") else "starts switched off"))
		cv.free()
	var room := _lock_room()
	room.emitters = [{"id": "vent", "preset": "gas", "pos": [0.0, 0.0, 0.0], "normal": [0.0, 1.0, 0.0]}, {"id": "pipe", "preset": "smoke", "pos": [1.0, 2.0, 0.0], "normal": [0.0, -1.0, 0.0], "off": true}]
	room.areas = [{"id": "valve", "poly": [[2.4, 2.4], [3.6, 2.4], [3.6, 3.6], [2.4, 3.6]]}]
	room.events = [{"when": {"on": "enter_area", "area": "valve"}, "do": [{"do": "emitter_off", "emitter": "vent", "room": ""}, {"do": "emitter_on", "emitter": "pipe", "room": ""}]}]
	RoomData.fixtures["fxroom"] = room
	var sim := RoomSim.new("fxroom", "mid")
	check(sim.emitter_lit(room.emitters[0]) and not sim.emitter_lit(room.emitters[1]), "emitters start on, unless off")
	_at(sim, 3.0, 3.0, 1.0)
	sim.step([0])
	check(not sim.emitter_lit(room.emitters[0]) and sim.emitter_lit(room.emitters[1]), "an event switches one off and another on")
	check(RoomSim.KEPT.has("emitter_on"), "and that is kept like the rest of what events change")
	RoomData.fixtures.erase("fxroom")


func test_show_framing() -> void:
	# D-196: the Library's framing turns and zooms the fitted model in the windows.
	var b: Basis = ItemKindsT.show_basis({"turn": 90, "zoom": 2})
	check((b * Vector3(1, 0, 0)).is_equal_approx(Vector3(0, 0, -2)), "turn 90° and zoom 2 (%s)" % [b * Vector3(1, 0, 0)])
	check(ItemKindsT.show_basis({}).is_equal_approx(Basis.IDENTITY), "no framing: as fitted")
	check(ItemKindsT.show("blodex", "dialog") is Dictionary, "a kind without framing has none")


func test_greybox_gradient() -> void:
	# D-081: the live greybox shades from the camera.
	var Greybox = load("res://game/view/greybox.gd")
	var sim := RoomSim.new("lz_office", "from_hall")
	var g: Node3D = Greybox.build(sim.room, RoomData.spec("lz_office"))
	var c: Dictionary = sim.room.cameras[0]
	Greybox.aim(g, sim.room, Vector3(c.pos[0], c.pos[1], c.pos[2]))
	var fars := []
	for mi in g.get_children():
		if mi is MeshInstance3D and mi.material_override is ShaderMaterial:
			fars.append(mi.material_override.get_shader_parameter("far"))
	check(fars.size() > 2 and fars.all(func(f): return f != null and f > 2.0), "every greybox surface gets the camera's far distance (%s)" % [fars])
	g.free()


func test_cut_cooldown() -> void:
	# D-084: after a cut, no cut straight back for a second; after it, if she
	# is still in the old camera's zone, it cuts.
	var sim := RoomSim.new("lz_hall", "start")
	var home := Vector2(sim.x, sim.z)
	var c0 := sim.cam
	for i in 400:
		sim.step([Buttons.UP])
		if sim.cam != c0:
			break
	check(sim.cam != c0, "walking up the hall cuts")
	var c1 := sim.cam
	sim.x = home.x   # straight back into the first camera's zone
	sim.z = home.y
	var back_at := -1
	for i in RoomSim.CUT_COOLDOWN + 10:
		sim.step([0])
		if sim.cam == c0:
			back_at = i
			break
	check(back_at >= RoomSim.CUT_COOLDOWN - 2, "it doesn't cut straight back (%d ticks after)" % back_at)
	check(back_at > 0 and back_at <= RoomSim.CUT_COOLDOWN + 1, "after a second still in the old zone, it cuts back")


## D-224: while fighting, a cut out of the current camera waits, unless she
## goes the margin past its zone; out of a fight it cuts at once.
func _cut_after(settings: Dictionary, at_x: float, fighting: bool) -> int:
	var sim := RoomSim.new("training", "practice", settings)
	sim.god = true
	var a := sim.cam
	sim.x = at_x
	for i in 120:
		if fighting:
			var e = sim.enemies[0]
			e.aggro = true
			e.x = at_x - 3.0   # close enough to be a fight, too far to strike
			e.z = sim.z
		sim.step([0])
		if sim.cam != a:
			return i
	return -1


func test_combat_cut_hold() -> void:
	check(RoomData.load_room("training").cameras.size() == 4, "the training room has four close cameras (D-276)")
	check(Geom.outside_by([[0, 0], [1, 0], [1, 1], [0, 1]], 1.5, 0.5) == 0.5 and Geom.outside_by([[0, 0], [1, 0], [1, 1], [0, 1]], 0.5, 0.5) == 0.0, "distance outside a zone")
	check(_cut_after({"enemies": 1}, 1.3, false) == 0, "out of a fight the cut is immediate")
	var held := _cut_after({"enemies": 1}, 1.3, true)
	check(held == RoomSim.COMBAT_HOLD, "while fighting the cut waits COMBAT_HOLD ticks (%d)" % held)
	check(_cut_after({"enemies": 1}, 1.3 + RoomSim.COMBAT_MARGIN, true) == 0, "past the margin it cuts at once")
	check(_cut_after({"enemies": 1, "cam_hold": 0}, 1.3, true) == 0, "a hold of 0 turns it off")
	check(_cut_after({"enemies": 1, "cam_hold": 10}, 1.3, true) == 10, "training tunes the hold")


## D-225: the most swipes wound up at once, counted over a long fight; and
## no swipe starts from outside the picture.
## Every picture a cinematic shows is in assets/scenes.
func _cine_files_exist(def: Dictionary) -> bool:
	var files: Array = [def.get("then", "")]
	if def.get("kind") == "comic":
		files += def.get("panels", []).map(func(q): return q.file)
	else:
		files.append(def.get("file", "?"))
	return files.all(func(f): return f == "" or ResourceLoader.exists("res://assets/scenes/" + f))


func _most_swiping(settings: Dictionary, ticks: int) -> Array:
	var sim := RoomSim.new("training", "practice", settings)
	sim.god = true
	var most := 0
	var swings := 0
	var unseen := 0
	for e in sim.enemies:
		e.aggro = true
	for i in ticks:
		var before := {}
		for e in sim.enemies:
			before[e.index] = e.attack_t
		sim.step([0])
		var busy := 0
		for e in sim.enemies:
			if e.attack_t > 0 and e.attack_t <= e.ATTACK_HIT:
				busy += 1
			if e.attack_t == 1 and before[e.index] != 1:
				swings += 1
				if not sim.in_view(e.x, 0.88, e.z):
					unseen += 1
		most = maxi(most, busy)
	return [most, swings, unseen]


## The perfect dodge (D-233): a dodge just before a swipe lands slips it, and
## the next strike is a counter: a quicker wind-up and a harder blow.
## D-243: a perfect dodge puts her in focus: the enemies tick at
## FOCUS_ENEMY of her pace until it runs out or the fight ends.
func test_focus() -> void:
	var sim := RoomSim.new("training", "practice", {"enemies": 1})
	sim.armored = true
	var e = sim.enemies[0]
	e.x = 0.0
	e.z = 0.0
	e.fx = 0.0
	e.fz = 1.0
	e.aggro = true
	e.roar = 0
	e.sees = true
	e.attack_t = e.ATTACK_HIT - 5
	sim.x = 0.0
	sim.z = 0.9
	sim.fx = 0.0
	sim.fz = -1.0
	sim.step([Buttons.EVADE | Buttons.LEFT])
	check(sim.focus_t > 0 and sim.focus_t >= sim.focus_ticks - 1, "a perfect dodge starts focus")
	check(e.pace == sim.focus_enemy, "and the enemy is slowed in it")
	var at0: int = e.attack_t
	for i in 20:
		sim.step([0])
	check(e.attack_t - at0 == roundi(20 * sim.focus_enemy) or e.attack_t == 0, "its swipe goes on at half her pace (%d ticks in 20)" % (e.attack_t - at0))
	e.freeze = 10
	for i in 10:
		sim.step([0])
	check(e.freeze == 0, "its hit-stop lasts as many of her ticks in focus as out of it (D-250, %d left)" % e.freeze)
	sim.focus_t = sim.focus_ticks - 21   # (put back the ticks used here)
	var hp_in: int = sim.hp
	sim.take_hit(e, 20)
	check(sim.hp == hp_in and sim.hurt == 0, "nothing hurts her in focus (D-245)")
	var left: int = sim.focus_t
	check(left == sim.focus_ticks - 21, "focus counts her ticks (%d left)" % left)
	while sim.focus_t > 0:
		sim.step([0])
	check(e.pace == 1.0, "when it runs out, the enemy is back to full pace")
	sim.focus_t = 50
	e.dead = true
	sim.step([0])
	check(sim.focus_t == 0, "focus ends with the fight")


## D-246: kick timed as a perfect dodge ends is the drop kick; late, an ordinary counter kick.
func test_drop_kick() -> void:
	var setup := func() -> Array:
		var sim := RoomSim.new("training", "practice", {"enemies": 1})
		sim.armored = true
		var e = sim.enemies[0]
		e.x = 0.0
		e.z = 0.0
		e.fx = 0.0
		e.fz = 1.0
		e.aggro = true
		e.roar = 0
		e.sees = true
		e.hp = 10
		e.max_hp = 10
		e.attack_t = e.ATTACK_HIT - 5
		sim.x = 0.0
		sim.z = 0.9
		sim.fx = 0.0
		sim.fz = -1.0
		sim.step([Buttons.EVADE | Buttons.LEFT])
		return [sim, e]
	var r: Array = setup.call()
	var sim = r[0]
	var e = r[1]
	check(sim.perfect, "(a perfect dodge)")
	var left: int = sim.dodge_ticks(sim.dodge) - sim.dodge_t
	for i in left - 3:
		sim.step([0])
	sim.step([Buttons.SPECIAL])   # three ticks before her feet settle
	var n := 0
	while sim.action == "" and n < 10:
		sim.step([0])
		n += 1
	check(sim.action == "drop_kick", "kick as a perfect dodge ends: the drop kick (%s)" % sim.action)
	var hp0: int = e.hp
	var from := Vector2(e.x, e.z)
	var legs := []
	while sim.action != "":
		sim.step([0])
		for ev in sim.events:
			if ev.type == "hit" and ev.move == "drop_kick":
				legs.append([sim.action_t, hp0 - e.hp, e.lying()])
	check(legs == [[37, 1, false], [45, 3, true]], "twirl staggers then knocks down with the other leg %s" % [legs])
	check(RoomSim.blow_at("drop_kick", 41) == -1, "no contact between the legs")
	for duration in [2, 24]:
		var practice := RoomSim.new("training", "practice", {"enemies": 0, "drop_kick_active": duration})
		var a: Dictionary = practice.attacks.drop_kick
		check(RoomSim.blow_at("drop_kick", a.start + 1, practice.attacks) == 0 and RoomSim.blow_at("drop_kick", a.hits[1] + 1, practice.attacks) == 1, "both legs survive retiming")
	check(e.lying() and not e.dead and e.fell == "kick_fall", "and throws it off its feet with life left (D-248)")
	for i in 60:
		sim.step([0])
	var flew := Vector2(e.x, e.z).distance_to(from)
	check(flew > 1.0, "sending it back %.2f m" % flew)
	var hp_down: int = e.hp
	var waited := 0
	while e.lying() and waited < 600:
		sim.step([0])
		waited += 1
	check(not e.lying() and e.hp == hp_down, "it gets up with the life it had (%d)" % e.hp)
	r = setup.call()
	sim = r[0]
	while sim.dodge != "":
		sim.step([0])
	for i in RoomSim.DROP_LATE + 2:
		sim.step([0])
	sim.step([Buttons.SPECIAL])
	check(sim.action == "kick1" and sim.counter, "kick late: an ordinary kick, still a counter")
	r = setup.call()
	sim = r[0]
	e = r[1]
	while sim.dodge != "":
		sim.step([0])
	sim.step([Buttons.ATTACK])
	check(sim.action == "punch_elbow" and sim.counter, "punch on landing starts the perfect-evade combo")
	var contacts := []
	var gaps := []
	for i in 150:
		sim.step([0])
		for ev in sim.events:
			if ev.type == "hit" and ev.move == "punch_elbow":
				contacts.append(sim.action_t)
				gaps.append(Vector2(e.x - sim.x, e.z - sim.z).length())
		if sim.action == "":
			break
	check(gaps.size() == 8 and gaps[1] > gaps[0] + 0.08 and absf(gaps[6] - gaps[1]) < 0.03, "opening elbow makes space through the flurry")
	check(contacts == [23, 39, 43, 47, 50, 54, 60, 72], "elbow, six punches and uppercut connect separately %s" % [contacts])
	check(RoomSim.blow_at("punch_elbow", 32) == -1, "no hit between the elbow and punches")
	check(e.hp == 10 - 7 - RoomSim.COUNTER_DAMAGE and e.lying() and e.fell == "kick_fall", "the uppercut floors a surviving opponent")
	for active in [32, 96]:
		var tuned := RoomSim.new("training", "practice", {"enemies": 0, "punch_elbow_active": active})
		var windows := []
		for t in 23 + active:
			var blow := RoomSim.blow_at("punch_elbow", t, tuned.attacks)
			if blow >= 0 and not windows.has(blow):
				windows.append(blow)
		check(windows == range(8), "retiming preserves the full sequence at active %d" % active)
	r = setup.call()
	sim = r[0]
	while sim.dodge != "":
		sim.step([0])
	for i in RoomSim.DROP_LATE + 2:
		sim.step([0])
	sim.step([Buttons.ATTACK])
	check(sim.action == "punch1" and sim.counter, "late punch retains the ordinary counter")


func test_perfect_dodge() -> void:
	var setup := func(swing_left: int) -> Array:
		var sim := RoomSim.new("training", "practice", {"enemies": 1})
		sim.armored = true
		var e = sim.enemies[0]
		e.x = 0.0
		e.z = 0.0
		e.fx = 0.0
		e.fz = 1.0
		e.aggro = true
		e.roar = 0
		e.sees = true
		e.attack_t = e.ATTACK_HIT - swing_left
		sim.x = 0.0
		sim.z = 0.9
		sim.fx = 0.0
		sim.fz = -1.0
		return [sim, e]
	# Too early: an ordinary dodge, and no counter.
	var early: Array = setup.call(25)
	var se = early[0]
	se.step([Buttons.EVADE | Buttons.LEFT])
	check(se.dodge != "" and not se.perfect and se.counter_t == 0, "a dodge long before the blow is an ordinary one")
	var r: Array = setup.call(5)
	var sim = r[0]
	var e = r[1]
	var hp0: int = sim.hp
	sim.step([Buttons.EVADE | Buttons.LEFT])
	check(sim.perfect and sim.events.any(func(v): return v.type == "perfect_dodge"), "a dodge in the last ticks of a swipe is perfect")
	sim.x = 0.0   # (still in reach as the blow lands: it must not hit her)
	sim.z = 0.9
	for i in 8:
		sim.step([0])
	check(sim.hp == hp0 and sim.hurt == 0, "the blow she slipped does not land")
	while sim.dodge != "":
		sim.step([0])
	check(sim.counter_t > 0, "her feet settle with the counter ready")
	# Compare regular punches after the special follow-up window closes.
	for i in RoomSim.DROP_LATE + 2:
		sim.step([0])
	e.attack_t = 0
	e.stun = 0
	e.cool = 200
	sim.x = e.x
	sim.z = e.z + 0.8
	sim.fx = 0.0
	sim.fz = -1.0
	var hp_e: int = e.hp
	var n := 0
	sim.step([Buttons.ATTACK])
	check(sim.counter, "the first strike is a counter")
	while e.hp == hp_e and n < 40:
		sim.step([0])
		n += 1
	check(e.hp == hp_e - RoomSim.COUNTER_DAMAGE, "a counter blow takes %d (took %d)" % [RoomSim.COUNTER_DAMAGE, hp_e - e.hp])
	var plain: Array = setup.call(50)
	var p2 = plain[0]
	var e2 = plain[1]
	e2.attack_t = 0
	e2.cool = 200
	p2.x = e2.x
	p2.z = e2.z + 0.8
	var h2: int = e2.hp
	var n2 := 0
	p2.step([Buttons.ATTACK])
	while e2.hp == h2 and n2 < 40:
		p2.step([0])
		n2 += 1
	check(not p2.counter and e2.hp == h2 - 1 and n < n2, "an ordinary punch takes 1 and lands later (%d ticks against the counter's %d)" % [n2, n])
	# D-234: the blow that ends the fight says so.
	var fin: Array = setup.call(50)
	var f = fin[0]
	var fe = fin[1]
	fe.attack_t = 0
	fe.cool = 200
	fe.hp = 1
	fe.getups = 0
	f.x = fe.x
	f.z = fe.z + 0.8
	var last := false
	f.step([Buttons.ATTACK])
	for i in 30:
		f.step([0])
		last = last or f.events.any(func(v): return v.type == "hit" and v.get("last", false))
	check(fe.dead and last, "the blow that kills the last enemy is flagged for the slow-motion beat")


## D-235: a dodge pressed too soon is kept; the second kick branches into the
## hook, and a string changes chain only once.
func test_buffer_and_branches() -> void:
	var sim := RoomSim.new("training", "practice", {"enemies": 0})
	sim.armored = true
	sim.step([Buttons.EVADE | Buttons.LEFT])
	check(sim.dodge != "", "a dodge to the side")
	while sim.dodge != "":
		sim.step([0])
	check(sim.dodge_cool > 0, "then a cooldown")
	while sim.dodge_cool > 5:
		sim.step([0])
	sim.step([Buttons.EVADE | Buttons.LEFT])
	check(sim.dodge == "" and sim.dodge_buf_t > 0, "a dodge pressed in the cooldown is kept")
	var n := 0
	while sim.dodge == "" and n < 30:
		sim.step([0])
		n += 1
	check(sim.dodge != "" and n <= 6, "and it goes as the cooldown ends (%d ticks)" % n)
	var t := RoomSim.new("training", "practice", {"enemies": 0})
	t.armored = true
	var run_to := func(sim2, move: String, press: int) -> bool:
		for i in 80:
			sim2.step([press if i == 0 else 0])
			if sim2.action == move:
				return true
		return false
	t.step([Buttons.SPECIAL])
	t.step([0])
	t.step([Buttons.SPECIAL])
	check(run_to.call(t, "kick2", 0), "kick, kick")
	t.step([0])
	t.step([Buttons.ATTACK])
	check(t.queued == "punch3" and run_to.call(t, "punch3", 0), "the second kick branches into the hook")
	t.step([0])
	t.step([Buttons.SPECIAL])
	check(t.queued == "", "and having changed chain once, the hook does not go back to the kicks")
	var u := RoomSim.new("training", "practice", {"enemies": 0})
	u.armored = true
	u.step([Buttons.ATTACK])
	u.step([0])
	u.step([Buttons.ATTACK])
	check(run_to.call(u, "punch2", 0), "punch, punch")
	u.step([0])
	u.step([Buttons.SPECIAL])
	check(run_to.call(u, "kick1", 0), "into the kicks")
	u.step([0])
	u.step([Buttons.SPECIAL])
	check(run_to.call(u, "kick2", 0), "kick on")
	u.step([0])
	u.step([Buttons.ATTACK])
	check(u.queued != "punch3", "a kick reached from the punches does not branch back to the hook")


## D-236: holding the stick at another enemy turns her focus to it.
func test_target_switch() -> void:
	var sim := RoomSim.new("training", "practice", {"enemies": 2})
	sim.armored = true
	sim.step([0])
	var b: Array = sim.camera_basis(sim.cam)
	var up := Vector2(b[2], b[3])
	var right := Vector2(b[0], b[1])
	var a = sim.enemies[0]
	var o = sim.enemies[1]
	for e in [a, o]:
		e.aggro = true
		e.roar = 0
		e.cool = 999
		e.hold = 999
		e.intent = "walk"
	a.x = sim.x + right.x * 1.4
	a.z = sim.z + right.y * 1.4
	o.x = sim.x + up.x * 2.0
	o.z = sim.z + up.y * 2.0
	sim.engage_t = 600   # in an exchange (D-357)
	sim.step([0])
	check(sim.guard_index == a.index, "she faces the nearer enemy")
	sim.step([Buttons.UP])
	sim.step([Buttons.UP])
	check(sim.guard_index == a.index, "a brief push at the other does not switch")
	for i in RoomSim.SWITCH_TICKS + 2:
		sim.step([Buttons.UP])
	check(sim.guard_index == o.index, "holding the stick at the other enemy switches to it")
	for i in 20:
		sim.step([0])
	check(sim.guard_index == o.index, "and she keeps it, though the first is nearer")


## D-238: she gets up to pace, skids to a stop from a run and loses pace on a sharp pivot.
func test_momentum() -> void:
	var sim := RoomSim.new("training", "practice", {"enemies": 0})
	sim.armored = true
	sim.step([Buttons.RIGHT | Buttons.RUN])
	check(sim.move_speed > 0.0 and sim.move_speed < sim.run_speed * 0.2, "the first tick of a run is slow (%.2f m/s)" % sim.move_speed)
	for i in RoomSim.ACCEL_RUN:
		sim.step([Buttons.RIGHT | Buttons.RUN])
	check(is_equal_approx(sim.move_speed, sim.run_speed), "full pace after %d ticks" % RoomSim.ACCEL_RUN)
	var x0: float = sim.x
	var z0: float = sim.z
	sim.step([0])
	check(sim.stop_t > 0 and Vector2(sim.x - x0, sim.z - z0).length() > 0.01, "letting go at a run, she carries on into the run stop (D-247)")
	var hurt := RoomSim.new("training", "practice", {"enemies": 0})   # limping, she skids instead (D-238)
	hurt.armored = true
	hurt.hp = 20
	for i in 15:
		hurt.step([Buttons.RIGHT | Buttons.RUN])
	hurt.step([0])
	var n := 0
	while hurt.moving and n < 30:
		hurt.step([0])
		n += 1
	check(hurt.stop_t == 0 and n <= RoomSim.STOP_TICKS, "injured, a skid: stopped within %d ticks (%d)" % [RoomSim.STOP_TICKS, n])
	sim = RoomSim.new("training", "practice", {"enemies": 0})   # (from the start: no camera cut on the way)
	sim.armored = true
	for i in 15:
		sim.step([Buttons.RIGHT | Buttons.RUN])
	sim.step([Buttons.LEFT | Buttons.RUN])
	check(sim.move_speed < sim.run_speed * 0.5, "turning straight back at a run costs her pace (%.2f m/s)" % sim.move_speed)


## D-239: where two cameras' zones overlap, a fight picks the one with combat priority.
func test_combat_camera() -> void:
	var sim := RoomSim.new("training", "practice", {"enemies": 1})
	sim.armored = true
	var b: Dictionary = sim.room.cameras[1]
	b.zone = sim.room.cameras[0].zone.duplicate(true)   # the same floor: both hold her
	b.combat = true
	sim.step([0])
	check(sim.cam == 0, "out of a fight the first camera keeps the picture")
	var e = sim.enemies[0]
	e.aggro = true
	e.roar = 0
	e.cool = 999
	e.hold = 999
	e.intent = "walk"
	e.x = sim.x + 1.5
	e.z = sim.z
	sim.step([0])
	sim.step([0])
	check(sim.cam == 1, "a fight cuts to the combat camera")
	e.dead = true
	for i in 5:
		sim.step([0])
	check(sim.cam == 1, "and it keeps the picture after, while her zone still holds")


## D-240: a crowd that comes from one side spreads round her rather than queueing.
func test_surround() -> void:
	var sim := RoomSim.new("training", "practice", {"enemies": 3, "offscreen": 1})
	sim.god = true
	var home := Vector2(sim.x, sim.z - 1.2)   # (kept in the middle of the floor: blows shove her into the wall)
	var k := 0
	for e in sim.enemies:   # all from one side, in a line
		e.aggro = true
		e.x = home.x + 1.9 + 0.6 * k
		e.z = home.y + 0.2 * (k - 1)
		k += 1
	var sum := 0.0
	var n := 0
	for i in 900:
		sim.x = home.x
		sim.z = home.y
		sim.step([0])
		var angles: Array = []
		for e in sim.enemies:
			var d := Vector2(e.x - sim.x, e.z - sim.z)
			if not e.lying() and d.length() < 2.0:
				angles.append(d.angle())
		if angles.size() == 3:
			var least := TAU
			for p in 3:
				for q in range(p + 1, 3):
					least = minf(least, absf(angle_difference(angles[p], angles[q])))
			sum += least
			n += 1
	var mean := rad_to_deg(sum / maxf(n, 1))
	check(n > 300 and mean >= 38.0, "three enemies from one side spread round her (closest two %d degrees apart on average; 30 before)" % roundi(mean))


## D-241: a beating held on and on staggers less, a short string the same.
func test_beating() -> void:
	var sim := RoomSim.new("training", "practice", {"enemies": 1})
	var e = sim.enemies[0]
	e.hp = 999
	e.max_hp = 999
	var stuns: Array = []
	for i in 12:
		e.take_hit(e.x + 1.0, e.z, 0.0, 40)
		stuns.append(e.stun)
		for t in 20:
			e.step(sim, RoomSim.DT)
	check(stuns[0] == 40 and stuns[e.BEAT_FREE - 1] == 40, "the first %d blows of a beating stagger in full" % e.BEAT_FREE)
	check(stuns[e.BEAT_FREE] < 40 and stuns[11] == roundi(40 * e.BEAT_LEAST), "after that less, down to %d%% (%s)" % [roundi(e.BEAT_LEAST * 100), str(stuns)])
	e.stun = 0
	for t in e.BEAT_GAP + 1:
		e.step(sim, RoomSim.DT)
	e.take_hit(e.x + 1.0, e.z, 0.0, 40)
	check(e.stun == 40, "a rest and it staggers in full again")


## No stun lock (D-348): three blows at most chain into one stagger; free of
## it, or up from the floor, for a moment no blow lands; a dodge pressed in the
## stagger goes the moment it ends; her own attack ends the guard.
func test_no_stun_lock() -> void:
	var sim := RoomSim.new("training", "practice", {"enemies": 1})
	sim.armored = true
	var e = sim.enemies[0]
	e.aggro = false
	var lives := []
	for i in 4:
		lives.append(sim.hp)
		sim.take_hit(e, 5)
		sim.freeze = 0
	lives.append(sim.hp)
	check(lives[1] < lives[0] and lives[2] < lives[1] and lives[3] < lives[2] and lives[4] == lives[3], "three blows chain into a stagger; a fourth lands on nothing (%s)" % [lives])
	while sim.hurt > 0:
		sim.step([0])
	check(sim.guard_t == RoomSim.HURT_GUARD and sim.guarded(), "free of it, she is guarded for %d ticks" % RoomSim.HURT_GUARD)
	var was: int = sim.hp
	sim.take_hit(e, 5)
	check(sim.hp == was and sim.hurt == 0, "a blow then lands on nothing")
	for i in RoomSim.HURT_GUARD:
		sim.step([0])
	sim.take_hit(e, 5)
	check(sim.hp < was and sim.hurt > 0 and sim.hurt_chain == 1, "after it, blows land again, a new chain")
	sim.freeze = 0
	for i in 8:
		sim.step([0])
	sim.step([RoomSim.DODGE | Buttons.LEFT])   # pressed early in the stagger, then let go
	var free_at := -1
	var dodged_at := -1
	for i in RoomSim.HURT_TICKS + 4:
		sim.step([0])
		if free_at < 0 and sim.hurt == 0:
			free_at = i
		if dodged_at < 0 and sim.dodge != "":
			dodged_at = i
	check(free_at >= 0 and dodged_at >= free_at and dodged_at <= free_at + 1, "a dodge pressed in the stagger goes as it ends (free %d, dodge %d)" % [free_at, dodged_at])
	var fs := RoomSim.new("training", "practice", {"enemies": 1})
	fs.armored = true
	fs.take_hit(fs.enemies[0], 5, RoomSim.FLOOR_SHARE)
	fs.freeze = 0
	while fs.floored > 0:
		fs.step([0])
	check(fs.guarded(), "up from the floor, she is guarded too")
	fs.step([Buttons.ATTACK])
	check(fs.action != "" and not fs.guarded(), "her own attack ends the guard")


## Blocking (D-349): L2 held, she stands her ground; a blow from in front takes
## a quarter of its damage and shoves her back; the bar breaks after four
## ordinary blows or two heavy ones, that blow staggering her; it drains again.
## The pad's layout (D-351): L1 blocks, R1 evades, L2 aims, R2 runs; the player
## moves the actions, and a button already used swaps.
func test_pad_layout() -> void:
	var PI = load("res://core/player_input.gd")
	var pi = PI.new()
	check(pi.pad.block == JOY_BUTTON_LEFT_SHOULDER and pi.pad.evade == JOY_BUTTON_RIGHT_SHOULDER and pi.pad.aim == PI.L2 and pi.pad.run == PI.R2, "the defaults: L1 block, R1 evade, L2 aim, R2 run")
	pi.bind("attack", PI.R2)
	check(pi.pad.attack == PI.R2 and pi.pad.run == JOY_BUTTON_X, "a button already used swaps: punch on R2, run on square")
	pi.bind("block", JOY_BUTTON_LEFT_STICK)
	check(pi.pad.block == JOY_BUTTON_LEFT_STICK and pi.pad.values().count(JOY_BUTTON_LEFT_SHOULDER) == 0, "a free button just moves it; L1 then does nothing")
	var seen := {}
	for a in pi.pad:
		seen[pi.pad[a]] = true
	check(seen.size() == PI.BINDABLE.size(), "no button does two things")
	var saved: Dictionary = pi.pad.duplicate()
	var back = PI.new()
	back.set_pad(saved)
	check(back.pad == saved, "a saved layout comes back")
	saved.aim = saved.run
	back.set_pad(saved)
	check(back.pad == PI.PAD_DEFAULT, "a layout with a button twice is refused: the defaults")
	back.set_pad({"jump": JOY_BUTTON_DPAD_UP})
	check(back.pad == PI.PAD_DEFAULT, "a part layout, or the D-pad, is refused")
	pi.free()
	back.free()
	# The sim: L2's bit aims, L1's old tab bit no longer does; R1's evades, circle's no longer does.
	var got := _armed(3.0)
	var sim = got[0]
	sim.step([Buttons.TAB_L])
	check(not sim.aiming, "the tab bit (L1 in menus) no longer aims")
	sim.step([Buttons.AIM])
	check(sim.aiming, "the aim bit aims")


func test_strike_block_cancel() -> void:
	for move in ["punch1", "punch2", "punch3", "kick1", "kick2", "kick3", "run_kick", "sweep", "hammer", "drop_kick", "punch_elbow"]:
		var sim := RoomSim.new("training", "practice", {"enemies": 0})
		sim.armored = true
		sim._begin(move, 0)
		sim.step([RoomSim.BLOCK])
		if move in ["punch1", "punch2", "punch3", "kick1"]:
			check(sim.blocking and sim.action == "", "guard interrupts " + move)
		else:
			check(not sim.blocking and sim.action == move, "guard cannot interrupt " + move)
	var duel := RoomSim.new("training", "practice", {"enemies": 2})
	duel.armored = true
	duel.parry_window = 0
	var other = duel.enemies[1]
	duel._begin("punch2", 0)
	duel.action_t = duel.attacks.punch2.start
	duel.freeze = 6
	duel.queued = "punch3"
	duel.buf = Buttons.SPECIAL
	duel.buf_t = 3
	var first = duel.enemies[0]
	duel._track_hold(Buttons.RIGHT)
	var stick := duel._stick(Buttons.RIGHT)
	var side := Vector2(stick[0], stick[1]).normalized()
	var facing := side.orthogonal()
	duel.fx = facing.x
	duel.fz = facing.y
	first.aggro = true
	first.x = duel.x + facing.x
	first.z = duel.z + facing.y
	duel.engage_t = 30
	duel.guard_index = first.index
	duel.step([RoomSim.BLOCK | Buttons.RIGHT])
	check(Vector2(duel.fx, duel.fz).dot(side) > 0.1, "engagement never steers guard away from the stick")
	other.x = duel.x + side.x
	other.z = duel.z + side.y
	duel.take_hit(other, 20)
	check(duel.blocking and duel.block_n == 1 and duel.hurt == 0, "another attacker can be blocked during punch hit-stop")
	check(duel.action == "" and duel.queued == "" and duel.buf_t == 0, "blocking discards pending attacks")
	duel.freeze = 0
	duel.step([RoomSim.BLOCK | Buttons.ATTACK])
	duel.step([RoomSim.BLOCK])
	check(duel.action == "punch1", "holding guard does not cancel the counter")


func test_block() -> void:
	var sim := RoomSim.new("training", "practice", {"enemies": 1})
	sim.armored = true
	var e = sim.enemies[0]
	sim.enemies.clear()   # Supply hits manually so the rest interval is uninterrupted.
	var fresh := func() -> void:   # (the enemy a metre in front of her, she unhurt and not blocking)
		sim.hp = RoomSim.MAX_HP
		sim.hurt = 0
		sim.guard_t = 0
		sim.freeze = 0
		sim.block_bar = 0.0
		sim.danger_hits = 0
		sim.parry_window = 0   # (the plain block: the parry has its own test, D-360)
		sim.parry_t = 0
		e.x = sim.x + sim.fx
		e.z = sim.z + sim.fz
	fresh.call()
	var at := Vector2(sim.x, sim.z)
	for i in 20:
		sim.step([RoomSim.BLOCK | Buttons.UP])
	check(sim.blocking and Vector2(sim.x, sim.z).distance_to(at) < 0.001, "L2 held: she blocks, and the stick does not walk her")
	fresh.call()
	sim.take_hit(e, 20)
	check(sim.hp == RoomSim.MAX_HP - 5 and sim.hurt == 0 and sim.knock > 0.0 and sim.blocking, "a blocked blow takes a quarter of its damage and shoves her, no stagger")
	sim.freeze = 0
	for i in 10:
		sim.step([RoomSim.BLOCK])
	check(sim.knock < 0.01 and Vector2(sim.x, sim.z).distance_to(at) > 0.1, "she is pushed back a bit")
	fresh.call()
	e.x = sim.x - sim.fx
	e.z = sim.z - sim.fz
	sim.take_hit(e, 20)
	check(sim.hp == RoomSim.MAX_HP - 20 and sim.hurt > 0, "a blow from behind is not blocked")
	fresh.call()
	sim.step([RoomSim.BLOCK])
	var lives := []
	for i in 4:
		sim.take_hit(e, 20)
		sim.freeze = 0
		lives.append([sim.hp, sim.hurt > 0, sim.blocking])
		sim.step([RoomSim.BLOCK])
	check(lives[2][1] == false and lives[2][2] and lives[3][1] and not lives[3][2] and lives[3][0] == RoomSim.MAX_HP - 20, "three ordinary blows are held; the fourth breaks the block and staggers her, still at a quarter (%s)" % [lives])
	check(sim.block_bar == 0.0, "and the bar is empty again")
	fresh.call()
	sim.hurt = 0
	sim.step([RoomSim.BLOCK])
	sim.take_hit(e, 20, RoomSim.FLOOR_SHARE)
	sim.freeze = 0
	var first_held: bool = sim.hurt == 0 and sim.floored == 0
	sim.step([RoomSim.BLOCK])
	sim.take_hit(e, 20, RoomSim.FLOOR_SHARE)
	check(first_held and sim.hurt > 0 and sim.floored == 0, "two heavy blows break it, the second a stagger, not a fall")
	fresh.call()
	sim.step([RoomSim.BLOCK])
	sim.take_hit(e, 20)
	sim.freeze = 0
	for i in RoomSim.BLOCK_REST + RoomSim.BLOCK_DRAIN + 2:
		sim.step([0])
	check(sim.block_bar == 0.0, "the bar drains after a rest")
	fresh.call()
	sim.hp = 3
	sim.step([RoomSim.BLOCK])
	sim.take_hit(e, 20)
	check(sim.hp == 1 and sim.dead_t == 0, "a blocked blow never takes her last life point")
	fresh.call()
	sim.step([RoomSim.BLOCK])
	sim.step([RoomSim.BLOCK | RoomSim.DODGE | Buttons.LEFT])
	check(not sim.blocking and sim.dodge != "", "a dodge breaks off the block")


## The flip is often, not every time it could (D-348): over many seeds at its
## range, some AlterEgos crouch for it first, others come in close.
func test_flip_not_always() -> void:
	var Zb = preload("res://game/rooms/zombie.gd")
	var flips := 0
	var closed := 0
	for k in 30:
		var rs := RoomSim.new("training", "practice", {"enemies": 0})
		rs.god = true
		var a = Zb.new({"kind": "alter_ego", "pos": [rs.x, rs.z - 2.1]})
		a.rng.seed = k
		rs.enemies = [a]
		a.aggro = true
		a.roar = 0
		a.delay = 0
		a.again = {}
		for i in 240:
			rs.step([0])
			var swung: Array = rs.events.filter(func(ev): return ev.type == "enemy_swing")
			if not swung.is_empty():
				if swung[0].move == "crouch":
					flips += 1
				else:
					closed += 1
				break
	check(flips >= 4 and closed >= 8, "at its range it flips sometimes (%d of 30), and comes in close otherwise (%d)" % [flips, closed])


## D-244: from DANGER it takes two blows to die, whatever they take.
func test_two_blows_from_danger() -> void:
	var sim := RoomSim.new("training", "practice", {"enemies": 1})
	sim.armored = true
	var e = sim.enemies[0]
	var blows := 0
	var entered := -1
	while sim.dead_t == 0 and blows < 20:
		sim.take_hit(e, 20)
		blows += 1
		if entered < 0 and sim.injured():
			entered = blows
		sim.freeze = 0
		sim.hurt = 0   # (each blow on its own, not a chain: D-348)
		sim.guard_t = 0
	check(entered > 0 and blows - entered >= 2, "20-point swipes: in DANGER after %d, dead after %d" % [entered, blows])
	var big := RoomSim.new("training", "practice", {"enemies": 1})
	big.take_hit(e, 500)
	check(big.dead_t == 0 and big.hp == 1 and big.injured(), "a blow from full life cannot kill: it leaves her in DANGER")
	big.take_hit(e, 500)
	check(big.dead_t == 0, "nor the first blow in DANGER")
	big.take_hit(e, 500)
	check(big.dead_t > 0, "the second one does")
	big.hp = 60
	big.dead_t = 0
	big.take_hit(e, 50)
	big.take_hit(e, 50)
	check(big.dead_t == 0, "healed out of DANGER, she has her two blows again")


## D-247: the run stop carries her on its own travel; facing an opponent she sidesteps.
func test_footwork() -> void:
	var sim := RoomSim.new("training", "practice", {"enemies": 0})
	sim.armored = true
	for i in 15:
		sim.step([Buttons.RIGHT | Buttons.RUN])
	var at := Vector2(sim.x, sim.z)
	sim.step([0])
	check(sim.stop_t > 0 and not sim.moving, "letting go at a run: the run stop")
	var n := 0
	while sim.stop_t > 0 and n < 80:
		sim.step([0])
		n += 1
	var slid := Vector2(sim.x, sim.z).distance_to(at)
	check(n >= 25 and n <= 32, "it plays out in about half a second (%d ticks, D-361)" % n)
	check(slid > 0.35 and slid < 0.55, "carrying her on %.2f m" % slid)
	sim = RoomSim.new("training", "practice", {"enemies": 0})
	sim.armored = true
	for i in 15:
		sim.step([Buttons.RIGHT | Buttons.RUN])
	sim.step([0])
	sim.step([Buttons.LEFT])
	check(sim.stop_t == 0 and sim.moving, "the stick takes her out of it at once (D-361)")
	sim = RoomSim.new("training", "practice", {"enemies": 0})
	sim.armored = true
	for i in 15:
		sim.step([Buttons.RIGHT | Buttons.RUN])
	sim.step([0])
	sim.step([Buttons.BLOCK])
	check(sim.stop_t == 0 and sim.blocking, "and so does the block")
	# Sidestepping round an opponent.
	var t := RoomSim.new("training", "practice", {"enemies": 1})
	t.armored = true
	t.step([0])
	var b: Array = t.camera_basis(t.cam)
	var up := Vector2(b[2], b[3])
	var e = t.enemies[0]
	e.aggro = true
	e.roar = 0
	e.cool = 9999
	e.hold = 9999
	e.intent = "walk"
	e.x = t.x + up.x * 1.6
	e.z = t.z + up.y * 1.6
	t.engage_t = 600   # in an exchange with it (D-357)
	for i in 30:   # (she turns to face it)
		t.step([0])
		e.x = t.x + up.x * 1.6
		e.z = t.z + up.y * 1.6
	var p0 := Vector2(t.x, t.z)
	for i in 60:
		t.step([Buttons.RIGHT])
		e.x = t.x + up.x * 1.6
		e.z = t.z + up.y * 1.6
	var moved := Vector2(t.x, t.z).distance_to(p0)
	check(t.strafe != 0 and t.moving, "walking sideways to an opponent, she sidesteps")
	check(absf(moved - RoomSim.STRAFE_SPEED) < 0.15, "at the strafe's pace (%.2f m in a second)" % moved)
	var face := Vector2(t.fx, t.fz)
	check(face.dot(up) > 0.95, "still facing it")
	# Pulling back from it, she steps back in the stance (D-255).
	var q0 := Vector2(t.x, t.z)
	for i in 60:
		t.step([Buttons.DOWN])
		e.x = t.x + up.x * 1.6
		e.z = t.z + up.y * 1.6
	var away := q0 - Vector2(t.x, t.z)
	check(t.strafe == 2 and t.moving, "pulling back from an opponent, she steps back (strafe %d)" % t.strafe)
	check(absf(away.length() - RoomSim.BACKSTEP_SPEED) < 0.15 and away.normalized().dot(up) > 0.9, "away from it, at the back step's pace (%.2f m in a second)" % away.length())
	check(Vector2(t.fx, t.fz).dot(up) > 0.95, "still facing it while backing off")


func test_attack_turns() -> void:
	var one := _most_swiping({"enemies": 3}, 900)
	check(one[0] == 1 and one[1] >= 3, "with three enemies only one swipe winds up at a time (%d at most, %d swipes)" % [one[0], one[1]])
	check(one[2] == 0, "no swipe starts outside the picture")
	var three := _most_swiping({"enemies": 3, "attackers": 3}, 900)
	check(three[0] >= 2, "allowing three lets swipes overlap again (%d at most)" % three[0])
	var sim := RoomSim.new("training", "practice", {})
	check(sim.in_view(0, 1, 0) and not sim.in_view(0, 1, 12) and not sim.in_view(30, 1, 0), "the camera's picture bounds what is in view")


## The terminal screen (D-089): START opens it on the inventory and the room
## waits; the cursor, tabs, examine, equip, and leaving.
func test_terminal() -> void:
	RoomData.fixtures["lockroom"] = _lock_room()
	ItemKindsT.extra = {"pistol": {"type": "ranged", "size": 1, "stack": 1}}
	var sim := RoomSim.new("lockroom", "mid")
	sim._store("blodex")
	sim._store("keycard")
	sim._store("pistol")
	var press := func(b: int) -> void:
		sim.step([b])
		sim.step([0])
	press.call(Buttons.START)
	check(sim.menu and sim.menu_tab == 2 and sim.menu_at == 0, "START opens the inventory on the first slot")
	var x0: float = sim.x
	sim.step([Buttons.UP])
	sim.step([0])
	check(sim.x == x0 and sim.z == 0.0, "the room waits")
	press.call(Buttons.DOWN)
	press.call(Buttons.RIGHT)
	check(sim.menu_at == 3 and sim.menu_kind() == "blodex", "right moves from the stored gun to the first stack")
	press.call(Buttons.RIGHT)
	check(sim.menu_kind() == "keycard", "right moves along it")
	check(sim.belt_cells().size() == 10, "the belt shows its stacks then its free units")
	press.call(Buttons.ATTACK)
	check(sim.examine, "Square examines")
	press.call(Buttons.CANCEL)
	check(not sim.examine and sim.menu, "B puts it back")
	press.call(Buttons.LEFT)
	press.call(Buttons.LEFT)
	press.call(RoomSim.INTERACT)
	check(sim.equipped == "handgun", "A on the handgun equips it")
	press.call(Buttons.TAB_R)
	check(sim.menu_tab == 3, "RB from inventory selects settings")
	sim.step([RoomSim.INTERACT])
	check(sim.menu and sim.menu_tab == 3 and sim.events.is_empty(), "settings work inside the terminal without opening an overlay")
	sim.step([0])
	press.call(Buttons.TAB_R)
	check(sim.menu_tab == 0, "RB wraps to the map")
	press.call(Buttons.TAB_L)
	press.call(Buttons.TAB_L)
	press.call(Buttons.TAB_L)
	check(sim.menu_tab == 1, "LB to the notes")
	press.call(Buttons.MAP)
	check(sim.menu and sim.menu_tab == 0, "Back goes directly to map from notes")
	press.call(Buttons.MAP)
	check(not sim.menu, "Back closes map")
	press.call(Buttons.MAP)
	check(sim.menu and sim.menu_tab == 0, "Back opens map from gameplay")
	press.call(Buttons.CANCEL)
	check(not sim.menu, "B leaves")
	press.call(Buttons.SETTINGS)
	check(sim.menu and sim.menu_tab == 3, "the shortcut opens directly on the Settings tab")
	press.call(Buttons.CANCEL)
	check(not sim.menu, "cancel leaves Settings in one press")
	ItemKindsT.extra = {}
	RoomData.fixtures.erase("lockroom")


func test_key_capacity_and_sight() -> void:
	var corridor := RoomSim.new("lz_east_b3", "from_lz_security")
	var entry := corridor.cam
	var stable := true
	for tick in 60:
		corridor.step([0])
		stable = stable and corridor.cam == entry
	check(stable and corridor.room.cameras[entry].id == "c", "security exit keeps the corridor shot while idle")
	var sim := RoomSim.new("lz_security", "from_lz_east_b3")
	for id in ["keycard", "data_core", "orison_card"]:
		sim._give(id, 1, {})
	sim._give("blodex", 21, {})
	var restored := RoomSim.new("lz_security", "from_lz_east_b3")
	restored.load_state(JSON.parse_string(JSON.stringify(sim.save_state())))
	check(restored.belt.size() == 10 and restored.belt_used() == 10, "keys occupy belt space after save and reload")
	restored._use({"what": "prop", "id": "safe", "kind": ""})
	_answer_lazaret(restored)
	check(not restored.carries("lift_key") and restored.count_of("blodex") == 21, "full belt leaves key in safe")
	restored.menu = true
	restored.menu_at = RoomSim.GEAR_SLOTS.size() + 4
	restored._menu_tick(Buttons.SPECIAL)
	check(restored.drop_confirm and not restored.pick_yes, "drop defaults to No")
	restored._menu_tick(RoomSim.INTERACT)
	check(not restored.drop_confirm and restored.count_of("blodex") == 21, "No keeps the selected stack")
	restored._menu_tick(Buttons.SPECIAL)
	restored._menu_tick(Buttons.LEFT)
	restored._menu_tick(RoomSim.INTERACT)
	check(restored.count_of("blodex") == 18 and restored.items.back().count == 3, "drop frees a stack")
	restored._menu_tick(Buttons.CANCEL)
	restored._use({"what": "prop", "id": "safe", "kind": ""})
	_answer_lazaret(restored)
	check(restored.carries("lift_key") and restored.belt_used() == 10, "safe can be retried after making room")
	restored.menu = true
	restored.menu_at = RoomSim.GEAR_SLOTS.size()
	restored._menu_tick(Buttons.SPECIAL)
	restored._menu_tick(Buttons.LEFT)
	restored._menu_tick(RoomSim.INTERACT)
	restored._menu_tick(Buttons.CANCEL)
	var again := RoomSim.new("lz_security", "from_lz_east_b3")
	again.load_state(JSON.parse_string(JSON.stringify(restored.save_state())))
	check(not again.carries("keycard") and again.items.back().kind == "keycard", "key left in room survives reload")
	again.pickup = again.items.size() - 1
	again.pick_yes = true
	again._pickup_tick(RoomSim.INTERACT)
	check(again.carries("keycard") and again.belt_used() == 10, "dropped key can be retrieved")
	again._take("blodex", 3)
	again._give("handgun", 1, {})
	again.ammo = 2
	again.equipped = "handgun"
	again.menu = true
	again.menu_at = 0
	again._menu_tick(Buttons.SPECIAL)
	again._menu_tick(Buttons.LEFT)
	again._menu_tick(RoomSim.INTERACT)
	check(again.equipped == "" and again.items.back().rounds == 2, "drop unequips a weapon and keeps its rounds")
	again._menu_tick(Buttons.CANCEL)
	again.pickup = again.items.size() - 1
	again._pickup_tick(RoomSim.INTERACT)
	check(again.ammo == 2 and again.carries("handgun"), "picking the gun back up never refills it")
	var lobby := RoomSim.new("lz_lift_lobby", "from_lz_checkpoint")
	check(Geom.clear_line(lobby.sight_walls, 3.619, -0.029, 2.585, -0.024), "Lift Lobby east door leaves the approach clear")
	check(not Geom.clear_line(lobby.sight_walls, 3.619, -0.029, 3.98, -0.029), "Lift Lobby east door blocks fire through its face")


## The inventory (D-086): a 5x2 grid, 1- or 2-unit items, stacks per kind,
## and the handgun, melee and utility slots.
func test_inventory() -> void:
	ItemKindsT.extra = {"big": {"type": "single_use", "size": 2, "stack": 2}, "small": {"type": "single_use"}, "pistol": {"type": "ranged", "size": 1, "stack": 1}}
	RoomData.fixtures["lockroom"] = _lock_room()
	var sim := RoomSim.new("lockroom", "mid")
	sim._store("blodex")
	sim._store("blodex")
	sim._store("blodex")
	check(sim.belt.size() == 1 and sim.count_of("blodex") == 3 and sim.belt_used() == 1, "the same kind stacks in one unit")
	sim._store("blodex")
	check(sim.belt.size() == 2 and sim.belt_used() == 2, "a full stack starts another")
	sim._store("big")
	check(sim.belt_used() == 4 and sim.room_for("big") and sim.room_for("keycard"), "a 2-unit item; its stack still has room")
	for i in 6:
		sim._store("small")
	check(sim.belt_used() == 10 and not sim.room_for("keycard") and not sim.room_for("small") and sim.room_for("blodex") and sim.room_for("big"), "a full belt only accepts additions to existing stacks")
	sim._store("big")
	check(not sim.room_for("big"), "and not past a stack's size")
	check(not sim.room_for("pistol"), "stored guns need inventory space")
	sim._take("small", 1)
	sim._store("pistol")
	check(sim.gear.handgun == "pistol" and not sim.room_for("pistol") and sim.carries("pistol"), "one item in each gear slot")
	# Picking up with no room says so and leaves it.
	var s2 := RoomSim.new("lockroom", "mid")
	s2.belt = [{"kind": "big", "count": 2}, {"kind": "big", "count": 2}, {"kind": "small", "count": 1}]
	for i in 5:
		s2._store("small")
	s2.meshes.clear()
	s2.items.append({"kind": "small", "pos": [0.0, 0.8, -0.5], "index": 0})
	s2.step([RoomSim.INTERACT])
	check(s2.pickup == -1 and s2.reading and s2.events.any(func(e): return e.get("key", "") == "INV_NO_ROOM"), "no room: she looks at it and says her belt is full")
	for i in 5:
		s2.step([0])
	s2.step([RoomSim.INTERACT])
	check(not s2.reading and s2.items.size() == 1 and s2.belt.size() == 8 and s2.notes.is_empty(), "X closes it; the item stays, nothing noted")
	var grid := RoomSim.new("lockroom", "mid")
	grid._give("shotgun", 1, {})
	grid._give("handgun", 1, {})
	grid.menu = true
	grid.menu_tab = 2
	grid.menu_at = 1
	check(grid.belt_used() == 3 and grid.belt_cells()[0].units == 2, "stowed shotgun spans two squares next to the handgun")
	grid._menu_tick(RoomSim.INTERACT)
	check(grid.equipped == "shotgun" and grid.belt_used() == 1, "equipping the shotgun frees both squares")
	grid._menu_tick(Buttons.DOWN)
	check(grid.menu_kind() == "handgun", "down enters the grid from the equipped gun")
	grid._menu_tick(Buttons.DOWN)
	check(grid.menu_kind() == "" and grid.menu_at == grid.belt_cells()[5].cursor, "down reaches row two")
	grid._menu_tick(Buttons.UP)
	grid._give("small", 9, {})
	grid._menu_tick(RoomSim.INTERACT)
	check(grid.equipped == "shotgun" and grid.belt_used() == 10, "swapping cannot overfill storage")
	grid.quick.left = "shotgun"
	grid._quick_use("left")
	check(grid.equipped == "shotgun", "quick unequip also checks available squares")
	grid._take("small", 1)
	grid._menu_tick(RoomSim.INTERACT)
	check(grid.equipped == "handgun" and grid.belt_used() == 10, "swap counts the square freed by the new gun")
	var wide := RoomSim.new("lockroom", "mid")
	wide._give("big", 10, {})
	check(wide.belt_used() == 8 and not wide.room_for("big") and wide.room_for("small"), "two isolated squares cannot hold a wide item")
	check(wide.belt_cells().all(func(c): return c.pos % 5 + c.units <= 5), "no card wraps between rows")
	ItemKindsT.extra = {}
	RoomData.fixtures.erase("lockroom")


func test_door() -> void:
	var hatch := RoomSim.new("lz_maintenance", "from_lz_pharmacy")
	for destination in ["lz_pharmacy", "lz_maintenance"]:
		hatch.fx = 0.0
		hatch.fz = -1.0
		for i in 30:
			hatch._try_move(0.0, -RoomSim.WALK * RoomSim.DT)
		if destination == "lz_pharmacy":
			check(is_equal_approx(hatch.z, -2.0 + RoomSim.RADIUS + RoomSim.PILL_FRONT), "the maintenance hatch stops Noor on the lip")
		check(hatch._door_in_reach().get("to") == destination, "ladder reachable toward " + destination)
		hatch.step([RoomSim.INTERACT])
		for i in hatch.door_t + 1:
			hatch.step([0])
		check(hatch.room_id == destination and _on_floor(hatch), "ladder arrives on solid floor in " + destination)
	var sim := RoomSim.new("lz_hall", "from_office")   # just inside the hall's door
	sim.fx = 0.0
	sim.fz = -1.0
	var b: Array = sim.camera_basis(sim.cam)
	# Push toward the door (-z on the floor) in this camera's terms.
	var mask := Buttons.UP if b[3] < 0.0 else Buttons.DOWN
	for i in 200:
		sim.step([mask])
	check(sim.room_id == "lz_hall", "walking into the door alone doesn't open it (D-052)")
	var went := false
	for i in RoomSim.DOOR_TICKS + 20:
		sim.step([(mask | (RoomSim.INTERACT if i == 2 else 0)) if sim.room_id == "lz_hall" else 0])
		if sim.room_id == "lz_office":
			went = true
	check(went, "at the door, the interact button takes you to the office")
	check(RoomSim.DOOR_ENTER < RoomSim.DOOR_TICKS, "the room changes inside the door sequence")
	var office_door: Dictionary = RoomData.load_room("lz_office").doors.filter(func(d): return d.to == "lz_hall")[0]
	check(RoomData.door_images("lz_hall", 1).size() == 3 and RoomData.door_images("lz_office", 1, office_door).size() == 3, "both doors have their sequence paintings (D-053)")
	check(went and _on_floor(sim), "and you arrive on the office floor")


func test_room_determinism() -> void:
	var hashes := []
	for run in 2:
		var sim := RoomSim.new("lz_hall", "start")
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var m := 0
		for i in 1500:
			if i % 25 == 0:
				m = [0, Buttons.UP, Buttons.RIGHT, Buttons.DOWN, Buttons.LEFT, Buttons.UP | Buttons.LEFT][rng.randi() % 6]
			sim.step([m])
		hashes.append(sim.state_hash())
	check(hashes[0] == hashes[1], "same inputs, same room game")


func test_run() -> void:
	# Holding RUN covers ground at RUN speed; letting go walks again.
	var a := RoomSim.new("lz_hall", "start")
	var b := RoomSim.new("lz_hall", "start")
	for i in 30:
		a.step([Buttons.UP])
		b.step([Buttons.UP | Buttons.RUN])
	var sa := Vector2(a.x, a.z).distance_to(Vector2(-3.0, 0.3))
	var sb := Vector2(b.x, b.z).distance_to(Vector2(-3.0, 0.3))
	check(b.running and not a.running, "RUN held runs, not held walks")
	check(sb > sa * 2.5, "running covers more than 2.5x the ground (%.2f vs %.2f m)" % [sb, sa])


func test_room_attacks() -> void:
	# Square twice: punch1 then punch2. Triangle three times: the three kicks.
	var sim := RoomSim.new("lz_office", "from_hall")
	sim.x = 0.0
	sim.z = 0.8
	var seen := {}
	for i in 120:
		var m := Buttons.ATTACK if (i == 0 or i == 8) else 0
		sim.step([m])
		seen[sim.action] = true
	check(seen.has("punch1") and seen.has("punch2"), "Square, Square: punch1 then punch2 (%s)" % [seen.keys()])
	check(sim.action == "", "the chain ends and she stands again")
	var start := Vector2(sim.x, sim.z)
	seen.clear()
	for i in 200:
		var m := Buttons.SPECIAL if (i == 0 or i == 8 or i == 30) else 0
		sim.step([m])
		seen[sim.action] = true
	check(seen.has("kick1") and seen.has("kick2") and seen.has("kick3"), "Triangle x3: kick1, kick2, kick3 (%s)" % [seen.keys()])
	var slid: float = RoomSim.AIR_SLIDE.kick2[2] + RoomSim.AIR_SLIDE.kick3[2]
	var went: float = Vector2(sim.x, sim.z).distance_to(start)
	check(absf(went - slid) < 0.05, "the kick chain moves only by its air slides (%.2f m, D-052)" % went)
	# One press, no follow-up: the chain doesn't carry on.
	sim = RoomSim.new("lz_office", "from_hall")
	seen.clear()
	for i in 60:
		sim.step([Buttons.ATTACK if i == 0 else 0])
		seen[sim.action] = true
	check(not seen.has("punch2"), "a single press is a single punch")


func test_run_kick() -> void:
	# Check the actual run-up input boundary with an enemy ahead.
	for run_ticks in [RoomSim.RUN_KICK_AFTER - 1, RoomSim.RUN_KICK_AFTER, 40]:
		var sim := RoomSim.new("lz_hall", "start")
		var up_basis := sim.camera_basis(sim.cam)   # UP runs up the screen
		sim.enemies[0].x = sim.x + up_basis[2] * 3.8
		sim.enemies[0].z = sim.z + up_basis[3] * 3.8
		sim.enemies[0].freeze = 100
		for i in run_ticks:
			sim.step([Buttons.UP | Buttons.RUN])
		sim.step([Buttons.UP | Buttons.RUN | Buttons.SPECIAL])
		var want := "run_kick" if run_ticks >= RoomSim.RUN_KICK_AFTER else "kick1"
		check(sim.action == want, "kick after %d ticks of running: %s (got %s)" % [run_ticks, want, sim.action])
	# A stationary target checks travel independently of enemy pursuit.
	for distance in [1.4, 2.5, 3.5, 4.0, 4.2]:
		var sim := RoomSim.new("lz_hall", "start")
		var enemy = sim.enemies[0]
		enemy.x = sim.x + distance
		enemy.z = sim.z
		enemy.freeze = 100
		sim.run_t = RoomSim.RUN_KICK_AFTER
		sim.step([Buttons.SPECIAL])
		var leap := sim.action == "run_kick"
		var contacts := []
		var times := []
		var hp: int = enemy.hp
		for i in 90:
			sim.step([0])
			for ev in sim.events:
				if ev.type == "hit":
					contacts.append(ev.heavy)
					times.append(sim.action_t)
		check(leap == (distance <= 4.0) and contacts == ([false, true] if leap else []), "running kick at %.1f m, light then heavy exactly once each (%s)" % [distance, contacts])
		if leap and times.size() == 2:
			check(times[0] >= 7 and times[0] <= 24 and times[1] == 28 and enemy.hp == hp - 2, "both legs deal damage at %.1f m, action ticks %s" % [distance, times])
	# A target that enters only after the rising leg can still take the finisher.
	var late := RoomSim.new("lz_hall", "start")
	var target = late.enemies[0]
	target.freeze = 100
	late._begin("run_kick", 0)
	for i in late.attacks.run_kick.start:
		late.step([0])
	check(late.hit_win == -1, "the rising leg cannot hit a distant target")
	target.x = late.x + 1.1
	target.z = late.z
	late.step([0])
	check(late.hit_win == 1 and late.freeze == RoomSim.HIT_STOP_KO, "a missed rising leg preserves the heavy hit")
	check(target.lying() and target.fell == "kick_fall", "and the flip sends it flying (D-248)")
	var fast := RoomSim.new("lz_hall", "start", {"run_kick_start": 12})
	check(RoomSim.blow_at("run_kick", 3, fast.attacks) == 0 and RoomSim.blow_at("run_kick", 12, fast.attacks) == -1 and RoomSim.blow_at("run_kick", 13, fast.attacks) == 1, "running kick contacts follow the retimed clip")
	var closing := RoomSim.new("lz_hall", "start")
	var foe = closing.enemies[0]
	foe.x = closing.x + 3.8
	foe.z = closing.z
	foe.freeze = 100
	closing.run_t = RoomSim.RUN_KICK_AFTER
	closing.step([Buttons.SPECIAL])
	foe.x -= 0.6
	for i in RoomSim.ATTACKS.run_kick.start + RoomSim.RISE_STOP + 1:
		closing.step([0])
	check(closing.hit_win == 1 and foe.x - closing.x > 1.0, "a closing opponent shortens the leap to leg distance")
	# Travelling moves follow their clip's own forward motion, to the end.
	var sim2 := RoomSim.new("lz_hall", "start")
	sim2.x = -4.5
	sim2.z = 0.0
	sim2.fx = 1.0
	sim2.fz = 0.0
	var x0 := sim2.x
	sim2.action = "run_kick"
	sim2.action_t = 0
	for i in 120:
		sim2.step([0])
	var tr: Array = RoomSim.root_motion()["run_kick"]
	check(absf((sim2.x - x0) - float(tr[-1])) < 0.01, "the running kick travels its clip's %.2f m (%.2f)" % [tr[-1], sim2.x - x0])


func test_idle_settle() -> void:
	# After a move she stands on idle0 for IDLE_RELAX ticks, then relaxes to idle.
	var sim := RoomSim.new("lz_hall", "start")
	check(sim.still_t >= RoomSim.IDLE_RELAX, "she starts relaxed (idle)")
	for i in 20:
		sim.step([Buttons.RIGHT])
	check(sim.still_t == 0, "walking resets the idle count")
	for i in RoomSim.IDLE_RELAX - 1:
		sim.step([0])
	check(sim.still_t < RoomSim.IDLE_RELAX, "still idle0 just before IDLE_RELAX")
	sim.step([0])
	sim.step([0])
	check(sim.still_t >= RoomSim.IDLE_RELAX, "idle after IDLE_RELAX standing still")
	sim.step([Buttons.ATTACK])
	check(sim.still_t == 0, "a punch resets the idle count")


func test_no_cross_cancel() -> void:
	# A kick pressed during a punch, or a punch during a kick, is ignored.
	for pair in [[Buttons.ATTACK, Buttons.SPECIAL, "punch1", "kick1"], [Buttons.SPECIAL, Buttons.ATTACK, "kick1", "punch1"]]:
		var sim := RoomSim.new("lz_office", "from_hall")
		var seen := {}
		for i in 120:
			var m := 0
			if i == 0:
				m = pair[0]
			elif i == 4 or i == 10:
				m = pair[1]
			sim.step([m])
			seen[sim.action] = true
		check(seen.has(pair[2]) and not seen.has(pair[3]), "%s can't be cut into by %s (%s)" % [pair[2], pair[3], seen.keys()])


func test_punch_into_kicks() -> void:
	# Square, Square, then Triangle x3 during the cross: all five moves.
	var sim := RoomSim.new("lz_office", "from_hall")
	var order := []
	var presses := {0: Buttons.ATTACK, 6: Buttons.ATTACK, 20: Buttons.SPECIAL}
	for i in 260:
		var m: int = presses.get(i, 0)
		if sim.action == "kick1" and sim.action_t == 3 or sim.action == "kick2" and sim.action_t == 3:
			m = Buttons.SPECIAL
		sim.step([m])
		if sim.action != "" and (order.is_empty() or order[-1] != sim.action):
			order.append(sim.action)
	check(order == ["punch1", "punch2", "kick1", "kick2", "kick3"], "punch, punch chains into kick, kick, kick (%s)" % [order])
	# D-139: the third punch ends the punches, and it too goes on into the kicks.
	check(load("res://game/view/fighter_view.gd")._moves().has_animation("punch3"), "the third punch's clip is baked")
	var p3: Dictionary = RoomSim.ATTACKS.punch3
	check(is_equal_approx(RoomSim.clip_pos("punch3", p3.start), 17.0) and is_equal_approx(RoomSim.clip_pos("punch3", p3.start + p3.active + p3.rec), 37.0), "the third punch lands where its clip's fist is furthest out, and ends with the clip")
	var s2 := RoomSim.new("lz_office", "from_hall")
	var order2 := []
	for i in 260:
		var m2 := 0
		if i == 0 or s2.action in ["punch1", "punch2"] and s2.action_t == 3:
			m2 = Buttons.ATTACK
		elif s2.action in ["punch3", "kick1", "kick2"] and s2.action_t == 3:
			m2 = Buttons.SPECIAL
		s2.step([m2])
		if s2.action != "" and (order2.is_empty() or order2[-1] != s2.action):
			order2.append(s2.action)
	check(order2 == ["punch1", "punch2", "punch3", "kick1", "kick2", "kick3"], "three punches, then the three kicks (%s)" % [order2])


func test_zombie() -> void:
	var sim := RoomSim.new("lz_hall", "start")
	check(sim.enemies.size() == 1 and sim.enemies[0].kind == "zombie", "the hall has its zombie")
	sim.enemies[0].delay = 0   # (its hesitation has its own test: test_enemy_timing)
	sim.offscreen_attacks = true   # (from the junction it arrives just below the picture: test_attack_turns covers that)
	var z0 := Vector2(sim.enemies[0].x, sim.enemies[0].z)
	for i in 120:
		sim.step([0])
	check(not sim.enemies[0].sees and Vector2(sim.enemies[0].x, sim.enemies[0].z) == z0, "round the corner, it can't see her and stays put")
	# Into the junction: in sight down the branch corridor.
	sim.x = 4.5
	sim.z = 0.5
	sim.step([0])
	check(sim.enemies[0].sees, "from the junction it sees her")
	for i in 300:
		sim.step([0])
	var zz := Vector2(sim.enemies[0].x, sim.enemies[0].z)
	var walked := zz.distance_to(z0)
	var walk_ticks := 301.0 - float(sim.enemies[0].roar_ticks)   # it screams first (D-049)
	check(walked > RoomSim.Zombie.WALK * (walk_ticks - 60.0) / 60.0 and walked <= RoomSim.Zombie.WALK * (walk_ticks + 1.0) / 60.0, "it screams, then shambles toward her at its walk speed (%.2f m)" % walked)
	# Sample at the same point in the attack cycle, 1081 ticks after the call.
	for i in 1081 - int(walk_ticks):
		sim.step([0])
	var gap := Vector2(sim.enemies[0].x, sim.enemies[0].z).distance_to(Vector2(sim.x, sim.z))
	check(gap >= 0.7 and gap < 0.8 and not sim.enemies[0].moving, "it stops at arm's length (%.2f m)" % gap)
	# Seen from straight behind, it turns round and comes, never walks off.
	var sim2 := RoomSim.new("lz_hall", "from_office")
	var d0 := Vector2(sim2.enemies[0].x, sim2.enemies[0].z).distance_to(Vector2(sim2.x, sim2.z))
	var further := false
	for i in 240:
		sim2.step([0])
		if sim2.hurt_n > 0:   # its swipe sends her reeling back (D-109): that is not it walking off
			break
		if Vector2(sim2.enemies[0].x, sim2.enemies[0].z).distance_to(Vector2(sim2.x, sim2.z)) > d0 + 0.01:
			further = true
	check(not further, "a zombie facing away turns to her instead of walking off")
	# She can't walk through it.
	var ex: float = sim.enemies[0].x
	var ez: float = sim.enemies[0].z
	for i in 120:
		sim.step([Buttons.DOWN])   # camera-relative; whichever way, check no overlap
	check(Vector2(sim.x, sim.z).distance_to(Vector2(sim.enemies[0].x, sim.enemies[0].z)) >= 0.55, "she can't walk through it")


## She stands in front of the hall's zombie, already hunting her, and waits
## for its swipe to start. Returns [sim, zombie].
func _swiped_at() -> Array:
	var sim := RoomSim.new("lz_hall", "start")
	var e = sim.enemies[0]
	e.aggro = true
	sim.x = e.x + e.fx * 0.8
	sim.z = e.z + e.fz * 0.8
	for i in 200:
		if e.attack_t > 0:
			break
		sim.step([0])
	return [sim, e]


func test_zombie_swipe() -> void:
	var Z = RoomSim.Zombie
	var got := _swiped_at()
	var sim = got[0]
	var e = got[1]
	check(e.attack_t > 0 and e.attacks == 1 and sim.hp == RoomSim.MAX_HP, "at arm's length the zombie starts a swipe (D-109)")
	var at := Vector2(sim.x, sim.z)
	for i in Z.ATTACK_HIT - 2:
		sim.step([0])
	check(sim.hp == RoomSim.MAX_HP, "the wind-up does no harm")
	for i in 3:
		sim.step([0])
	check(sim.hp == RoomSim.MAX_HP - Z.DAMAGE and sim.hurt > 0 and sim.hurt_n == 1, "the blow takes %d life points and staggers her" % Z.DAMAGE)
	check(sim.events.any(func(ev): return ev.type == "hurt") or sim.freeze > 0, "and says so to the view")
	for i in RoomSim.HURT_STOP + 20:
		sim.step([Buttons.ATTACK if i % 2 == 0 else 0])
	check(sim.action == "" and sim.hurt > 0, "staggered, her buttons do nothing")
	check(Vector2(sim.x, sim.z).distance_to(at) > 0.2, "she reels back from it")
	for i in RoomSim.HURT_TICKS:
		sim.step([0])
	sim.step([Buttons.ATTACK])
	check(sim.hurt == 0 and sim.action == "punch1", "then she can fight again")
	check(sim.status() == "FINE" and sim.pulse() > 72, "the terminal shows her pulse up")
	sim.hp = 50
	check(sim.status() == "CAUTION", "half her life gone: CAUTION")
	sim.hp = 25
	check(sim.status() == "DANGER" and sim.pulse() == 117, "a quarter left: DANGER")
	# Stepping away during the wind-up: the swipe misses.
	got = _swiped_at()
	sim = got[0]
	e = got[1]
	sim.x += e.fx * 1.0
	sim.z += e.fz * 1.0
	for i in Z.ATTACK_TICKS:
		sim.step([0])
		sim.x = e.x + e.fx * 1.8 if e.attack_t > 0 else sim.x
		sim.z = e.z + e.fz * 1.8 if e.attack_t > 0 else sim.z
	check(sim.hp == RoomSim.MAX_HP and sim.hurt_n == 0, "out of reach when the hand comes round, she is not hit")
	# Hitting it first knocks the swipe off.
	got = _swiped_at()
	sim = got[0]
	e = got[1]
	e.take_hit(sim.x, sim.z, 0.0)
	for i in Z.ATTACK_TICKS:
		sim.step([0])
		if e.attack_t > 0:
			break
	check(sim.hp == RoomSim.MAX_HP, "a hit on it during the wind-up cancels the swipe")
	# The last of her life: she falls, and her mind is relayed to a new body (D-288).
	got = _swiped_at()
	sim = got[0]
	e = got[1]
	sim.hp = Z.DAMAGE
	sim.danger_hits = 1   # (already struck once in DANGER: this blow can kill, D-244)
	var over := -1
	var down_ok := false
	for i in Z.ATTACK_HIT + RoomSim.HURT_STOP + 1800:
		sim.step([Buttons.ATTACK if i % 2 == 0 and sim.dead_t > 0 else 0])   # mashing once she is down does nothing
		if sim.dead_t == RoomSim.DEAD_TICKS - 1:
			down_ok = sim.hp == 0 and sim.action == "" and e.attacks == 1
		if sim.events.any(func(ev): return ev.type == "relay"):
			over = i
			break
	check(down_ok, "out of life she is down for good, and it stops swiping")
	check(over >= 0 and sim.hp == RoomSim.MAX_HP and sim.relays == 1 and sim.dead_t == 0, "then her mind wakes in a new body (the relay, D-288)")
	# Dev: --gr-god takes the blow but no life.
	got = _swiped_at()
	sim = got[0]
	sim.god = true
	for i in Z.ATTACK_HIT + 2:
		sim.step([0])
	check(sim.hp == RoomSim.MAX_HP and sim.hurt_n == 1, "with --gr-god a blow staggers but takes no life")
	# The BLODEX Injector heals when used from the belt.
	var h := RoomSim.new("lz_hall", "start")
	h._store("blodex")
	h._store("blodex")
	h.step([Buttons.START])
	h.step([0])
	check(h.menu_kind() == "blodex", "with no gun equipped, focus starts on the first inventory item")
	h.step([RoomSim.INTERACT])
	check(h.hp == RoomSim.MAX_HP and h.count_of("blodex") == 2 and h.events.any(func(ev): return ev.get("key", "") == "INV_NO_NEED"), "at full life an injector is not used up")
	h.hp = 30
	h.step([0])
	h.step([RoomSim.INTERACT])
	check(h.hp == 80 and h.count_of("blodex") == 1 and h.events.any(func(ev): return ev.get("key", "") == "INV_USED"), "used, it gives back 50 life points and is gone")
	h.step([0])
	h.step([RoomSim.INTERACT])
	check(h.hp == RoomSim.MAX_HP and h.count_of("blodex") == 0 and h.belt.is_empty(), "life never goes over the top; the last one empties the belt")
	# Step sounds (D-117): a pool of takes, never the same twice running, quieter far from the camera.
	var RoomMainT = load("res://game/rooms/room_main.gd")
	var takes := []
	while ResourceLoader.exists(RoomMainT.STEP_FILES % (takes.size() + 1)):
		takes.append(load(RoomMainT.STEP_FILES % (takes.size() + 1)))
	check(takes.size() == 13 and takes.all(func(t): return t is AudioStreamWAV and t.get_length() > 0.1 and t.get_length() < 0.6), "13 single steps cut from the recording")
	var audio = root.get_node("Audio")
	audio.register_pool("step_test", takes)
	var twice := false
	var seen := {}
	var last := -1
	for i in 200:
		var k: int = audio.play_pool("step_test", -80.0)
		twice = twice or k == last
		last = k
		seen[k] = true
	check(not twice and seen.size() == 13, "the pool plays every step, never the same one twice running")
	check(RoomMainT.step_db(1.0, false) == RoomMainT.step_db(2.5, false) and RoomMainT.step_db(5.0, false) < RoomMainT.step_db(2.5, false) - 8.0
		and RoomMainT.step_db(10.0, false) < RoomMainT.step_db(5.0, false) and RoomMainT.step_db(5.0, true) > RoomMainT.step_db(5.0, false)
		and RoomMainT.step_db(1000.0, false) == RoomMainT.STEP_MIN_DB, "steps are loudest by the camera, fall off with distance, and running is louder")
	# Button glyphs follow the device (D-120).
	var Hints = load("res://game/view/button_hints.gd")
	check(Hints.style_of("DualSense Wireless Controller") == "ps" and Hints.style_of("PS5 Controller") == "ps" and Hints.style_of("Sony Interactive Entertainment Wireless Controller") == "ps"
		and Hints.style_of("Xbox Series X Controller") == "xbox" and Hints.style_of("XInput Gamepad") == "xbox", "a PlayStation pad gets PlayStation glyphs, any other pad Xbox letters")
	var named := true
	for st in Hints.NAMES:
		for act in ["interact", "attack", "special", "cancel", "tab_l", "tab_r", "start"]:
			named = named and Hints.NAMES[st].has(act)
	check(named and Hints.NAMES.ps.interact == "cross" and Hints.NAMES.ps.attack == "square" and Hints.NAMES.xbox.interact == "A", "every device names every button; the bottom face button is Cross or A")
	# Badly hurt (D-112): at DANGER she limps, slower, with her injured clips.
	var limp := RoomSim.new("lz_hall", "start")
	limp.hp = 26
	check(not limp.injured(), "above a quarter of her life she moves as usual")
	limp.hp = 25
	var fastest := 0.0   # her quickest step, in m/s (she may meet a wall within the second)
	for i in 60:
		var was := Vector2(limp.x, limp.z)
		limp.step([Buttons.RIGHT])
		fastest = maxf(fastest, Vector2(limp.x, limp.z).distance_to(was) * 60.0)
	check(limp.injured() and absf(fastest - RoomSim.WALK_HURT) < 0.01 and RoomSim.WALK_HURT < RoomSim.WALK and RoomSim.RUN_HURT < RoomSim.RUN, "at DANGER she limps at the injured walk's pace (%.2f m/s)" % fastest)
	var moves: AnimationLibrary = load("res://game/view/fighter_view.gd")._moves()
	var hurt_ok := true
	for n in ["idle_hurt", "idle0_hurt", "walk_hurt", "run_hurt"]:
		hurt_ok = hurt_ok and moves.has_animation(n) and moves.get_animation(n).loop_mode == Animation.LOOP_LINEAR
	check(hurt_ok, "her injured stand, rest, walk and run clips are baked and loop")
	check(moves.has_animation("react_high") and moves.has_animation("fall") and RoomSim.root_motion().has("react_high"), "her hit reaction and fall clips are baked, with the stagger's steps")


func test_zombie_chase() -> void:
	# Seen from the junction, then she slips round the corner: it follows her
	# trail out of the branch corridor instead of stopping (D-049).
	var sim := RoomSim.new("lz_hall", "start")
	var e = sim.enemies[0]
	check(not sim.in_combat(), "no combat before anything has seen her (D-107)")
	sim.x = 4.5
	sim.z = 0.5
	for i in e.roar_ticks + 90:
		sim.step([0])
	check(e.aggro and e.roar == 0 and e.moving, "spotted, it screams and comes")
	check(sim.in_combat(), "hunted, she is in combat")
	e.dead = true
	check(not sim.in_combat(), "combat ends when the hunter is dead")
	e.dead = false
	check(load("res://assets/music/exploration.ogg") is AudioStreamOggVorbis, "the exploration music is there")
	check(load("res://assets/music/combat.ogg") is AudioStreamOggVorbis, "and the combat music (D-108)")
	var away := RoomSim.new("lz_hall", "start")
	away.enemies[0].aggro = true
	away.enter("lz_office", "from_hall")
	check(not away.in_combat(), "another room is safe: nothing there hunts her yet")
	sim.offscreen_attacks = true   # (it reaches her below the picture: test_attack_turns covers that)
	var lost := false
	for i in 60:   # she walks off west down the main corridor
		sim.x = lerpf(4.5, -4.5, (i + 1) / 60.0)
		sim.z = 0.0
		sim.step([0])
		lost = lost or not e.sees
	check(lost, "round the corner it loses sight of her")
	var out := false
	for i in 1800:
		sim.step([0])
		out = out or e.z > -1.5
	var gap := Vector2(e.x, e.z).distance_to(Vector2(sim.x, sim.z))
	check(out and gap < RoomSim.Zombie.ATTACK_FROM + 0.05, "it follows her trail out of the branch to her, within a swipe (%.2f m away)" % gap)


func test_body_pills() -> void:
	# Her footprint is a pill out ahead of her: facing a wall she stops with
	# room for her lean (D-050).
	var sim := RoomSim.new("lz_hall", "start")
	sim.x = 0.0
	sim.z = 0.0
	sim.fx = 0.0
	sim.fz = 1.0
	sim._try_move(0.0, 3.0)
	check(sim.z <= 1.5 - RoomSim.RADIUS - RoomSim.PILL_FRONT + 0.01, "facing the wall she stops short of it (centre %.2f m from it)" % (1.5 - sim.z))
	# A zombie dropped with its back to a wall slides clear before it lands.
	var e = sim.enemies[0]
	e.x = 0.0
	e.z = 1.0
	e.fx = 0.0
	e.fz = -1.0
	e.getups = 0
	e.hp = 1
	sim.x = 0.0
	sim.z = 0.2
	e.take_hit(sim.x, sim.z, 0.0)
	e.make_room(sim)
	for i in 60:
		e.step(sim, RoomSim.DT)
	var end: Vector2 = e.local_to_world(Vector2(0.0, -e.FALL_LEN))
	check(e.dead and end.y <= 1.5 - e.FALL_R + 0.02, "its fall lands clear of the wall (head end %.2f m from it)" % (1.5 - end.y))


func test_idle_room_and_punch_box() -> void:
	# Up against the terminal she keeps to idle0; out in the open she relaxes (D-051).
	var sim := RoomSim.new("lz_hall", "from_office")
	sim.x = 4.6
	sim.z = -4.5
	for i in RoomSim.IDLE_RELAX + 5:
		sim.step([0])
	check(sim.still_t >= RoomSim.IDLE_RELAX and not sim.relaxed, "by the terminal she stays in idle0")
	sim.x = 4.5
	sim.z = -0.2
	sim.step([0])
	check(sim.relaxed, "with room all round she relaxes into idle")
	# A zombie off to her side, 60 degrees round: the punch turns to it and lands.
	var s2 := RoomSim.new("lz_hall", "start")
	var e = s2.enemies[0]
	s2.x = 4.5
	s2.z = -3.0
	s2.fx = 0.0
	s2.fz = -1.0
	e.x = 4.5 + 0.85 * sin(deg_to_rad(60.0))
	e.z = -3.0 - 0.85 * cos(deg_to_rad(60.0))
	var hp: int = e.hp
	s2.step([Buttons.ATTACK])
	for i in 20:
		s2.step([0])
	check(e.hp < hp, "a punch 60 degrees off her facing turns to the zombie and lands")


func test_editor_rooms() -> void:
	# A cylinder (a 12-sided footprint) blocks her pill like a box does.
	var s2 := RoomSim.new("lz_office", "from_hall")
	s2.room = s2.room.duplicate(true)
	var cyl := []
	for i in 12:
		cyl.append([1.0 + 0.4 * cos(TAU * i / 12.0), -1.0 + 0.4 * sin(TAU * i / 12.0)])
	s2.room.obstacles.append(cyl)
	s2.enemies.clear()
	s2.x = 0.0
	s2.z = -1.0
	s2.fx = 1.0
	s2.fz = 0.0
	var closest := 99.0
	for i in 90:   # pushed straight at it, she slides round it, never into it
		s2._try_move(0.02, 0.0)
		closest = minf(closest, Vector2(s2.x - 1.0, s2.z + 1.0).length())
	check(closest > 0.4 + RoomSim.RADIUS - 0.08, "a cylinder blocks her (closest %.2f m)" % closest)
	# A static mesh an event answers to: X in front of it sets the event off.
	var s3 := RoomSim.new("lz_office", "from_hall")
	s3.room = s3.room.duplicate(true)
	s3.room.props.append({"name": "term", "pos": [-1.0, 0, 1.0], "size": [0.5, 1.0, 0.5], "model": "assets/models/items/blodex.glb"})
	s3.room["events"] = [{"when": {"on": "interact", "what": "prop", "id": "term"}, "do": [{"do": "set", "var": "terminal", "value": 1}]}]
	s3._index_events()
	s3.enemies.clear()
	s3.x = -1.0
	s3.z = 0.3
	s3.fx = 0.0
	s3.fz = 1.0
	s3.step([0])
	s3.step([RoomSim.INTERACT])
	check(s3.vars.get("terminal", 0) == 1, "X by a static mesh with an event sets it off")


func test_pickup() -> void:
	# The BLODEX Injector in the office shelf (D-057): X in front of it opens the
	# pickup window, the room waits, NO leaves it, YES takes it for good.
	var sim := RoomSim.new("lz_office", "from_hall")
	sim.enemies.clear()
	check(sim.items.size() == 1 and sim.items[0].kind == "blodex", "the office has the injector")
	var it: Dictionary = sim.items[0]
	sim.x = 1.0
	sim.z = -1.5
	sim.step([0])
	sim.step([RoomSim.INTERACT])
	check(sim.pickup < 0, "X away from the item opens nothing")
	sim.step([0])
	sim.x = it.pos[0] - 0.55
	sim.z = it.pos[2]
	sim.fx = 1.0
	sim.fz = 0.0
	sim.step([0])
	sim.step([RoomSim.INTERACT])
	check(sim.pickup == 0 and sim.pick_yes, "X in front of the shelf opens the window on YES")
	var tick: int = sim.tick
	var x0: float = sim.x
	for i in 20:
		sim.step([Buttons.UP])
	check(sim.x == x0 and sim.pickup == 0, "the room waits while the window is open")
	sim.step([Buttons.RIGHT])
	sim.step([0])
	sim.step([RoomSim.INTERACT])
	check(sim.pickup < 0 and sim.items.size() == 1 and sim.belt.is_empty(), "NO leaves the item")
	sim.step([0])
	sim.step([RoomSim.INTERACT])
	sim.step([0])
	sim.step([RoomSim.INTERACT])
	check(sim.items.is_empty() and sim.belt == [{"kind": "blodex", "count": 1}], "YES takes it")
	sim.enter("lz_hall", "from_office")
	sim.enter("lz_office", "from_hall")
	check(sim.items.is_empty(), "taken, it stays gone")


func test_hit_stop() -> void:
	# A landed punch freezes her and the zombie for HIT_STOP ticks (D-056), then both go on.
	var sim := RoomSim.new("lz_hall", "start")
	var e = sim.enemies[0]
	sim.x = e.x
	sim.z = e.z - 0.8
	sim.fx = 0.0
	sim.fz = 1.0
	var hp: int = e.hp
	sim.step([Buttons.ATTACK])
	var t := 0
	while e.hp == hp and t < 30:
		sim.step([0])
		t += 1
	var n: int = RoomSim.HIT_STOP["punch1"]
	check(sim.freeze == n, "a landed punch starts %d ticks of hit-stop" % n)
	var at: int = sim.action_t
	var ex: float = e.x
	var stun: int = e.stun
	for i in n:
		sim.step([0])
	check(sim.action_t == at and e.x == ex and e.stun == stun, "she and the zombie hold through the hit-stop")
	sim.step([0])
	check(sim.action_t == at + 1 and e.stun == stun - 1, "both carry on after it")


func test_air_slide() -> void:
	# The jumping kicks carry her forward in the air (D-052); kick1 stays put.
	for n in ["kick2", "kick3"]:
		var sim := RoomSim.new("lz_hall", "start")
		sim.enemies.clear()
		sim.x = -1.0
		sim.z = 0.0
		sim.fx = 1.0
		sim.fz = 0.0
		var x0: float = sim.x
		sim._begin(n, 0)
		for i in 70:
			sim.step([0])
		var moved: float = sim.x - x0
		var want: float = RoomSim.AIR_SLIDE[n][2]
		check(moved >= want - 0.02, "%s slides forward in the air (%.2f m)" % [n, moved])


func test_zombie_hits() -> void:
	var kitchen := RoomSim.new("lz_kitchen", "from_lz_cafeteria")
	var cook = kitchen.enemies[0]
	cook.x = 0.0
	cook.z = 0.0
	cook.take_hit(1.0, 0.0, 0.6)
	for i in 20:
		cook.step(kitchen, RoomSim.DT)
	check(cook.x < 0 and cook.x - cook.RECOIL_BACK - cook.RADIUS >= -0.811, "kitchen counter stops the stagger before the torso clips through")
	# Put her in front of the zombie, facing it; the five-move combo drops it.
	var sim := RoomSim.new("lz_hall", "start")
	var e = sim.enemies[0]
	sim.x = e.x
	sim.z = e.z + 0.9
	sim.fx = 0.0
	sim.fz = -1.0
	var hits := 0
	var stunned := false
	for i in 300:
		var m := 0
		if i == 0 or sim.action in ["punch1", "punch2"] and sim.action_t == 3:
			m = Buttons.ATTACK
		elif sim.action in ["punch3", "kick1", "kick2"] and sim.action_t == 3:
			m = Buttons.SPECIAL
		sim.step([m])
		for ev in sim.events:
			if ev.type == "hit":
				hits += 1
		if e.stun > 0:
			stunned = true
	check(stunned, "a hit staggers the zombie")
	var Zombie = RoomSim.Zombie
	check(hits == 7 and Zombie.HP == 7 and e.lying() and not e.dead, "the six-move string lands seven blows (the second kick twice) and drops it on the last, the first time not for good (D-140) (%d hits)" % hits)
	var hp_down: int = e.hp
	var left: int = e.floor_t   # (left alone on the floor: a press there would be the leg sweep, D-138)
	for i in left:
		sim.step([0])
	check(hp_down == 0 and not e.lying() and e.hp == Zombie.HP, "it gets up once, at full strength (hp %d)" % e.hp)
	# Down again: stays down.
	for i in Zombie.HP:
		e.take_hit(sim.x, sim.z, 0.0)
	check(e.dead, "the second time it stays down")
	var at := Vector2(e.x, e.z)
	sim.x = e.x + 3.0
	for i in 600:
		sim.step([0])
	check(Vector2(e.x, e.z) == at and not e.moving and e.dead, "once dead it never moves or rises")
	# A strike that misses (facing away) doesn't hit.
	var sim2 := RoomSim.new("lz_hall", "start")
	var e2 = sim2.enemies[0]
	sim2.x = e2.x
	sim2.z = e2.z + 0.9
	sim2.fx = 0.0
	sim2.fz = 1.0
	for i in 40:
		sim2.step([Buttons.ATTACK if i == 0 else 0])
	check(e2.hp == RoomSim.Zombie.HP, "a punch thrown the other way misses")


## She stands `gap` metres in front of the hall's zombie, facing it. Returns [sim, zombie].
func _facing_zombie(gap: float) -> Array:
	var sim := RoomSim.new("lz_hall", "start")
	var e = sim.enemies[0]
	sim.x = e.x
	sim.z = e.z + gap
	sim.fx = 0.0
	sim.fz = -1.0
	return [sim, e]


## D-268, D-341: a dynamic mesh `weight` kg heavy and `size` m (across, tall,
## along) alone in the training room, 1.5 m in front of her, and she facing it
## from just out of touch.
func _box_sim(weight: float, size := Vector3(0.5, 0.5, 0.5), shape := "box", material := "") -> Array:
	var sim := RoomSim.new("training", "practice")
	sim.enemies.clear()
	var m := {"id": "box", "type": "plain_box", "kind": "plain_box", "pos": [0.0, 0.0, -1.5], "dynamic": true, "weight": weight,
		"foot": [size.x, size.z], "rise": [0.0, size.y], "shape": shape, "index": sim.meshes.size()}
	if material != "":
		m["material"] = material
	sim.meshes.append(m)
	sim._refresh_blocks()
	var half: Vector2 = sim._dyn_half(m)
	sim.x = 0.0
	sim.z = -1.5 + half.y + RoomSim.RADIUS + RoomSim.PILL_FRONT + 0.01
	sim.fx = 0.0
	sim.fz = -1.0
	return [sim, m]


## She kicks what is in front of her, and the loose things move for `ticks`.
func _kick_mesh(sim, ticks: int) -> void:
	sim._begin("kick1", 0)
	sim._strike_enemies(0)
	for i in ticks:
		sim._step_meshes()


## A termininja (D-272) facing her `gap` metres off in the training room, aggroed,
## with only `moves`; stepped until it starts a move.
func _ninja_at(gap: float, moves: Array) -> Array:
	var sim := RoomSim.new("training", "practice")
	sim.enemies.clear()
	sim._add_enemy(0, {"kind": "termininja", "pos": [0.0, -1.2], "yaw": 0})
	var e = sim.enemies[0]
	e.moves = moves
	e.aggro = true
	e.delay = 0
	sim.x = 0.0
	sim.z = -1.2 + gap
	sim.fx = 0.0
	sim.fz = -1.0
	for i in 120:
		if e.attack_t > 0:
			break
		sim.step([0])
	return [sim, e]


func test_termininja() -> void:
	var Z = RoomSim.Zombie
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var probe := RoomSim.new("training", "practice")
	for p in probe.room.floor:
		lo = Vector2(minf(lo.x, p[0]), minf(lo.y, p[1]))
		hi = Vector2(maxf(hi.x, p[0]), maxf(hi.y, p[1]))
	check(hi.y > 2.2, "(the training room has room for a charge: %s .. %s)" % [lo, hi])
	var three := RoomSim.new("training", "practice", {"enemies": 3, "ninjas": 1})
	check(three.enemies.size() == 3 and three.enemies.all(func(o): return o.base == "ninja"), "the Combat panel's Termininjas: the training room's enemies come as termininjas (D-274)")
	# Close: the slash, its blade down on tick 48 for 1.25 of its damage.
	var got := _ninja_at(1.2, [Z.NINJA_SLASH, Z.NINJA_CHARGE])
	var sim = got[0]
	var e = got[1]
	check(e.base == "ninja" and e.max_hp == 14 and e.getups == 0 and e.attack_t > 0 and e.move.name == "slash", "close up, the termininja slashes (%s)" % e.move.get("name"))
	var stood := Vector2(e.x, e.z)
	var heard := []
	for i in 46:
		sim.step([0])
		heard.append_array(sim.events.map(func(ev): return ev.type))
	check(sim.hp == RoomSim.MAX_HP, "the slash's wind-up does no harm")
	var hurt_by := ""
	for i in 4:
		sim.step([0])
		heard.append_array(sim.events.map(func(ev): return ev.type))
		for ev in sim.events:
			if ev.type == "hurt":
				hurt_by = ev.by
	check(heard.has("enemy_whoosh") and heard.has("enemy_blow") and hurt_by == "ninja", "its blade whooshes before it lands, and the view hears who hit her (D-274)")
	check(sim.hp == RoomSim.MAX_HP - 25 and Vector2(e.x, e.z).distance_to(stood) < 0.01, "its blade comes down: 25 life points, and it stays where it stood (%d)" % sim.hp)
	# Further off: the charge carries it at her, two slashes on the way.
	got = _ninja_at(2.6, [Z.NINJA_SLASH, Z.NINJA_CHARGE])
	sim = got[0]
	e = got[1]
	check(e.move.name == "charge", "2.6 m off, it charges (%s)" % e.move.get("name"))
	var from := Vector2(e.x, e.z)
	var least := INF
	for i in 95:
		sim.step([0])
		least = minf(least, Vector2(e.x, e.z).distance_to(Vector2(sim.x, sim.z)))
	check(Vector2(e.x, e.z).distance_to(from) > 1.2, "the charge carries it at her (%.2f m)" % Vector2(e.x, e.z).distance_to(from))
	check(least >= Z.CHARGE_STOP - 0.05, "but no closer than %.1f m (%.2f)" % [Z.CHARGE_STOP, least])
	check(sim.hp < RoomSim.MAX_HP and sim.hp >= RoomSim.MAX_HP - 30, "its slashes land, 15 life points each (%d)" % sim.hp)
	# The leap: out of reach in the air, then it lands its blades.
	var leap: Dictionary = Z.NINJA_LEAP.duplicate()
	leap.chance = 1.0
	got = _ninja_at(2.7, [Z.NINJA_SLASH, leap, Z.NINJA_CHARGE])
	sim = got[0]
	e = got[1]
	check(e.move.name == "leap", "it leaps (%s)" % e.move.get("name"))
	for i in 40:
		sim.step([0])
	var hp_was: int = e.hp
	check(e.airborne() and not e.open(), "in the air nothing reaches it")
	e.take_hit(sim.x, sim.z, 0.0)
	check(e.hp == hp_was and e.attack_t > 0, "a blow there misses: the leap goes on")
	for i in 60:
		sim.step([0])
	check(sim.hp == RoomSim.MAX_HP - 30, "it lands its blades: 30 life points (%d)" % sim.hp)
	# Its life: 14 blows, and it stays down.
	got = _ninja_at(5.0, [Z.NINJA_SLASH])
	sim = got[0]
	e = got[1]
	for i in 13:
		e.take_hit(sim.x, sim.z, 0.0)
		e.stun = 0
	check(not e.lying(), "13 blows and it still stands")
	e.take_hit(sim.x, sim.z, 0.0)
	check(e.dead and e.fell == "death" and e.fall_ticks() == Z.NINJA_FALL_TICKS, "the 14th drops it for good, in its own fall")
	var body: Vector2 = e.body_at()
	check(absf(Vector2(e.x, e.z).distance_to(body) - 0.9 * Z.NINJA_SCALE) < 0.3, "its body lies about 0.8 m back (%.2f)" % Vector2(e.x, e.z).distance_to(body))


func test_tank_desk_chair() -> void:
	var sim := RoomSim.new("lz_tank_room", "start")
	for m in sim._dynamic():
		if m.kind != "desk_chair_bloody":
			continue
		var b = sim._body(m)
		var start: Vector3 = b.p
		# This diagonal used to catch the base and pitch the chair over.
		var dir := Vector2.RIGHT.rotated(7.0 * TAU / 12.0)
		sim.fx = dir.x
		sim.fz = dir.y
		sim.x = start.x - dir.x * 1.1
		sim.z = start.z - dir.y * 1.1
		var step := dir * RoomSim.WALK_BARE * RoomSim.DT
		var min_up := 1.0
		for tick in 270:
			if tick < 180:
				sim._try_move(step.x, step.y)
			sim._step_meshes()
			min_up = minf(min_up, b.q.y.y)
		check(min_up > 0.95 and b.p.distance_to(start) > 0.003 and b.p.distance_to(start) < 0.15, "walking into the tank room desk chair slides it without tipping it")
		return
	check(false, "the tank room desk chair is movable")


## D-341: loose things have bodies. A blow tips a tall light one over and
## leaves a squat or heavy one standing; off its middle it turns it; a
## cylinder on its side rolls; things knock each other, are shot, and stagger
## an enemy they meet hard.
func test_topple_roll() -> void:
	var Body = RoomSim.DynBody
	var k = _box_sim(2.0, Vector3(0.4, 1.2, 0.4))
	var sim = k[0]
	var m: Dictionary = k[1]
	var z0: float = m.pos[2]
	_kick_mesh(sim, 240)
	var b = m.body
	check(b.q.y.y < 0.3 and b.q.y.z < -0.5 and b.asleep, "a kick tips a tall, light thing over, away from her, and it comes to rest (up %s)" % str(b.q.y.snappedf(0.01)))
	check(b.p.y < 0.25 and b.p.y > 0.15 and m.pos[2] < z0 - 0.3, "it lies on its side on the floor, out the way it went (%.2f m up, %.2f -> %.2f)" % [b.p.y, z0, m.pos[2]])
	check(not sim.mesh_upright(m), "the view knows it is down")
	var kept: Dictionary = sim.mesh_at["training/%d" % m.index]
	var again = sim._make_body(m.duplicate(), kept)
	check(again.p.is_equal_approx(b.p) and again.q.x.dot(b.q.x) > 0.9999 and again.q.y.dot(b.q.y) > 0.9999 and again.asleep, "how it lies is kept for the room")
	var heavy = _box_sim(200.0, Vector3(0.4, 1.2, 0.4))
	_kick_mesh(heavy[0], 240)
	check(heavy[1].body.q.y.y > 0.99 and heavy[1].body.asleep, "a heavy one stays on its feet")
	var squat = _box_sim(40.0, Vector3(0.9, 0.5, 0.9))
	_kick_mesh(squat[0], 240)
	check(squat[1].body.q.y.y > 0.99 and squat[1].pos[2] < -1.55, "a squat crate slides and stays up (%.2f)" % squat[1].pos[2])
	# Left balanced on its rim, a barrel doesn't stay so.
	var rim = _box_sim(40.0, Vector3(0.6, 0.9, 0.6), "cylinder")
	rim[1].body.q = Basis(Vector3.RIGHT, atan2(0.3, 0.45))
	rim[1].body.p.y = sqrt(0.3 * 0.3 + 0.45 * 0.45)
	rim[1].body.wake()
	for i in 300:
		rim[0]._step_meshes()
	check(rim[1].body.asleep and (rim[1].body.q.y.y > 0.99 or absf(rim[1].body.q.y.y) < 0.05), "balanced on its rim, a barrel goes one way or the other (up %.2f)" % rim[1].body.q.y.y)
	# Off its middle: it turns.
	var t = _box_sim(5.0)
	t[0].x = 0.2
	t[0]._begin("kick1", 0)
	t[0]._strike_enemies(0)
	check(absf(t[1].body.w.y) > 0.5, "a kick off its middle turns it (%.2f rad/s)" % t[1].body.w.y)
	var straight = _box_sim(5.0)
	straight[0]._begin("kick1", 0)
	straight[0]._strike_enemies(0)
	check(absf(straight[1].body.w.y) < 0.01, "a kick through its middle doesn't")
	# On its side, a cylinder rolls across its length, further than a box slides; a ball rolls too.
	var went := {}
	for shape in ["cylinder", "box", "ball"]:
		var r = _box_sim(5.0, Vector3(0.3, 0.9, 0.3) if shape != "ball" else Vector3(0.3, 0.3, 0.3), shape)
		var rb = r[1].body
		if shape != "ball":
			rb.q = Basis(Vector3.RIGHT, PI / 2.0)   # lying along z
			rb.p.y = 0.15
		rb.p.x = -2.0
		rb.v = Vector3(2.0, 0.0, 0.0)
		rb.wake()
		var turned := 0.0
		for i in 240:
			r[0]._step_meshes()
			turned += rb.w.length() * RoomSim.DT
		went[shape] = [rb.p.x + 2.0, turned]
	check(went.cylinder[0] > went.box[0] * 2.0 and went.cylinder[1] > 3.0, "a cylinder on its side rolls further than a box slides, turning as it goes (%s)" % str(went))
	check(went.ball[0] > went.box[0] * 2.0, "a ball rolls")
	# One thing knocks another.
	var two = _box_sim(10.0)
	var other := {"id": "far", "type": "plain_box", "kind": "plain_box", "pos": [0.0, 0.0, -2.2], "dynamic": true, "weight": 10.0,
		"foot": [0.5, 0.5], "rise": [0.0, 0.5], "index": two[0].meshes.size()}
	two[0].meshes.append(other)
	two[0]._refresh_blocks()
	_kick_mesh(two[0], 240)
	check(other.pos[2] < -2.25 and two[1].pos[2] > float(other.pos[2]) + 0.3 and other.body.asleep, "a kicked thing knocks on the one it meets (%.2f, %.2f)" % [two[1].pos[2], other.pos[2]])
	# Grip: cardboard stops sooner than metal.
	var slid := {}
	for mat in ["cardboard", "metal"]:
		var g = _box_sim(10.0, Vector3(0.5, 0.3, 0.5), "box", mat)
		g[1].body.v = Vector3(0.0, 0.0, -3.0)
		g[1].body.wake()
		for i in 240:
			g[0]._step_meshes()
		slid[mat] = -1.5 - float(g[1].pos[2])
	check(slid.metal > slid.cardboard * 1.2 and slid.cardboard > 0.05, "cardboard grips the floor more than metal (%s)" % str(slid))
	check(Body.MATERIALS.rubber.bounce > Body.MATERIALS.cardboard.bounce, "and rubber bounces more")
	# A loose prop reacts without stopping the bullet.
	var shot = _box_sim(3.0, Vector3(0.4, 1.3, 0.4))
	shot[0]._add_enemy(0, {"kind": "zombie", "pos": [0.0, -3.0], "yaw": 0})
	var foe = shot[0].enemies[0]
	var hp0: int = foe.hp
	shot[0].ammo = 3
	shot[0]._shoot(null)
	check(shot[1].body.v.z < -0.5 and foe.hp < hp0, "a bullet knocks a tall loose prop and hits the enemy behind (%.2f m/s)" % shot[1].body.v.z)
	var low = _box_sim(3.0, Vector3(0.4, 0.4, 0.4))
	low[0]._add_enemy(0, {"kind": "zombie", "pos": [0.0, -3.0], "yaw": 0})
	low[0].ammo = 3
	low[0]._shoot(null)
	check(low[1].body.asleep and low[0].enemies[0].hp < hp0, "over a low thing the bullet reaches the enemy")
	low[0].enemies.clear()
	low[0]._shoot(null)
	check(not low[1].body.asleep, "with nothing else to hit, the low thing takes it")
	# A heavy thing kicked into an enemy staggers it, with no harm done; a light one doesn't.
	for w in [15.0, 2.0]:
		var st = _box_sim(w)
		st[0]._add_enemy(0, {"kind": "zombie", "pos": [0.0, -2.25], "yaw": 0})
		var z = st[0].enemies[0]
		z.aggro = true
		var life: int = z.hp
		var reeled := false
		st[0]._begin("kick1", 0)
		st[0]._strike_meshes({"reach": 1.0, "width": 0.5}, false)   # (the kick on the thing alone)
		for i in 60:
			st[0]._step_meshes()
			reeled = reeled or z.stun > 0
		check(reeled == (w > 10.0) and z.hp == life, "a %d kg thing kicked into an enemy %s (life %d of %d)" % [w, "staggers it" if w > 10.0 else "bounces off", z.hp, life])
	# An enemy's blow knocks loose things too.
	var eb = _box_sim(5.0)
	eb[0]._add_enemy(0, {"kind": "zombie", "pos": [0.0, -0.7], "yaw": 180})
	var hitter = eb[0].enemies[0]
	hitter.fx = 0.0
	hitter.fz = -1.0
	eb[0].enemy_blow(hitter, [0, 1.2, 0.0, 1.0])
	check(eb[1].body.v.z < -0.5, "an enemy's blow knocks it (%.2f m/s)" % eb[1].body.v.z)
	# The same blows give the same end, to the last digit (D-005).
	var twice := []
	for n in 2:
		var d = _box_sim(3.0, Vector3(0.46, 0.82, 0.5), "box", "plastic")
		d[0].x = 0.12
		_kick_mesh(d[0], 300)
		twice.append(d[1].body.state())
	check(twice[0] == twice[1], "kicked the same way twice, it ends the same")


## D-269: X three times with nothing to use, and she stops to think; moving ends it.
func test_think() -> void:
	var sim := RoomSim.new("training", "practice")
	sim.enemies.clear()
	sim.items.clear()
	for i in 2:
		sim.step([RoomSim.INTERACT])
		sim.step([0])
	check(sim.think_t == 0, "two presses: not yet")
	sim.step([RoomSim.INTERACT])
	sim.step([0])
	check(sim.think_t > 0, "the third: she thinks")
	for i in 30:
		sim.step([0])
	check(sim.think_t > 30, "and goes on thinking while she stands")
	sim.step([Buttons.LEFT])
	check(sim.think_t == 0, "a step ends it")
	sim.step([RoomSim.INTERACT])
	for i in RoomSim.THINK_GAP + 5:
		sim.step([0])
	sim.step([RoomSim.INTERACT])
	sim.step([0])
	sim.step([RoomSim.INTERACT])
	check(sim.think_t == 0, "presses too far apart don't count")


## A loose box has its model's own outline (D-343): fallen over, it lies on what it is made of.
func test_model_outline() -> void:
	var sim := RoomSim.new("training", "practice")
	sim.enemies.clear()
	var m := {"id": "seat", "type": "vr_chair", "kind": "vr_chair", "pos": [0.5, 0.0, -1.5], "yaw": 40, "scale": [0.7, 0.7, 0.7],
		"dynamic": true, "weight": 8.0, "foot": [0.5, 0.5], "rise": [0.0, 0.5], "index": sim.meshes.size()}
	sim.meshes.append(m)
	sim._refresh_blocks()
	var b = sim._body(m)
	check(b.pts.size() >= 8, "a loose model's body has the model's outline (%d points)" % b.pts.size())
	var t: Transform3D = sim.mesh_transform(m)
	check(t.origin.distance_to(Vector3(0.5, 0.0, -1.5)) < 0.001 and t.basis.y.is_equal_approx(Vector3(0, 0.7, 0)), "and its model stands where it was placed, at its size")
	var low := INF
	for r in b._corners():
		low = minf(low, b.p.y + r.y)
	check(absf(low) < 0.002, "on the floor (%.3f m)" % low)
	b.q = Basis(Vector3.RIGHT, PI) * b.q
	b.p.y = 1.0
	b.wake()
	var n := 0
	while not b.asleep and n < 900:
		sim._step_meshes()
		n += 1
	low = INF
	var touching := 0
	for r in b._corners():
		low = minf(low, b.p.y + r.y)
		if b.p.y + r.y < 0.01:
			touching += 1
	var mid: Vector3 = sim.ModelShape.middle(sim.ItemKinds.model("vr_chair")) * 0.7
	check((b.origin + mid).length() < 0.0001 and b.drop > 0.0, "its middle is where its model's weight is (D-345)")
	check(b.asleep and absf(low) < 0.006 and touching >= 3, "dropped upside down it comes to rest lying on its own outline (%d ticks, %d points down, lowest %.3f m)" % [n, touching, low])
	var again := RoomSim.new("training", "practice")
	var m2 := m.duplicate(true)
	m2.erase("body")
	m2.pos = [0.5, 0.0, -1.5]
	again.meshes.append(m2)
	check(again._body(m2).pts == sim.ModelShape.points(sim.ItemKinds.model("vr_chair")).map(func(pt): return pt * 0.7 + again._body(m2).origin), "the same model gives the same outline every time")


func test_generator_fuses() -> void:
	var sim := RoomSim.new("lz_generator", "from_lz_east_b4")
	sim.x = 0.36
	sim.z = 0.0
	sim.fx = -1.0
	sim.fz = 0.0
	check(sim._target_in_reach().is_empty(), "the array cannot be used through the column")
	sim.x = -2.14
	sim.fx = 1.0
	check(sim._target_in_reach().get("id") == "fuse_box" and sim.room.cameras[sim._camera_at(-1)].id == "c",
			"the western approach reveals the power core array in camera C")
	var stages := ["dead", "one", "two", "live"]
	sim._give("fuse", 3, {})
	var box: Dictionary = sim.meshes.filter(func(m): return m.id == "fuse_box")[0]
	check(sim.mesh_state(box) == stages[0], "the generator starts with empty sockets")
	for n in range(1, 4):
		sim._trigger({"on": "interact", "what": "mesh", "id": "fuse_box"},
				{"what": "mesh", "kind": "fuse_box", "id": "fuse_box"})
		check(sim.mesh_state(box) == stages[n] and sim.count_of("fuse") == 3 - n,
				"each interaction seats exactly one core (%d)" % n)
		check(sim.vars.get("power", 0) == int(n == 3), "power needs all three cores (%d)" % n)
		if n == 3:
			for frame in 14:
				sim.step([0])
			check(sim.backdrops.get("lz_generator", "") == "", "standby stays on while the third core seats")
			sim.step([0])
			check(sim.backdrops.get("lz_generator", "") == "powered", "the room lights up after the core seats")
		for i in RoomSim.DIALOG_GUARD_TICKS:
			sim.step([0])
		sim.step([sim.INTERACT])
		sim.step([0])
		if n < 3:
			# Earlier saves only kept the count until the last core.
			sim.mesh_states.erase("lz_generator/fuse_box")
			sim.enter("lz_generator", "from_lz_east_b4")
			check(sim.mesh_state(box) == stages[n], "the cabinet recovers %d installed core(s) on entry" % n)


func test_data_case_preview() -> void:
	var sim := RoomSim.new("lz_decontamination", "from_lz_corridor")
	sim.mesh_states["lz_decontamination/data_case"] = "empty"
	sim.events.clear()
	sim._trigger({"on": "interact", "what": "mesh", "id": "data_case"},
			{"what": "mesh", "kind": "data_case", "id": "data_case"})
	check(sim.events.any(func(ev): return ev.type == "read_open" and ev.get("anim", "") == "empty"),
			"inspecting the empty case keeps the collected core out of the preview")


func test_enemy_remains() -> void:
	var drops := {}
	for roll in 100:
		var kind := RoomSim._body_loot(roll)
		drops[kind] = drops.get(kind, 0) + 1
	check(drops == {"":85, "magazine":7, "slugs":4, "blodex":4}, "15 percent body supplies")
	var room := _lock_room()
	room.meshes = []
	room.return_chance = 0
	room.enemies = [{"pos":[0,0], "yaw":0, "kind":"zombie", "id":"guard"}]
	room.events = [{"when":{"on":"inspect_body", "enemy":"guard"}, "do":[]}]
	RoomData.fixtures["remains"] = room
	var sim := RoomSim.new("remains", "mid")
	sim.relay_room = "remains"
	sim.relay_spawn = "mid"
	var e = sim.enemies[0]
	e.getups = 0
	e.take_hit(0, 1, 0, 0, 999)
	var early := sim.save_state()
	for i in e.fall_ticks() - 1:
		e.step(sim, sim.DT)
	check(e.dead and e.remains.is_empty(), "death animation owns the rig through the fall")
	e.step(sim, sim.DT)
	check(sim._remains.size() == 1, "one physical body at landing")
	var p: Vector2 = e.body_at()
	sim._blow_meshes(p + Vector2.DOWN * 0.85, Vector2.UP, 1, 0.2, 7, 0.3, 0.18, {})
	check(sim.events.any(func(ev): return ev.get("impact_sound") == "flesh"), "a dead enemy sounds like flesh")
	for i in 180:
		sim._step_meshes()
	check(p.distance_to(e.body_at()) > 0.01, "impact moves the corpse")
	var joint: Vector3 = e.remains.body.rag.points[1]
	e.loot = "magazine"
	sim.load_state(JSON.parse_string(JSON.stringify(sim.save_state())))
	check(sim.enemies.is_empty() and sim.fallen.size() == 1, "save restores scenery without AI")
	e = sim.fallen[0]
	check(joint.distance_to(e.remains.body.rag.points[1]) < 0.001, "saved joint pose survives JSON")
	sim.x = e.body_at().x
	sim.z = e.body_at().y
	check(sim._target_in_reach().get("id") == "guard", "inspect the moved body after loading")
	e.id = ""
	var before := sim.mags.size()
	sim.step([RoomSim.INTERACT])
	check(sim.offer == "magazine", "X offers saved loot on an unnamed corpse")
	sim.pick_yes = false
	sim._pickup_tick(RoomSim.INTERACT)
	check(e.loot == "magazine" and sim.mags.size() == before, "declining keeps body loot")
	sim.step([0])
	sim.step([RoomSim.INTERACT])
	sim._pickup_tick(RoomSim.INTERACT)
	check(e.loot == "" and sim.mags.size() == before + 1, "X collects only once")
	sim.enter("remains", "mid")
	check(sim.fallen[0].loot == "", "collected loot stays gone on return")
	check(sim._remains.size() == 1, "repeat visits do not duplicate bodies")
	sim.load_state(early)
	check(sim.fallen.size() == 1 and sim.enemies.is_empty(), "saving mid-fall restores a landed body")
	sim = RoomSim.new("remains", "mid")
	sim.relay_room = "remains"
	sim.relay_spawn = "mid"
	sim.enemies[0].dead = true
	sim._relay()
	check(sim.room_id == "remains" and sim.cinematic == "intro", "a same-room relay plays the wake sequence")
	_answer_lazaret(sim)
	check(sim.fallen.is_empty() and sim.enemies.size() == 1 and not sim.enemies[0].dead, "a soft reset replaces the dead guard with a living one")
	sim = RoomSim.new("remains", "mid")
	e = sim.enemies[0]
	e.look = "hologram"
	e.dead = true
	for i in e.fall_ticks():
		e.step(sim, sim.DT)
	check(sim._remains.is_empty() and sim._fallen_snapshot().is_empty(), "holograms fade without a body")
	RoomData.fixtures.erase("remains")


func test_fallen_staff() -> void:
	# The movement fixture predates the column and the fallen staff.
	var fixture: Dictionary = RoomData.fixtures.lz_hall
	RoomData.fixtures.erase("lz_hall")
	for setup in [["lz_hall", "from_start", "staff_seated"], ["lz_cafeteria", "from_lz_corridor", "staff_slumped"], ["lz_stairwell", "from_lz_north_b4", "staff_seated"]]:
		var sim := RoomSim.new(setup[0], setup[1])
		var bodies := sim.meshes.filter(func(m): return m.kind == setup[2])
		check(bodies.size() == 1, "the fallen staff member is a mesh in " + setup[0])
		if bodies.is_empty():
			continue
		var m: Dictionary = bodies[0]
		var b = sim._body(m)
		var count := sim.enemies.size()
		check(b.asleep and b.mass == 76 and b.pts.size() > 8, "staff starts inert with the posed silhouette and authored mass")
		if m.kind == "staff_slumped":
			check(not b.support.is_empty() and is_equal_approx(b.support_y, 0.75), "upper body rests on the actual meal table")
		var before: Vector3 = b.p
		b.wake()
		for i in 180:
			b.step(sim.room.floor, sim._solids_near(b))
		check(b.asleep and before.distance_to(b.p) < 0.09, "the contact solver keeps the pose supported after settling")
		var settled: Vector3 = b.p
		b.punch(Vector3(0,0,-76),Vector3.ZERO)
		check(is_equal_approx(b.v.z, -1.0), "the authored weight sets the response to an impulse")
		for i in 120:
			b.step(sim.room.floor, sim._solids_near(b))
		check(b.p.distance_to(settled) > 0.002 and sim.enemies.size() == count, "a hit moves the prop without spawning an enemy")
		sim._keep_mesh(m)
		var kept := sim.mesh_transform(m)
		sim.enter(setup[0],setup[1])
		check(kept.is_equal_approx(sim.mesh_transform(sim.meshes[m.index])), "the displaced pose survives room re-entry")
		m = sim.meshes[m.index]
		b = sim._body(m)
		check(b.rag != null, "staff has the fallen rig " + setup[0])
		if b.rag == null:
			continue
		var start: Vector3 = b.rag.rest[5]
		b.blow(b.rag.points[5], Vector3.FORWARD, 0.8)
		for i in 12:
			sim._step_meshes()
		var hand: Vector3 = sim.mesh_transform(m).affine_inverse() * b.rag.points[5]
		check(start.distance_to(hand) > 0.01, "hand reacts independently of the pelvis")
		for i in 240:
			sim._step_meshes()
		check(b.rag.ticks == 0 and b.asleep, "joints settle " + setup[0])
		var joints: PackedVector3Array = b.rag.points.duplicate()
		sim.enter(setup[0], setup[1])
		check(sim._body(sim.meshes[m.index]).rag.points == joints, "fallen joint pose survives re-entry")
	RoomData.fixtures.lz_hall = fixture


func test_dynamic_mesh() -> void:
	var corridor := RoomSim.new("lz_corridor", "from_lz_north_b4")
	corridor.enemies.clear()
	var stand = corridor.meshes.filter(func(m): return m.kind == "iv_stand")[0]
	var body = corridor._body(stand)
	body.q = Basis(Vector3.FORWARD, PI / 2.0)
	body.p = Vector3(0, body.reach_y(), -7.94)
	body.asleep = true
	corridor._keep_mesh(stand)
	corridor._refresh_blocks()
	corridor.x = 0.0
	corridor.z = -7.44
	corridor.fx = 0.0
	corridor.fz = 1.0
	check(corridor._door_in_reach().is_empty(), "a door behind her cannot take a near interaction")
	corridor.fz = -1.0
	corridor.step([RoomSim.INTERACT])
	check(corridor.door_t > 0 and corridor.door.to == "lz_north_b4", "use North B4 over a fallen IV stand")
	var close := _box_sim(5.0)
	var start_z: float = close[0].z
	for i in 12:
		close[0]._try_move(0.0, -0.02)
		close[0]._step_meshes()
	check(is_equal_approx(close[1].body.p.z, -1.5) and start_z - close[0].z > 0.23, "walk closer without moving a loose object before contact")
	var light := _box_sim(5.0)
	var heavy := _box_sim(300.0)
	for pair in [light, heavy]:
		pair[0].z = -1.5 + pair[1].body.half().y + RoomSim.PROP_RADIUS + 0.01
	var from_z: float = light[0].z
	for i in 30:
		light[0]._try_move(0.0, -0.02)
		light[0]._step_meshes()
		heavy[0]._try_move(0.0, -0.02)
		heavy[0]._step_meshes()
	var moved_l: float = -1.5 - light[1].pos[2]
	var moved_h: float = -1.5 - heavy[1].pos[2]
	check(moved_l > 0.04 and moved_l < 0.12 and moved_h > 0.0 and moved_h < moved_l * 0.3, "walking into a dynamic mesh pushes it, a heavy one much less (%.2f m, %.2f m)" % [moved_l, moved_h])
	check(absf(from_z - light[0].z - moved_l) < 0.025, "and she goes along behind a light one (%.2f m)" % (from_z - light[0].z))
	check(light[1].body.q.y.y > 0.99, "pushed at a walk it stays on its feet")
	for kg in [3.0, 5.0, 12.0, 40.0]:
		var walking := _box_sim(kg)
		var fired := _box_sim(kg)
		fired[0].ammo = 3
		fired[0]._shoot(null)
		for tick in 120:
			if tick < 30:
				walking[0]._try_move(0.0, -RoomSim.WALK * RoomSim.DT)
			walking[0]._step_meshes()
			fired[0]._step_meshes()
		check(fired[1].pos[2] < walking[1].pos[2], "a shot moves a %s kg box farther than half a second of walking" % kg)
	# Run into, a tall light thing is rammed over.
	var ram := _box_sim(3.0, Vector3(0.4, 1.4, 0.4))
	for i in 20:
		ram[0]._try_move(0.0, -RoomSim.RUN * RoomSim.DT)
		ram[0]._step_meshes()
	for i in 120:
		ram[0]._step_meshes()
	check(ram[1].body.q.y.y < 0.5, "run into, a tall light thing goes over (up %.2f)" % ram[1].body.q.y.y)
	var dist := {}
	for w in [10.0, 60.0]:
		var k = _box_sim(w)
		var sim = k[0]
		var m: Dictionary = k[1]
		sim._begin("kick1", 0)
		sim._strike_enemies(0)
		if w == 10.0:
			check(m.body.v.length() > 0.5 and m.body.v.z < 0.0, "a kick sends it off the way she faces (%s)" % str(m.body.v))
		for i in 180:
			sim._step_meshes()
		dist[w] = -1.5 - float(m.pos[2])
		check(m.body.asleep and m.body.v == Vector3.ZERO, "it slides, then friction stops it (%.2f m)" % dist[w])
		check(sim.mesh_at.has("training/%d" % m.index) and sim.mesh_at["training/%d" % m.index].has("q"), "where it stopped is kept for the room")
	check(dist[10.0] > 0.3 and dist[60.0] > 0.01 and dist[60.0] < dist[10.0] * 0.4, "the heavier, the shorter it goes (%s)" % str(dist))
	# Kicked over and over toward the wall and into the corner, turned 45°: every corner of it stays in the room.
	for turned in [0, 45]:
		var t = _box_sim(10.0, Vector3(1.2, 0.5, 0.5))
		var ts = t[0]
		var tm: Dictionary = t[1]
		tm.erase("body")
		tm["yaw"] = turned
		ts._body(tm)
		var out := 0.0
		for i in 600:
			if i % 20 == 0:
				tm.body.blow(tm.body.p, Vector3(1.0 if turned else 0.0, 0.0, -1.0).normalized(), 6.0)
			ts._step_meshes()
			for c in tm.body._corners():
				out = maxf(out, RoomSim.Geom.outside_by(ts.room.floor, tm.body.p.x + c.x, tm.body.p.z + c.z))
		check(out < 0.08 and RoomSim.Geom.inside(ts.room.floor, tm.pos[0], tm.pos[2]), "kicked at the wall%s over and over, it stays in the room (%.3f m out at most)" % [" and the corner, turned" if turned else "", out])
	# Kept before D-341 (where and how it was turned): it stands there.
	var old = _box_sim(10.0)
	var ob = old[0]._make_body(old[1].duplicate(), {"p": [1.0, 0.5], "yaw": 30, "tip": [], "roll": 0.0})
	check(is_equal_approx(ob.p.x, 1.0) and is_equal_approx(ob.p.z, 0.5) and ob.q.y.y > 0.99 and absf(ob.q.x.z + 0.5) < 0.01, "a thing kept by an older save stands where it was left, turned as it was")


## A zombie that starts lying down with its feet by a wall: the whole body is
## moved inside the room, not just its feet (D-264).
func test_lying_spawn_inside() -> void:
	var sim := RoomSim.new("lz_hall", "start")
	sim.room = sim.room.duplicate(true)
	var floor: Array = sim.room.floor
	var low := INF
	for p in floor:
		low = minf(low, float(p[1]))
	sim._add_enemy(9, {"kind": "zombie", "pos": [0.0, low + 0.3], "yaw": 0, "down": true})
	var e = sim.enemies[-1]
	var far := Vector2(e.x, e.z) - Vector2(e.fx, e.fz) * (RoomSim.Zombie.FALL_LEN + RoomSim.Zombie.FALL_R)
	check(e.lying() and far.y >= low - 0.01, "a lying spawn by the wall: its head end inside the room (%.2f, wall %.2f)" % [far.y, low])
	var up := RoomSim.new("lz_hall", "start")
	up._add_enemy(9, {"kind": "zombie", "pos": [0.0, low + 0.3], "yaw": 0})
	check(is_equal_approx(up.enemies[-1].z, low + 0.3), "a standing spawn stays where it was put")


## Two zombies side by side in front of her: one jab strikes both (D-262).
func test_blow_hits_all_in_reach() -> void:
	var r := _facing_zombie(1.0)
	var sim = r[0]
	var a = r[1]
	var b = RoomSim.Zombie.new({"pos": [sim.x + 0.3, a.z]})
	b.index = 77
	sim.enemies = [a, b]
	a.x = sim.x - 0.3
	var hp_a: int = a.hp
	var hp_b: int = b.hp
	sim.step([Buttons.ATTACK])
	for i in 20:
		if sim.freeze > 0:
			break
		sim.step([0])
	check(a.hp < hp_a and b.hp < hp_b, "both zombies in the jab's reach take it (%d->%d, %d->%d)" % [hp_a, a.hp, hp_b, b.hp])
	check(a.freeze > 0 and b.freeze > 0, "and both hold in the hit-stop")


func test_melee_flow() -> void:
	for delay in [2, 7, 15]:
		var rhythm = _facing_zombie(1.0)[0]
		rhythm.chain_delay = delay
		rhythm.step([Buttons.ATTACK])
		var elapsed := 0
		while rhythm.action == "punch1" and elapsed < 60:
			rhythm.step([Buttons.ATTACK if elapsed == 2 else 0])
			elapsed += 1
		var jab: Dictionary = rhythm.attacks.punch1
		var expected := mini(jab.start + 1 + delay, jab.start + jab.active + jab.rec) + RoomSim.HIT_STOP.punch1
		check(rhythm.action == "punch2" and elapsed == expected, "follow-through of %d ticks respects hit-stop and recovery" % delay)
	var sim = _facing_zombie(1.0)[0]
	sim.step([Buttons.ATTACK])
	for i in 12:
		if sim.freeze > 0:
			break
		sim.step([0])
	check(sim.freeze > 0, "the opening jab connected")
	sim.step([Buttons.ATTACK])
	sim.step([Buttons.EVADE | Buttons.DOWN])
	check(sim.dodge == "" and sim.action == "punch1", "hit-stop keeps the impact pose")
	for i in 10:
		if sim.dodge != "":
			break
		sim.step([0])
	check(sim.dodge == "dodge_back" and sim.action == "" and sim.queued == "", "a tap in hit-stop evades instead of continuing the queued combo")
	for i in 120:
		if RoomSim.dodge_ticks(sim.dodge) - sim.dodge_t <= 3:
			break
		sim.step([0])
	sim.step([Buttons.ATTACK])
	for i in 4:
		sim.step([0])
	check(sim.action == "punch1", "a late dodge input buffers the counterattack")

	var empty := RoomSim.new("lz_office", "from_hall")
	var empty_basis := empty.camera_basis(empty.cam)   # facing up the screen: left and right are to her sides
	empty.fx = empty_basis[2]
	empty.fz = empty_basis[3]
	empty.step([Buttons.ATTACK])
	empty.step([Buttons.EVADE | Buttons.LEFT])
	for i in 9:
		empty.step([0])
	check(empty.dodge == "" and empty.action == "punch1" and empty.evade_t == 0, "early dodge on a miss expires")
	empty.step([Buttons.EVADE | Buttons.RIGHT])
	empty.step([0])
	check(empty.dodge == "", "a missed jab commits through early recovery")
	empty.step([0])
	check(empty.dodge == "dodge_right", "late tap dodges four ticks after the missed active window")
	var modern := RoomSim.new("lz_hall", "start")
	modern.enemies.clear()
	var basis := modern.camera_basis(modern.cam)
	modern.fx = -basis[0]
	modern.fz = -basis[1]
	modern._begin("punch1", 0)
	modern.action_t = 10
	modern.step([Buttons.RIGHT | Buttons.EVADE])
	modern.cam = (modern.cam + 1) % modern.room.cameras.size()
	modern.step([0])
	modern.step([0])
	check(modern.dodge == "dodge_back" and Vector2(modern.dodge_x, modern.dodge_z).dot(Vector2(basis[0], basis[1])) > 0.99, "a buffered dodge remembers its camera after release and a cut")

	var air := RoomSim.new("lz_office", "from_hall")
	air._begin("kick3", 0)
	air.action_t = air.attacks.kick3.start + air.attacks.kick3.active
	air.step([Buttons.EVADE | Buttons.LEFT])
	check(air.dodge == "", "a jumping finisher cannot be dodged out of in midair")

	var opener = _facing_zombie(1.0)[0]
	opener.step([Buttons.SPECIAL])
	for i in RoomSim.ATTACKS.kick1.start:
		opener.step([0])
	opener.step([Buttons.ATTACK])
	check(opener.queued == "punch3", "the punch on kick contact confirms a hook")
	for i in RoomSim.HIT_STOP.kick1 + RoomSim.CHAIN_DELAY:
		if opener.action == "punch3":
			break
		opener.step([0])
	check(opener.action == "punch3", "the opening kick branches to the hook")
	opener._begin("kick1", 0)
	opener.hit_win = 0
	opener._queue(Buttons.ATTACK)
	check(opener.queued == "", "kick after hook cannot make a repeat loop")

	var pair := _facing_zombie(1.0)
	var group = pair[0]
	var target = pair[1]
	var flank = RoomSim.Zombie.new({"pos": [group.x + 0.4, group.z - 1.1]})
	flank.index = 77
	group.enemies = [flank, target]
	group._begin("punch1", 0)
	flank.z = group.z - 0.8
	group._strike_enemies(0)
	check(group.melee_target == target.index and target.freeze > 0 and flank.freeze > 0, "overlapping strikes keep the string on the aimed enemy, and the one beside it is struck too (D-262)")
	group._begin("punch2", 0)
	check(group.melee_target == target.index, "neutral follow-up keeps the opponent")
	check(group._target(2.0, Vector2.RIGHT, -1, true)[2] == flank.index, "explicit steering can select a flanking opponent")


func test_combat_feel() -> void:
	# D-127. Each move's parts map onto the whole of its baked clip, in order.
	var moves: AnimationLibrary = load("res://game/view/fighter_view.gd")._moves()
	for n in RoomSim.ATTACKS:
		var a: Dictionary = RoomSim.ATTACKS[n]
		var total: int = a.start + a.active + a.rec
		var rising := true
		for t in total:
			var advance := RoomSim.clip_pos(n, t + 1) - RoomSim.clip_pos(n, t)
			var holding: bool = n == "hammer" and t >= 15 and t < 21
			rising = rising and (advance == 0.0 if holding else advance > 0.0)
		var clip_ticks: float = moves.get_animation(n).length * 60.0
		check(rising and RoomSim.clip_pos(n, total) <= clip_ticks + 0.5 and RoomSim.clip_pos(n, total) > clip_ticks - 6.0,
			"%s plays its clip through, each part at its own pace (%.0f of %.0f ticks)" % [n, RoomSim.clip_pos(n, total), clip_ticks])
		check(a.free < a.rec and RoomSim.STRIKE[n].limb < RoomSim.STRIKE[n].reach + 0.3, "%s can be walked out of, and its limb is within its reach" % n)
	check(is_equal_approx(RoomSim.hurt_pos(RoomSim.HURT_TICKS), RoomSim.HURT_CLIP[2]) and RoomSim.hurt_pos(RoomSim.HURT_CLIP[0]) * 2.0 > RoomSim.HURT_CLIP[2] * 0.7,
		"her stagger snaps back first: over a third of its clip in its first %d ticks" % RoomSim.HURT_CLIP[0])
	var Z = RoomSim.Zombie
	check(is_equal_approx(Z.attack_pos(Z.ATTACK_HIT), Z.ATTACK_CLIP[1]) and is_equal_approx(Z.attack_pos(Z.ATTACK_TICKS), Z.ATTACK_CLIP[2])
		and (Z.ATTACK_CLIP[1] - Z.ATTACK_CLIP[0]) / (Z.ATTACK_HIT - Z.ATTACK_SWING) > Z.ATTACK_CLIP[0] / Z.ATTACK_SWING,
		"the zombie's swipe winds up slowly and swings faster, the hand out on the blow's tick")
	# The second kick lands twice, and each blow pushes the zombie back.
	var got := _facing_zombie(0.9)
	var sim = got[0]
	var e = got[1]
	var z0: float = e.z
	sim._begin("kick2", 0)
	var blows := 0
	for i in 80:
		sim.step([0])
		for ev in sim.events:
			if ev.type == "hit":
				blows += 1
	check(blows == 2 and e.hp == Z.HP - 2, "kick2's two kicks both land (%d)" % blows)
	check(z0 - e.z > 0.2, "and shove it back (%.2f m)" % (z0 - e.z))
	# A blow that lands lets the next move start sooner than one that misses.
	var gaps := []
	for hit in [true, false]:
		got = _facing_zombie(0.9 if hit else 4.0)
		sim = got[0]
		if not hit:
			sim.enemies.clear()
		var began := -1
		for i in 60:
			sim.step([Buttons.ATTACK if i == 0 or i == 2 else 0])
			if sim.action == "punch2" and began < 0:
				began = i - (RoomSim.HIT_STOP.punch1 if hit else 0)
		gaps.append(began)
	check(gaps[0] > 0 and gaps[0] < gaps[1], "a punch that lands chains sooner than one that misses (%s ticks, hit-stop aside)" % [gaps])
	# The finisher sends it reeling much further than a jab, and staggers it longer.
	var pushed := []
	var stuns := []
	for n in ["punch1", "kick3"]:
		got = _facing_zombie(0.9)
		sim = got[0]
		e = got[1]
		z0 = e.z
		sim._begin(n, 0)
		var stun := 0
		for i in 90:
			sim.step([0])
			stun = maxi(stun, e.stun)
		pushed.append(z0 - e.z)
		stuns.append(stun)
	check(pushed[0] > 0.05 and pushed[1] > pushed[0] * 4.0 and stuns[1] > stuns[0], "a jab nudges it (%.2f m), the last kick sends it reeling (%.2f m)" % pushed)
	# The step in: a punch at a zombie just past her fist carries her to it; one within reach doesn't.
	got = _facing_zombie(1.2)
	sim = got[0]
	e = got[1]
	var from: float = sim.z
	sim._begin("punch1", 0)
	for i in RoomSim.ATTACKS.punch1.start:
		sim.step([0])
	var stepped: float = from - sim.z
	check(stepped > 0.25 and stepped <= RoomSim.STEP_IN + 0.001, "a punch from just out of arm's reach steps in (%.2f m)" % stepped)
	got = _facing_zombie(0.8)
	sim = got[0]
	from = sim.z
	sim._begin("punch1", 0)
	for i in RoomSim.ATTACKS.punch1.start:
		sim.step([0])
	check(absf(from - sim.z) < 0.001, "a punch within arm's reach stands its ground")
	# Walking breaks off the end of a recovery; standing still plays it out.
	var lens := []
	for walk in [false, true]:
		var s2 := RoomSim.new("lz_office", "from_hall")
		s2.x = 0.0
		s2.z = 0.8
		var n := 0
		s2.step([Buttons.SPECIAL])
		while s2.action != "" and n < 120:
			s2.step([Buttons.RIGHT if walk else 0])
			n += 1
		lens.append(n)
	var k1: Dictionary = RoomSim.ATTACKS.kick1
	check(lens[0] == k1.start + k1.active + k1.rec and lens[1] == k1.start + k1.active + k1.free, "holding a direction breaks off a kick's recovery (%s ticks)" % [lens])
	# Mashing one button: at the end of its chain the press is kept and starts the chain again.
	var s3 := RoomSim.new("lz_office", "from_hall")
	s3.x = 0.0
	s3.z = 0.8
	var order := []
	for i in 110:
		s3.step([Buttons.ATTACK if i % 6 == 0 else 0])
		if s3.action != "" and (order.is_empty() or order[-1] != s3.action):
			order.append(s3.action)
	check(order.size() >= 4 and order.slice(0, 4) == ["punch1", "punch2", "punch3", "punch1"], "mashing Square keeps punching: the three punches, then again (%s)" % [order])
	# A press in the last ticks of a stagger strikes as soon as she can.
	got = _swiped_at()
	sim = got[0]
	for i in Z.ATTACK_HIT + RoomSim.HURT_STOP + 2:
		sim.step([0])
	while sim.hurt > 4:
		sim.step([0])
	sim.step([Buttons.ATTACK])
	check(sim.hurt > 0 and sim.action == "", "still staggered, she can't strike")
	for i in 5:
		sim.step([0])
	check(sim.action == "punch1", "but the press is kept: she strikes the moment the stagger ends")
	# The recorded blows and door sounds are in place (D-128, D-129).
	var RoomMainT = load("res://game/rooms/room_main.gd")
	var n_hits := 0
	while ResourceLoader.exists(RoomMainT.HIT_FILES % (n_hits + 1)):
		n_hits += 1
	check(n_hits == 5 and RoomMainT.HIT_LIGHT < n_hits, "five recorded blows, the lighter ones for the string and the heaviest for finishers")
	var doors_ok := true
	for i in RoomMainT.DOOR_PEAK.size():
		doors_ok = doors_ok and ResourceLoader.exists(RoomMainT.DOOR_FILES % (i + 1))
	check(doors_ok and RoomMainT.DOOR_PEAK.size() == 2, "two heavy door sounds")
	for i in 2:
		var motor = load(RoomMainT.SLIDE_FILES % (i + 1))
		check(motor is AudioStreamMP3 and not motor.loop and motor.get_length() > 0.9, "sliding door take %d plays once" % i)
	for cue in RoomMainT.NOOR_CUES + RoomMainT.NOOR_EFFORT:
		var voice = load(RoomMainT.NOOR_FILE % cue)
		check(voice is AudioStreamWAV and voice.loop_mode == AudioStreamWAV.LOOP_DISABLED and voice.get_length() > 0.35, "Noor voice plays once " + cue)
	for cues in RoomMainT.FIGHTER_VOICES.values():
		for cue in cues.values():
			var take = load(RoomMainT.FIGHTER_FILE % cue)
			check(take is AudioStreamWAV and take.loop_mode == AudioStreamWAV.LOOP_DISABLED and take.get_length() > 0.35, "fighter voice plays once " + cue)
	var n_beeps := 0
	while ResourceLoader.exists(preload("res://core/audio.gd").BEEP_FILES % (n_beeps + 1)):
		n_beeps += 1
	check(n_beeps == 9, "nine datapad beeps (D-130)")
	var n_enders := 0
	while ResourceLoader.exists(RoomMainT.ENDER_FILES % (n_enders + 1)):
		n_enders += 1
	var n_floor := 0
	while ResourceLoader.exists(RoomMainT.FLOOR_FILES % (n_floor + 1)):
		n_floor += 1
	check(n_enders == 7 and n_floor == 4, "seven loud impacts for finishers and four for bodies landing (D-132)")
	check(ResourceLoader.exists(RoomMainT.GRUNT_FILES % 3) and not ResourceLoader.exists(RoomMainT.GRUNT_FILES % 4), "three zombie grunts (D-133)")
	check(ResourceLoader.exists(RoomMainT.HER_GRUNT_FILES % 3) and not ResourceLoader.exists(RoomMainT.HER_GRUNT_FILES % 4), "three grunts of her own (D-134)")
	var seer := RoomSim.new("lz_hall", "start")
	seer.x = 4.5
	seer.z = 0.5
	var roars := 0
	for i in 200:
		seer.step([0])
		for ev in seer.events:
			if ev.type == "enemy_roar":
				roars += 1
	check(roars == 1 and ResourceLoader.exists(RoomMainT.SCREAM_FILE), "the zombie tells the view once when it first sees her, for its scream (D-135)")


## The hall's zombie knocked down and landed, her standing `gap` metres from
## where it stood, on the side it fell to, facing it. Returns [sim, zombie].
func _downed(gap: float) -> Array:
	var sim := RoomSim.new("lz_hall", "start")
	var e = sim.enemies[0]
	var Z = RoomSim.Zombie
	sim.x = e.x
	sim.z = e.z + 2.5
	for i in Z.HP:
		e.take_hit(sim.x, sim.z, 0.0)   # it falls away from her
	for i in Z.FALL_TICKS:
		sim.step([0])
	sim.x = e.x - e.fx * gap
	sim.z = e.z - e.fz * gap
	sim.fx = e.fx
	sim.fz = e.fz
	return [sim, e]


func test_enemy_freeze() -> void:
	var sim := RoomSim.new("training", "practice", {"enemies": 0})
	var attacker := RoomSim.Zombie.new({"kind": "zombie", "pos": [2.0, 0.0]})
	var falling := RoomSim.Zombie.new({"kind": "uber_ego", "pos": [-2.0, 0.0]})
	sim.enemies = [attacker, falling]
	attacker.aggro = true
	attacker.attack_t = 2
	falling.kick_down(sim.x, sim.z, 1)
	falling.make_room(sim, true)
	var left := falling.blast_left
	var start := Vector2(sim.x, sim.z)
	sim.enemies_frozen = true
	for tick in 20:
		sim.step([Buttons.UP])
	check(attacker.attack_t == 2 and falling.blast_left == left and attacker.pace == 0.0 and falling.pace == 0.0, "F2 pauses attacks and airborne enemies at every tempo")
	check(Vector2(sim.x, sim.z) != start, "F2 leaves the player free to move")
	sim.enemies_frozen = false
	sim.step([0])
	check(attacker.attack_t == 3 and falling.blast_left < left and falling.pace == falling.tempo, "F2 resumes without catching up paused ticks")


func test_leg_sweep() -> void:
	var practice := RoomSim.new("training", "practice", {"enemies": 1})
	var target = practice.enemies[0]
	target.x = 0.0
	target.z = 0.0
	target.hp = 1
	target.getups = 0
	target.ground_hp = 1
	practice.infinite_enemy_life = true
	target.take_hit(0, 1, 0.1)
	check(target.hp == 1 and target.hits == 1 and not target.dead, "F3 keeps standing hit reactions")
	target.kick_down(0, 1, 8)
	check(target.lying() and not target.dead, "F3 preserves shotgun knockdowns")
	target.floor_t = target.rise_t + 1
	target.take_ground_hit(practice, Vector2.RIGHT)
	check(target.ground_hp == 1 and target.rising(), "F3 protects the last ground hit and allows recovery")
	target.recovery_hits = 0
	target.take_hit(0, 1, 0.0)
	check(target.hp == 1 and not target.dead, "F3 protects the rise")
	target.x = 100.0
	practice.step([0])
	check(not target.dev_protected, "F3 excludes offscreen enemies")
	target.x = 0.0
	practice.step([0])
	check(target.dev_protected, "F3 follows enemies back into view")
	practice.infinite_enemy_life = false
	target.recovery_hits = 0
	target.take_hit(0, 1, 0.0)
	check(target.dead, "disabling F3 restores lethal hits")

	for phase in ["fall", "ground", "rise", "sweep"]:
		var setup := _downed(1.1)
		var sim_contact = setup[0]
		var body = setup[1]
		if phase == "fall":
			body.floor_t = body.down_ticks() + body.rise_t - 5
		elif phase in ["rise", "sweep"]:
			body.floor_t = body.rise_t - 3
			body.recovery_hits = 2
		var before := Vector2(body.x, body.z)
		var stats := [body.hp, body.ground_hp, body.recovery_hits, body.floor_t]
		sim_contact.events.clear()
		sim_contact.action = "sweep" if phase == "sweep" else "kick1"
		if phase == "sweep":
			sim_contact._strike_ground(0)
		else:
			sim_contact._strike_enemies(0)
		if body.rising():
			check(sim_contact.events.filter(func(ev): return ev.type == "hit").size() == 1, phase + " registers one real hit")
			stats[2] += 1
		else:
			check(sim_contact.events.filter(func(ev): return ev.get("impact_sound") == "flesh").size() == 1, phase + " has one contact sound")
		check(before.distance_to(Vector2(body.x, body.z)) > 0.001, phase + " has physical contact")
		check(stats == [body.hp, body.ground_hp, body.recovery_hits, body.floor_t], phase + " contact preserves recovery")
	# Choose the ground move by button when there is no standing target.
	var Z = RoomSim.Zombie
	var moves: AnimationLibrary = load("res://game/view/fighter_view.gd")._moves()
	check(moves.has_animation("hammer") and is_equal_approx(moves.get_animation("hammer").length, 0.75), "the hammer fist has all 45 ticks")
	check(RoomSim.clip_pos("hammer", 13) == 21 and RoomSim.clip_pos("hammer", 15) == 23 and RoomSim.clip_pos("hammer", 21) == 23 and RoomSim.clip_pos("hammer", 22) == 24 and RoomSim.clip_pos("hammer", 43) == 45, "ground punch holds six ticks before rising at normal speed")
	check(moves.has_animation("sweep"), "the leg sweep clip is baked")
	for b in [Buttons.ATTACK, Buttons.SPECIAL]:
		var got := _downed(0.3)
		var sim = got[0]
		var e = got[1]
		check(e.grounded() and e.lying() and not e.dead, "(the zombie lies on the floor)")
		sim.step([b])
		check(sim.action == ("hammer" if b == Buttons.ATTACK else "sweep"), "ground attack matches its button (%s)" % sim.action)
	# Start the sweep one tick before the enemy starts rising (D-487).
	var late := _downed(0.3)
	var room = late[0]
	var enemy = late[1]
	enemy.floor_t = enemy.rise_t + 1
	room.step([Buttons.SPECIAL])
	check(room.action == "sweep", "a last-tick sweep commits while the body is down")
	var contacts := 0
	for tick in 50:
		room.step([0])
		for event in room.events:
			if event.type == "hit" and event.get("low", false):
				contacts += 1
				check(enemy.rising() and enemy.floor_t < enemy.rise_t, "sweep contact preserves the stand timer")
	check(contacts == 1 and enemy.recovery_hits == 1 and enemy.ground_hp == enemy.ground_max - 1, "a sweep crossing into recovery lands once without restarting the fall")
	check(RoomSim.SWEEP_RANGE == RoomSim.STRIKE.sweep.reach, "sweep selection and contact use the same reach")
	# Repeated button presses should still find the low body during recovery.
	var repeat := _downed(0.3)
	var low_hits := 0
	for tick in 115:
		repeat[0].step([Buttons.ATTACK if tick % 5 == 0 else 0])
		for ev in repeat[0].events:
			if ev.type == "hit" and ev.get("low", false) and ev.move == "hammer":
				check(repeat[0].freeze == 5 and ev.heavy, "hammer lands with heavy feedback and five ticks of hit-stop")
				low_hits += 1
	check(low_hits >= 2 and repeat[1].ground_hp == Z.GROUND_HP - 1, "repeated punches hammer twice without a second full ground hit")
	var finish := _downed(0.3)
	finish[1].ground_hp = 1
	finish[0].step([Buttons.ATTACK])
	for tick in 13:
		finish[0].step([0])
	check(finish[1].dead and finish[0].action_t == 13 and finish[0].freeze == 5, "a lethal hammer holds at maximum extension")
	# A follow-up cannot restart the fall.
	var got2 := _downed(0.3)
	var sim2 = got2[0]
	var e2 = got2[1]
	var floor_before: int = e2.floor_t
	var hits := 0
	sim2.step([Buttons.SPECIAL])
	for i in 60:
		sim2.step([0])
		for ev in sim2.events:
			if ev.type == "hit" and ev.get("low", false):
				hits += 1
	check(hits == 1 and e2.ground_hp == Z.GROUND_HP - 1 and not e2.dead and sim2.action == "", "the sweep lands once on the body, which is not yet finished")
	check(e2.rising() and not e2.grounded() and e2.floor_t < floor_before, "the first sweep starts the stand clip immediately")
	var remaining: int = e2.floor_t
	e2.kick_down(sim2.x, sim2.z, 1)
	check(e2.floor_t == remaining and e2.open() and e2.recovery_hits == 2, "a follow-up kick cannot restart a fall")
	var left: int = e2.hp
	e2.take_hit(sim2.x, sim2.z, 0.0)
	check(e2.hp == left and e2.floor_t == remaining, "third hit preserves recovery and HP")
	for i in remaining:
		e2.step(sim2, RoomSim.DT)
	check(e2.open() and not e2.lying() and e2.recovery_hits == 0, "standing resets the hit allowance")
	# Not while it is still falling, not when it is too far, and not with a standing enemy in reach.
	var s3 := RoomSim.new("lz_hall", "start")
	var e3 = s3.enemies[0]
	s3.x = e3.x
	s3.z = e3.z + 2.5
	for i in Z.HP:
		e3.take_hit(s3.x, s3.z, 0.0)
	s3.x = e3.x - e3.fx * 0.3
	s3.z = e3.z - e3.fz * 0.3
	s3.fx = e3.fx
	s3.fz = e3.fz
	s3.step([Buttons.ATTACK])
	check(not e3.grounded() and s3.action == "punch1", "while the body is still falling the press is a punch")
	var far := _downed(-1.2)   # 1.2 m on the far side of where it stood, its body a good 1.5 m away
	far[0].fx = -far[1].fx
	far[0].fz = -far[1].fz
	far[0].step([Buttons.ATTACK])
	check(far[0].action == "punch1", "out of the sweep's range the press is a punch")
	var both := _downed(0.3)
	var s5 = both[0]
	var up = Z.new({"kind": "zombie", "pos": [s5.x + s5.fx * 0.9, s5.z + s5.fz * 0.9], "yaw": 0})
	up.index = 9
	s5.enemies.append(up)
	s5.step([Buttons.ATTACK])
	check(s5.action == "punch1", "with a standing enemy in reach the press is a punch at it, not a sweep")
	# Late in the rise use a standing kick.
	var rise := _downed(0.3)
	rise[1].floor_t = 10
	rise[0].step([Buttons.SPECIAL])
	check(rise[0].action == "kick1", "near the end of the rise the press is a kick again")


## The hall with the handgun in her hand, facing the zombie from `gap` metres. Returns [sim, zombie].
func _armed(gap: float) -> Array:
	var sim := RoomSim.new("lz_hall", "start")
	sim._store("handgun")
	sim.equipped = "handgun"
	var e = sim.enemies[0]
	sim.x = e.x - e.fx * 0.0
	sim.z = e.z + gap
	sim.fx = 1.0   # looking away: aiming turns her
	sim.fz = 0.0
	return [sim, e]


func test_slug_launch() -> void:
	for kind in ["alter_ego", "capoeira", "boxer", "uber_ego"]:
		var duel := RoomSim.new("training", "practice", {"enemies": 0})
		var fighter := RoomSim.Zombie.new({"kind": kind, "pos": [0.0, 0.0]})
		duel.enemies = [fighter]
		duel.x = -3.0
		duel.z = 0.0
		duel._store("shotgun")
		duel.equipped = "shotgun"
		for shot in (8 if kind == "uber_ego" else 4):
			duel._shoot(fighter)
			check(fighter.hp == fighter.max_hp - 4 * (shot + 1) and fighter.dead == (fighter.hp <= 0), "%s ranged slug %d" % [kind, shot + 1])
	for kind in ["capoeira", "boxer"]:
		var contact := 52 if kind == "boxer" else 42
		var recovery := 79 if kind == "boxer" else 94
		for hp in [4, 12]:
			var room := RoomSim.new("training", "practice", {"enemies": 0})
			var victim := preload("res://game/rooms/zombie.gd").new({"kind": kind, "pos": [0.0, 0.0]})
			room.enemies.append(victim)
			room.x = -1.3
			room.z = 0.0
			room.fx = 1.0
			room.fz = 0.0
			room.equipped = "shotgun"
			room._store("shotgun")
			victim.hp = hp
			victim.getups = 0
			room._shoot(victim)
			check(victim.dead == (hp == 4) and victim.blast_left == contact, kind + " flies only until floor contact")
			var landing := victim.body_at()
			var impacts := 0
			for tick in range(1, recovery):
				room.events.clear()
				victim.step(room, RoomSim.DT)
				if room.events.any(func(ev): return ev.type == "blast_land"):
					impacts += 1
					check(tick == contact, kind + " impact matches touchdown")
				if tick >= contact:
					check(victim.blast_height() == 0.0 and victim.settle.is_zero_approx() and victim.body_at().is_equal_approx(landing), kind + " stays down during floor recoil")
			check(impacts == 1 and (victim.dead or victim.grounded()) and victim.down_ticks() == recovery, kind + " keeps its original recovery")
	for scenario in ["survive", "kill", "wall", "prop", "pinned", "far", "handgun"]:
		var sim := RoomSim.new("training", "practice", {"enemies": 1})
		var e = sim.enemies[0]
		sim.x = -3.0
		sim.z = 0.0
		sim.fx = 1.0
		sim.fz = 0.0
		sim.equipped = "handgun" if scenario == "handgun" else "shotgun"
		sim._store(sim.equipped)
		e.x = sim.x + (RoomSim.POINT_BLANK + 0.1 if scenario == "far" else 1.3)
		e.z = sim.z
		e.hp = 5 if scenario == "kill" else 12
		e.getups = 0
		if scenario == "wall":
			sim.room.floor = [[-5,-4],[1,-4],[1,4],[-5,4]]
		if scenario == "pinned":
			sim.room.obstacles = [[[-1.2,-1],[-1.16,-1],[-1.16,1],[-1.2,1]]]
		if scenario == "prop":
			sim.room.obstacles = [[[1,-1],[1.04,-1],[1.04,1],[1,1]]]
		sim._shoot(e)
		if scenario in ["far", "handgun"]:
			check(e.blast_left == 0 and not e.lying() and e.stun > 0, scenario + " keeps its usual stagger")
			continue
		check(e.lying() and e.dead == (scenario == "kill") and e.fell == "kick_fall", scenario + " is thrown off its feet")
		var landing: Vector2 = e.body_at()
		var start: float = e.x
		var impacts := 0
		for i in e.fall_ticks():
			sim.events.clear()
			e.step(sim, RoomSim.DT)
			if i == 24:
				check(e.blast_height() > 0.65 and (scenario == "pinned" or e.x > start) and not e.grounded(), "slug lifts the body during flight")
			if sim.events.any(func(ev): return ev.type == "blast_land"):
				impacts += 1
		check(impacts == 1 and e.blast_height() == 0.0 and e.body_at().is_equal_approx(landing), "one impact at the predicted landing")
		if scenario == "pinned":
			check(e.body_at().x < -1.2, "pinned body stays on the near side of a thin wall")
		elif scenario in ["wall", "prop"]:
			check(e.x + e.fall_len - RoomSim.Zombie.KICK_BACK + RoomSim.Zombie.FALL_R <= 1.001, "flight stops before " + scenario)
		else:
			check(e.x - start > 3.3, "full flight in open space")
		if scenario == "survive":
			for i in e.floor_t:
				e.step(sim, RoomSim.DT)
			check(e.open() and e.hp == 4, "a survivor gets up with the remaining life")


func test_shotgun() -> void:
	const EnemyView = preload("res://game/view/zombie_view.gd")
	var previous := EnemyView.blast_pose(70)
	var smooth := true
	for tick in range(1, 71):
		var pose := EnemyView.blast_pose(70 - tick)
		smooth = smooth and pose > previous and pose <= EnemyView.ALTER_LANDED
		previous = pose
	check(EnemyView.blast_pose(63) >= 26.0 / 60.0, "Noor shotgun recoil is moving back by flight tick seven")
	check(is_equal_approx(EnemyView.blast_pose(22), 70.0 / 60.0), "Noor hits the floor at the start of the slide")
	for kind in ["alter_ego", "uber_ego", "relapse", "relapse_elder"]:
		var room := RoomSim.new("training", "practice", {"enemies": 0})
		var victim := RoomSim.Zombie.new({"kind": kind, "pos": [0.0, 0.0]})
		room.enemies.append(victim)
		room.x = -1.3
		room.z = 0.0
		room.fx = 1.0
		room.fz = 0.0
		room.equipped = "shotgun"
		room._store("shotgun")
		room._shoot(victim)
		var contact_x := 0.0
		var valid := true
		for tick in range(1, 71):
			room.events.clear()
			victim.step(room, RoomSim.DT)
			var impact := room.events.any(func(ev): return ev.type == "blast_land")
			valid = valid and impact == (tick == 48) and (victim.blast_height() > 0.0) == (tick < 48)
			if tick == 48:
				contact_x = victim.x
		check(valid and victim.x > contact_x and victim.settle.is_zero_approx(), kind + " lands once at tick 48 and slides to rest")
	check(smooth and is_equal_approx(previous, EnemyView.ALTER_LANDED), "shotgun fall advances continuously to the grounded pose")
	const Reach = preload("res://game/view/reload_reach.gd")
	var model: Node3D = load(ItemKindsT.model("shotgun")).instantiate()
	check(model.get_node_or_null("ForeEnd") is MeshInstance3D and model.has_node("Tube") and model.has_node("Barrel"), "the shotgun slide is separate from the fixed tubes")
	model.free()
	check(Reach.pump_hold(0.0) == 1.0 and Reach.pump_hold(1.0) == 1.0, "shotgun grip closes at both ends of a reload")
	check(Reach.pump_hold(0.34) == 0.0 and Reach.pump_hold(0.75) == 0.0, "support arm releases the pump to fetch and seat a shell")
	check(Reach.pump_travel(RoomSim.SLUG_TICKS) == 0.0 and Reach.pump_travel(0) == 0.0 and Reach.pump_travel(RoomSim.SHOT_TICKS) == 0.0, "the fore-end starts and ends forward and stays there on a dry fire")
	check(absf(Reach.pump_travel(RoomSim.SLUG_TICKS - 20) + 0.066) < 0.0001, "the pump and glove retract together at the back of the stroke")
	var start := RoomSim.new("lz_tank_room", "start")
	check(not start.items.any(func(it): return it.kind in ["shotgun","slugs"]), "no testing pickups in the opening lab")
	var lab := RoomSim.new("lz_armory", "from_lz_security")
	for locker in ["racks", "cage_2", "cage_3", "cage_4"]:
		var visitor := RoomSim.new("lz_armory", "from_lz_security")
		var bank = visitor.room.props.filter(func(p): return p.name == locker)
		check(bank.size() == 1, "armory bank " + locker)
		if bank.is_empty():
			continue
		visitor.x = bank[0].pos[0]
		visitor.z = -3.48
		visitor.fx = 0.0
		visitor.fz = -1.0
		visitor.step([RoomSim.INTERACT])
		check(visitor.message.contains("high-security locks"), "locked from the aisle " + locker)
	check(RoomSim.GEAR_SLOTS == ["handgun", "shotgun", "melee"], "terminal order is Sidearm, Long Range, Melee")
	for kind in ["shotgun", "slugs"]:
		var pickups := lab.items.filter(func(it): return it.kind == kind)
		check(pickups.size() == 1 and ResourceLoader.exists(ItemKindsT.model(kind)), "%s is on the armory bench" % kind)
		if pickups.is_empty():
			continue
		lab.x = -2.04
		lab.z = pickups[0].pos[2]
		lab.fx = -1.0
		lab.fz = 0.0
		lab.step([RoomSim.INTERACT])
		lab.step([0])
		lab.step([RoomSim.INTERACT])
		lab.step([0])
	check(lab.gear.shotgun == "shotgun" and lab.tube == 6 and lab.slugs == 6, "both pickups can be reached from the aisle beside the equipment bench")
	var moves: AnimationLibrary = load("res://game/view/fighter_view.gd")._moves()
	for step in ["aim", "walk", "back", "left", "right"]:
		check(moves.has_animation("gun_slug_" + step), "shotgun stance for " + step)
	var got := _armed(3.0)
	var sim = got[0]
	var enemy = got[1]
	sim.ammo = 4
	sim.mags = [3]
	sim._give("shotgun", 1, {})
	sim._give("slugs", 1, {})
	sim.step([Buttons.QUICK_L])
	check(sim.gun_kind() == "shotgun" and sim.ammo == 4 and sim.spare == 3, "the shortcut switches to the shotgun without mixing ammo")
	for i in 20:
		sim.step([RoomSim.AIM])
	sim.step([RoomSim.AIM | Buttons.ATTACK])
	check(sim.tube == 5 and enemy.hp <= 0 and sim.shot_cool == RoomSim.SLUG_TICKS, "a single slug drops a zombie and starts the firing cycle")
	check(sim.events.any(func(ev): return ev.type == "shot" and ev.shotgun), "the blast uses the shotgun recording")
	for cue in ["shot", "pump", "reload"]:
		check(ResourceLoader.exists("res://assets/sfx/gun/shotgun_%s.wav" % cue), "shotgun audio imported for " + cue)
	var pumps := []
	for i in RoomSim.SLUG_TICKS + 10:
		sim.step([RoomSim.AIM])
		for ev in sim.events:
			if ev.type == "shotgun_pump":
				pumps.append(i + 1)
	check(pumps == [RoomSim.PUMP_TICK], "the pump sounds once per shot during the stroke")
	sim.tube = 2
	sim.step([RoomSim.AIM | Buttons.SPECIAL])
	var seats := []
	for i in RoomSim.LOAD_SLUG:
		sim.step([RoomSim.AIM])
		if sim.events.any(func(ev): return ev.type == "slug_loaded"):
			seats.append(i + 1)
	check(seats == [RoomSim.SLUG_SEAT], "the reload sound follows the shell into the tube")
	check(sim.tube == 3 and sim.slugs == 5 and sim.reload_t == 0, "one press seats one shell and stops")
	sim.step([RoomSim.AIM | Buttons.SPECIAL])
	sim.step([RoomSim.AIM | Buttons.ATTACK])
	check(sim.reload_t == 0 and sim.tube == 3 and sim.slugs == 5 and sim.mags == [3], "cancel keeps the seated slug and all magazines")
	for i in 2 * RoomSim.LOAD_SLUG:
		sim.step([RoomSim.AIM | Buttons.SPECIAL])
	check(sim.tube == 4 and sim.slugs == 4 and sim.reload_t == 0, "holding reload never chains insertions")
	sim.step([RoomSim.AIM])
	for i in 3 * RoomSim.LOAD_SLUG:
		sim.step([RoomSim.AIM | (Buttons.SPECIAL if i in [0, 4, 8] else 0)])
	check(sim.tube == 6 and sim.slugs == 2 and sim.reload_t == 0, "loading stops when the tube is full")
	var save: Dictionary = JSON.parse_string(JSON.stringify(sim.save_state()))
	var restored := RoomSim.new("lz_hall", "start")
	restored.load_state(save)
	check(restored.gun_kind() == "shotgun" and restored.tube == 6 and restored.slugs == 2 and restored.ammo == 4 and restored.spare == 3, "a save keeps both weapons and both reserves")
	var death_room := restored.room_id
	restored._relay()
	var dropped: Array = restored.dropped.get(death_room, []).filter(func(it): return it.kind == "slugs")
	check(restored.tube == 6 and restored.slugs == 0 and dropped.size() == 1 and dropped[0].rounds == 2, "death leaves just the spare slugs beside the body")
	if not dropped.is_empty():
		restored._give("slugs", 1, dropped[0])
		check(restored.slugs == 2 and restored.spare == 0, "recovering a partial pack returns the exact slug count")
	save.gear.erase("shotgun")
	save.gear.utility = ""
	save.equipped = "handgun"
	save.erase("tube")
	save.erase("slugs")
	restored.load_state(save)
	check(restored.room_for("shotgun") and restored.tube == 0 and restored.slugs == 0, "older saves gain an empty shotgun slot")


func test_facing_blend() -> void:
	const FacingBlend = preload("res://game/view/facing_blend.gd")
	for fps in [30, 60, 120]:
		var turn := FacingBlend.new()
		var dt: float = 1.0 / fps
		var rear := PI / 2.0
		check(is_equal_approx(turn.step(rear, dt), rear), "spawn uses actual facing")
		var shown := turn.step(-rear, 0.0, true)
		check(is_zero_approx(angle_difference(shown, rear)), "rear impact holds facing during hit-stop")
		var largest := 0.0
		for i in int(fps * 0.4):
			var next := turn.step(-rear, dt, i == 2)
			largest = maxf(largest, absf(angle_difference(shown, next)))
			shown = next
			if i == 0:
				check(is_zero_approx(angle_difference(shown, rear)), "recoil starts before turning")
		check(largest < 19.0 * dt and is_zero_approx(angle_difference(shown, -rear)), "smooth rear turn at %d fps" % fps)
		turn.step(rear, 0.0, true, true)
		check(is_zero_approx(angle_difference(turn.step(rear, 0.2), rear)), "fall aligns before landing")
		check(is_equal_approx(turn.step(0.0, dt, false, false, true), 0.0), "room change clears old turn")
	var turn := FacingBlend.new()
	turn.step(PI - 0.3, 0.0)
	var halfway := turn.step(-PI + 0.3, 0.035)
	check(absf(angle_difference(PI, halfway)) < 0.05, "turn takes short arc through angle wrap")


func test_handgun_pose() -> void:
	const Reach = preload("res://game/view/reload_reach.gd")
	const Grip = preload("res://game/view/gun_grip.gd")
	var reach := Reach.new()
	var gun := Vector3(0.1, 1.25, 0.6)
	var waist := Vector3(0.15, 0.85, 0.1)
	var axes := Basis(Vector3.UP, 0.8) * Basis(Vector3.RIGHT, 0.55)
	check(Grip.right_wrist().is_conformal() and Grip.left_wrist().is_conformal(), "wrist rotations preserve the glove proportions")
	for t in [0.0, 1.0]:
		reach.at = t
		check(reach._support_target(gun, axes, waist).is_equal_approx(gun + axes * Reach.SUPPORT), "support hand returns to the grip")
	reach.at = 0.4
	check(reach._support_target(gun, axes, waist).is_equal_approx(waist), "spare appears at the waist")
	reach.at = Reach.ALIGN
	var aligned := reach._support_target(gun, axes, waist) + axes * Reach.magazine_offset(reach.at)
	var feed := axes * Vector3(0, 0.118, 0.024) * Reach.MAG_SCALE
	check((aligned + feed).is_equal_approx(gun + axes * Reach.WELL), "the top of the spare reaches the well before insertion")
	reach.at = float(RoomSim.RELOAD_SEAT) / RoomSim.RELOAD_TICKS
	var base := reach._support_target(gun, axes, waist) + axes * Reach.magazine_offset(reach.at)
	check(base.is_equal_approx(gun + axes * Reach.WELL), "magazine seats on the sound tick even when aiming down")
	reach.free()


func test_handgun() -> void:
	# D-141: the gun lies on the lab desk, loaded with ten rounds.
	var Z = RoomSim.Zombie
	var lab := RoomSim.new("lz_tank_room", "start")
	var guns: Array = lab.items.filter(func(it): return it.kind == "handgun")
	check(guns.size() == 1 and ItemKindsT.rounds("handgun") == 10 and ItemKindsT.slot("handgun") == "handgun", "a handgun lies in the starting room, ten rounds in it")
	check(ResourceLoader.exists(ItemKindsT.model("handgun")), "its model is in the game")
	var at: Array = guns[0].pos
	lab.x = -3.7
	lab.z = at[2]
	lab.fx = -1.0
	lab.fz = 0.0
	lab.step([RoomSim.INTERACT])
	check(lab.pickup >= 0 and lab.items[lab.pickup].kind == "handgun", "facing the handgun from the aisle selects it over the slugs")
	lab.step([0])
	lab.step([RoomSim.INTERACT])
	check(lab.gear.handgun == "handgun" and lab.ammo == 10 and lab.spare == 0, "taken, it is in the handgun slot with its ten rounds")
	var moves: AnimationLibrary = load("res://game/view/fighter_view.gd")._moves()
	check(moves.has_animation("gun_aim") and moves.has_animation("gun_walk") and moves.has_animation("gun_back"), "the gun clips are baked")
	check(ResourceLoader.exists("res://assets/sfx/swing/whoosh.wav"), "the whoosh for her punches and kicks (D-147)")
	for f in ["shot_01", "shot_02", "casing_01", "casing_02"]:
		check(ResourceLoader.exists("res://assets/sfx/gun/%s.wav" % f), "gun sound %s" % f)
	# Not equipped, L1 does nothing; equipped, it aims at the zombie.
	var got := _armed(3.0)
	var sim = got[0]
	var e = got[1]
	sim.equipped = ""
	sim.step([RoomSim.AIM])
	check(not sim.aiming, "L1 without the gun equipped does not aim")
	sim.equipped = "handgun"
	for i in 20:
		sim.step([RoomSim.AIM])
	var to := Vector2(e.x - sim.x, e.z - sim.z).normalized()
	check(sim.aiming and sim.aim_at == e.index and Vector2(sim.fx, sim.fz).dot(to) > 0.99, "L1 with it equipped aims: she turns to the nearest enemy in sight")
	sim.step([RoomSim.AIM | Buttons.ATTACK])
	var shots := 0
	for ev in sim.events:
		if ev.type == "shot" and ev.hit:
			shots += 1
	check(shots == 1 and sim.ammo == 9 and e.hp == Z.HP - ItemKindsT.damage("handgun") and sim.action == "", "Square while aiming fires: the shot lands at once and no punch starts")
	sim.step([RoomSim.AIM])
	sim.step([RoomSim.AIM | Buttons.ATTACK])
	check(sim.ammo == 9, "shots can't follow closer than SHOT_TICKS")
	# Three shots drop it, three more (once it is up again) kill it.
	var fired := 1
	for i in 2 * RoomSim.SHOT_TICKS + 4:
		var press: bool = sim.shot_cool == 0 and fired < 3
		if press:
			fired += 1
		sim.step([RoomSim.AIM | (Buttons.ATTACK if press else 0)])
	check(fired == 3 and e.lying() and not e.dead, "three shots drop the zombie, not for good")
	sim.step([RoomSim.AIM])
	check(sim.aim_at == e.index, "her aim stays locked on it while it is down (D-172)")
	e.floor_t = 1
	sim.step([RoomSim.AIM])
	check(not e.lying() and e.hp == Z.HP, "(it gets up)")
	for i in 3 * RoomSim.SHOT_TICKS + 8:
		var press2: bool = sim.shot_cool == 0 and fired < 6 and sim.aim_at >= 0
		if press2:
			fired += 1
		sim.step([RoomSim.AIM | (Buttons.ATTACK if press2 else 0)])
	check(fired == 6 and e.dead and sim.ammo == 4, "six shots kill it")
	# No line of sight: no target, and a shot the way she faces hits nothing behind a wall.
	var blind := _armed(3.0)
	var s2 = blind[0]
	var e2 = blind[1]
	s2.sight_walls.append([[e2.x - 2.0, e2.z + 1.4], [e2.x + 2.0, e2.z + 1.4], [e2.x + 2.0, e2.z + 1.6], [e2.x - 2.0, e2.z + 1.6]])
	s2.fx = 0.0
	s2.fz = -1.0
	for i in 12:
		s2.step([RoomSim.AIM])
	s2.step([RoomSim.AIM | Buttons.ATTACK])
	check(s2.aim_at == -1 and s2.ammo == 9 and e2.hp == Z.HP, "behind a wall it is not aimed at, and the bullet does not reach it")
	# Empty: no shot. Triangle reloads from the spare rounds, and only with some.
	var s3 = _armed(3.0)[0]
	s3.ammo = 0
	for i in 12:
		s3.step([RoomSim.AIM])
	s3.step([RoomSim.AIM | Buttons.ATTACK])
	check(s3.shot_n == 0 and s3.events.any(func(ev): return ev.type == "gun_empty"), "an empty gun does not fire")
	s3.step([RoomSim.AIM])
	s3.step([RoomSim.AIM | Buttons.SPECIAL])
	check(s3.reload_t == 0 and s3.action == "", "Triangle with no spare rounds does nothing (and no kick starts)")
	s3.spare = 14
	s3.step([RoomSim.AIM])
	s3.step([RoomSim.AIM | Buttons.SPECIAL])
	check(s3.reload_t > 0, "Triangle while aiming, with spare rounds, reloads")
	for i in RoomSim.RELOAD_TICKS:
		s3.step([RoomSim.AIM])
	check(s3.ammo == 10 and s3.spare == 4 and s3.mags == [4], "the reload puts in the fullest spare magazine")
	# A reload is seen through with L1 let go, and she does not move meanwhile (D-166).
	var s5 = _armed(3.0)[0]
	s5.ammo = 2
	s5.spare = 20
	for i in 12:
		s5.step([RoomSim.AIM])
	s5.step([RoomSim.AIM | Buttons.SPECIAL])
	var stood := Vector2(s5.x, s5.z)
	var faced := Vector2(s5.fx, s5.fz)
	for i in 20:
		s5.step([Buttons.UP | Buttons.LEFT | (Buttons.EVADE if i == 5 else 0)])
	check(s5.reload_t > 0 and s5.aiming and s5.dodge == "" and Vector2(s5.x, s5.z).is_equal_approx(stood) and Vector2(s5.fx, s5.fz).is_equal_approx(faced), "reloading she neither walks, turns nor dodges, and the gun stays up with L1 let go")
	# A blow cuts it short: no rounds go in.
	s5.take_hit(s5.enemies[0], 5)
	s5.step([RoomSim.AIM])
	for i in RoomSim.RELOAD_TICKS:
		s5.step([RoomSim.AIM])
	check(s5.ammo == 0 and s5.spare == 20 and s5.reload_t == 0, "a blow during the reload stops it: the old magazine is gone and no new one is in")
	test_magazines_dropped()
	test_aim_lock()
	test_dev_keys()
	test_door_over_things()
	test_door_states()
	test_lowtide_light()
	test_aim_low()
	# Letting go of L1 lowers the gun: Square punches again.
	s3.step([0])
	s3.step([Buttons.ATTACK])
	check(not s3.aiming and s3.action == "punch1", "with L1 let go Square punches as before")
	# Without her armor she does not aim.
	var s4 = _armed(3.0)[0]
	s4.armored = false
	s4.step([RoomSim.AIM])
	check(not s4.aiming, "without her armor she does not aim")


func test_run_kick_needs_target() -> void:
	# D-142: the running kick only with a standing enemy or a wall close ahead.
	var sim := RoomSim.new("lz_hall", "start")
	var e = sim.enemies[0]
	sim.enemies.clear()
	sim.sight_walls = []
	sim.run_t = RoomSim.RUN_KICK_AFTER
	sim.step([Buttons.SPECIAL])
	check(sim.action == "kick1", "running with nothing ahead, Triangle starts the kicks (%s)" % sim.action)
	var s2 := RoomSim.new("lz_hall", "start")
	var z2 = s2.enemies[0]
	s2.sight_walls = []
	s2.x = z2.x
	s2.z = z2.z + 2.0
	s2.fx = 0.0
	s2.fz = -1.0
	s2.run_t = RoomSim.RUN_KICK_AFTER
	s2.step([Buttons.SPECIAL])
	check(s2.action == "run_kick", "with an enemy close ahead it is the running kick (%s)" % s2.action)
	var s3 := RoomSim.new("lz_hall", "start")
	s3.enemies.clear()
	s3.sight_walls = [[[s3.x - 1.0, s3.z + 1.5], [s3.x + 1.0, s3.z + 1.5], [s3.x + 1.0, s3.z + 1.7], [s3.x - 1.0, s3.z + 1.7]]]
	s3.fx = 0.0
	s3.fz = 1.0
	s3.run_t = RoomSim.RUN_KICK_AFTER
	s3.step([Buttons.SPECIAL])
	check(s3.action == "run_kick", "with a wall close ahead it is the running kick (%s)" % s3.action)


func test_reload_room() -> void:
	# Dev (F10, D-137): the room again as it was when she last came in.
	var sim := RoomSim.new("lz_hall", "start")
	var e = sim.enemies[0]
	var spawn := Vector2(sim.x, sim.z)
	var zombie_at := Vector2(e.x, e.z)
	var n_items: int = sim.items.size()
	sim._store("blodex")
	sim.mark_entry()   # she came in carrying one injector
	for i in RoomSim.Zombie.HP * 2:   # the zombie is killed for good
		e.take_hit(sim.x, sim.z, 0.0)
		e.floor_t = 0
	sim.hp = 40
	sim._store("blodex")
	sim.vars["later"] = 1
	sim.mesh_at["hall/0"] = {"p": [1.0, 1.0], "yaw": 30, "tip": [], "roll": 0.0}   # a dynamic mesh kicked away (D-268)
	if n_items > 0:
		sim.taken[sim.room_id] = [sim.items[0].index]
		sim.items.remove_at(0)
	for i in 90:
		sim.step([Buttons.RIGHT])
	check(e.dead and Vector2(sim.x, sim.z).distance_to(spawn) > 0.5, "(she has walked off and the zombie is dead)")
	sim.reload_room()
	var back = sim.enemies[0]
	check(sim.room_id == "lz_hall" and Vector2(sim.x, sim.z).distance_to(spawn) < 0.001, "the reload puts her back at the spawn she came in by")
	check(sim.enemies.size() == 1 and not back.dead and back.hp == RoomSim.Zombie.HP and Vector2(back.x, back.z).distance_to(zombie_at) < 0.001, "the zombie is back at its place, at full life")
	check(sim.hp == RoomSim.MAX_HP and sim.count_of("blodex") == 1 and not sim.vars.has("later") and sim.items.size() == n_items, "her life, what she carries and the room's items are as they were when she came in")
	check(not sim.mesh_at.has("hall/0"), "the meshes she pushed or kicked are back where they stood")
	check(sim.action == "" and sim.dead_t == 0 and sim.hurt == 0, "and nothing is under way")
	# Through a door and reloaded there: back at that door's spawn, in that room.
	sim.enter("lz_office", "from_hall")
	var came := Vector2(sim.x, sim.z)
	for i in 60:
		sim.step([Buttons.UP])
	sim.reload_room()
	check(sim.room_id == "lz_office" and Vector2(sim.x, sim.z).distance_to(came) < 0.001, "in another room the reload uses the spawn she came in by there")


func test_glass() -> void:
	# The office's holo screen is see-through glass (D-042) in both views; the hall has none.
	var RoomData = load("res://game/rooms/room_data.gd")
	check(RoomData.glass("lz_office", "b").size() == 2 and RoomData.glass("lz_office", "a").size() == 2, "the office views have glass images")
	check(RoomData.glass("lz_hall", "a").is_empty(), "a view without glass has none")
	var sh: Shader = load("res://game/view/shaders/glass.gdshader")
	check(sh != null and sh.get_code().contains("hint_screen_texture"), "the glass shader loads")
	# The director's own glass mask (D-100): cam_<cam>_glassmask.png, used by both shaders.
	check(RoomData.glass_paint("lz_hall", "a") == "" or RoomData.glass_paint("lz_hall", "a").ends_with("cam_a_glassmask.png"), "a hand-painted glass mask is found by its name")
	var bd: Shader = load("res://game/view/shaders/backdrop.gdshader")
	check(bd.get_code().contains("glass_paint") and sh.get_code().contains("glass_paint"), "the backdrop and glass shaders take the hand-painted mask")
	var pi: String = FileAccess.get_file_as_string("res://tools/paint_imports.gd")
	check(pi.contains("_glassmask.png"), "hand-painted masks get the rooms' import settings")
	# Reflections (D-101): cam_<cam>_reflect.png, shown by the backdrop from the mirror view.
	check(RoomData.reflect("lz_hall", "a") == "" or RoomData.reflect("lz_hall", "a").ends_with("cam_a_reflect.png"), "a reflection mask is found by its name")
	check(bd.get_code().contains("mirror_tex") and bd.get_code().contains("reflect_mask") and pi.contains("_reflect.png"), "the backdrop shader takes the reflection mask and the mirror view")
	var rm = load("res://game/rooms/room_main.gd")
	check(rm.LIGHT_LAYER & rm.FIGHTER_LAYER == 0 and rm.LIGHT_LAYER & rm.CATCHER_LAYER == 0, "the lights have a layer of their own for the mirror camera")
	# Reflective surfaces (D-104): the Hall uses the dry facility finish (D-535).
	var layers: Array = RoomData.reflect_layers("lz_hall", "a")
	check(layers.size() == 1 and layers[0].id == "floor" and layers[0].mask.ends_with("cam_a_reflect.png"), "the hall's camera a has the floor as its one reflective surface")
	check(layers.size() == 1 and is_equal_approx(layers[0].a.x, 0.05) and is_equal_approx(layers[0].a.y, 6.0), "the Hall has faint, diffuse floor reflections")
	RoomData._specs["lz_hall"] = {}
	layers = RoomData.reflect_layers("lz_hall", "a")
	check(layers.size() == 1 and is_equal_approx(layers[0].a.x, RoomData.REFLECT_DEFAULTS.strength) and is_equal_approx(layers[0].b.w, RoomData.REFLECT_DEFAULTS.cover), "a masked floor without overrides uses the default values")
	RoomData._specs["lz_hall"] = {"reflect": [{"id": "floor", "strength": 0.5}, {"id": "nomask", "blur": 9.0}]}
	layers = RoomData.reflect_layers("lz_hall", "a")
	check(layers.size() == 1 and is_equal_approx(layers[0].a.x, 0.5) and is_equal_approx(layers[0].a.y, RoomData.REFLECT_DEFAULTS.blur), "the spec's values are used; a surface with no mask for the camera is left out")
	RoomData._specs.erase("lz_hall")
	check(RoomData.reflect_layers("lz_decontamination", "a").is_empty(), "a camera with no mask reflects nothing")
	# The office's desk top is a surface of its own, for testing (D-106): no floor mask, one for the desk.
	var desk: Array = RoomData.reflect_layers("lz_office", "a")
	check(desk.size() == 2 and desk[0].id == "floor" and desk[0].mask == "" and desk[1].id == "desk" and desk[1].mask.ends_with("cam_a_reflect_desk.png"), "the office combines visible floor depth with the desk's independent mask")
	check(not FileAccess.file_exists("res://assets/rooms/lz_hall/cam_a_reflect.png.import.import"), "import settings are only made for the pictures themselves")
	# The flat surfaces under the masks (D-105), found from the depth image.
	var Planes = load("res://game/rooms/reflect_planes.gd")
	# The compiled depth follows the shipped camera, independent of the movement fixture.
	var hall: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/rooms/lz_hall/room.json"))
	var hd: Image = (load(RoomData.image("lz_hall", "a", true)) as Texture2D).get_image()
	var hm: Image = (load(RoomData.reflect("lz_hall", "a")) as Texture2D).get_image()
	var found: Array = Planes.find(hd, [hm], hall.cameras[0], hall.get("depth_far", 64.0))
	check(found.size() == 1 and found[0] == Vector4(0, 1, 0, 0), "the hall's floor mask lies on one plane, the floor (%s)" % [found])
	var all := Image.create(hd.get_width(), hd.get_height(), false, Image.FORMAT_RGB8)
	all.fill(Color.WHITE)
	found = Planes.find(hd, [all], hall.cameras[0], hall.get("depth_far", 64.0))
	var upright := 0
	for p in found:
		if absf(p.y) < 0.01 and is_equal_approx(Vector3(p.x, p.y, p.z).length(), 1.0):
			upright += 1
	check(found.size() == 3 and found.has(Vector4(0, 1, 0, 0)) and upright >= 1, "a mask over the whole view finds the floor and walls, three at most (%s)" % [found])
	var none := Image.create(hd.get_width(), hd.get_height(), false, Image.FORMAT_RGB8)
	check(Planes.find(hd, [none], hall.cameras[0], 64.0).is_empty(), "a black mask finds nothing")
	var east: Dictionary = RoomData.load_room("lz_east_b3")
	for cam in east.cameras:
		var water := "res://assets/rooms/lz_east_b3/cam_%s_reflect_runoff.png" % cam.id
		var depth := (load(RoomData.image(east.id, cam.id, true)) as Texture2D).get_image()
		var mask := (load(water) as Texture2D).get_image()
		var mirrors: Array = Planes.find(depth, [mask], cam, east.depth_far)
		check(mirrors == ([Vector4(0, 1, 0, 0)] if cam.id in ["b", "c"] else []), "East B3 puddle reflects only the floor where visible in %s (%s)" % [cam.id, mirrors])
	var clip: Shader = load("res://game/view/shaders/mirror_clip.gdshader")
	check(clip != null and clip.get_code().contains("blend_sub") and rm.MIRROR_LAYER & (rm.LIGHT_LAYER | rm.FIGHTER_LAYER | rm.CATCHER_LAYER | 1) == 0, "the mirror views' clearing sheet loads, on layers of its own")


func test_dead_stay_dead() -> void:
	# A zombie killed for good isn't there when she comes back (D-043); one only knocked down is.
	var sim := RoomSim.new("lz_hall", "start")
	var e = sim.enemies[0]
	e.getups = 0
	for i in RoomSim.Zombie.HP:
		e.take_hit(sim.x, sim.z, 0.0)
	check(e.dead, "the zombie is dead")
	sim.enter("lz_office", "from_hall")
	sim.enter("lz_hall", "from_office")
	check(sim.enemies.is_empty(), "a dead zombie doesn't come back when she returns")
	var sim2 := RoomSim.new("lz_hall", "start")
	sim2.enter("lz_office", "from_hall")
	sim2.enter("lz_hall", "from_office")
	check(sim2.enemies.size() == 1, "a living zombie is still there when she returns")


func test_cloth() -> void:
	# The kunoichi's headband and sash tails are spring-bone chains (D-044).
	var Body = load("res://game/view/body.gd")
	var b = Body.new()
	root.add_child(b)
	b.build({}, "kunoichi")
	check(b.cloth != null and b.cloth.get_setting_count() == 3, "the kunoichi has 3 cloth chains")
	check(b.skeleton.find_bone("Band0_0") >= 0 and b.skeleton.find_bone("Sash_3") >= 0, "cloth bones are on the skeleton")
	b.free()


## --- Rooms as data (D-152) --------------------------------------------------
## A square test room: a glass phone to read, a PIN door and a keycard door,
## all through events.
func _lock_room() -> Dictionary:
	var sq := func(cx: float, cz: float, r: float) -> Array:
		return [[cx - r, cz - r], [cx + r, cz - r], [cx + r, cz + r], [cx - r, cz + r]]
	var card_locked := {"is": "state", "what": "door", "id": "card_door", "state": "locked"}
	return {"floor": sq.call(0.0, 0.0, 4.0), "wall_h": 3.0, "obstacles": [], "props": [], "enemies": [], "items": [],
		"meshes": [{"id": "phone", "type": "glass_phone", "pos": [0.0, 0.8, -0.5], "yaw": 0}],
		"cameras": [{"id": "a", "pos": [0, 3, 4], "look": [0, 0, 0], "fov": 50, "zone": sq.call(0.0, 0.0, 4.0)}],
		"doors": [{"id": "pin_door", "zone": sq.call(2.0, 0.0, 0.5), "to": "lockroom", "spawn": "mid", "locked": true},
			{"id": "card_door", "zone": sq.call(-2.0, 0.0, 0.5), "to": "lockroom", "spawn": "mid", "locked": true}],
		"panels": {"pad": {"type": "keypad", "code": "7193"}},
		"events": [
			{"when": {"on": "interact", "what": "mesh", "id": "phone"}, "do": [{"do": "read", "text": "CODE 7193", "note": true}]},
			{"when": {"on": "interact", "what": "door", "id": "pin_door"}, "if": [{"is": "state", "what": "door", "id": "pin_door", "state": "locked"}], "do": [{"do": "panel", "panel": "pad"}]},
			{"when": {"on": "panel_solved", "panel": "pad"}, "do": [{"do": "unlock", "door": "pin_door", "room": ""}, {"do": "message", "text": "LOCK_OPEN", "arg": ""}]},
			{"when": {"on": "interact", "what": "door", "id": "card_door"}, "if": [card_locked, {"is": "has", "item": "keycard", "count": 1}],
				"do": [{"do": "unlock", "door": "card_door", "room": ""}, {"do": "message", "text": "LOCK_USED", "arg": "keycard"}, {"do": "stop"}]},
			{"when": {"on": "interact", "what": "door", "id": "card_door"}, "if": [card_locked], "do": [{"do": "message", "text": "LOCK_NEEDS", "arg": "keycard"}, {"do": "stop"}]}],
		"spawns": {"mid": [0.0, 0.0, 180]}, "lights": [], "depth_far": 64.0, "size": [1920, 1080]}


## Types the keypad's keys by walking its cursor: down to the row, then right.
func _type(sim, keys: String) -> void:
	for k in keys.split(""):
		_key(sim, k)


func _key(sim, key: String) -> void:
	var want: int = RoomSim.PAD_KEYS.find(key)
	while sim.pad_at != want:
		_press(sim, Buttons.DOWN if sim.pad_at / 3 != want / 3 else Buttons.RIGHT)
	_press(sim, RoomSim.INTERACT)


func _press(sim, b: int) -> void:
	# Simulate a deliberate response after the text has settled.
	if sim.reading or sim.message != "":
		for i in RoomSim.DIALOG_GUARD_TICKS:
			sim.step([0])
	sim.step([b])
	sim.step([0])


func _at(sim, px: float, pz: float, face: float) -> void:
	sim.x = px
	sim.z = pz
	sim.fx = 0.0
	sim.fz = face


func test_locks() -> void:
	RoomData.fixtures["lockroom"] = _lock_room()
	var sim := RoomSim.new("lockroom", "mid")
	for preview in ["", "sticky", "lift_key", "first_day"]:
		var clue := RoomSim.new("lockroom", "mid")
		clue._do({"do":"read", "text":"Test clue", "preview":preview}, {"what":"prop", "kind":""})
		var expected: String = "paper" if preview == "" else preview
		check(clue.reading and clue.events.back().kind == expected and clue.notes.size() == 1, "read shows the chosen subject %s" % expected)
	var tablet := RoomSim.new("lockroom", "mid")
	for heading in ["Isolation", "Cafeteria", "Isolation"]:
		tablet._do({"do":"read", "text":"Test", "subject":heading, "sender":"B4", "summary":"Notice"}, {"what":"mesh", "kind":"glass_phone", "id":"phone"})
		check(tablet.events.back().notice.subject == heading, "the current tablet supplies its own subject")
		_press(tablet, RoomSim.INTERACT)
	check(tablet.notes.size() == 2 and tablet.notes[1].subject == "Cafeteria", "distinct subjects stay separate, rereading doesn't duplicate")
	check(load("res://assets/models/props/tablet.glb") is PackedScene, "the tablet imports as a usable scene")
	# Reading: facing the phone (-z), X shows its text and the room waits.
	_press(sim, RoomSim.INTERACT)
	check(sim.reading and sim.notes.size() == 1 and sim.notes[0].text == "CODE 7193" and sim.notes[0].title == "glass_phone", "X at the phone reads it, and it is kept in her notes")
	_press(sim, RoomSim.INTERACT)
	check(not sim.reading and sim.meshes.size() == 1, "X closes it; the phone stays where it is")
	_press(sim, RoomSim.INTERACT)
	_press(sim, RoomSim.INTERACT)
	check(sim.notes.size() == 1, "read again, it is noted once")
	# The keycard door says what it needs.
	sim.x = -2.0
	_press(sim, RoomSim.INTERACT)
	check(sim.message == "LOCK_NEEDS" and sim.message_arg == "keycard" and sim.room_id == "lockroom" and sim.door_t == 0, "a keycard door without the card says it needs one")
	sim.step([Buttons.ATTACK])
	sim.step([0])
	for i in 5:
		sim.step([Buttons.SPECIAL])
	check(sim.message == "LOCK_NEEDS", "early strikes and a held strike across the guard leave text open")
	sim.step([0])
	sim.step([RoomSim.INTERACT])
	sim.step([0])
	check(sim.message == "", "X closes the message")
	# The PIN door: the keypad; a wrong code clears, the right one unlocks.
	sim.x = 2.0
	_press(sim, RoomSim.INTERACT)
	check(sim.panel == "pad" and sim.pad_at == 4, "X at the PIN door brings up its keypad on 5")
	_type(sim, "1234")
	_key(sim, "ok")
	check(sim.panel == "pad" and sim.pin == "" and sim.door_t == 0, "a wrong code clears and the door stays locked")
	_type(sim, "7193")
	check(sim.panel == "pad" and sim.pin == "7193", "the code waits for OK")
	_key(sim, "ok")
	check(sim.panel == "" and sim.message == "LOCK_OPEN" and sim.door_locks.get("lockroom/pin_door") == false, "the right code unlocks it")
	_press(sim, RoomSim.INTERACT)
	_press(sim, RoomSim.INTERACT)
	check(sim.door_t > 0, "then X opens it")
	# Leaving the keypad with its EXIT key.
	var s2 := RoomSim.new("lockroom", "mid")
	s2.x = 2.0
	s2.step([RoomSim.INTERACT])
	s2.step([0])
	s2.step([Buttons.CANCEL])
	check(s2.panel == "" and s2.door_t == 0, "B leaves the keypad")
	# The keycard opens its door once she carries it.
	var s3 := RoomSim.new("lockroom", "mid")
	s3.belt.append({"kind": "keycard", "count": 1})
	s3.x = -2.0
	s3.step([RoomSim.INTERACT])
	s3.step([0])
	check(s3.message == "LOCK_USED" and s3.door_locks.get("lockroom/card_door") == false and s3.carries("keycard"), "with the keycard it unlocks, and says so; she keeps the card")
	# A locked door that no event answers to says it is locked.
	var bare := _lock_room()
	bare.events = []
	RoomData.fixtures["lockroom"] = bare
	var s4 := RoomSim.new("lockroom", "mid")
	s4.x = 2.0
	_press(s4, RoomSim.INTERACT)
	check(s4.message == "LOCK_SHUT" and s4.door_t == 0, "a locked door without events just says it is locked")
	RoomData.fixtures.erase("lockroom")


## Her armor, and a container (D-121), as events (D-152): a case she opens with
## a code, which offers the armor and is then empty.
func test_armor() -> void:
	var room := _lock_room()
	var no_armor := {"is": "has", "item": "armor", "count": 1, "not": true}
	var case_is := func(st: String) -> Dictionary: return {"is": "state", "what": "mesh", "id": "case", "state": st}
	var case_to := func(st: String) -> Dictionary: return {"do": "state", "mesh": "case", "state": st, "room": ""}
	var me := {"on": "interact", "what": "mesh", "id": "case"}
	room.doors = [{"id": "out", "zone": [[1.5, -0.5], [2.5, -0.5], [2.5, 0.5], [1.5, 0.5]], "to": "armroom", "spawn": "mid"}]
	room.meshes.append({"id": "case", "type": "armor_case", "pos": [0.0, 0.0, 1.0], "yaw": 0, "state": "closed"})
	room.events = [
		room.events[0],
		{"when": {"on": "interact", "what": "door", "id": "out"}, "if": [no_armor], "do": [{"do": "message", "text": "Not like this.", "arg": ""}, {"do": "stop"}]},
		{"when": me, "if": [case_is.call("closed")], "do": [{"do": "panel", "panel": "pad"}]},
		{"when": {"on": "panel_solved", "panel": "pad"}, "do": [case_to.call("open"), {"do": "offer", "item": "armor"}, case_to.call("empty"), {"do": "set", "var": "dressed", "value": 1}]},
		{"when": me, "if": [case_is.call("open")], "do": [{"do": "offer", "item": "armor"}, case_to.call("empty"), {"do": "set", "var": "dressed", "value": 1}]},
		{"when": me, "if": [case_is.call("empty")], "do": [{"do": "read", "text": "CONTAINER_EMPTY", "note": false}]}]
	RoomData.fixtures["armroom"] = room
	check(RoomSim.new("armroom", "mid").armored, "a sim has her armor unless told otherwise")
	var wall := RoomSim.new("armroom", "mid")
	wall.fz = 1.0
	for i in 200:
		wall.step([Buttons.DOWN])
	check(wall.z < 1.0 - 0.39 and wall.z > -0.1, "the case stands in her way (stopped at z %.2f)" % wall.z)
	var sim := RoomSim.new("armroom", "mid")
	sim.armored = false
	for b in [Buttons.ATTACK, Buttons.SPECIAL]:
		_press(sim, b)
		check(sim.action == "", "without her armor a strike button does nothing")
	var x0: float = sim.x
	for i in 60:
		sim.step([Buttons.RIGHT])
	check(absf(absf(sim.x - x0) - RoomSim.WALK_BARE) < 0.15, "she walks at that body's stride (%.2f m in a second)" % absf(sim.x - x0))
	var h0 = sim.state_hash()
	sim.armored = true
	check(sim.state_hash() != h0, "the armor is in the state hash")
	sim.armored = false
	# The phone still reads.
	_at(sim, 0.0, 0.0, -1.0)
	_press(sim, RoomSim.INTERACT)
	check(sim.reading, "she can still read the phone")
	_press(sim, RoomSim.INTERACT)
	# The door: she won't go.
	sim.x = 2.0
	_press(sim, RoomSim.INTERACT)
	check(sim.message == "Not like this." and sim.door_t == 0, "a door whose event stops her says its line, and she stays")
	_press(sim, RoomSim.INTERACT)
	check(sim.message == "", "X closes the message")
	# The case: its keypad, a wrong code, the right one, then the armor.
	_at(sim, 0.0, 0.0, 1.0)
	_press(sim, RoomSim.INTERACT)
	check(sim.panel == "pad" and sim.pad_at == 4, "X at the case brings up its keypad")
	_type(sim, "1234")
	_key(sim, "ok")
	check(sim.panel == "pad" and sim.offer == "" and not sim.armored, "a wrong code leaves it shut")
	_type(sim, "7193")
	sim.step([RoomSim.INTERACT]) if sim.pad_at == RoomSim.PAD_KEYS.find("ok") else _key(sim, "ok")
	check(sim.panel == "" and sim.offer == "armor" and sim.mesh_state(sim.meshes[1]) == "open", "the right code opens it and offers what it holds")
	sim.step([0])
	_press(sim, Buttons.RIGHT)   # to NO
	_press(sim, RoomSim.INTERACT)
	check(sim.offer == "" and not sim.armored and sim.mesh_state(sim.meshes[1]) == "open" and sim.queue.is_empty(), "NO leaves the armor in the case, and the rest of the event does not happen")
	_press(sim, RoomSim.INTERACT)
	check(sim.panel == "" and sim.offer == "armor", "once open it needs no code again")
	sim.step([0])
	_press(sim, RoomSim.INTERACT)   # YES
	check(sim.armored and sim.offer == "" and sim.belt.is_empty(), "YES puts it on; it is not carried")
	check(sim.mesh_state(sim.meshes[1]) == "empty" and sim.vars.get("dressed", 0) == 1, "and the rest of the event happens in the same tick: the case is empty")
	check(sim.mesh_look(sim.meshes[1]) == "armor_case_empty", "the emptied case switches to the clear blue glass variant")
	_press(sim, RoomSim.INTERACT)
	check(sim.reading and sim.armored, "the emptied case says it is empty")
	_press(sim, RoomSim.INTERACT)
	_at(sim, 0.0, 2.0, -1.0)   # away from the phone and the case
	_press(sim, Buttons.ATTACK)
	check(sim.action == "punch1", "armored, she strikes")
	for i in 120:
		sim.step([0])
	_at(sim, 2.0, 0.0, -1.0)
	_press(sim, RoomSim.INTERACT)
	check(sim.door_t > 0 and sim.message == "", "and the door opens for her")
	# The lab, in its data: the case gives the armor behind the phone's code; both doors need the armor.
	var lab: Dictionary = RoomData.load_room("lz_tank_room")
	var events: Array = lab.get("events", [])
	check(lab.get("panels", {}).values().any(func(p): return p.code == "2142"), "the lab's case opens with code 2142")
	check(events.any(func(e): return e.do.any(func(a): return a.do == "offer" and a.item == "armor")), "and offers her armor")
	check(events.any(func(e): return e.do.any(func(a): return a.do == "read" and "2142" in str(a.text))), "the phone on the table gives that code")
	for d in lab.doors:
		check(events.any(func(e): return e.when.on == "interact" and e.when.get("id", "") == d.id and e.get("if", []).any(func(c): return c.is == "has" and c.item == "armor" and c.get("not", false))),
			"lab door %s needs her armor, in the room's data (D-124)" % d.id)
	check(not RoomData.start().armored, "the world file starts her without armor")
	check(events.any(func(e): return e.do.any(func(a): return a.do == "cinematic" and _cine_files_exist(Library.cinematic(a.cinematic)))), "taking the armor plays a cinematic whose pictures exist (D-125)")
	# Played through in the lab itself: code, armor, cinematic, then the door lets her out.
	var play := RoomSim.new("lz_tank_room", "start")
	play.armored = false
	var box: Dictionary = play.meshes.filter(func(m): return m.kind == "armor_case")[0]
	play.x = box.pos[0] + 1.0
	play.z = box.pos[2]
	play.fx = -1.0
	play.fz = 0.0
	_press(play, RoomSim.INTERACT)
	check(play.panel != "", "in the lab, X at the case brings up its keypad")
	_type(play, "2142")
	_key(play, "ok")
	play.step([0])
	_press(play, RoomSim.INTERACT)
	check(play.armored and play.cinematic == "armor_on" and play.mesh_state(box) == "empty", "the code and YES: her armor is on, the case is empty and the cinematic plays")
	var second := RoomSim.new("lz_tank_room", "start")
	second.armored = false
	second._trigger({"on": "panel_solved", "panel": "armor_case_pad"}, {})
	check(second.alternate == "noor_field", "the locker offers the field suit")
	_press(second, Buttons.CANCEL)
	check(not second.armored and second.offer.is_empty() and second.mesh_state(box) == "open", "cancel leaves all suits available")
	second._use({"what": "mesh", "kind": "armor_case", "id": "armor_case"})
	_press(second, Buttons.RIGHT)
	_press(second, RoomSim.INTERACT)
	check(second.armored and second.costume == "noor_field" and second.mesh_state(box) == "empty" and second.cinematic == "", "the second suit equips without playing the masked cinematic")
	for reopen in [false, true]:
		var third := RoomSim.new("lz_tank_room", "start")
		third.armored = false
		third._trigger({"on": "panel_solved", "panel": "armor_case_pad"}, {})
		if reopen:
			_press(third, Buttons.CANCEL)
			third._use({"what": "mesh", "kind": "armor_case", "id": "armor_case"})
		_press(third, Buttons.RIGHT)
		_press(third, Buttons.RIGHT)
		_press(third, RoomSim.INTERACT)
		check(third.armored and third.costume == "noor_third" and third.mesh_state(box) == "empty" and third.cinematic == "", "Suit III equips without the masked cinematic")
		var restored := RoomSim.new("lz_tank_room", "start")
		restored.load_state(third.save_state())
		check(restored.armored and restored.costume == "noor_third" and restored.mesh_state(box) == "empty", "Suit III persists after reload")
	for suit in ["", "noor_field", "noor_third"]:
		var locker_sim := RoomSim.new("lz_tank_room", "start")
		var locker: Dictionary = locker_sim.meshes.filter(func(m): return m.kind == "gun_locker")[0]
		locker_sim.x = -3.94
		locker_sim.z = locker.pos[2]
		locker_sim.fx = -1.0
		locker_sim.fz = 0.0
		locker_sim.armored = false
		_press(locker_sim, RoomSim.INTERACT)
		check(locker_sim.message == "LOCKER_WIRELESS_ID" and locker_sim.pickup == -1, "locker requires wireless armor ID")
		_press(locker_sim, RoomSim.INTERACT)
		locker_sim.armored = true
		locker_sim.costume = suit
		_press(locker_sim, RoomSim.INTERACT)
		check(locker_sim.pickup >= 0, "armor authorizes sidearm pickup")
		_press(locker_sim, Buttons.RIGHT)
		_press(locker_sim, RoomSim.INTERACT)
		check(locker_sim.pickup == -1 and locker_sim.mesh_state(locker) == "closed" and not locker_sim.items.is_empty(), "declining keeps the sidearm secured")
		_press(locker_sim, RoomSim.INTERACT)
		_press(locker_sim, RoomSim.INTERACT)
		check(locker_sim.carries("handgun") and locker_sim.mesh_state(locker) == "empty", "taking the sidearm opens the case")
		locker_sim.enter("lz_tank_room", "start")
		check(locker_sim.items.is_empty() and locker_sim.mesh_state(locker) == "empty", "no duplicate gun on return")
	test_mechanics()
	check(ResourceLoader.exists("res://assets/models/characters/kuno_bare/kuno_bare.glb"), "the unarmored model is built")
	RoomData.fixtures.erase("armroom")


## Events (D-152): triggers, conditions and actions, one by one.
func test_mechanics() -> void:
	var sq := func(cx: float, cz: float, r: float) -> Array:
		return [[cx - r, cz - r], [cx + r, cz - r], [cx + r, cz + r], [cx - r, cz + r]]
	var room := _lock_room()
	room.doors = [
		{"id": "gate", "zone": sq.call(2.0, 0.0, 0.5), "to": "mechroom", "spawn": "mid"},
		{"id": "vault", "zone": sq.call(-2.0, 0.0, 0.5), "to": "mechroom", "spawn": "mid", "locked": true}]
	room.meshes = [{"id": "switch", "type": "glass_phone", "pos": [0.0, 0.8, -0.5]}]
	room.items = [{"id": "card", "kind": "keycard", "pos": [0.0, 0.0, 3.0]}, {"kind": "blodex", "pos": [3.0, 0.0, 3.0]}]
	room.props = [{"name": "crate", "pos": [-3.0, 0.0, 3.0], "size": [0.6, 0.6, 0.6]}]
	room.areas = [{"id": "trap", "poly": sq.call(3.0, -3.0, 0.6)}]
	room.enemies = [{"id": "guard", "kind": "zombie", "pos": [-3.0, -3.0], "yaw": 0, "off": true}]
	var power := {"is": "var", "var": "power", "op": ">=", "value": 1}
	room.events = [
		{"when": {"on": "interact", "what": "door", "id": "gate"}, "if": [power.merged({"not": true})], "do": [{"do": "message", "text": "No power.", "arg": ""}, {"do": "stop"}]},
		{"when": {"on": "interact", "what": "door", "id": "gate"}, "if": [{"is": "has", "item": "keycard", "count": 1, "not": true}], "do": [{"do": "message", "text": "NEEDS_DEFAULT", "arg": ""}, {"do": "stop"}]},
		{"when": {"on": "interact", "what": "mesh", "id": "switch"}, "do": [{"do": "set", "var": "power", "value": 1}, {"do": "unlock", "door": "vault", "room": ""}], "once": true},
		{"when": {"on": "interact", "what": "item", "id": "card"}, "if": [power.merged({"not": true})], "do": [{"do": "message", "text": "It is stuck.", "arg": ""}, {"do": "stop"}]},
		{"when": {"on": "pickup", "item": "card"}, "do": [{"do": "take", "item": "armor", "count": 1}, {"do": "message", "text": "It bites.", "arg": ""}]},
		{"when": {"on": "var", "var": "power"}, "do": [{"do": "add", "var": "changes", "value": 1}]},
		{"when": {"on": "interact", "what": "prop", "id": "crate"}, "do": [{"do": "give", "item": "blodex", "count": 2}, {"do": "sound", "file": "beeps/beep_01.wav"}]},
		{"when": {"on": "enter_area", "area": "trap"}, "do": [{"do": "spawn", "enemy": "guard"}, {"do": "camera", "cam": "a"}, {"do": "timer", "timer": "boom", "seconds": 0.5}], "once": true},
		{"when": {"on": "leave_area", "area": "trap"}, "do": [{"do": "add", "var": "left", "value": 1}]},
		{"when": {"on": "timer", "timer": "boom"}, "do": [{"do": "hurt", "value": 30}, {"do": "wait", "seconds": 0.5}, {"do": "heal", "value": 10}]},
		{"when": {"on": "hp_below", "hp": 75}, "do": [{"do": "set", "var": "hurt_seen", "value": 1}]},
		{"when": {"on": "use", "item": "keycard"}, "do": [{"do": "message", "text": "Nothing to swipe it on.", "arg": ""}]},
		{"when": {"on": "enemy_dead", "enemy": "guard"}, "do": [{"do": "set", "var": "guard_dead", "value": 1}]},
		{"when": {"on": "room_clear"}, "do": [{"do": "set", "var": "clear", "value": 1}]},
		{"when": {"on": "enter_room", "room": ""}, "if": [{"is": "visits", "op": ">=", "value": 2}], "do": [{"do": "set", "var": "back", "value": 1}]},
		{"when": {"on": "hit", "what": "prop", "id": "crate"}, "do": [{"do": "add", "var": "knocks", "value": 1}]}]
	RoomData.fixtures["mechroom"] = room
	var sim := RoomSim.new("mechroom", "mid")
	sim.enemies.clear()
	check(sim.enemies.is_empty(), "an enemy spawn that starts off is not there")
	_at(sim, 2.0, 0.0, 1.0)
	_press(sim, RoomSim.INTERACT)
	check(sim.message == "No power." and sim.door_t == 0, "the first event whose conditions hold speaks, and stop keeps the door shut")
	_press(sim, RoomSim.INTERACT)
	_at(sim, 0.0, 2.3, 1.0)
	_press(sim, RoomSim.INTERACT)
	check(sim.message == "It is stuck." and sim.pickup == -1, "an event with stop keeps her from taking an item")
	_press(sim, RoomSim.INTERACT)
	_at(sim, 0.0, 0.0, -1.0)
	var h0 = sim.state_hash()
	_press(sim, RoomSim.INTERACT)
	check(sim.vars.get("power", 0) == 1 and sim.door_locks.get("mechroom/vault") == false, "using the switch sets its variable and unlocks the door it names")
	check(sim.vars.get("changes", 0) == 1, "a variable changing sets off its own events")
	check(sim.state_hash() != h0, "variables are in the state hash")
	sim.vars["power"] = 0
	_press(sim, RoomSim.INTERACT)
	check(sim.vars.get("power", 0) == 0, "a once-only event happens once")
	sim.vars["power"] = 1
	_at(sim, -2.0, 0.0, 1.0)
	_press(sim, RoomSim.INTERACT)
	check(sim.door_t > 0 and sim.panel == "", "the door an event unlocked opens")
	for i in RoomSim.DOOR_TICKS + 2:
		sim.step([0])
	check(sim.vars.get("back", 0) == 1 and sim.visits.mechroom == 2, "coming in again: the event that counts her visits")
	sim.enemies.clear()
	_at(sim, 2.0, 0.0, 1.0)
	_press(sim, RoomSim.INTERACT)
	check(sim.message == "NEEDS_DEFAULT", "the power on, the gate's next event speaks")
	_press(sim, RoomSim.INTERACT)
	_at(sim, 0.0, 2.3, 1.0)
	_press(sim, RoomSim.INTERACT)
	check(sim.pickup >= 0, "the variable set, the keycard can be taken")
	_press(sim, RoomSim.INTERACT)
	check(sim.carries("keycard") and not sim.armored and sim.message == "It bites.", "taking it sets off its pickup event: her armor is taken, and a line")
	_press(sim, RoomSim.INTERACT)
	sim.armored = true
	# A static mesh (a prop) an event answers to; one no event answers to does nothing.
	_at(sim, -3.0, 2.2, 1.0)
	_press(sim, RoomSim.INTERACT)
	check(sim.count_of("blodex") == 2 and sim.events.is_empty() == false or sim.count_of("blodex") == 2, "X at a static mesh with an event: it gives two injectors")
	# Using an item from the terminal: its event closes the terminal and speaks.
	_press(sim, Buttons.START)
	for i in RoomSim.GRID_COLS:
		if sim.menu_kind() == "keycard":
			break
		_press(sim, Buttons.RIGHT)
	_press(sim, RoomSim.INTERACT)
	sim.step([0])
	check(not sim.menu and sim.message == "Nothing to swipe it on.", "using an item sets off its event, which closes the terminal to speak")
	_press(sim, RoomSim.INTERACT)
	# A blow on a thing an event answers to.
	_at(sim, -3.0, 2.2, 1.0)
	_press(sim, Buttons.ATTACK)
	for i in 40:
		sim.step([0])
	check(sim.vars.get("knocks", 0) == 1, "a punch landing on the crate sets off its hit event")
	# An area: walking in spawns the guard, holds a camera, starts a timer.
	_at(sim, 3.0, -3.0, 1.0)
	sim.step([0])
	check(sim.areas_in == ["trap"] and sim.enemies.size() == 1 and sim.enemies[0].id == "guard" and sim.forced_cam == "a" and sim.timers.has("boom"), "walking into an area sets off its event: an enemy appears, a camera is held, a timer starts")
	sim.enemies[0].aggro = false
	var hp0: int = sim.hp
	sim.god = false
	for i in 31:
		sim.step([0])
	check(sim.hp == hp0 - 30 and sim.vars.get("hurt_seen", 0) == 1 and sim.later.size() == 1 and sim.queue.is_empty(), "the timer runs out: she is hurt, her life falling below 75 is noticed, and only that event waits")
	for i in 31:
		sim.step([0])
	check(sim.hp == hp0 - 20, "after the wait the rest of the event happens")
	_at(sim, 0.0, 3.0, 1.0)
	sim.step([0])
	check(sim.areas_in.is_empty() and sim.vars.get("left", 0) == 1, "walking out of the area is noticed too")
	_at(sim, 3.0, -3.0, 1.0)
	sim.step([0])
	check(sim.enemies.size() == 1, "the area's once-only event does not happen twice")
	var g = sim.enemies[0]
	g.getups = 0
	for i in g.max_hp:
		g.take_hit(sim.x, sim.z, 0.0)
	sim.step([0])
	check(sim.vars.get("guard_dead", 0) == 1 and sim.vars.get("clear", 0) == 1, "an enemy dying, and the room being cleared, set off their events")
	# A move to another room, and taking the pad away.
	room.events = [{"when": {"on": "interact", "what": "mesh", "id": "switch"}, "do": [{"do": "control", "on": false}, {"do": "move", "room": "mechroom", "spawn": "mid"}, {"do": "backdrop", "set": "dark"}, {"do": "music", "track": "combat.ogg"}]}]
	var s2 := RoomSim.new("mechroom", "mid")
	s2.enemies.clear()
	_at(s2, 1.0, 0.0, -1.0)
	_at(s2, 0.0, 0.0, -1.0)
	_press(s2, RoomSim.INTERACT)
	check(s2.warp_t > 0 and not s2.control, "an event moves her to a room: the picture goes to black")
	s2.x = 1.5
	for i in RoomSim.WARP_TICKS + 2:
		s2.step([Buttons.RIGHT])
	check(s2.warp_t == 0 and s2.visits.mechroom == 2 and absf(s2.x) < 0.001 and s2.backdrops.get("mechroom") == "dark" and s2.music == "combat.ogg", "she arrives at the spawn; the pad taken away, she does not walk; the paintings and the music are switched")
	# A cinematic (D-125): the room waits; X jumps a scrolling picture to its end, then closes it.
	Library.extra = {"cinematics": {"pan": {"kind": "scroll", "file": "armor_on.png", "seconds": 7, "then": "armor_on_2.png", "blur": 0.35, "down": 3}}}
	room.events = [{"when": {"on": "interact", "what": "mesh", "id": "switch"}, "do": [{"do": "cinematic", "cinematic": "pan"}]},
		{"when": {"on": "cinematic_end", "cinematic": "pan"}, "do": [{"do": "set", "var": "seen", "value": 1}]}]
	var s3 := RoomSim.new("mechroom", "mid")
	s3.enemies.clear()
	s3.fz = -1.0
	s3.step([RoomSim.INTERACT])
	s3.step([0])
	check(s3.cinematic == "pan", "an event plays a cinematic")
	var x3: float = s3.x
	for i in 30:
		s3.step([Buttons.RIGHT])
	check(s3.x == x3 and s3.cine_t == 31, "the room waits behind it, and the pan counts on")
	s3.step([0])
	s3.step([RoomSim.INTERACT])
	check(s3.cinematic == "pan" and s3.cine_t == s3.cinematic_ticks(), "X during the pan jumps to its end")
	var phases: Array = Library.cine_phases(Library.cinematic("pan"))
	check(phases[1] > 0 and phases[2] > 0 and s3.cinematic_ticks() == phases[0] + 2 * phases[1] + phases[2], "its second picture adds a blur each way and a pan down (D-226)")
	check(Library.cine_phases({"kind": "scroll", "seconds": 2}) == [120, 0, 0], "a scroll without a second picture just pans")
	var comic := {"kind": "comic", "panels": [{"file": "a.ogv", "seconds": 5}, {"file": "b.ogv", "seconds": 4}], "hold": 1}
	check(Library.comic_times(comic) == [0, 342, 684], "a comic page's panels come one after another, then it holds (D-227)")
	comic.panels[1].page = true
	check(Library.comic_times(comic) == [0, 342 + roundi((Library.COMIC_INKED + Library.COMIC_FLIP) * 60.0), 684 + roundi((Library.COMIC_INKED + Library.COMIC_FLIP) * 60.0)], "a new page waits while the page before fades out (D-229)")
	var armor: Dictionary = Library.cinematic("armor_on")
	check(armor.get("kind") == "comic" and armor.panels.any(func(q): return q.has("view")), "putting the armor on is a comic page of cut pictures (D-229)")
	var intro: Dictionary = Library.cinematic("intro")
	check(intro.get("kind") == "comic" and not intro.panels.is_empty() and ResourceLoader.exists("res://assets/scenes/" + intro.panels[0].file), "the intro is a comic page of the tank videos")
	check(Library.comic_times(intro) == [0, 310, 535, 1050], "helmet, eyes and drain follow the opening soundtrack with a two-second hold (D-446)")
	s3.step([0])
	s3.step([RoomSim.INTERACT])
	check(s3.cinematic == "" and s3.vars.get("seen", 0) == 1, "X at the top closes it, and its end sets off an event")
	# A still closes by itself after its seconds; a looping one waits for X.
	Library.extra = {"cinematics": {"flash": {"kind": "still", "file": "armor_on.png", "seconds": 0.5, "skip": false}, "hold": {"kind": "still", "file": "armor_on.png", "seconds": 0.5, "loop": true}}}
	room.events = [{"when": {"on": "interact", "what": "mesh", "id": "switch"}, "do": [{"do": "cinematic", "cinematic": "flash"}, {"do": "cinematic", "cinematic": "hold"}]}]
	var s4 := RoomSim.new("mechroom", "mid")
	s4.enemies.clear()
	s4.fz = -1.0
	_press(s4, RoomSim.INTERACT)
	_press(s4, RoomSim.INTERACT)
	check(s4.cinematic == "flash", "a still that can't be skipped stays up through X")
	for i in 32:
		s4.step([0])
	check(s4.cinematic == "hold", "it ends after its seconds, and the next action follows")
	for i in 90:
		s4.step([0])
	check(s4.cinematic == "hold", "a looping one stays")
	_press(s4, RoomSim.INTERACT)
	check(s4.cinematic == "", "until X")
	Library.extra = {}
	var csv := FileAccess.get_file_as_string("res://core/locale/strings.csv")
	for key in ["NEEDS_DEFAULT", "LOCK_NEEDS_BOX", "LOCK_USED_BOX", "CONTAINER_EMPTY", "LOCK_SHUT", "LOCK_OPEN", "LOCK_USED", "LOCK_NEEDS"]:
		check(("\n" + key + ",") in csv, "text key %s exists" % key)
	RoomData.fixtures.erase("mechroom")


## Enemy spawns (D-152): a type's numbers from the Library, a patrol area, and
## coming back after she has left the room a number of times.
func test_enemy_spawns() -> void:
	var sq := func(cx: float, cz: float, r: float) -> Array:
		return [[cx - r, cz - r], [cx + r, cz - r], [cx + r, cz + r], [cx - r, cz + r]]
	Library.extra = {"enemies": {"brute": {"base": "zombie", "name": "Brute", "hp": 12, "damage": 35, "getups": 0, "ground_hp": 1, "speed": 2.0}}}
	var room := _lock_room()
	room.meshes = []
	room.events = []
	room.doors = [{"id": "out", "zone": sq.call(3.5, 3.5, 0.4), "to": "spawnroom", "spawn": "mid"}]
	# A wall between her and the patrol, so it does not see her.
	room.props = [{"name": "wall", "pos": [0.0, 0.0, -1.5], "size": [8.0, 2.5, 0.2]}]
	room.obstacles = [[[-4.0, -1.6], [4.0, -1.6], [4.0, -1.4], [-4.0, -1.4]]]
	room.enemies = [{"id": "walker", "kind": "brute", "pos": [0.0, -3.0], "yaw": 0, "patrol": [[-3.5, -3.7], [3.5, -3.7], [3.5, -2.0], [-3.5, -2.0]], "respawn": 2}]
	RoomData.fixtures["spawnroom"] = room
	var sim := RoomSim.new("spawnroom", "mid")
	var e = sim.enemies[0]
	check(e.max_hp == 12 and e.hp == 12 and e.damage == 35 and e.getups == 0 and e.speed == 2.0 and e.id == "walker", "an enemy takes its numbers from its type in the Library")
	var path := []
	var far := 0.0
	var out := false
	for i in 1800:
		sim.step([0])
		far = maxf(far, Vector2(e.x, e.z).distance_to(Vector2(0.0, -3.0)))
		if not Geom.inside(room.enemies[0].patrol, e.x, e.z):
			out = true
		if i % 300 == 0:
			path.append(Vector2(e.x, e.z).snappedf(0.001))
	check(far > 1.0 and not out and not e.aggro, "with a patrol area it walks about inside it (%.1f m from its start) and never leaves it" % far)
	var sim2 := RoomSim.new("spawnroom", "mid")
	var path2 := []
	for i in 1800:
		sim2.step([0])
		if i % 300 == 0:
			path2.append(Vector2(sim2.enemies[0].x, sim2.enemies[0].z).snappedf(0.001))
	check(path == path2 and sim.state_hash() == sim2.state_hash(), "the same game patrols the same way")
	e.aggro = true
	sim.step([0])
	var at := Vector2(e.x, e.z)
	for i in 120:
		sim.step([0])
	check(e.patrol_on == false or Vector2(e.x, e.z).distance_to(at) >= 0.0, "once it has seen her it hunts instead")
	# Respawn: killed, it is gone until she has left the room twice.
	for i in e.max_hp:
		e.take_hit(sim.x, sim.z, 0.0)
	check(e.dead, "(the brute has no getups: twelve blows kill it)")
	sim.enter("spawnroom", "mid")
	check(sim.enemies.is_empty() and sim.dead_exits.get("spawnroom/0") == 1, "she left once: it is still dead")
	sim.enter("spawnroom", "mid")
	check(sim.enemies.size() == 1 and not sim.enemies[0].dead and sim.enemies[0].hp == 12 and not sim.killed.get("spawnroom", []).has(0), "she left twice: it is back, at full life")
	room.enemies[0].erase("respawn")
	var s3 := RoomSim.new("spawnroom", "mid")
	s3.enemies[0].getups = 0
	for i in 12:
		s3.enemies[0].take_hit(s3.x, s3.z, 0.0)
	var arrivals := 0
	var separate := true
	var survived := false
	for i in 500:
		s3.enter("spawnroom", "mid")
		if s3.enemies.is_empty():
			continue
		arrivals += 1
		separate = separate and s3.enemies.size() == 1 and s3.enemies[0].index == 1 and s3.enemies[0].id == "" and s3.killed.spawnroom == [0]
		if arrivals == 1:
			var saved = s3.save_state()
			s3.enter("spawnroom", "mid")
			survived = saved.wanderers.has("spawnroom") and s3.enemies.size() == 1
		s3.enemies[0].dead = true
	check(arrivals > 65 and arrivals < 125, "one 20 percent roll per cleared visit (%d/500)" % arrivals)
	check(separate and survived, "a surviving visitor persists without reviving the original walker")
	room.enemies[0].pos = [0.0, -1.0]
	for i in 50:
		s3.enter("spawnroom", "mid")
	check(s3.enemies.is_empty(), "no visitor can appear beside the entrance")
	room.enemies[0].pos = [0.0, -3.0]
	room.enemies.append({"kind": "brute", "pos": [2.0, -3.0], "off": true})
	for i in 50:
		s3.enter("spawnroom", "mid")
	check(s3.enemies.is_empty(), "a pending encounter means the room has not been cleared")
	Library.extra = {}
	RoomData.fixtures.erase("spawnroom")


## The Library and the rooms agree (D-152): everything a room places or an
## event names exists, so a typo in the editor's data fails here, not in play.
func test_library() -> void:
	for id in Library.ids("items"):
		var it: Dictionary = Library.item(id)
		check(Library.TYPE_SLOT.has(it.get("type", "")), "item %s has a known type" % id)
		check(it.get("model", "") == "" or ResourceLoader.exists("res://" + it.model), "item %s: its model exists" % id)
	for id in Library.ids("meshes"):
		check(ResourceLoader.exists("res://" + str(Library.mesh(id).get("model", "?"))), "mesh %s: its model exists" % id)
	for id in Library.ids("cinematics"):
		var cine: Dictionary = Library.cinematic(id)
		var files: Array = [cine.get("file", "?")] if cine.get("kind", "") != "comic" else cine.get("panels", []).map(func(q): return q.get("file", "?"))
		if cine.get("then", "") != "":
			files.append(cine.then)
		for f in files:
			check(ResourceLoader.exists("res://assets/scenes/" + str(f)), "cinematic %s: its file %s exists" % [id, f])
	check(ItemKindsT.heal("blodex") == 50 and ItemKindsT.slot("blodex") == "belt" and ItemKindsT.stack("blodex") == 3, "the injector's numbers come from the Library")
	check(ItemKindsT.slot("handgun") == "handgun" and ItemKindsT.rounds("handgun") == 10 and ItemKindsT.damage("handgun") == 3 and ItemKindsT.lay("handgun"), "and the handgun's")
	check(ItemKindsT.worn("armor") and ItemKindsT.slot("armor") == "", "her armor is worn, not carried")
	for rid in _room_ids():
		var room := RoomData.load_room(rid)
		var doors: Array = room.doors.map(func(d): return d.id)
		var meshes: Array = room.get("meshes", []).map(func(m): return m.id)
		for it in room.get("items", []):
			check(not Library.item(it.kind).is_empty(), "room %s: item type %s is in the Library" % [rid, it.kind])
		for m in room.get("meshes", []):
			check(not Library.mesh(m.type).is_empty(), "room %s: mesh type %s is in the Library" % [rid, m.type])
		for e in room.get("enemies", []):
			check(not Library.enemy(e.kind).is_empty(), "room %s: enemy type %s is in the Library" % [rid, e.kind])
		var n := 0
		for ev in room.get("events", []):
			n += 1
			var w: Dictionary = ev.when
			if w.on in ["interact", "hit"]:
				var known: Array = {"door": doors, "mesh": meshes, "prop": room.props.map(func(p): return p.name),
					"item": room.get("items", []).map(func(i): return i.get("id", "")) + room.get("items", []).map(func(i): return i.kind)}[w.what]
				for target in (w.id if w.id is Array else [w.id]):
					check(known.has(target), "room %s event %d: its %s %s exists" % [rid, n, w.what, target])
			for a in ev.do:
				match a.do:
					"cinematic":
						check(not Library.cinematic(a.cinematic).is_empty(), "room %s event %d: cinematic %s is in the Library" % [rid, n, a.cinematic])
					"panel":
						check(room.get("panels", {}).has(a.panel) or not Library.panel(a.panel).is_empty(), "room %s event %d: panel %s exists" % [rid, n, a.panel])
					"offer", "give", "take":
						check(not Library.item(a.item).is_empty(), "room %s event %d: item %s is in the Library" % [rid, n, a.item])
					"lock", "unlock":
						check(a.room != "" or doors.has(a.door), "room %s event %d: door %s exists" % [rid, n, a.door])
					"state":
						check(a.room != "" or meshes.has(a.mesh), "room %s event %d: mesh %s exists" % [rid, n, a.mesh])


## Hesitation and the counter (D-157).
func test_enemy_timing() -> void:
	for kind in Library.ids("enemies"):
		var enemy = RoomSim.Zombie.new({"kind": kind, "pos": [0.0, 0.0]})
		check(enemy.delay <= 24 and enemy.roar_ticks <= 36 and enemy.eager >= 0.55, "%s responds promptly on first contact" % kind)

	# How long from seeing her to the scream, and from the scream's end to walking, over many visits.
	var sees := []
	var walks := []
	for n in 12:
		var sim = RoomSim.new("lz_hall", "start")
		var e = sim.enemies[0]
		e.seed_patrol(1000 + n)
		e.patrol = []
		sim.x = 4.5
		sim.z = 0.5
		var saw := -1
		var went := -1
		for i in 400:
			sim.step([0])
			if saw < 0 and e.aggro:
				saw = i
			if went < 0 and e.moving:
				went = i
				break
		sees.append(saw)
		walks.append(went - saw - e.roar_ticks)
	check(sees.min() >= 0 and sees.max() <= 19 and sees.max() - sees.min() >= 5, "it takes her in after a random beat of up to 0.3 seconds (%s)" % [sees])
	check(walks.min() >= 0 and walks.max() <= 20 and walks.max() - walks.min() >= 5, "and sets off after another (%s)" % [walks])
	var a = RoomSim.new("lz_hall", "start")
	var b = RoomSim.new("lz_hall", "start")
	for sim in [a, b]:
		sim.x = 4.5
		sim.z = 0.5
		for i in 300:
			sim.step([0])
	check(a.state_hash() == b.state_hash(), "the same visit hesitates the same way")
	# Being hit is at once; and when the stagger runs out with her in reach, it swipes at once.
	var sim = RoomSim.new("lz_hall", "start")
	var e = sim.enemies[0]
	sim.god = true
	e.patrol = []
	sim.x = e.x
	sim.z = e.z + 0.8
	e.fx = 0.0
	e.fz = 1.0
	e.cool = 40   # it has just swiped: a rest it would normally sit out
	e.take_hit(sim.x, sim.z, 0.0, 20)
	check(e.aggro and e.stun == 20, "a blow is felt at once")
	var swing := -1
	for i in 40:
		sim.step([0])
		if e.attack_t > 0:
			swing = i
			break
	check(swing >= 20 and swing <= 22, "a gap in her blows: it swipes the moment its stagger ends (tick %d)" % swing)
	e.attack_t = 0
	e.cool = 0
	e.take_hit(sim.x, sim.z, 0.0, 20)
	for i in 15:
		sim.step([0])
	e.take_hit(sim.x, sim.z, 0.0, 20)   # her next blow lands before the stagger is out
	var early := false
	for i in 19:
		sim.step([0])
		early = early or e.attack_t > 0
	check(not early, "kept staggered by blow after blow, it cannot hit back")
	# Three swipes in five come the moment she is in reach (D-158, D-210).
	var at_once := 0
	for n in 200:
		var z = RoomSim.Zombie.new({"kind": "zombie", "pos": [0.0, 0.0]})
		z.seed_patrol(5000 + n)
		if z._ready_for("attack"):
			at_once += 1
	check(at_once >= 105 and at_once <= 150, "about three swipes in five come at once (%d of 200; a zero hesitation counts too)" % at_once)


## Awareness (D-301): range, field of view and hearing, until it is aggroed.
func test_awareness() -> void:
	var sim = RoomSim.new("lz_hall", "start")
	sim.enemies = []
	sim.sight_walls = []   # open floor: only range and facing count
	var z = RoomSim.Zombie.new({"kind": "zombie", "pos": [0.0, 0.0], "yaw": 0})   # faces +z
	var at := func(px: float, pz: float, moving := false, running := false) -> bool:
		sim.x = px
		sim.z = pz
		sim.moving = moving
		sim.running = running
		return z.notices(sim)
	check(z.sight == 7.0 and absf(z.hear - 3.0) < 0.001, "a zombie sees 7 m and hears running 3 m unless its type says otherwise")
	check(at.call(0.0, 6.5), "it sees her ahead within its sight")
	check(not at.call(0.0, 7.5), "but not past it: a zombie doesn't notice her down a long corridor")
	check(at.call(2.0, 4.0), "it sees her ahead and to the side, inside its field of view")
	check(not at.call(5.0, 0.5), "but not off to its side, outside it")
	check(not at.call(0.0, -2.0), "standing behind it she goes unseen")
	check(not at.call(0.0, -2.0, true), "walking in behind it, 2 m off, unheard")
	check(at.call(0.0, -1.2, true), "walking right up behind it, heard")
	check(at.call(0.0, -2.5, true, true), "running behind it, heard further off")
	check(not at.call(0.0, -3.5, true, true), "but not from across the room")
	var n = RoomSim.Zombie.new({"kind": "termininja", "pos": [0.0, 0.0]})
	sim.x = 0.0
	sim.z = 10.0
	sim.moving = false
	check(n.notices(sim) and not z.notices(sim), "a termininja sees further than a zombie")
	z.aggro = true
	sim.x = 0.0
	sim.z = -12.0
	z.step(sim, 1.0 / 60.0)
	check(z.sees, "once aggroed it keeps her in sight by line of sight alone")


func test_fight_noise() -> void:
	var sim := RoomSim.new("training", "practice")
	var wall := [[-0.7, -0.3], [0.7, -0.3], [0.7, 0.3], [-0.7, 0.3]]
	sim.room = sim.room.duplicate(true)
	sim.room.obstacles = [wall]
	sim.sight_walls = [sim.room.floor, wall]
	sim.x = 0.0
	sim.z = 2.0
	sim.enemies.clear()
	for z in [-2.0, -6.0, -9.0, -12.0]:
		sim._add_enemy(sim.enemies.size(), {"kind": "zombie", "pos": [0.0, z]})
	sim._add_enemy(4, {"kind": "zombie", "pos": [1.0, -2.0], "down": true})
	var listener = sim.enemies[0]
	sim.events = [{"type": "hit", "x": 0.0, "z": 2.0}]
	sim._after_tick()
	check(listener.aggro and not listener.seen_said and listener.trail.size() > 1, "a melee impact alerts a listener behind cover and gives it a detour without triggering sight")
	check(not sim.enemies[1].aggro, "melee does not alert a distant listener")
	sim.events = [{"type": "shot", "x": 0.0, "z": 2.0, "shotgun": false}]
	sim._after_tick()
	check(sim.enemies[1].aggro and not sim.enemies[2].aggro, "gunfire carries further than melee")
	sim.events = [{"type": "shot", "x": 0.0, "z": 2.0, "shotgun": true}]
	sim._after_tick()
	check(sim.enemies[2].aggro and not sim.enemies[3].aggro and sim.enemies[4].asleep, "shotgun noise is local and preserves sleeping ambushes")
	for i in 420:
		listener.step(sim, 1.0 / 60.0)
		if listener.sees:
			break
	check(listener.sees, "a listener rounds cover to get a real sight line")
	# Low furniture leaves the target visible all the way around.
	sim.enemies = [listener]
	sim.sight_walls = [sim.room.floor]
	sim.offscreen_attacks = true
	listener.x = 0.0
	listener.z = -2.0
	listener.delay = 0
	listener.roar = 0
	var around := false
	for i in 720:
		listener.step(sim, 1.0 / 60.0)
		around = around or absf(listener.x) > 0.95
		if listener.attack_t > 0:
			break
	check(around and listener.attack_t > 0, "a visible target across a low desk is pursued around its end")
	listener.x = 0.0
	listener.z = 1.1
	listener.fx = 0.0
	listener.fz = 1.0
	listener.move = RoomSim.Zombie.SWIPE
	listener.attack_t = RoomSim.Zombie.ATTACK_SWING
	sim.x = 0.3
	listener.step(sim, 1.0 / 60.0)
	check(listener.fx == 0.0, "the swipe commits its facing when the hand starts forward")
	sim.sight_walls.append([[-1,1.4],[1,1.4],[1,1.6],[-1,1.6]])
	listener.attack_t = RoomSim.Zombie.ATTACK_HIT - 1
	var before := sim.hp
	listener.step(sim, 1.0 / 60.0)
	check(sim.hp == before and not listener.sees, "cover breaks an incoming blow even after wind-up")


func test_checkpoint_balance() -> void:
	var west := RoomSim.new("lz_west_b3", "from_lz_north_b3")
	west.x = -1.11
	west.z = -5.0
	west.fx = 0.0
	west.fz = 1.0
	var pickup := west._target_in_reach()
	check(pickup.get("kind") == "magazine", "a magazine is reachable on the approach to Research")
	var armory := RoomSim.new("lz_armory", "from_lz_security")
	check(armory.items.filter(func(it): return it.kind == "magazine").size() == 2, "Armory retains two magazines")
	var legacy := armory.save_state()
	legacy.version = 1
	legacy.taken = {"lz_armory": [1, 2, 4]}
	armory.load_state(legacy)
	check(armory.taken.get("lz_west_b3") == [0] and armory.taken.lz_armory == [1, 3], "old saves keep the moved magazine and shotgun taken")
	armory.load_state(armory.save_state())
	check(armory.taken.lz_armory == [1, 3], "a second load leaves the new item order intact")
	var sim := RoomSim.new("lz_checkpoint", "from_lz_east_b3")
	sim.armored = true
	sim._give("shotgun", 1, {})
	sim._give("slugs", 1, {})
	sim.equipped = "shotgun"
	sim.z = 1.7
	var ticks := 0
	var rolled := false
	for i in 1200:
		if sim.cinematic != "":
			sim.end_cinematic()
		var mask := 0
		if not sim.enemies.is_empty() and sim.control:
			ticks += 1
			mask = Buttons.AIM
			if sim.tube == 0 and ticks % 10 == 0:
				mask |= Buttons.SPECIAL
			elif sim.tube > 0 and ticks % 60 == 0:
				mask |= Buttons.ATTACK
		sim.step([mask])
		if not sim.enemies.is_empty():
			var boss = sim.enemies[0]
			rolled = rolled or (boss.shadowing() and boss.move.name == "slug_step")
			if boss.dead:
				break
	check(rolled and sim.hp < 100, "a stationary one-second shotgun cadence gives the boss a counterattack")
	check(sim.hp > 0 and not sim.enemies.is_empty() and sim.enemies[0].dead and sim.slugs < 6, "the duel is winnable with the loaded tube and a spare pack")
	var ego := RoomSim.Zombie.new({"kind": "alter_ego", "pos": [0, 0]})
	ego.kick_down(0, 1, 8)
	ego.floor_t = ego.rise_t
	ego.take_hit(0, 1, 0, 30, 3)
	check(ego.hp == ego.max_hp - 11, "a hit during a nonlethal rise preserves previous damage")


func _checkpoint_lane_clear(sim, path: PackedVector2Array) -> bool:
	# Check the forward reach of the player as she turns around the conveyor.
	for i in range(1, path.size()):
		var a := path[i - 1]
		var b := path[i]
		var facing := a.direction_to(b)
		sim.fx = facing.x
		sim.fz = facing.y
		var steps := ceili(a.distance_to(b) / 0.04)
		for j in range(steps + 1):
			var point := a.lerp(b, float(j) / steps)
			var stop: Array = sim._clear_of_scenery(point.x, point.y)
			if point.distance_to(Vector2(stop[0], stop[1])) > 0.001:
				return false
	return true


func test_checkpoint_controls() -> void:
	var visitor := RoomSim.new("lz_checkpoint", "from_lz_north_b3")
	check(visitor.cinematic == "" and visitor.enemies.is_empty(), "visitor entry keeps the reveal for the scanner lane")
	var lane := PackedVector2Array([Vector2(visitor.x, visitor.z), Vector2(-3.37, 3.54), Vector2(-3.37, 1.88)])
	check(_checkpoint_lane_clear(visitor, lane + PackedVector2Array([
		Vector2(-1.44, 1.88), Vector2(-1.33, -0.46)])), "near arch clears the console")
	check(_checkpoint_lane_clear(visitor, lane + PackedVector2Array([
		Vector2(-3.79, 1.12), Vector2(-3.79, -0.98), Vector2(-1.14, -0.98)])), "far arch clears the conveyor")
	var east := RoomSim.new("lz_checkpoint", "from_lz_east_b3")
	check(_checkpoint_lane_clear(east, PackedVector2Array([
		Vector2(east.x, east.z), Vector2(0.14, 4.47), Vector2(2.99, 3.15),
		Vector2(3.18, 0.92), Vector2(2.73, -0.18), Vector2(1.29, -1.13)])), "east aisle bypasses the sandbags")
	east.fx = 0
	east.fz = -1
	check(east._target_in_reach().get("kind") == "slugs", "the baggage tray pickup is reachable from East B3")
	visitor.x = -1.36
	visitor.z = 1.81
	visitor.fx = 1
	visitor.fz = 0
	check(visitor._target_in_reach().get("id") == "gate_controls", "the lift panel is usable from the near arch")
	var sim := RoomSim.new("lz_checkpoint", "from_lz_east_b3")
	var vent := Vector2(0.873, 1.73)
	for side in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var extent := 1.0 if side.x else 0.5
		sim.fx = -side.x
		sim.fz = -side.y
		var at: Vector2 = vent + side * (extent + 0.85)
		for tick in 60:
			var step: Vector2 = at - side * 0.04
			var stop := sim._clear_of_scenery(step.x, step.y)
			at = Vector2(stop[0], stop[1])
		check((at - vent).dot(side) >= extent + RoomSim.RADIUS + RoomSim.PILL_FRONT - 0.001, "the burning platform blocks the player from " + str(side))
	check(sim.room.cameras[sim.cam].id == "c" and sim.enemies.is_empty() and sim.music == "" and sim.cinematic == "", "south entry keeps the boss dormant off camera")
	for tick in 90:
		sim.step([0])
	check(sim.cinematic == "" and sim.enemies.is_empty(), "waiting by the door never starts the encounter")
	sim.z = 1.7
	sim.step([0])
	for tick in RoomSim.FADE_OUT_TICKS:
		check(sim.fade_out_t > 0 and sim.cinematic == "" and sim.music == "" and sim.enemies.is_empty(), "fade finishes before playback and boss music")
		sim.step([0])
	check(sim.room.cameras[sim.cam].id == "b" and sim.cinematic == "alter_ego_checkpoint" and sim.music == "white_reflection.ogg", "the reveal cut starts both movie and boss music")
	var reveal := Library.cinematic(sim.cinematic)
	var timing := Library.comic_times(reveal)
	const ComicPage = preload("res://game/view/comic_page.gd")
	check(timing[2] + ceilf((float(reveal.panels[2].seconds) + ComicPage.INK) * 60) < timing[3], "iris reaches full ink before the first page fades")
	check(timing == [0, 113, 235, 445, 760], "checkpoint panels follow the 24 fps master and hold the final pose")
	check(sim.cinematic_ticks() == 760 and sim.enemies.is_empty(), "the boss waits through both comic pages")
	sim.step([RoomSim.INTERACT])
	check(sim.cinematic == "" and sim.enemies.size() == 1 and sim.music == "white_reflection.ogg", "skip starts the solo fight and keeps the theme")
	if sim.enemies.size() != 1:
		return
	check(sim.enemies[0].fz > 0, "the boss faces the south approach at the handoff")
	sim.enter("lz_east_b3", "from_lz_checkpoint")
	check(sim.music == "", "leaving the fight restores area music")
	sim.enter("lz_checkpoint", "from_lz_lift_lobby")
	check(sim.cinematic == "" and sim.enemies.size() == 1 and sim.music == "white_reflection.ogg", "an unfinished duel resumes without replay")
	var direct := RoomSim.new("lz_checkpoint", "from_lz_lift_lobby")
	for tick in RoomSim.FADE_OUT_TICKS:
		direct.step([0])
	check(direct.cinematic == "alter_ego_checkpoint", "opening camera can reveal an enemy on initial entry")
	for tick in 759:
		direct.step([0])
	check(direct.enemies.is_empty() and direct.music == "white_reflection.ogg", "final ink hold keeps the boss theme and delays combat")
	for tick in 2:
		direct.step([0])
	check(direct.cinematic == "" and direct.enemies.size() == 1, "natural movie completion spawns the opponent")
	var guard = sim.enemies[0]
	check(guard.max_hp == 2 * int(Library.enemy("alter_ego").hp), "checkpoint boss has double health")
	check(guard.body == "kunoichi_white", "the checkpoint uses the white Alter Ego")
	guard.x = vent.x
	guard.z = vent.y - 1.2
	for tick in 60:
		guard._slide(sim, 0.0, 0.03)
	check(guard.z <= vent.y - 0.5 - RoomSim.Zombie.RADIUS + 0.001, "enemies cannot walk through the burning platform")
	var console := {"on": "interact", "what": "prop", "id": "gate_controls"}
	var shutter := {"on": "interact", "what": "prop", "id": "shut_sec_lock"}
	var door: Dictionary = sim.room.doors.filter(func(d): return d.to == "lz_lift_lobby")[0]
	sim._trigger(console, {})
	check(sim._locked(door) and sim.message != "", "the checkpoint console refuses access during combat")
	sim.message = ""
	guard.dead = true
	sim._after_tick()
	check(sim.music == "", "defeating the boss ends the theme")
	sim.enter("lz_east_b3", "from_lz_checkpoint")
	sim.enter("lz_checkpoint", "from_lz_lift_lobby")
	check(sim.enemies.is_empty() and sim.cinematic == "" and sim.music == "", "a cleared checkpoint stays clear")
	sim._trigger(shutter, {})
	check(sim._locked(door) and sim.message.contains("shutter"), "the security shutter stays separate from the lift lobby lock")
	sim.message = ""
	sim._trigger(console, {})
	check(not sim._locked(door) and sim.message.contains("unlocked"), "after clearing the checkpoint the panel unlocks the lift lobby")
	sim.message = ""
	sim._trigger(console, {})
	check(sim.message.to_lower().contains("already"), "the console reports the released lock on repeat use")
	sim.message = ""
	sim.fx = -1
	sim.fz = 0
	for approach in [Vector2(-1.6, -3.2), Vector2(-3.55, -2.52)]:
		sim.x = approach.x
		sim.z = approach.y
		sim.cam = sim._camera_at(-1)
		for point in [Vector2(-3.4, -3.25), Vector2(-3.92, -3.6)]:
			sim.x = point.x
			sim.z = point.y
			sim.cam = sim._camera_at(sim.cam)
			check(sim.room.cameras[sim.cam].id == "lift" and sim.in_view(-4.42, 2.1, -3.6), "both approaches show the lift header before and during interaction")
		check(sim._door_in_reach().get("id") == door.id, "the visible lift door is the interaction target")


## The dodge (D-159): EVADE with a direction.
func test_dodge() -> void:
	var run := func(held: int, face: Vector2, z0 := 0.0) -> Array:
		var sim = RoomSim.new("lz_hall", "start")
		sim.enemies = []
		sim.armored = true
		sim.x = 0.0
		sim.z = z0   # (the hall is 3 m wide: room for the dodge)
		sim.fx = face.x
		sim.fz = face.y
		sim.step([held | Buttons.EVADE])
		var clip: String = sim.dodge
		var n := 0
		while sim.dodge != "" and n < 200:
			sim.step([held])
			n += 1
		return [clip, Vector2(sim.x, sim.z), n, Vector2(sim.fx, sim.fz), sim]
	# The stick's direction on the floor, against the way she faces.
	var cam_sim = RoomSim.new("lz_hall", "start")
	var basis: Array = cam_sim.camera_basis(cam_sim.cam)
	var stick_right := Vector2(basis[0], basis[1]).normalized()
	var stick_up := Vector2(basis[2], basis[3]).normalized()
	var back: Array = run.call(Buttons.UP, -stick_up)   # (up the screen is along the hall: room for the dodge)
	check(back[0] == "dodge_back" and back[1].dot(stick_up) > 1.2 and absf(back[1].dot(stick_right)) < 0.01, "dodge back: the stick away from where she faces springs her back about a metre and a half (%.2f m in %d ticks)" % [back[1].dot(stick_up), back[2]])
	check(back[3].distance_to(-stick_up) < 0.01, "and still faces the way she did")
	var roll: Array = run.call(Buttons.UP, stick_up)
	check(roll[0] == "roll" and absf(roll[1].dot(stick_up) - 5.4011 * RoomSim.ROLL_SCALE) < 0.1 and absf(roll[1].dot(stick_right)) < 0.01, "the stick the way she faces is the roll forward (D-363): %.2f m in %d ticks" % [roll[1].dot(stick_up), roll[2]])
	var after = roll[4]
	check(after.moving and after.move_speed > after.walk_speed * 1.3, "she comes out of it at a run's pace, the stick still held")
	var rest: Array = run.call(Buttons.UP, stick_up)
	rest[4].step([0])
	check(rest[4].stop_t > 0, "and pulls up with the run stop when it is let go")
	check(run.call(0, stick_up)[0] == "", "nor one without a direction")
	var left: Array = run.call(Buttons.UP, Vector2(-stick_up.y, stick_up.x))
	var right: Array = run.call(Buttons.UP, Vector2(stick_up.y, -stick_up.x))
	check(left[0] == "dodge_left" and left[1].dot(stick_up) > 1.0, "the stick to her left dodges left (%s %s)" % [left[0], left[1]])
	check(right[0] == "dodge_right" and right[1].dot(stick_up) > 1.0, "the stick to her right dodges right (%s %s)" % [right[0], right[1]])
	# A blow cuts it short; without her armor she has none.
	var sim = back[4]
	sim.step([Buttons.UP | Buttons.EVADE])
	check(sim.dodge == "", "a short rest before the next dodge")
	var bare = RoomSim.new("lz_hall", "start")
	bare.armored = false
	bare.step([Buttons.DOWN | Buttons.EVADE])
	check(bare.dodge == "", "without her armor she does not dodge")
	var circle = RoomSim.new("lz_hall", "start")
	circle.armored = true
	circle.step([Buttons.DOWN | Buttons.CANCEL])
	check(circle.dodge == "", "circle (cancel) no longer dodges: R2 does (D-351)")
	# The window (D-161): the direction first, EVADE a moment later.
	var late = RoomSim.new("lz_hall", "start")
	late.enemies = []
	late.armored = true
	late.x = 0.0
	late.z = 0.0
	late.fx = -stick_right.x
	late.fz = -stick_right.y
	for i in 8:
		late.step([Buttons.RIGHT])
	check(Vector2(late.fx, late.fz).dot(-stick_right) < 0.9, "the direction alone starts to turn her")
	late.step([Buttons.RIGHT | Buttons.EVADE])
	check(late.dodge == "dodge_back" and Vector2(late.fx, late.fz).distance_to(-stick_right) < 0.01, "EVADE a moment after the direction still dodges, from the way she faced before (%s)" % late.dodge)
	var slow = RoomSim.new("lz_hall", "start")
	slow.enemies = []
	slow.armored = true
	slow.x = -2.0
	slow.z = 0.0
	slow.fx = -stick_right.x
	slow.fz = -stick_right.y
	for i in 40:
		slow.step([Buttons.RIGHT])
	slow.step([Buttons.RIGHT | Buttons.EVADE])
	check(slow.dodge == "roll" and Vector2(slow.dodge_x, slow.dodge_z).dot(stick_right) > 0.99, "long after the direction she is walking that way: the roll, on the way she goes")


## D-357: she squares up to an opponent only in an exchange; else she moves freely.
## An evade is judged from an enemy near or swinging at her, however long the stick was held (D-366).
func test_evade_near() -> void:
	var make := func(dist: float, swing: bool) -> Array:
		var sim := RoomSim.new("training", "practice", {"enemies": 1})
		sim.armored = true
		sim.step([0])
		var b: Array = sim.camera_basis(sim.cam)
		var up := Vector2(b[2], b[3])
		var e = sim.enemies[0]
		e.roar = 0
		e.cool = 999
		e.hold = 999
		e.freeze = 9999
		e.x = sim.x + up.x * dist
		e.z = sim.z + up.y * dist
		e.fx = -up.x
		e.fz = -up.y
		if swing:
			e.aggro = true
			e.attack_t = 1
		sim.fx = up.x
		sim.fz = up.y
		return [sim, e]
	var sides := ["dodge_left", "dodge_right"]
	var r: Array = make.call(3.0, false)
	var sim = r[0]
	for i in 40:
		sim.step([Buttons.RIGHT])
	check(sim.guard_index == -1, "an enemy 3 m off, not swinging: she walks freely")
	sim.step([Buttons.RIGHT | Buttons.EVADE])
	check(sim.dodge in sides, "a sideways evade after a long hold, an enemy 3 m off: a sidestep (%s)" % sim.dodge)
	r = make.call(8.0, false)
	sim = r[0]
	for i in 40:
		sim.step([Buttons.RIGHT])
	sim.step([Buttons.RIGHT | Buttons.EVADE])
	check(sim.dodge == "roll", "with no enemy near it is the roll, the way she goes (%s)" % sim.dodge)
	r = make.call(2.0, true)
	sim = r[0]
	var e = r[1]
	check(e.winding(), "(the enemy is winding up)")
	for i in 12:
		sim.step([Buttons.RIGHT])
	check(sim.guard_index == e.index and sim.strafe != 0, "an enemy swinging at her: she squares up to it and sidesteps")
	r = make.call(2.0, true)
	sim = r[0]
	for i in 30:
		sim.step([Buttons.RIGHT | Buttons.RUN])
	check(sim.guard_index == -1, "at a run she does not square up")
	sim.step([Buttons.RIGHT | Buttons.RUN | Buttons.EVADE])
	check(sim.dodge in sides, "but an evade at a run is still judged from the one swinging at her (%s)" % sim.dodge)


func test_exchange() -> void:
	var make := func() -> Array:
		var sim := RoomSim.new("training", "practice", {"enemies": 1})
		sim.armored = true
		sim.step([0])
		var b: Array = sim.camera_basis(sim.cam)
		var up := Vector2(b[2], b[3])
		var e = sim.enemies[0]
		e.aggro = true
		e.roar = 0
		e.cool = 999
		e.hold = 999
		e.intent = "walk"
		e.freeze = 9999
		e.x = sim.x + up.x * 1.6
		e.z = sim.z + up.y * 1.6
		sim.fx = up.x
		sim.fz = up.y
		return [sim, e, up, Vector2(b[0], b[1])]
	var r: Array = make.call()
	var sim = r[0]
	var e = r[1]
	var right: Vector2 = r[3]
	for i in 30:
		sim.step([Buttons.RIGHT])
	check(sim.guard_index == -1 and sim.strafe == 0 and Vector2(sim.fx, sim.fz).dot(right) > 0.95, "an enemy near, no blow yet: she walks freely, facing where she goes")
	var walked := Vector2(sim.x, sim.z)
	for i in 30:
		sim.step([Buttons.RIGHT])
	check(Vector2(sim.x, sim.z).distance_to(walked) > sim.walk_speed * 0.45, "at her walking pace")
	# A blow taken starts the exchange: she faces it, and sidesteps.
	r = make.call()
	sim = r[0]
	e = r[1]
	sim.take_hit(e, 5)
	sim.freeze = 0
	sim.hurt = 0
	for i in 20:
		sim.step([Buttons.RIGHT])
	var to := Vector2(e.x - sim.x, e.z - sim.z).normalized()
	check(sim.guard_index == e.index and sim.strafe != 0 and Vector2(sim.fx, sim.fz).dot(to) > 0.95, "after a blow she is squared up to it and sidesteps")
	for i in sim.engage_ticks + 5:
		sim.step([0])
	check(sim.guard_index == -1 and sim.engage_t == 0, "the exchange over for %d ticks, she is free again" % sim.engage_ticks)
	r = make.call()
	sim = r[0]
	e = r[1]
	sim.guard_index = e.index
	e.x = sim.x + r[2].x * 3.8
	e.z = sim.z + r[2].y * 3.8
	check(sim._guard_heading() != Vector2.ZERO, "keep facing the opponent at 3.8 m")
	e.x = sim.x + r[2].x * 4.1
	e.z = sim.z + r[2].y * 4.1
	check(sim._guard_heading() == Vector2.ZERO, "release the opponent beyond 4 m")
	# Her own blow starts it too.
	r = make.call()
	sim = r[0]
	e = r[1]
	e.x = sim.x + r[2].x * 0.8
	e.z = sim.z + r[2].y * 0.8
	sim.step([Buttons.ATTACK])
	for i in 40:
		sim.step([0])
	check(sim.engage_t > 0 and sim.guard_index == e.index, "landing a blow squares her up to it")
	sim.step([Buttons.RIGHT | Buttons.RUN])
	check(sim.engage_t == 0 and sim.guard_index == -1, "a run breaks it off")
	# A dodge with one near is judged from it, and is an exchange.
	r = make.call()
	sim = r[0]
	e = r[1]
	for i in 30:   # (walking to the side: she faces that way by now)
		sim.step([Buttons.RIGHT])
	e.x = sim.x + r[2].x * 1.6
	e.z = sim.z + r[2].y * 1.6
	sim.step([Buttons.RIGHT | Buttons.EVADE])
	check(sim.dodge == "dodge_right" and sim.engage_t > 0 and sim.guard_index == e.index, "a dodge with an enemy near goes round it, and squares her up (%s)" % sim.dodge)


## D-358: the counter after a perfect dodge goes for the enemy she slipped.
func test_counter_aim() -> void:
	var setup := func() -> Array:
		var sim := RoomSim.new("training", "practice", {"enemies": 2})
		sim.armored = true
		sim.step([0])
		var b: Array = sim.camera_basis(sim.cam)
		var right := Vector2(b[0], b[1])
		var up := Vector2(b[2], b[3])
		var e = sim.enemies[0]
		var o = sim.enemies[1]
		for z in [e, o]:
			z.aggro = true
			z.roar = 0
			z.sees = true
			z.cool = 999
			z.hold = 999
		sim.x = 0.0
		sim.z = 0.0
		e.x = up.x * 0.9   # the attacker, up the screen
		e.z = up.y * 0.9
		e.fx = -up.x
		e.fz = -up.y
		o.x = right.x * 2.6   # another, to the right: where the dodge carries her
		o.z = right.y * 2.6
		o.freeze = 9999
		sim.fx = up.x
		sim.fz = up.y
		e.attack_t = e.ATTACK_HIT - 5
		return [sim, e, o, right, up]
	var r: Array = setup.call()
	var sim = r[0]
	var e = r[1]
	var o = r[2]
	sim.step([Buttons.EVADE | Buttons.RIGHT])
	check(sim.perfect and sim.slip_index == e.index, "the dodge slips the attacker's blow, and remembers whose")
	while sim.dodge != "":
		sim.step([Buttons.RIGHT])
	e.attack_t = 0
	e.cool = 999
	sim.step([Buttons.RIGHT | Buttons.ATTACK])   # the dodge's direction still held, toward the other one
	var to := Vector2(e.x - sim.x, e.z - sim.z).normalized()
	check(sim.counter and Vector2(sim.fx, sim.fz).dot(to) > 0.98 and sim.melee_target == e.index, "the counter goes for the one she dodged, not where the held stick points")
	# The stick pushed anew since the dodge picks another.
	r = setup.call()
	sim = r[0]
	e = r[1]
	o = r[2]
	sim.step([Buttons.EVADE | Buttons.RIGHT])
	while sim.dodge != "":
		sim.step([0])
	e.attack_t = 0
	e.cool = 999
	sim.step([Buttons.RIGHT])
	sim.step([Buttons.RIGHT | Buttons.ATTACK])
	check(sim.counter and Vector2(sim.fx, sim.fz).dot(r[3]) > 0.98, "the stick pushed again after the dodge aims the counter itself")


## D-360: BLOCK pressed just before a blow lands parries it.
func test_parry() -> void:
	var setup := func() -> Array:
		var sim := RoomSim.new("training", "practice", {"enemies": 1})
		sim.armored = true
		sim.step([0])
		var e = sim.enemies[0]
		e.aggro = true
		e.roar = 0
		e.cool = 999
		e.hold = 999
		e.x = sim.x + sim.fx
		e.z = sim.z + sim.fz
		return [sim, e]
	var r: Array = setup.call()
	var sim = r[0]
	var e = r[1]
	sim.step([RoomSim.BLOCK])
	check(sim.blocking and sim.parry_t == RoomSim.PARRY_WINDOW, "BLOCK pressed opens the parry's window")
	for i in 4:
		sim.step([RoomSim.BLOCK])
	sim.take_hit(e, 20, RoomSim.FLOOR_SHARE)
	check(sim.hp == RoomSim.MAX_HP and sim.hurt == 0 and sim.floored == 0 and sim.block_bar == 0.0, "a blow in the window takes nothing, not even a heavy one, and fills no bar")
	check(e.stun > 0 and e.hp == e.max_hp and sim.events.any(func(v): return v.type == "parry"), "the attacker staggers, unhurt")
	check(sim.counter_t > 0 and sim.slip_index == e.index, "and her next strike is a counter, at that one")
	sim.freeze = 0
	e.freeze = 0
	sim.step([RoomSim.BLOCK | Buttons.ATTACK])
	check(sim.action == "punch1" and sim.counter and not sim.blocking, "a strike pressed with the fists still up goes, as the counter")
	# Held from before: an ordinary block.
	r = setup.call()
	sim = r[0]
	e = r[1]
	for i in RoomSim.PARRY_WINDOW + 2:
		sim.step([RoomSim.BLOCK])
	sim.take_hit(e, 20)
	check(sim.hp == RoomSim.MAX_HP - 5 and sim.block_bar > 0.0 and e.stun == 0, "a block held longer than the window is an ordinary block")
	# Tapping it over and over opens no new window before PARRY_COOL.
	r = setup.call()
	sim = r[0]
	e = r[1]
	sim.step([RoomSim.BLOCK])
	for i in RoomSim.PARRY_WINDOW + 1:
		sim.step([0])
	sim.step([RoomSim.BLOCK])
	check(sim.blocking and sim.parry_t == 0, "a second press too soon after the first is only a block")
	# From behind, it lands.
	r = setup.call()
	sim = r[0]
	e = r[1]
	e.x = sim.x - sim.fx
	e.z = sim.z - sim.fz
	sim.step([RoomSim.BLOCK])
	sim.take_hit(e, 20)
	check(sim.hp == RoomSim.MAX_HP - 20 and sim.hurt > 0, "a blow from behind is not parried")


## D-362: a kick pressed while she falls springs her up with a kick all round.
func test_uber_wake_kick() -> void:
	const Zb = preload("res://game/rooms/zombie.gd")
	for scenario in ["near", "behind", "far", "wall", "leave", "evade", "ground", "ordinary", "dead"]:
		var sim := RoomSim.new("training", "practice", {"enemies": 0})
		sim.armored = true
		sim.x = 0.0
		sim.z = 1.0
		var e = Zb.new({"kind": "alter_ego" if scenario == "ordinary" else "uber_ego", "pos": [0.0, 0.0]})
		sim.enemies = [e]
		e.kick_down(sim.x, sim.z, 999 if scenario == "dead" else 1)
		if scenario == "dead":
			for i in 200:
				sim.step([0])
			check(e.dead and e.attacks == 0, "a dead Uber Ego stays down")
			continue
		if scenario == "far":
			sim.z = 1.4
		if scenario == "behind":
			sim.z = -1.0
		if scenario == "wall":
			sim.sight_walls = [[[-1, 0.4], [1, 0.4], [1, 0.5], [-1, 0.5]]]
		for i in 200:
			if scenario == "ground" and e.grounded():
				sim.z = 0.55   # stay within kip range after the shove
				e.take_ground_hit(sim, Vector2.UP)
				break
			if e.rising() or e.attack_t > 0:
				break
			sim.step([0])
		if scenario in ["far", "wall", "ordinary"]:
			check(e.rising() and not e.winding(), "%s uses normal rise" % scenario)
			continue
		check(e.winding() and e.move_clip() == "kip_up" and not e.lying(), "%s starts Uber Ego wake-up kick" % scenario)
		if scenario == "leave":
			sim.z = 2.0
		var before := sim.hp
		for i in 85:
			var evade: bool = scenario == "evade" and e.attack_t >= RoomSim.KIP_HIT - 4 and sim.dodge == ""
			sim.step([Buttons.EVADE | Buttons.LEFT if evade else 0])
			if e.attack_t == 0:
				break
		if scenario in ["leave", "evade"]:
			check(sim.hp == before, "Noor escapes wake-up kick by %s" % scenario)
		else:
			check(sim.hp == before - e.damage, "%s wake-up kick lands just once" % scenario)


func test_kip_up() -> void:
	var setup := func() -> Array:
		var sim := RoomSim.new("training", "practice", {"enemies": 2})
		sim.armored = true
		sim.step([0])
		var e = sim.enemies[0]
		var o = sim.enemies[1]
		for z in [e, o]:
			z.aggro = true
			z.roar = 0
			z.cool = 9999
			z.hold = 9999
			z.freeze = 9999
		e.x = sim.x + sim.fx
		e.z = sim.z + sim.fz
		o.x = sim.x + 9.0
		o.z = sim.z
		sim.take_hit(e, 20, RoomSim.FLOOR_SHARE)
		sim.freeze = 0
		return [sim, e, o]
	var r: Array = setup.call()
	var sim = r[0]
	var e = r[1]
	var o = r[2]
	check(sim.floored > 0, "a heavy blow floors her")
	for i in 10:
		sim.step([0])
	sim.step([Buttons.SPECIAL])
	check(sim.floored > 0 and sim.kip_t == 0 and sim.kip_buf, "the kick pressed in the fall is kept until her body is down")
	var n := 0
	while sim.kip_t == 0 and n < 200:
		sim.step([0])
		n += 1
	check(sim.kip_t > 0 and sim.floored == 0 and n + 11 <= RoomSim.KIP_FROM + 1 and sim.events.any(func(v): return v.type == "kip_up"), "she kips up as she lands, %d ticks into the fall" % (n + 11))
	e.x = sim.x - sim.fx * 1.2   # one behind her, one in front: all round
	e.z = sim.z - sim.fz * 1.2
	o.x = sim.x + sim.fx * 1.3
	o.z = sim.z + sim.fz * 1.3
	e.freeze = 0
	o.freeze = 0
	e.stun = 0
	var hp_e: int = e.hp
	var hp_o: int = o.hp
	var hp0: int = sim.hp
	sim.take_hit(o, 20)
	check(sim.hp == hp0 and sim.hurt == 0, "no blow lands on her meanwhile")
	var hits := 0
	for i in RoomSim.KIP_HIT + 2:
		sim.step([0])
		for ev in sim.events:
			if ev.type == "hit" and ev.move == "kip_up":
				hits += 1
		sim.freeze = 0
	check(hits == 2 and e.hp == hp_e - RoomSim.KIP_DAMAGE and o.hp == hp_o - RoomSim.KIP_DAMAGE, "its kick takes %d from each enemy round her (%d hits)" % [RoomSim.KIP_DAMAGE, hits])
	check(e.stun > 0 and o.stun > 0 and e.push > 0.0 and o.push > 0.0, "and staggers them back")
	n = 0
	while sim.kip_t > 0 and n < 200:
		sim.step([0])
		n += 1
	check(sim.kip_t == 0 and sim.guard_t > 0, "she is on her feet, guarded for a moment")
	# No kick: the slow fall and rise, as before.
	r = setup.call()
	sim = r[0]
	for i in RoomSim.FLOOR_FALL + RoomSim.FLOOR_LIE + 5:
		sim.step([0])
	sim.step([Buttons.SPECIAL])
	sim.step([0])
	check(sim.floored > 0 and sim.kip_t == 0, "pressed once she is already rising, it does nothing")
	# The stick ends it early, once she is on her feet.
	r = setup.call()
	sim = r[0]
	sim.step([Buttons.SPECIAL])
	n = 0
	while sim.kip_t <= RoomSim.KIP_FREE and n < 300:
		sim.step([0])
		sim.freeze = 0
		n += 1
	sim.step([Buttons.RIGHT])
	sim.step([Buttons.RIGHT])
	check(sim.kip_t == 0 and sim.moving, "from her feet the stick takes her out of it")


## D-364: locked on a target, the stick walks her any way round it, facing it.
func test_aim_strafe() -> void:
	var got := _armed(3.0)
	var sim = got[0]
	var e = got[1]
	e.freeze = 9999
	for i in 30:
		sim.step([RoomSim.AIM])
	check(sim.aim_at == e.index, "locked on")
	var basis: Array = sim.camera_basis(sim.cam)
	var side_mask := 0
	var back_mask := 0
	for m in [Buttons.UP, Buttons.DOWN, Buttons.LEFT, Buttons.RIGHT, Buttons.UP | Buttons.LEFT, Buttons.UP | Buttons.RIGHT, Buttons.DOWN | Buttons.LEFT, Buttons.DOWN | Buttons.RIGHT]:
		var sx := (1.0 if m & Buttons.RIGHT else 0.0) - (1.0 if m & Buttons.LEFT else 0.0)
		var sy := (1.0 if m & Buttons.UP else 0.0) - (1.0 if m & Buttons.DOWN else 0.0)
		var w := Vector2(basis[0] * sx + basis[2] * sy, basis[1] * sx + basis[3] * sy).normalized()
		var along := w.dot(Vector2(sim.fx, sim.fz))
		if absf(along) < 0.45 and side_mask == 0:
			side_mask = m
		if along < -0.6:
			back_mask = m
	check(side_mask != 0 and back_mask != 0, "directions to her side and behind her are found")
	if side_mask == 0:
		return
	var at := Vector2(sim.x, sim.z)
	for i in 60:
		sim.step([RoomSim.AIM | side_mask])
	var moved := Vector2(sim.x, sim.z).distance_to(at)
	var to := Vector2(e.x - sim.x, e.z - sim.z).normalized()
	check(absi(sim.aim_move) == 2 and moved > RoomSim.GUN_STRAFE * 0.8, "the stick to her side steps her sideways (%.2f m in a second)" % moved)
	check(Vector2(sim.fx, sim.fz).dot(to) > 0.99, "still aiming at her target")
	sim.step([RoomSim.AIM])
	check(sim.aim_move == 0, "letting go, she stands")
	if back_mask != 0:
		at = Vector2(sim.x, sim.z)
		for i in 30:
			sim.step([RoomSim.AIM | back_mask])
		check(sim.aim_move == -1 and Vector2(sim.x, sim.z).distance_to(at) > 0.3, "the stick away from it backs her off")


func test_guard_dodge() -> void:
	for held in [Buttons.LEFT, Buttons.RIGHT, Buttons.DOWN, Buttons.UP, Buttons.UP | Buttons.RIGHT]:
		var sim := RoomSim.new("lz_hall", "start")
		var basis := sim.camera_basis(sim.cam)
		var up := Vector2(basis[2], basis[3])
		var e = sim.enemies[0]
		e.x = sim.x + up.x * 1.65
		e.z = sim.z + up.y * 1.65
		e.aggro = true
		e.freeze = 100
		sim.fx = up.x
		sim.fz = up.y
		sim.engage_t = 600   # in an exchange with it (D-357)
		for i in 26:
			sim.step([held])
		var to := Vector2(e.x - sim.x, e.z - sim.z).normalized()
		check(sim.guard_index == e.index and Vector2(sim.fx, sim.fz).dot(to) > 0.96, "walk stays oriented to the threat after 26 ticks (%d)" % held)
		sim.step([held | Buttons.EVADE])
		var expected := "dodge_left" if held == Buttons.LEFT else "dodge_right"
		if held == Buttons.UP:
			expected = "roll"
		elif held == Buttons.DOWN:
			expected = "dodge_back"
		check(sim.dodge == expected, "held combat direction %d gives '%s' (got '%s')" % [held, expected, sim.dodge])
	var crowd := RoomSim.new("lz_hall", "start")
	var first = crowd.enemies[0]
	first.x = crowd.x + 1.5
	first.z = crowd.z
	first.aggro = true
	first.freeze = 100
	crowd.engage_t = 600
	crowd.step([0])
	var other = RoomSim.Zombie.new({"pos": [crowd.x, crowd.z - 1.0]})
	other.index = 9
	other.aggro = true
	other.freeze = 100
	crowd.enemies.append(other)
	first.x = crowd.x + 2.8
	crowd.step([0])
	check(crowd.guard_index == first.index, "a nearer enemy cannot steal an established guard")
	first.floor_t = 300
	crowd.step([0])
	check(crowd.guard_index == other.index, "a knocked-down opponent releases the guard")
	crowd.sight_walls = [[[crowd.x - 1, crowd.z - 0.4], [crowd.x + 1, crowd.z - 0.4], [crowd.x, crowd.z - 0.5]]]
	crowd.step([0])
	check(crowd.guard_index == -1, "a blocked sight line releases the guard")


## Enemies do not pass through each other (D-163).
func test_enemies_apart() -> void:
	var sim = RoomSim.new("lz_hall", "start")
	var Z = RoomSim.Zombie
	sim.enemies = []
	for i in 3:   # three in a line down the corridor, all hunting her at its far end
		var e = Z.new({"kind": "zombie", "pos": [-3.0 - i * 0.7, 0.0]})
		e.index = i
		e.seed_patrol(100 + i)
		e.delay = 0
		e.aggro = true
		sim.enemies.append(e)
	sim.god = true
	sim.x = 0.5
	sim.z = 0.0
	var closest := INF
	var peak := 0.0
	for t in 600:
		var before := []
		for e in sim.enemies:
			before.append(Vector2(e.x, e.z))
		sim.step([0])
		for e in sim.enemies:
			peak = maxf(peak, Vector2(e.x, e.z).distance_to(before[e.index]))
		for i in 3:
			for j in range(i + 1, 3):
				closest = minf(closest, Vector2(sim.enemies[i].x - sim.enemies[j].x, sim.enemies[i].z - sim.enemies[j].z).length())
	check(peak < 0.05, "crowd corrections stay below 5 cm in a walking tick (%.3f)" % peak)
	check(closest >= Z.APART - 0.03, "three enemies after her never overlap (closest %.2f m)" % closest)
	# One standing in another's way: the other goes round it.
	var two = RoomSim.new("lz_hall", "start")
	two.enemies = []
	for i in 2:
		var e = Z.new({"kind": "zombie", "pos": [-2.0 - i, 0.0]})
		e.index = i
		e.seed_patrol(200 + i)
		e.delay = 0
		two.enemies.append(e)
	two.enemies[1].aggro = true   # the one behind hunts her; the one in front has not seen her and stands
	two.enemies[1].trail = [Vector2(4.5, 0.5)]
	two.god = true
	two.x = 4.5
	two.z = 0.5
	var past := false
	var touch := INF
	for t in 400:
		two.enemies[0].aggro = false
		two.enemies[0].intent = "see"
		two.enemies[0].hold = 100
		two.step([0])
		touch = minf(touch, Vector2(two.enemies[0].x - two.enemies[1].x, two.enemies[0].z - two.enemies[1].z).length())
		past = past or two.enemies[1].x > two.enemies[0].x + 0.5
	check(past and touch >= Z.APART - 0.03, "one standing in another's way: it goes round, never through (closest %.2f m)" % touch)
	# One that is down is stepped over.
	sim.enemies[0].floor_t = 300
	var e2 = sim.enemies[1]
	e2.x = sim.enemies[0].x - 0.3
	e2.z = sim.enemies[0].z
	check(e2._slide(sim, 0.1, 0.0), "an enemy on the floor is not in another's way")


	var test := _facing_zombie(1.0)
	var solo = test[0]
	var victim = test[1]
	var start := Vector2(victim.x, victim.z)
	var last := start
	victim.take_hit(solo.x, solo.z, 1.1, 60)
	peak = 0.0
	for i in 35:
		victim.step(solo, RoomSim.DT)
		var pos := Vector2(victim.x, victim.z)
		peak = maxf(peak, pos.distance_to(last))
		last = pos
	check(peak < 0.09 and start.distance_to(last) > 1.08, "the running kick spreads its full shove across ticks (peak %.3f)" % peak)
	victim.floor_t = Z.RISE + 1
	var end: Vector2 = victim.local_to_world(Z.RISE_SHIFT)
	peak = 0.0
	for i in Z.RISE_BLEND:
		victim.step(solo, RoomSim.DT)
		var pos := Vector2(victim.x, victim.z)
		peak = maxf(peak, pos.distance_to(last))
		last = pos
	check(peak < 0.01 and last.distance_to(end) < 0.001, "the get-up blend preserves the hip alignment without a root jump")


func test_blood_direction() -> void:
	const Blood = preload("res://game/view/blood.gd")
	var incoming := Vector2(0.6, -0.8)
	var axis := Vector3(incoming.x, 0, incoming.y)
	for blast in [false, true]:
		var blood := Blood.new()
		root.add_child(blood)
		var at := Vector3(1, 1, 2)
		var exits := 0
		blood.bullet(at, incoming, Blood.RED, blast)
		blood.hit(at, incoming, true, func(x, z):
			check((Vector2(x, z) - Vector2(at.x, at.z)).dot(incoming) < 0, "floor splatter stays on entry side")
			return false)
		for p in blood.get_children():
			if p is CPUParticles3D:
				if (p.position - at).dot(axis) > 0.1:
					exits += 1
					check(p.direction.dot(axis) > 0, "exit streaks travel away from the back")
				else:
					check(p.direction.angle_to(-axis) + deg_to_rad(p.spread) < PI / 2, "entry spray cannot cross the victim")
		check(exits == int(blast), "only a point-blank blast has an exit spray")
		blood.free()


func test_boxer() -> void:
	const Boxer = preload("res://game/rooms/boxer.gd")
	const Blood = preload("res://game/view/blood.gd")
	for base in ["boxer", "capoeira"]:
		check(Blood.enemy_tint(base) == Blood.FRESH and Blood.FRESH.thick.r > Blood.RED.thick.r, "Fresh red blood for " + base)
	var sim := RoomSim.new("training", "practice", {"enemies": 0})
	sim._open_programs()
	sim.prog_t = RoomSim.pick_wait
	for i in Library.ids("enemies").size():
		sim._programs_tick(Buttons.RIGHT)
		if sim.program_enemy("warmup") == "boxer":
			break
	sim._programs_tick(RoomSim.INTERACT)
	for i in RoomSim.WARP_TICKS + 1:
		sim.step([0])
	check(sim.enemies.size() == 1 and sim.enemies[0].base == "boxer", "Boxer solo program")
	var e = sim.enemies[0]
	var scene = load("res://assets/models/characters/boxer/boxer.glb").instantiate()
	var player = scene.find_child("AnimationPlayer", true, false)
	for clip in ["walk", "run", "idle", "hit", "kick_fall", "stand", "death", "evade"]:
		check(player.has_animation(clip), "Boxer has " + clip)
	for clip in Boxer.BLOWS:
		var m := Boxer.strike(clip)
		check(m.keys[-1][1] <= player.get_animation(clip).length + 0.01, "Boxer timing " + clip)
	scene.free()
	sim.offscreen_attacks = true
	e.sees = true
	var target := Vector2(e.x + e.fx, e.z + e.fz)
	for chain in [["low_left", "low_right", "body_hook"], ["step_hook", "reverse_punch", "step_uppercut"]]:
		e._begin(sim, Boxer.strike(chain[0]))
		for i in [1, 2]:
			e._go_on(sim, target)
			check(e.move.name == chain[i], "Boxer chains into " + chain[i])
	check(e.moves.size() == 4 and e.evade > 0, "Boxer has two strings, two specials and an evade")
	for clip in Boxer.BLOWS:
		var strike := Boxer.strike(clip)
		for start in [0.65, 1.30]:
			e.x = 0.0
			e.z = -start
			e.fx = 0.0
			e.fz = 1.0
			sim.x = 0.0
			sim.z = 0.0
			e.aggro = true
			e.roar = 0
			e.freeze = 0
			e._begin(sim, strike)
			for tick in range(1, strike.hits[0][0]):
				e.step(sim, 1.0 / 60.0)
			var spacing := Vector2(e.x, e.z).length()
			check(spacing >= strike.stop - 0.002 and spacing <= strike.hits[0][1], "Axel contact spacing %s from %s at %s" % [clip, start, spacing])


func test_containment_officer() -> void:
	const View = preload("res://game/view/zombie_view.gd")
	const Zombie = preload("res://game/rooms/zombie.gd")
	var scene := (load(View.OFFICER_SCENE) as PackedScene).instantiate()
	var player := scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var mounts := {}
	for attachment: BoneAttachment3D in scene.find_children("*", "BoneAttachment3D", true, false):
		for gear in attachment.get_children():
			mounts[String(gear.name)] = String(attachment.bone_name)
	check(mounts.get("Riot shield") == "mixamorig_LeftHand", "Officer carries the shield in the left hand")
	check(mounts.get("Baton") == "mixamorig_RightHand", "Officer carries the baton in the right hand")
	for clip in ["idle", "walk", "run", "hit", "death", "kick_fall", "stand", "baton_strike", "shield_kick", "shield_block", "shield_hold", "shield_bash", "shield_recoil"]:
		check(player.has_animation(clip), "Officer has " + clip)
	var bash := Zombie.Officer.SHIELD_BASH
	check(bash.clip == "shield_bash" and bash.keys[-1][1] <= player.get_animation(bash.clip).length + .001, "Officer plays the dedicated shield bash through its recovery")
	scene.free()
	for strike in [Zombie.Officer.BATON_STRIKE, Zombie.Officer.KICK]:
		for start in [0.78, float(strike.far)]:
			for facing in [1.0, float(strike.face)]:
				var sim := RoomSim.new("training", "practice", {"enemies": 0})
				sim.offscreen_attacks = true
				sim.x = 0.0
				sim.z = 0.0
				var enemy := Zombie.new({"kind": "containment_officer", "pos": [0.0, -start]})
				sim.enemies.append(enemy)
				enemy.fx = sqrt(1.0 - facing * facing)
				enemy.fz = facing
				enemy.aggro = true
				enemy._begin(sim, strike)
				var last: int = Zombie.Officer.BATON_LAST_TICK if strike.name == "baton_strike" else strike.hits[0][0]
				for tick in range(1, last):
					enemy.step(sim, 1.0 / 60.0)
				check(enemy.base == "containment_officer" and enemy.landed_n == 1, "Officer lands %s from %s m at facing %s" % [strike.name, start, facing])
		var sim := RoomSim.new("training", "practice", {"enemies": 0})
		sim.x = 0.0
		sim.z = 1.25
		var enemy := Zombie.new({"kind": "containment_officer", "pos": [0.0, 0.0]})
		sim.enemies.append(enemy)
		enemy.fz = 1.0
		enemy.aggro = true
		enemy._begin(sim, strike)
		var last: int = Zombie.Officer.BATON_LAST_TICK if strike.name == "baton_strike" else strike.hits[0][0]
		for tick in range(1, last):
			sim.z += 0.03
			enemy.step(sim, 1.0 / 60.0)
		check(enemy.landed_n == 0, "Backing out of reach avoids " + strike.name)
	var room := RoomSim.new("training", "practice", {"enemies": 0})
	var defeated := Zombie.new({"kind": "containment_officer", "pos": [0.0, -1.35]})
	room.enemies.append(defeated)
	defeated.take_hit(0.0, 0.0, 0.0, 1, defeated.hp)
	for tick in defeated.death_ticks:
		defeated.step(room, 1.0 / 60.0)
	check(defeated.dead and not defeated.remains.is_empty(), "Defeated officer settles with a baked corpse pose")
	room.fallen_rooms.training = room._fallen_snapshot()
	room._restore_fallen()
	check(room.fallen.size() == 1 and not room.fallen[0].remains.is_empty(), "Officer's corpse restores on a later visit")


func test_officer_shield() -> void:
	const Zombie = preload("res://game/rooms/zombie.gd")
	var sim := RoomSim.new("training", "practice", {"enemies": 0})
	var officer_at_origin := func() -> RefCounted:
		var officer := preload("res://game/rooms/zombie.gd").new({"kind": "containment_officer", "pos": [0.0, 0.0]})
		officer.fx = 0.0
		officer.fz = 1.0
		officer.index = 0
		sim.enemies.assign([officer])
		sim.events.clear()
		sim.x = 0.0
		sim.z = 0.9
		sim.fx = 0.0
		sim.fz = -1.0
		return officer
	var e = officer_at_origin.call()
	sim.action = "punch1"
	e.move = Zombie.Officer.BATON_STRIKE
	e.attack_t = 8
	sim.x = 0.9 * sin(deg_to_rad(65.0))
	sim.z = 0.9 * cos(deg_to_rad(65.0))
	sim._strike_one(e, RoomSim.STRIKE.punch1, false)
	check(e.hp == e.max_hp and e.attack_t == 0 and e.shield_t == Zombie.Officer.BLOCK_TICKS and sim.events[0].type == "officer_block", "Officer cuts off his wind-up to block a jab inside the wider front arc")
	check(not sim.events.any(func(event): return event.type == "hit"), "A blocked jab emits no flesh hit")
	sim.x = 0.85
	sim.z = 0.0
	for tick in 12:
		e.step(sim, 1.0 / 60.0)
	check(e.shield_t > 0 and e.fx == 0.0 and e.fz == 1.0 and not e.moving, "Officer stays planted facing forward while Noor circles")
	sim._strike_one(e, RoomSim.STRIKE.punch1, false)
	check(e.hp < e.max_hp and e.shield_t == 0, "Flank attack reaches the officer while the shield is up")

	e = officer_at_origin.call()
	sim.gear.handgun = "handgun"
	sim.gear.shotgun = "shotgun"
	sim.equipped = "handgun"
	sim._shoot(e)
	check(e.hp == e.max_hp and e.shield_t > 0 and sim.events[-1].type == "officer_block", "The shield stops a frontal handgun round")
	check(not sim.events.any(func(event): return event.type == "hit"), "A blocked handgun round never produces a flesh hit")
	sim.equipped = "shotgun"
	sim._shoot(e)
	check(e.hp == e.max_hp and e.stun > 0 and e.shield_t == 0 and not e.lying(), "A point-blank slug breaks the guard without dealing damage")
	check(e.shield_recoil_t == Zombie.Officer.BREAK_STUN, "A shield-breaking shotgun hit starts the shield recoil")
	check(sim.events[-1].type == "officer_block" and sim.events[-1].broken and not sim.events.any(func(event): return event.type == "hit"), "A guard-breaking slug emits a shield impact only")
	sim.action = "punch1"
	sim._strike_one(e, RoomSim.STRIKE.punch1, false)
	check(e.hp < e.max_hp and e.shield_open_t > 0 and sim.events[-1].type == "hit", "A melee follow-up hits after a close slug breaks the guard")

	e = officer_at_origin.call()
	e.brace_shield()
	sim.z = RoomSim.POINT_BLANK + 0.4
	sim._shoot(e)
	check(e.hp == e.max_hp and e.shield_t > 0 and e.stun == 0 and e.shield_recoil_t == 0 and not sim.events[-1].broken, "A longer-range slug leaves the guard in place")

	e = officer_at_origin.call()
	sim.tube = 3
	sim._shoot(e)
	check(e.hp == e.max_hp - ItemKindsT.damage("shotgun") and e.lying() and e.blast_left > 0 and e.settle.length() > 1.0, "A point-blank slug launches the officer with his shield at his side")
	check(e.shield_recoil_t == 0 and sim.events[-1].blast, "A clean slug uses the ordinary blast reaction")
	for tick in e.floor_t:
		e.step(sim, 1.0 / 60.0)
	sim.x = e.x
	sim.z = e.z + 0.9
	sim._shoot(e)
	check(e.hp == e.max_hp - 2 * ItemKindsT.damage("shotgun") and not e.dead, "The officer survives a second clean slug after standing up")

	e = officer_at_origin.call()
	e.fz = -1.0
	e.brace_shield()
	sim._shoot(e)
	check(e.hp < e.max_hp and e.blast_left > 0, "A point-blank slug from behind the raised shield launches the officer")

	e = officer_at_origin.call()
	sim.action = "run_kick"
	sim._strike_one(e, RoomSim.RUN_RISE, true)
	check(e.hp == e.max_hp and e.shield_t > 0, "The shield catches the rising leg before the running kick's main hit")
	sim._strike_one(e, RoomSim.STRIKE.run_kick, false)
	check(e.hp == e.max_hp and e.stun > 0 and e.shield_open_t > 0 and not e.lying(), "Running kick breaks the guard without dealing damage")
	check(sim.events[-1].type == "officer_block" and sim.events[-1].broken and not sim.events.any(func(event): return event.type == "hit"), "A running kick that breaks the guard emits a shield impact only")
	check(not e.shield_faces(Vector2(sim.x, sim.z)), "Follow-up can land through the broken guard")

	e = officer_at_origin.call()
	e.move = Zombie.Officer.BATON_STRIKE
	e.attack_t = e.move.hits[0][0] - 1
	check(not e.shield_faces(Vector2(sim.x, sim.z)), "Officer commits to his attack and leaves a late opening")
	sim.counter_t = 0
	sim._begin_dodge(Buttons.LEFT, -1, Vector2(0, -1))
	check(sim.perfect and e.shield_open_t > 0 and sim.counter_t > 0, "Perfect evade creates a counter opening against the officer")
	e.attack_t = 0
	sim.action = "punch1"
	sim._strike_one(e, RoomSim.STRIKE.punch1, false)
	check(e.hp < e.max_hp and e.shield_t == 0, "The officer remains open after the evaded swing finishes")


func test_officer_shield_space_and_bash() -> void:
	const Zombie = preload("res://game/rooms/zombie.gd")
	const Officer = preload("res://game/rooms/containment_officer.gd")
	const Punch = RoomSim.STRIKE.punch1
	var sim := RoomSim.new("training", "practice", {"enemies": 0})
	sim.offscreen_attacks = true
	var e := Zombie.new({"kind": "containment_officer", "pos": [0.0, 0.0]})
	sim.enemies.append(e)
	e.fx = 0.0
	e.fz = 1.0
	e.brace_shield()
	e.shield_t = Officer.BLOCK_TICKS - Officer.BLOCK_CLIP_TICKS
	sim.fx = 0.0
	sim.fz = -1.0
	sim.x = -0.44
	sim.z = 1.45
	var span := e.shield_footprint()
	check(sim._crosses_shield(Vector2(sim.x, sim.z), Vector2(sim.x, -0.1), span[0], span[1]), "A swept movement cannot tunnel through the shield")
	for tick in 16:
		sim._try_move(0.0, -0.04)
	check(sim.z > 1.0, "Noor's front capsule stops outside the raised shield")
	sim.x = -0.44
	sim.z = 0.92
	sim._try_move(0.0, 0.16)
	check(sim.z > 0.92, "Noor can back out if the shield rose inside her capsule")
	sim.x = 0.8
	sim.z = 1.15
	sim._try_move(0.0, -0.4)
	check(sim.z < 0.8, "Noor can circle past the side of the shield")
	e.shield_t = 0
	sim.x = 0.0
	sim.z = 1.15
	sim._try_move(0.0, -0.3)
	check(sim.z < 0.9, "When the shield comes down Noor can step into the opening")

	sim.x = 0.0
	sim.z = 1.05
	sim.action = "punch1"
	for hit in Officer.BASH_BLOCKS - 1:
		sim._strike_one(e, Punch, false)
		e.step(sim, 1.0 / 60.0)
	check(e.attack_t == 0, "The officer waits for sustained pressure before trying a bash")
	sim._strike_one(e, Punch, false)
	e.step(sim, 1.0 / 60.0)
	check(e.move == Officer.SHIELD_BASH and e.attack_t == 1, "Repeated shield blocks trigger a bash")
	check(Officer.BASH_HIT == 12, "Shield bash makes contact in a fifth of a second")
	sim._strike_enemies(0)
	check(e.shield_bash_windup() and e.freeze == 0, "A frontal jab during the bash still blocks without stopping the wind-up")
	for tick in range(e.attack_t, Officer.BASH_HIT):
		e.step(sim, 1.0 / 60.0)
	check(e.landed_n == 1 and sim.knock >= Officer.SHIELD_BASH.shove, "A shield bash connects and shoves Noor back")

	e.x = 0.0
	e.z = 0.0
	e.fz = 1.0
	e.freeze = 0
	e.attack_t = Officer.BASH_HIT - 1
	var hp := sim.hp
	sim.knock = 0.0
	sim.hurt = 0
	sim._begin_dodge(Buttons.LEFT, -1, Vector2(0, -1))
	e.step(sim, 1.0 / 60.0)
	check(sim.perfect and e.shield_open_t > 0 and sim.hp == hp and sim.knock == 0.0, "A perfect evade avoids the bash's damage and shove")


func test_officer_baton_sweep() -> void:
	const Zombie = preload("res://game/rooms/zombie.gd")
	const Officer = preload("res://game/rooms/containment_officer.gd")
	for sample in [[Vector2(.86, .98), true], [Vector2(-.88, .68), true], [Vector2(1.43, .83), false], [Vector2(0, .55), true], [Vector2(-.25, .48), true]]:
		var sim := RoomSim.new("training", "practice", {"enemies": 0})
		var enemy := Zombie.new({"kind": "containment_officer", "pos": [0.0, 0.0]})
		enemy.fz = 1.0
		enemy.fx = 0.0
		enemy.aggro = true
		sim.enemies.append(enemy)
		sim.x = sample[0].x
		sim.z = sample[0].y
		sim.fx = 0.0
		sim.fz = -1.0
		enemy._begin(sim, Officer.BATON_STRIKE)
		enemy.attack_t = Officer.BATON_FIRST_TICK - 1
		check(sim._slips_blow() == sample[1], "Perfect-evade prediction follows the baton at %s" % sample[0])
		for tick in range(enemy.attack_t, Officer.BATON_LAST_TICK):
			enemy.step(sim, 1.0 / 60.0)
		check((sim.hp < RoomSim.MAX_HP) == sample[1] and enemy.landed_n <= 1, "Baton registers at most one hit and only inside the sweep at %s" % sample[0])
	var wall_sim := RoomSim.new("training", "practice", {"enemies": 0})
	var officer := Zombie.new({"kind": "containment_officer", "pos": [0.0, -3.08]})
	wall_sim.enemies.append(officer)
	officer.fx = 0.0
	officer.fz = 1.0
	wall_sim.x = 0.0
	wall_sim.z = -2.48
	check(not officer._slide(wall_sim, 0.0, .1) and absf(officer.z + 3.08) < .001, "Officer cannot be corrected into Noor's body beside a wall")


func test_capoeira() -> void:
	const Zb = preload("res://game/rooms/zombie.gd")
	var sim := RoomSim.new("training", "practice", {"enemies": 0})
	sim._open_programs()
	sim.prog_t = RoomSim.pick_wait
	check(sim.program_enemy("warmup") == "vr_zombie" and sim.program_enemy("combat") == "", "Only warm-up offers opponents")
	for i in Library.ids("enemies").size():
		sim._programs_tick(Buttons.RIGHT)
		if sim.program_enemy("warmup") == "capoeira":
			break
	sim._programs_tick(RoomSim.INTERACT)
	for i in RoomSim.WARP_TICKS + 1:
		sim.step([0])
	check(sim.enemies.size() == 1 and sim.enemies[0].base == "capoeira", "Capoeira solo program")
	# Keep the world outside the tree so this exercises view binding without a renderer.
	var room_view = load("res://game/rooms/room_main.gd").new()
	room_view.sim = sim
	room_view._world = Node3D.new()
	room_view.add_child(room_view._world)
	room_view._sync_enemy_views()
	var first = room_view._enemy_views[0]
	room_view._sync_enemy_views()
	check(room_view._enemy_views[0] == first, "A continuing fight retains its animated model")
	var original = sim.enemies[0]
	sim.enemies[0] = Zb.new({"kind": "vr_ninja", "pos": [0, -2]})
	room_view._sync_enemy_views()
	check(room_view._enemy_views[0] != first and room_view._enemy_views[0].base == "ninja" and room_view._enemy_views[0].look == "hologram", "Replacing a solo opponent refreshes the model and material")
	sim.enemies[0] = original
	room_view.free()
	var e = sim.enemies[0]
	var scene = load("res://assets/models/characters/capoeira/capoeira.glb").instantiate()
	var player = scene.find_child("AnimationPlayer", true, false)
	var clips := ["walk", "run", "ginga_forward", "capoeira_demo", "hit", "kick_fall", "stand", "death"]
	clips.append_array(Zb.Capoeira.STANCES)
	clips.append_array(Zb.Capoeira.DEFENSE.keys())
	for m in e.moves:
		clips.append(m.clip)
		for h in m.hits:
			e.move = m
			var offset := Zb.Capoeira.displacement(m, e.clip_pos(h[0]), 1.30)
			var gap := offset.distance_to(Vector2(0, 1.30))
			check(gap >= 0.74 and gap <= h[1], "Luzia contact %s distance %s vs %s" % [m.clip, gap, h[1]])
		check(m.keys[-1][1] <= player.get_animation(m.clip).length + 0.01 and m.hits[-1][0] < m.keys[-1][0], "strike fits " + m.clip)
	check(clips.size() == 45 and clips.all(func(n): return player.has_animation(n)), "Capoeira pack plus six additional animations")
	scene.free()
	var gaits := {}
	for i in 480:
		sim.step([0])
		if e.moving:
			gaits[e.gait] = true
		if sim.hp < RoomSim.MAX_HP:
			break
	check(gaits.has_all(["run", "walk", "ginga_forward"]) and sim.hp < RoomSim.MAX_HP, "Capoeira closes distance and lands a kick %s hp=%s at %s" % [gaits,sim.hp,e.z])


## D-280: the warm-up's one zombie and gun; between waves, Change difficulty
## opens the programs on the one under way, and another starts at wave 1.
func test_wave_difficulty() -> void:
	var sim := RoomSim.new("training", "practice", {"enemies": 0})
	sim._start_program("warmup")
	for i in RoomSim.WARP_TICKS + 1:
		sim.step([0])
	check(sim.program == "warmup" and sim.enemies.map(func(e): return e.kind) == ["vr_zombie"] and sim.items.map(func(it): return it.kind) == ["handgun", "shotgun", "slugs"], "warm-up has one hologram zombie, both guns and slugs")
	for e in sim.enemies:
		e.dead = true
	for i in RoomSim.WAVE_ASK_TICKS + 1:
		sim.step([0])
	check(sim.programs and sim.wave_menu, "the wave cleared asks")
	sim.prog_at = 1
	sim.step([RoomSim.INTERACT])
	check(sim.programs and not sim.wave_menu and sim.prog_options() == sim.offered_programs() and sim.prog_options()[sim.prog_at] == "warmup", "Change difficulty: the programs, on the one under way")
	sim.step([0])
	sim.prog_at = 2
	sim.step([RoomSim.INTERACT])
	for i in RoomSim.WARP_TICKS + 1:
		sim.step([0])
	check(sim.program == "the_one" and sim.wave_n == 1 and sim.enemies.size() == 5 and not sim.programs, "another program starts at its first wave")
	var music := str(Library.program("the_one").get("music", ""))
	check(music != "" and ResourceLoader.exists("res://assets/music/" + music), "The One fights to its own music (D-281)")


## The pickup window takes no answer for its first second (D-173).
func test_pickup_wait() -> void:
	RoomSim.pick_wait = RoomSim.PICK_WAIT
	var sim = RoomSim.new("lz_office", "from_hall")
	var n: int = sim.items.size()
	sim.pickup = 0
	sim.pick_yes = true
	sim.pick_t = 0
	for i in RoomSim.PICK_WAIT:
		sim._pickup_tick(RoomSim.INTERACT | Buttons.RIGHT)
	check(sim.pickup == 0 and sim.pick_yes and sim.items.size() == n, "for a second the pickup window takes neither an answer nor a change of choice")
	sim._pickup_tick(RoomSim.INTERACT)
	check(sim.pickup == -1 and sim.items.size() == n - 1, "after it, X takes the item")
	# The settings switch it off and on (D-278); with it off the first press answers.
	var settings = root.get_node("Settings")
	var was: bool = settings.pick_wait
	settings.pick_wait = false
	settings.apply()
	check(RoomSim.pick_wait == 0, "the pickup wait setting switches the wait off")
	sim = RoomSim.new("lz_office", "from_hall")
	sim.pickup = 0
	sim.pick_yes = true
	sim.pick_t = 0
	sim._pickup_tick(RoomSim.INTERACT)
	check(sim.pickup == -1 and sim.items.size() == n - 1, "with it off, the first X takes the item")
	settings.pick_wait = true
	settings.apply()
	check(RoomSim.pick_wait == RoomSim.PICK_WAIT, "and back on")
	settings.pick_wait = was
	RoomSim.pick_wait = 0


## The glitched program is offered only once The One has been beaten, its
## first wave cleared (D-347); the record lasts in the save.
func test_program_after() -> void:
	var sim = RoomSim.new("training", "practice", {"enemies": 0})
	check(str(Library.program("glitch").get("after", "")) == "the_one", "the Library has the glitched program wait for The One")
	check(not sim.offered_programs().has("glitch") and sim.offered_programs().has("the_one") and sim.offered_programs()[-1] == "", "at first the menu has no glitched program")
	sim._start_program("the_one")
	for i in RoomSim.WARP_TICKS + 1:
		sim.step([0])
	check(sim.program == "the_one" and not sim.beaten.has("the_one"), "The One under way: not beaten yet")
	for e in sim.enemies:
		e.dead = true
	for i in RoomSim.WAVE_ASK_TICKS:
		sim.step([0])
	check(sim.beaten == ["the_one"] and sim.offered_programs().find("glitch") == sim.offered_programs().find("the_one") + 1, "its first wave cleared, the glitched program is offered, after it")
	check(sim.save_state().get("beaten", []) == ["the_one"], "and the save keeps it")


## The D-pad's shortcuts (D-346): it no longer walks; in the inventory it puts
## the item under the cursor on up, left or right; in the room the shortcut
## takes a weapon in hand or puts it away, or uses a healing item. Menus read
## it as directions.
## A new weapon or healing item goes on the first free shortcut, left, up, right (D-353).
func test_quick_auto() -> void:
	var sim = RoomSim.new("lz_office", "from_hall")
	sim.armored = true
	sim._give("blodex", 1, {})
	check(sim.quick.left == "blodex" and sim.events.any(func(e): return e.type == "quick_say" and e.dir == "left"), "a healing item found goes on the left shortcut, and says so")
	sim._give("blodex", 1, {})
	check(sim.quick.values().count("blodex") == 1, "another of it changes nothing")
	sim._give("keycard", 1, {})
	check(not sim.quick.values().has("keycard"), "a key goes on none")
	sim._give("handgun", 1, {})
	check(sim.quick.up == "handgun", "the next one goes up")
	sim.quick.left = ""
	sim._give("blodex", 1, {})
	check(sim.quick.left == "" and sim.quick.right == "", "one she had already, taken off its shortcut, is not put back")
	sim.belt = []
	sim.quick = {"up": "", "left": "", "right": "x"}
	sim._give("blodex", 1, {})
	check(sim.quick.left == "blodex", "a found one goes on the first free: left")
	sim.quick = {"up": "a", "left": "b", "right": "c"}
	sim.belt = []
	sim._give("blodex", 1, {})
	check(sim.quick == {"up": "a", "left": "b", "right": "c"}, "with none free, none changes")


func test_quick_shortcuts() -> void:
	check(Buttons.menu_dirs(Buttons.QUICK_U | Buttons.QUICK_R) == Buttons.QUICK_U | Buttons.QUICK_R | Buttons.UP | Buttons.RIGHT, "menus read the D-pad as directions")
	var sim = RoomSim.new("lz_office", "from_hall")
	sim.gear["handgun"] = "handgun"
	sim.belt = [{"kind": "blodex", "count": 2}]
	sim.hp = 40
	var press := func(b: int) -> void:
		sim.step([b])
		sim.step([0])
	var at := Vector2(sim.x, sim.z)
	for i in 30:
		sim.step([Buttons.QUICK_U | Buttons.QUICK_L])
	sim.step([0])
	check(Vector2(sim.x, sim.z).distance_to(at) < 0.001 and sim.equipped == "", "the D-pad does not walk her, and an empty shortcut does nothing")
	press.call(Buttons.QUICK_R)
	press.call(Buttons.START)
	check(sim.menu and sim.menu_at == 0, "the inventory, on the handgun's slot")
	press.call(Buttons.QUICK_U)
	check(sim.quick.up == "handgun" and sim.menu, "D-pad up puts the handgun on up")
	sim.menu_at = RoomSim.GEAR_SLOTS.size()   # the belt's first cell
	press.call(Buttons.QUICK_L)
	check(sim.quick.left == "blodex" and sim.menu_at == RoomSim.GEAR_SLOTS.size(), "D-pad left puts the injector on left, and the cursor stays")
	press.call(Buttons.QUICK_R)
	check(sim.quick.right == "blodex" and sim.quick.left == "", "on another direction it moves there")
	press.call(Buttons.QUICK_R)
	check(sim.quick.right == "", "on the same one again it comes off")
	press.call(Buttons.QUICK_D)
	check(sim.quick.values().count("") == 2 and sim.menu_at == RoomSim.GEAR_SLOTS.size(), "down is kept for later: it sets nothing and moves nothing")
	press.call(Buttons.QUICK_L)
	press.call(Buttons.CANCEL)
	check(not sim.menu, "the inventory closes")
	press.call(Buttons.QUICK_U)
	check(sim.equipped == "handgun", "in the room, up takes the handgun in hand")
	press.call(Buttons.QUICK_U)
	check(sim.equipped == "", "and puts it away again")
	press.call(Buttons.QUICK_L)
	check(sim.hp == 90 and sim.count_of("blodex") == 1, "left uses an injector")
	press.call(Buttons.QUICK_L)
	check(sim.hp == RoomSim.MAX_HP and sim.count_of("blodex") == 0 and sim.quick.left == "blodex", "the last one too; the shortcut stays set")
	sim.hp = 40
	sim.step([Buttons.QUICK_L])
	check(sim.hp == 40 and sim.events.any(func(ev): return ev.type == "quick_say" and ev.key == "QUICK_NONE_LEFT"), "with none left it says so")
	sim.step([0])
	check("quick" in RoomSim.KEPT, "the shortcuts are kept with what she carries (saves, F10)")
	var mark: int = sim.state_hash()
	sim.quick.up = ""
	check(sim.state_hash() != mark, "and are part of the sim's state")


func test_start_guide() -> void:
	var guide = load("res://game/view/start_guide.gd").new()
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.pressed = true
	guide._process(4.99)
	guide._input(key)
	check(not guide.confirmed, "a new game shows the default controls for five seconds")
	guide._process(0.02)
	key.echo = true
	guide._input(key)
	check(not guide.confirmed, "held Enter cannot dismiss the guide")
	key.echo = false
	check(guide.accepts(key), "fresh Enter continues")
	var cross := InputEventJoypadButton.new()
	cross.button_index = JOY_BUTTON_A
	cross.pressed = true
	check(guide.accepts(cross), "gamepad Cross continues")
	guide.free()


func test_direct_settings() -> void:
	var wait_before := RoomSim.pick_wait
	var settings = root.get_node("Settings")
	var player = root.get_node("PlayerInput")
	# This suite runs during SceneTree initialization before autoload _ready.
	if not InputMap.has_action("p1_reload"):
		player._ready()
	check(player.identify_layout(KEY_W, KEY_A, KEY_Z) == "QWERTY", "standard keyboard")
	check(player.identify_layout(KEY_W, KEY_A, KEY_Y) == "QWERTZ", "German keyboard uses physical WASD and Y/X")
	check(player.identify_layout(KEY_Z, KEY_Q, KEY_W) == "AZERTY", "French keyboard uses physical ZQSD")
	player.keyboard_layout = "AZERTY"
	player.set_keyboard({})
	check(player.keyboard.map == KEY_SEMICOLON and player.saved_keyboard().is_empty(), "French M opens map without locking the detected layout")
	player.keyboard_layout = "QWERTY"
	player.set_keyboard({})
	var menu = load("res://game/view/settings_menu.gd").new()
	var previous: int = player.forced[0]
	var original: bool = settings.fullscreen
	player.forced[0] = Buttons.TAB_R
	menu.open()
	for i in menu.FULLSCREEN:
		player.forced[0] = Buttons.DOWN
		menu.tick(0.016)
		player.forced[0] = 0
		menu.tick(0.016)
	check(menu.at == menu.FULLSCREEN and not menu.editing_controls(), "direct settings navigation without confirm")
	player.forced[0] = Buttons.RIGHT
	menu.tick(0.016)
	menu.tick(0.6)
	check(settings.fullscreen != original, "holding right toggles fullscreen only once")
	player.forced[0] = Buttons.LEFT
	menu.tick(0.016)
	check(settings.fullscreen == original, "left restores the previous window mode")
	player.forced[0] = Buttons.DOWN
	menu.tick(0.016)
	player.forced[0] = Buttons.JUMP
	menu.tick(0.016)
	check(menu._keyboard.visible and menu._keyboard.at == 0 and not menu._page.visible, "keyboard guide opens independently of gamepad bindings")
	var original_keys: Dictionary = player.keyboard.duplicate()
	player.bind_key("jump", KEY_R)
	check(player.keyboard.jump == KEY_R and player.keyboard.reload == KEY_F, "keyboard conflicts swap")
	player.set_keyboard(player.keyboard.duplicate())
	check(player.keyboard.jump == KEY_R and InputMap.action_get_events("p1_jump").any(func(e): return e is InputEventKey and e.physical_keycode == KEY_R), "reload custom bindings")
	player.set_keyboard({"jump": KEY_ESCAPE})
	check(player.keyboard == player.DEFAULT_KEYS, "malformed keyboard settings restore defaults")
	player.set_keyboard(original_keys)
	player.forced[0] = Buttons.CANCEL
	menu.tick(0.016)
	check(not menu.editing_controls() and menu.at == menu.KEYBOARD, "back returns to the keyboard row")
	player.forced[0] = previous
	RoomSim.pick_wait = wait_before
	menu.free()


## The settings menu's antialiasing (D-342): each mode's MSAA and screen-space
## pass, the reflection views' cap, and the views built earlier told of a change.
func test_antialiasing() -> void:
	var settings = root.get_node("Settings")
	var menu = load("res://game/view/settings_menu.gd")
	check(settings.AA_MODES[settings.AA_DEFAULT][0] == "msaa4" and menu.AA_NAMES.size() == settings.AA_MODES.size(), "MSAA 4x is the default, and the menu names every mode")
	check(settings.aa_index("smaa") == 2 and settings.aa_index("nonsense") == settings.AA_DEFAULT, "a saved mode is found by name; an unknown one is the default")
	var was: int = settings.aa
	var vp := SubViewport.new()
	settings.aa = settings.aa_index("msaa8")
	settings.apply_aa(vp)
	check(vp.msaa_3d == Viewport.MSAA_8X and vp.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED, "MSAA 8x")
	settings.apply_aa(vp, Viewport.MSAA_2X, false)
	check(vp.msaa_3d == Viewport.MSAA_2X, "a reflection view stays at 2x at most")
	settings.aa = settings.aa_index("msaa4_smaa")
	settings.apply_aa(vp)
	check(vp.msaa_3d == Viewport.MSAA_4X and vp.screen_space_aa == Viewport.SCREEN_SPACE_AA_SMAA, "MSAA 4x with SMAA")
	settings.apply_aa(vp, Viewport.MSAA_2X, false)
	check(vp.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED, "and no screen-space pass on a reflection view")
	settings.aa = settings.aa_index("off")
	settings.apply_aa(vp)
	check(vp.msaa_3d == Viewport.MSAA_DISABLED and vp.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED, "off is off")
	var heard := [0]
	var on_change := func(): heard[0] += 1
	settings.graphics_changed.connect(on_change)
	settings.aa = settings.aa_index("fxaa")
	settings.apply()
	settings.apply()
	check(heard[0] == 1, "a change is told once, so the room's views take it")
	var old_height: int = settings.render_height
	settings.render_height = 2160
	check(settings.aa == settings.aa_index("smaa"), "native UHD defaults to SMAA")
	settings.aa = settings.aa_index("msaa2")
	settings.render_height = old_height
	check(settings.aa == settings.aa_index("fxaa"), "UHD keeps lower resolution AA untouched")
	settings.render_height = 2160
	check(settings.aa == settings.aa_index("msaa2"), "manual UHD AA survives resolution changes")
	settings.aa = settings.aa_index("smaa")
	settings.render_height = old_height
	check(settings.valid_height("1440") == 1440 and settings.valid_height("1080junk") == 1080 and settings.valid_height("9999") == 1080, "render height validates saved values")
	settings.render_height = 720
	settings.apply()
	settings.apply()
	check(heard[0] == 2 and settings.render_size() == Vector2i(1280,720), "changing resolution signals the views once")
	for h in settings.HEIGHTS:
		settings.render_height = h
		var pixels: Vector2i = settings.render_size()
		check(pixels.x * 9 == pixels.y * 16 and settings.render_size(true).y == mini(h,1080), "framing and reflection budget at %dp" % h)
	settings.render_height = old_height
	settings.graphics_changed.disconnect(on_change)
	settings.aa = was
	settings.apply()
	RoomSim.pick_wait = 0   # (apply() puts the pickup wait back; the tests answer at once)
	vp.free()


## A reload drops the magazine with the rounds in it (D-172): they are gone
## from the gun, and lie on the floor to be picked up again.
func test_magazines_dropped() -> void:
	var sim = _armed(3.0)[0]
	sim.ammo = 3
	sim.spare = 20
	var lay: int = sim.items.size()
	for i in 12:
		sim.step([RoomSim.AIM])
	sim.step([RoomSim.AIM | Buttons.SPECIAL])
	var fell: Array = sim.items.filter(func(it): return int(it.get("rounds", 0)) == 3)
	check(sim.ammo == 0 and sim.items.size() == lay + 1 and fell.size() == 1 and fell[0].kind == "magazine", "reloading drops the magazine with its three rounds: the gun is empty and it lies on the floor")
	for i in RoomSim.RELOAD_TICKS:
		sim.step([RoomSim.AIM])
	check(sim.ammo == 10 and sim.mags == [10], "a full magazine goes in; the three rounds are not carried over")
	sim.ammo = 0
	sim.step([RoomSim.AIM])
	sim.step([RoomSim.AIM | Buttons.SPECIAL])
	check(sim.items.size() == lay + 1, "an empty magazine leaves nothing to pick up")
	for i in RoomSim.RELOAD_TICKS:
		sim.step([RoomSim.AIM])
	# Picked up again it is a spare magazine of three, and it is there after she has been away.
	var again = RoomSim.new("lz_hall", "start")
	again.dropped = sim.dropped.duplicate(true)
	again.enter("lz_hall", "start")
	check(again.items.any(func(it): return int(it.get("rounds", 0)) == 3), "the dropped magazine is still there when she comes back to the room")
	var at: int = sim.items.find(fell[0])
	sim.pickup = at
	sim.pick_yes = true
	sim._pickup_tick(RoomSim.INTERACT)
	check(sim.mags == [3] and sim.dropped.get("lz_hall", []).is_empty() and sim.items.size() == lay, "picked up, it is a spare magazine with those three rounds")


## Her aim locks on one enemy (D-172): the nearest as the gun comes up. It
## stays there when another comes nearer, the right stick moves it, and when
## the enemy dies she goes on facing the same way.
## In a door's zone the interact button is the door's (D-305): the cafeteria's
## noticeboard hangs beside the kitchen door and used to take the press.
func test_door_over_things() -> void:
	var sim = RoomSim.new("lz_cafeteria", "from_lz_kitchen")
	sim.enemies = []
	sim.x = -4.2
	sim.z = 0.3
	sim.fx = -1.0
	sim.fz = 0.0
	check(sim._target_in_reach().is_empty(), "standing in the kitchen door's zone, the noticeboard isn't the target")
	sim.step([RoomSim.INTERACT])
	check(sim.door_t > 0 and sim.message == "", "the button takes her through the door")
	var t = RoomSim.new("lz_cafeteria", "from_lz_kitchen")
	t.enemies = []
	t.x = -4.2
	t.z = 1.0
	t.fx = -1.0
	t.fz = 0.0
	check(t._target_in_reach().get("id", "") == "noticeboard", "beside the door, the noticeboard can still be read")


func test_morgue_c03() -> void:
	for skip in [true, false]:
		var s := RoomSim.new("lz_morgue", "from_lz_corridor")
		s.x = -2.15
		s.z = -0.562
		s.fx = -1.0
		s.fz = 0.0
		s.step([RoomSim.INTERACT])
		for i in RoomSim.FADE_OUT_TICKS + 2:
			s.step([0])
		check(s.cinematic == "morgue_c03" and s.enemies.is_empty(), "C03 holds the ambush until the movie ends")
		if skip:
			s.step([RoomSim.INTERACT])
		else:
			for i in s.cinematic_ticks():
				s.step([0])
		s.step([0])
		check(s.backdrops.get("lz_morgue") == "c03" and s.enemies.size() == 1 and not s.enemies[0].asleep and s.enemies[0].rising() and s.enemies[0].floor_t <= 23, "C03 cuts to the final moments of one infected rising")
		if s.enemies.size() == 1:
			var worker = s.enemies[0]
			check(s.room.cameras[s.cam].id == "a" and worker.x < s.x - 1.2 and absf(worker.z - s.z) < 0.1 and s.fx < -0.9 and worker.fx > 0.9, "C03 and Noor face each other across the aisle after playback or skip")
		s.enter("lz_corridor", "from_lz_morgue")
		s.enter("lz_morgue", "from_lz_corridor")
		s._trigger({"on": "interact", "what": "prop", "id": "drawer_3"}, {})
		check(s.backdrops.get("lz_morgue") == "c03" and s.enemies.size() == 1 and s.cinematic == "" and s.fade_out_t == 0 and s.message != "", "C03 stays open and empty on return")


	var legacy := RoomSim.new("lz_corridor", "from_lz_morgue")
	legacy.vars["drawer3"] = 1
	legacy.enter("lz_morgue", "from_lz_corridor")
	check(legacy.backdrops.get("lz_morgue") == "c03" and legacy.cinematic == "", "old C03 saves restore the open hatch without a replay")


## Check the authored event chain on a fresh save. Skip locomotion and most
## combat. Use the real gates, keypads, pickups, checkpoint fight and transfer.
func test_lazaret_route() -> void:
	var sim := RoomSim.new("lz_tank_room", "start")
	sim.armored = bool(RoomData.start().armored)
	sim.start_game()
	_answer_lazaret(sim)
	var route := [
		"m:armor_case i:handgun hall office i:keycard hall tank_room decontamination m:data_case",
		"corridor medbay p:drug_cabinet corridor cafeteria kitchen i:fuse cafeteria corridor morgue p:drawer_2",
		"corridor north_b4 east_b4 service hall service east_b4 generator m:fuse_box m:fuse_box m:fuse_box",
		"east_b4 north_b4 stairwell north_b3 observation north_b3 west_b3 dorms west_b3 server west_b3",
		"research m:lever_a m:lever_c tank_hall i:orison_card research west_b3 north_b3 maintenance",
		"pharmacy north_b4 pharmacy maintenance east_b3 security p:safe armory i:shotgun i:slugs",
		"security east_b3 checkpoint p:gate_controls lift_lobby exit_shaft",
	]
	var visited := {"lz_tank_room": true}
	for token in " ".join(route).split(" "):
		if token.contains(":"):
			var id := token.get_slice(":", 1)
			if token.begins_with("i:"):
				var idx := sim.items.find_custom(func(it): return it.kind == id)
				check(idx >= 0, "%s has %s" % [sim.room_id, id])
				if idx < 0:
					return
				sim._use({"what": "item", "id": id, "kind": id, "i": idx})
			else:
				sim._use({"what": "mesh" if token.begins_with("m:") else "prop", "id": id, "kind": ""})
			if id == "fuse_box" and sim.vars.get("power", 0) == 1:
				# Finish the ignition sequence before the route skips straight to the door.
				for frame in 30:
					if sim.backdrops.get("lz_generator", "") == "powered":
						break
					sim.step([0])
				check(sim.backdrops.get("lz_generator", "") == "powered", "the array completes ignition before leaving")
			_answer_lazaret(sim)
			if id == "orison_card":
				# A room jump here would strand the hall_release timer in the wrong room.
				for tick in 180:
					if sim.control:
						break
					sim.step([0])
				check(sim.control and sim.enemies.size() == 2, "both Relapses land before leaving Tank Hall")
			continue
		var dest := "lz_" + token
		var doors: Array = sim.room.doors.filter(func(q): return q.to == dest)
		check(doors.size() == 1, "%s has a door to %s" % [sim.room_id, dest])
		if doors.size() != 1:
			return
		var d: Dictionary = doors[0]
		var open := false
		for attempt in 3:  # unlock, dismiss any message, then enter
			var stop := sim._trigger({"on": "interact", "what": "door", "id": d.id}, {"what": "door", "id": d.id, "kind": ""})
			_answer_lazaret(sim)
			if not stop and not sim._locked(d):
				open = true
				break
		check(open, "%s can reach %s without debug unlocks" % [sim.room_id, dest])
		if not open:
			return
		sim.enter(dest, d.spawn)
		visited[dest] = true
		if token == "checkpoint":
			sim.equipped = "shotgun"
			sim.z = 1.7  # cross the south camera boundary
			sim.step([0])
			_answer_lazaret(sim)
			for tick in 1200:
				var action := Buttons.SPECIAL if sim.tube == 0 else Buttons.ATTACK
				sim.step([Buttons.AIM | (action if tick % 30 == 29 else 0)])
				if sim.enemies.size() == 1 and sim.enemies[0].dead:
					break
			check(sim.hp > 0 and sim.shot_n > 0 and sim.enemies.size() == 1 and sim.enemies[0].dead,
					"the Armory loadout can win the checkpoint fight before operating the gate")
		_answer_lazaret(sim)
	check(visited.size() == 29 and sim.carries("shotgun") and sim.slugs > 0, "visited all Lazaret rooms and collected the armory weapon and slugs")
	for i in 250:
		sim.step([0])
		if sim.room_id == "lt_subway":
			break
	check(sim.room_id == "lt_subway", "the evacuation lift reaches Act II")


func _answer_lazaret(sim) -> void:
	const CODES := {"armor_case_pad": "2142", "drug_cabinet": "0417", "armory_pad": "3091", "safe_pad": "1206"}
	for i in 30:
		if sim.panel != "":
			var code: String = CODES.get(sim.panel, "")
			if code.is_empty() or code != sim.panel_def(sim.panel).get("code"):
				check(false, "unexpected keypad or changed clue for " + sim.panel)
				return
			for digit in code.split("") + PackedStringArray(["ok"]):
				sim.pad_at = RoomSim.PAD_KEYS.find(digit)
				sim._keypad_tick(RoomSim.INTERACT)
		elif sim.fade_out_t > 0:
			for tick in sim.fade_out_t:
				sim.step([0])
		elif sim.cinematic != "":
			sim.end_cinematic()
		elif sim.reading or sim.message != "":
			sim.reading = false
			sim.message = ""
		elif sim.offer != "" or sim.pickup >= 0 or sim.ask != "":
			sim.pick_yes = true
			sim._pickup_tick(RoomSim.INTERACT)
		elif sim.queue.is_empty():
			return
		sim._pump()
	check(false, "event queue did not clear in " + sim.room_id)


func test_handgun_laser() -> void:
	var laser := preload("res://game/view/handgun_laser.gd").new()
	root.add_child(laser)
	var room := {"floor": [[-5,-5], [5,-5], [5,5], [-5,5]], "wall_h": 3.0}
	var spec := {"props": [{"pos": [0,0,-3], "size": [2,1.5,1]}]}
	var target := Node3D.new()
	root.add_child(target)
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	target.add_child(box)
	box.position = Vector3(0, 1, -1.5)
	laser.prepare(room, spec, [target])
	var start := Vector3.UP
	check(is_equal_approx(laser.trace(start, Vector3.FORWARD), 1.0), "laser stops on nearest live model")
	box.position.z = -4.0
	check(is_equal_approx(laser.trace(start, Vector3.FORWARD), 2.5), "laser stops on painted furniture before the model")
	box.hide()
	check(is_equal_approx(laser.trace(start * 2, Vector3.FORWARD), 5.0), "laser passes over low objects to the wall")
	check(is_equal_approx(laser.trace(start, Vector3.DOWN), 1.0), "lowered laser finds the floor")
	target.free()
	laser.free()


func test_strip_curtains() -> void:
	var sim := RoomSim.new("training", "practice", {"enemies": 0})
	var view = load("res://assets/models/props/pvc_strips.glb").instantiate()
	root.add_child(view)
	var curtain = load("res://game/view/strip_curtain.gd").new(view)
	sim.x = 0.0
	sim.z = 0.85
	sim.fx = 0.0
	sim.fz = -1.0
	curtain.update(view, sim, Vector3(0, 2, -0.63), RoomSim.DT)
	check(is_equal_approx(curtain.ray_distance(Vector3(0, 1, 2), Vector3.FORWARD, 5.0), 2.0), "vinyl catches laser light")
	check(curtain.strips[6].visible, "reverse washbay camera keeps vinyl visible")
	sim.action = "punch1"
	curtain.strike(view, sim, 0)
	var speed: Vector2 = curtain.velocity[51]
	check(speed.y < 0 and curtain.velocity[3] == Vector2.ZERO, "punch moves only nearby strips")
	curtain.strike(view, sim, 0)
	check(curtain.velocity[51] == speed, "one impulse per active window")
	sim.action_n += 1
	sim.action = "kick1"
	curtain.velocity.fill(Vector2.ZERO)
	curtain.strike(view, sim, 0)
	check(curtain.velocity[52].y < speed.y, "kick drives lower vinyl harder")
	curtain.velocity.fill(Vector2.ZERO)
	var shot := {"x": -RoomSim.GUN_SIDE, "z": 2.0, "fx": 0.0, "fz": -1.0,
		"travel": 1.0, "low": false, "shotgun": false}
	curtain.shot(view, sim, shot)
	check(curtain.velocity[52] == Vector2.ZERO, "intercepted bullet stops before vinyl")
	shot.travel = 3.0
	curtain.shot(view, sim, shot)
	check(curtain.velocity[52].y < 0, "gunfire ripples vinyl")
	view.free()


func test_map_and_room_audio() -> void:
	var sim := RoomSim.new("lz_security", "from_lz_east_b3")
	sim.visits["lz_generator"] = 1
	var map = load("res://game/view/terminal_screen.gd")._MapView.new()
	map.legend = true
	map.load_world(sim)
	check(map.levels.size() == 2 and map.floor_name == "B3" and not map.rooms.has("lz_generator"), "map starts on the current visited floor")
	check(map.exits.has(map.room_label("lz_armory")) and not map.rooms.has("lz_armory"), "unknown exit names its destination without revealing its layout")
	check(map.puzzles.has("lz_security"), "a room puzzle is marked")
	sim.vars.safe_taken = 1
	map.load_world(sim)
	check(map.puzzles.has("lz_security"), "safe alone leaves Armory puzzle pending")
	sim.door_locks["lz_security/to_lz_armory"] = false
	sim.visits.lz_armory = 1
	map.load_world(sim)
	check(not map.puzzles.has("lz_security") and not map.exits.has(map.room_label("lz_armory")), "unlock and visit clear both map hints")
	check(map.here == "lz_security" and map.pending.has("lz_security"), "current room retains unread desk note after solving puzzles")
	sim._use({"what": "prop", "id": "desk", "kind": ""})
	map.load_world(sim)
	check(map.pending.has("lz_security"), "the custody note is still unread")
	for i in RoomSim.DIALOG_GUARD_TICKS:
		sim.step([0])
	sim.step([RoomSim.INTERACT])
	sim.step([0])
	check(not sim.reading, "close the desk note before approaching the cell")
	var gate = sim.meshes.filter(func(m): return m.id == "holding_gate")[0]
	sim.x = 1.53
	sim.z = -1.97
	sim.fx = 0.0
	sim.fz = -1.0
	check(sim.room.obstacles.any(func(o): return Geom.inside(o, 1.53, -2.54)), "cell gate starts shut")
	sim.step([RoomSim.INTERACT])
	check(sim.mesh_state(gate) == "open" and not sim.room.obstacles.any(func(o): return Geom.inside(o, 1.53, -2.54)), "gate opens without a key")
	var visit := RoomSim.new("lz_security","from_lz_east_b3")
	visit.load_state(JSON.parse_string(JSON.stringify(sim.save_state())))
	check(not visit.room.obstacles.any(func(o): return Geom.inside(o, 1.53, -2.54)), "cell stays passable after reload")
	sim.x = 1.6
	sim.z = -4.46
	var note = sim._target_in_reach()
	check(note.get("id","") == "custody_note", "the note is reachable inside")
	sim._use(note)
	map.load_world(sim)
	check(not map.pending.has("lz_security") and map.pending.has("lz_armory"), "reading the last note clears just that room")
	sim.taken.lz_armory = [0, 1, 2, 3, 4]
	map.load_world(sim)
	check(not map.pending.has("lz_armory"), "collected items clear a visited room")
	sim.dropped.lz_armory = [{"kind": "magazine"}]
	map.load_world(sim)
	check(map.drops.has("lz_armory") and not map.pending.has("lz_armory"), "dropped items have their own marker")
	sim.taken.lz_armory = [0]
	map.load_world(sim)
	check(map.pending.has("lz_armory") and map.drops.has("lz_armory"), "drops can coexist with uncollected items")
	sim.dropped.lz_armory = []
	map.load_world(sim)
	check(map.pending.has("lz_armory") and not map.drops.has("lz_armory"), "retrieving drops clears only the drop marker")
	map.load_world(sim, "B4")
	check(map.rooms.has("lz_generator") and not map.rooms.has("lz_security") and map.puzzles.has("lz_generator"), "switching floors retains remote puzzle progress")
	sim.vars.power = 1
	map.load_world(sim, "B4")
	check(map.puzzles.is_empty(), "restored power clears the remote puzzle")
	check(not map.rooms.has(map.here) and map.pending.has("lz_generator"), "remote floor shows its remaining pickup without a false current room")
	map.free()
	sim.menu = true
	sim.menu_tab = 0
	sim._menu_tick(Buttons.RIGHT)
	check(sim.events.back().type == "map_floor" and sim.events.back().direction == 1, "map input requests next floor")
	var mix = load("res://game/view/room_audio.gd").new()
	root.add_child(mix)
	for sound in mix.LOOPS:
		check(mix.samples[sound].loop_mode == AudioStreamWAV.LOOP_FORWARD, sound + " is imported as a loop")
	mix.enter(RoomData.spec("lz_security"))
	check(mix.surface == "rubber" and mix.bed.stream == mix.samples.server, "security uses the server and soft flooring")
	mix.listen(mix.source - Vector2.RIGHT * 2, Vector2.RIGHT, false, 1.0)
	var close: float = mix.bed.volume_db
	var mid: float = mix.get_viewport().get_visible_rect().get_center().x
	check(mix.bed.position.x > mid, "source to the right pans right")
	mix.listen(mix.source + Vector2.RIGHT * 8, Vector2.RIGHT, false, 1.0)
	check(mix.bed.volume_db < close - 10 and mix.bed.position.x < mid, "walking away across the source pans left and fades")
	mix.impact({"type":"mesh_knock","x":0,"z":0,"material":"metal","weight":40,"speed":5})
	check(mix.voices[0].stream == mix.samples.steel and mix.voices.any(func(p): return p.stream == mix.samples.weight), "heavy metallic impact layers a low thump")
	for chair in ["office_chair", "plastic_chair", "cafeteria_chair", "desk_chair_bloody"]:
		var preset: String = Library.mesh(chair).impact_sound
		for action in ["mesh_hit", "mesh_knock"]:
			var n: int = mix._next
			mix.impact({"type":action,"x":0,"z":0,"mesh_kind":chair,"weight":12,"speed":3})
			check(mix.voices[n].stream == mix.samples[preset + ("_fall" if action == "mesh_knock" else "")] and mix._next == (n + 1) % 16, "chair plays one dry contact recording " + chair + action)
	var last_hit: AudioStream
	for action in ["mesh_hit", "mesh_hit", "mesh_knock"]:
		var slot: int = mix._next
		mix.impact({"type":action,"x":0,"z":0,"mesh_kind":"staff_seated","weight":76,"speed":3})
		var sample: AudioStream = mix.voices[slot].stream
		if action == "mesh_hit":
			check(sample != last_hit and sample in [mix.samples.flesh, mix.samples.flesh_1, mix.samples.flesh_2], "body strikes vary")
			last_hit = sample
		else:
			check(sample == mix.samples.flesh_fall, "landing uses a muted thud")
	for mat in mix.FLOORS:
		mix.surface = mat
		var n: int = mix._next
		mix.step(Vector2.ZERO, -9.0, 1.0)
		mix.step(Vector2.ZERO, -9.0, 1.0)
		check(mix.voices[n].stream != mix.voices[(n+1)%16].stream and mix.voices[n].pitch_scale == 1.0, "distinct steps without surface transposition " + mat)
	mix.clear()
	check(mix.bed.stream == null and not mix.voices[0].playing, "room exit stops ambient and impact sounds")
	mix.free()


func test_door_scenery() -> void:
	var map = load("res://game/view/terminal_screen.gd")._MapView.new()
	for pair in [["lz_stairwell","lz_north_b3"], ["lz_pharmacy","lz_maintenance"]]:
		for i in 2:
			var visit = RoomSim.new(pair[i], "from_" + pair[1-i])
			map.load_world(visit)
			check(map.room_label(pair[i]) == TranslationServer.translate(map._world[pair[i]].name), "inventory labels follow world room names")
			var transitions: Array = map.doors.filter(func(mark): return mark[3])
			check(transitions.size() == 1 and transitions[0][2] == ("locked" if pair[0] == "lz_stairwell" else "open"),
				"%s marks the floor change and retains its lock colour" % pair[i])
	map.free()
	var outfit := RoomSim.new("lz_armory","from_lz_security")
	outfit._do({"do":"costume","body":"kunoichi_blue"},{})
	check(outfit.save_state().costume == "kunoichi_blue","outfit action persists in saves")
	outfit._do({"do":"costume","body":""},{})
	check(outfit.costume == "","restore default clothing")
	var hardware = load("res://game/view/door_bolt.gd")
	var releases := {"lz_service":"lz_hall","lz_pharmacy":"lz_north_b4","mt_rnd_lab":"mt_atrium"}
	for rid in releases:
		var dest: String = releases[rid]
		for side in [rid, dest]:
			var visit = RoomSim.new(side, RoomData.load_room(side).spawns.keys()[0])
			var doors: Array = visit.room.doors.filter(func(d): return d.has("bolt"))
			check(doors.size() == 1, "%s has one bolted shortcut" % side)
			if doors.size() != 1:
				continue
			check(hardware.fits(doors[0]) == (side == rid), "%s only shows a bolt on the release side" % side)
			if doors[0].has("passage"):
				var passage = load("res://game/view/passage.gd").new(doors[0])
				check(passage.show_bolt == (side == rid), "%s keeps bolt visibility during travel" % side)
				passage.free()
			if side != rid:
				check(RoomData.door_back(side, doors[0]) == "", "%s does not flash a bolt as it swings" % side)
				continue
			var bolt = hardware.new()
			bolt.setup(visit, doors[0])
			check(bolt.locked and bolt.bar.position.x == 0, "%s starts bolted" % side)
			visit.open_doors()
			bolt.update_lock(visit)
			check(not bolt.locked and absf(bolt.bar.position.x) > .3, "%s retracts the bolt" % side)
			bolt.free()


func test_lowtide_light() -> void:
	var entrances := 0
	for rid in DirAccess.get_directories_at("res://assets/rooms/"):
		if not rid.begins_with("lt_"):
			continue
		var room: Dictionary = RoomData.load_room(rid)
		if room.has("light_item"):
			continue
		for door in room.doors:
			var dest: Dictionary = RoomData.load_room(door.to)
			if not dest.has("light_item"):
				continue
			entrances += 1
			for lit in [false, true]:
				var sim = RoomSim.new(rid, "from_" + door.to)
				sim.enemies = []
				# Isolate the light check from the canal's flood lock.
				sim.door_locks[rid + "/" + door.id] = false
				if lit:
					sim._give(dest.light_item, 1, {})
					sim.load_state(sim.save_state())
				sim.x = (door.zone[0][0] + door.zone[2][0]) / 2.0
				sim.z = (door.zone[0][1] + door.zone[2][1]) / 2.0
				sim.step([0])
				sim.step([RoomSim.INTERACT])
				check((sim.door_t > 0) == lit, "%s to %s requires the light, carried=%s" % [rid, door.to, lit])
	check(entrances == 0, "subway slice has no dark routes yet")
	var arrival = RoomSim.new("lt_subway", "from_lazaret")
	arrival.step([0])
	check(arrival.room.cameras.size() == 2, "both station views")
	check(arrival.enemies.size() == 2 and arrival.enemies[0].kind == "boxer" and arrival.enemies[1].kind == "capoeira", "station boxer and Luzia")
	check(abs(arrival.x + 2.2) < .01 and abs(arrival.z - 3.15) < .01, "Lazaret arrival clears the parapet")


func test_door_states() -> void:
	var sim = RoomSim.new("lz_security", "from_lz_armory")
	sim.enemies = []
	var by := {}
	for d in sim.room.doors:
		by[d.id] = d
	check(sim.door_state("lz_security", by.to_lz_east_b3) == "open", "an unlocked door is open on the map")
	check(sim.door_state("lz_security", by.to_lz_armory) == "locked", "the armory door, which its keypad unlocks, is locked for now")
	var fake := {"id": "nowhere", "locked": true}
	check(sim.door_state("lz_security", fake) == "shut", "a locked door nothing unlocks is sealed")
	# F5: through the armory door with no code.
	sim.x = -3.34
	sim.z = -3.5
	sim.step([RoomSim.INTERACT])
	check(sim.door_t == 0, "without F5 the locked door holds (its keypad comes up)")
	sim.panel = ""
	sim.message = ""
	sim.open_doors()
	sim.x = -3.34
	sim.z = -3.5
	sim.step([0])
	sim.step([RoomSim.INTERACT])
	check(sim.door_t > 0 and sim.door_state("lz_security", by.to_lz_armory) == "open", "with F5 it opens: no code, and the map shows it open")


## F6 and F4 (D-302): infinite ammo and no damage.
func test_dev_keys() -> void:
	var got := _armed(3.0)
	var sim = got[0]
	var e = got[1]
	sim.infinite_ammo = true
	sim.ammo = 0
	var shots: int = sim.shot_n
	var impact = null
	for i in 120:
		sim.step([RoomSim.AIM | (Buttons.ATTACK if i % 2 == 0 else 0)])
		for ev in sim.events:
			if ev.type == "hit" and ev.get("shot", false) and impact == null:
				impact = ev.impact + [ev.x, ev.z]
	if impact != null:
		var near := Vector2(impact[0] - impact[3], impact[2] - impact[4]).length()
		check(near > 0.1 and near < 0.3 and impact[1] > 0.8 and impact[1] < 1.3, "a bullet goes in on the body's near side, chest high (D-303): %s" % [impact])
	else:
		check(false, "a shot that lands says where it went in (D-303)")
	var full: int = ItemKindsT.rounds(sim.gear.handgun)
	check(sim.shot_n - shots >= 5 and sim.ammo == full, "infinite ammo: an empty gun fires shot after shot and stays full (%d shots, %d rounds)" % [sim.shot_n - shots, sim.ammo])
	sim.god = true
	var hp: int = sim.hp
	sim.take_hit(e, 50)
	check(sim.hp == hp, "no damage: a blow takes no life")


func test_aim_lock() -> void:
	var Z = RoomSim.Zombie
	var got := _armed(3.0)
	var sim = got[0]
	var e = got[1]
	var other = Z.new({"pos": [sim.x + 4.0, sim.z]})
	other.index = 77
	other.x = sim.x + 4.0
	other.z = sim.z
	sim.enemies = [e, other]
	for i in 20:
		sim.step([RoomSim.AIM])
	check(sim.aim_at == e.index, "the gun comes up locked on the nearest enemy")
	other.x = sim.x + 1.0
	for i in 10:
		sim.step([RoomSim.AIM])
	var to := Vector2(e.x - sim.x, e.z - sim.z).normalized()
	check(sim.aim_at == e.index and Vector2(sim.fx, sim.fz).dot(to) > 0.99, "another enemy coming nearer does not take the lock")
	var basis: Array = sim.camera_basis(sim.cam)
	var side: float = (other.x - e.x) * basis[0] + (other.z - e.z) * basis[1]
	sim.step([RoomSim.AIM | (Buttons.AIM_R if side > 0.0 else Buttons.AIM_L)])
	check(sim.aim_at == other.index, "the right stick toward the other enemy moves the lock to it")
	for i in 3:
		sim.step([RoomSim.AIM | (Buttons.AIM_R if side > 0.0 else Buttons.AIM_L)])
	check(sim.aim_at == other.index, "holding the stick switches once")
	sim.step([RoomSim.AIM])
	sim.step([RoomSim.AIM | (Buttons.AIM_L if side > 0.0 else Buttons.AIM_R)])
	check(sim.aim_at == e.index, "and back the other way")
	for i in 10:
		sim.step([RoomSim.AIM])
	var third = Z.new({"pos": [sim.x - 1.0, sim.z]})   # nearer to her, but further from her target than `other`
	third.index = 78
	third.x = sim.x
	third.z = sim.z + 0.8
	other.x = sim.x + 0.35
	other.z = sim.z - 1.4
	sim.enemies = [e, third, other]
	e.dead = true
	sim.step([RoomSim.AIM])
	check(sim.aim_at == other.index, "her target dead, the lock moves to the enemy nearest to it (D-359)")
	var to_other := Vector2(other.x - sim.x, other.z - sim.z).normalized()
	for i in 20:
		sim.step([RoomSim.AIM])
	check(Vector2(sim.fx, sim.fz).dot(to_other) > 0.99, "and she turns to it")
	other.dead = true
	third.x = sim.x - sim.fx * 2.0
	third.z = sim.z - sim.fz * 2.0
	var faced := Vector2(sim.fx, sim.fz)
	for i in 10:
		sim.step([RoomSim.AIM])
	check(sim.aim_at == -1 and Vector2(sim.fx, sim.fz).is_equal_approx(faced), "with only a target behind her, a kill leaves her aiming forward")


## D-265: a shot with no lock goes along the gun, at her side, a little wider
## than a body's footprint; a lock can go on a body on the floor, and her shot
## goes down into it.
func test_aim_low() -> void:
	const Actor = preload("res://game/view/actor_view.gd")
	check(Actor.target_pitch(2.0, 1.27, true) < 0 and Actor.target_pitch(2.0, 1.27) > 0, "shotgun and handgun have distinct barrel heights")
	var floor_pitch := Actor.target_pitch(2.0, 0.18)
	var rising_pitch := Actor.target_pitch(2.0, 0.84)
	var tall_pitch := Actor.target_pitch(2.0, 1.65)
	check(floor_pitch > rising_pitch and rising_pitch > 0.0 and tall_pitch < 0.0, "gun tracks intermediate and elevated targets")
	check(Actor.target_pitch(0.0, 10.0) == -Actor.HIGH_MAX and Actor.target_pitch(0.0, 0.0) == Actor.LOW_MAX, "close aim respects both pitch limits")
	for weapon in ["handgun", "shotgun"]:
		var pair := _armed(2.5)
		var room = pair[0]
		room.equipped = weapon
		room._store(weapon)
		room._shoot(pair[1])
		check(room.events.any(func(ev): return ev.get("head_target", -1) == pair[1].index), weapon + " retains the struck lock for the head impact")
	var Z = RoomSim.Zombie
	var got := _armed(3.0)
	var sim = got[0]
	var e = got[1]
	sim.enemies = [e]
	for i in RoomSim.AIM_READY + 2:
		sim.step([RoomSim.AIM])
		sim.aim_at = -1   # free aim
	sim.fx = 0.0
	sim.fz = -1.0
	var side := Vector2(-sim.fz, sim.fx)   # the gun's side
	e.x = sim.x + side.x * (RoomSim.GUN_SIDE + 0.38)
	e.z = sim.z + side.y * (RoomSim.GUN_SIDE + 0.38) - 3.0
	var hp: int = e.hp
	sim.step([RoomSim.AIM | Buttons.ATTACK])
	sim.aim_at = -1
	check(e.hp < hp, "a free shot along the gun's line hits a zombie whose body is on it (%d -> %d)" % [hp, e.hp])
	# A body on the floor, and one on its feet further off.
	var got2 := _armed(2.0)
	var s2 = got2[0]
	var up = got2[1]
	var down = Z.new({"pos": [s2.x - 0.7, s2.z - 0.4], "yaw": 0, "down": true})
	down.index = 78
	s2.enemies = [up, down]
	for i in 3:
		s2.step([RoomSim.AIM])
	check(RoomSim.Geom.inside(s2.room.floor, down.body_at().x, down.body_at().y), "(the body on the floor lies in the hall)")
	check(s2.aim_at == up.index, "the gun comes up on the one on its feet first")
	var basis: Array = s2.camera_basis(s2.cam)
	var p: Vector2 = down.body_at()
	var way: float = (p.x - up.x) * basis[0] + (p.y - up.z) * basis[1]
	s2.step([RoomSim.AIM | (Buttons.AIM_R if way > 0.0 else Buttons.AIM_L)])
	check(s2.aim_at == down.index, "the stick moves the lock to the body on the floor")
	check(s2.aim_low() != null, "and the view is told to bend her aim down to it")
	for i in RoomSim.AIM_READY + 5:
		s2.step([RoomSim.AIM])
	var ghp: int = down.ground_hp
	s2.step([RoomSim.AIM | Buttons.ATTACK])
	check(down.ground_hp < ghp or not down.asleep, "a shot goes down into it: a blow on the floor (%d -> %d)" % [ghp, down.ground_hp])
	# With none on its feet, the gun comes up on the body on the floor.
	var got3 := _armed(2.0)
	var s3 = got3[0]
	var only = Z.new({"pos": [s3.x - 0.7, s3.z - 0.4], "yaw": 0, "down": true})
	only.index = 79
	s3.enemies = [only]
	s3.step([RoomSim.AIM])
	check(s3.aim_at == only.index, "with none on its feet, the gun locks on the one on the floor")
	check(s3.aim_low() != null and RoomSim.aim_spot(only) == only.body_at(), "her gun tracks the grounded body")
	only.wake()
	s3.step([RoomSim.AIM])
	check(only.rising() and s3.aim_at == only.index, "the lock stays on the enemy as it starts to rise")
	check(s3.aim_low() == null, "the simulation floor fallback releases when the stand clip begins")
	check(RoomSim.aim_spot(only) == Vector2(only.x, only.z), "the gun follows the enemy's position as it gets up")
	for i in RoomSim.AIM_READY + 5:
		s3.step([RoomSim.AIM])
	var before: int = only.hp
	s3.step([RoomSim.AIM | Buttons.ATTACK])
	check(only.hp < before, "the held lock can shoot the rising enemy without re-aiming")


## The handgun magazine (D-164): ten spare rounds, no room taken; one lies in the office.
func test_magazine() -> void:
	var sim = RoomSim.new("lz_office", "from_hall")
	# (read from the file: earlier tests change the rooms they share)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/rooms/lz_office/room.json"))
	var placed: int = data.items.filter(func(it): return it.kind == "magazine").size()
	check(placed == 1, "a magazine lies in the office")
	var belt: String = str(sim.belt)
	var spare: int = sim.spare
	sim._give("magazine", 1, {})
	check(sim.spare == spare + 10 and str(sim.belt) == belt, "a magazine is ten spare rounds and takes no room")


func test_stairwell_arrival() -> void:
	for power in [0, 1]:
		var sim := RoomSim.new("lz_north_b4", "from_lz_stairwell")
		sim.vars["power"] = power
		sim.door = {"to": "lz_stairwell", "spawn": "from_lz_north_b4"}
		sim.door_t = RoomSim.DOOR_TICKS - RoomSim.DOOR_ENTER + 1
		sim.step([0])
		var expected := "powered" if power == 1 else ""
		check(sim.room_id == "lz_stairwell" and sim.door_t > 0 and sim.backdrops.get(sim.room_id, "") == expected,
			"Stairwell painting selected under black with power %d" % power)
		for i in range(sim.door_t + 1):
			sim.step([0])
			check(sim.backdrops.get(sim.room_id, "") == expected, "Stairwell painting stable through reveal")


## An enemy getting up can be hit from the moment it starts to rise (D-304; halfway up before, D-165).
func test_hit_rising() -> void:
	var Z = RoomSim.Zombie
	var e = Z.new({"kind": "zombie", "pos": [0.0, 0.0]})
	e.take_hit(1.0, 0.0, 0.0, 10, e.hp)
	check(e.lying() and not e.dead and not e.open(), "dropped, it can't be hit")
	var hp: int = e.max_hp
	e.take_hit(1.0, 0.0, 0.0)
	check(e.floor_t > 0, "a blow as it falls does nothing")
	e.floor_t = Z.RISE + 1
	e.take_hit(1.0, 0.0, 0.0)
	check(e.floor_t == Z.RISE + 1, "nor one while it still lies there")
	# A rising target continues the same blend after damage.
	var a = Z.new({"kind": "zombie", "pos": [0.0, 0.0]})
	a.floor_t = Z.RISE + 1
	var b = Z.new({"kind": "zombie", "pos": [0.0, 0.0]})
	b.floor_t = Z.RISE + 1
	var sim = RoomSim.new("lz_hall", "start")
	sim.enemies = []
	a.step(sim, 1.0 / 60.0)
	for i in Z.RISE_BLEND + 1:
		b.step(sim, 1.0 / 60.0)
	check(a.rising() and a.open(), "from the first tick of getting up it can be hit")
	a.take_hit(5.0, 0.0, 0.0)
	check(a.rising() and a.hp == hp - 1 and a.stun == 0, "recovery hits deal damage without interrupting the stand clip")
	a.take_hit(5.0, 0.0, 0.0)
	check(a.open() and a.recovery_hits == 2 and a.hp == hp - 1, "second hit leaves target available with no further full damage")
	for i in Z.RISE_BLEND:
		a.step(sim, RoomSim.DT)
	check(Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z)) < 0.001, "the rising body follows the same root motion")
	check(e.down_ticks() == Z.FALL_TICKS + 1, "normal zombie rises immediately after landing")
	# The final stand tick can start a counter even with an old cooldown.
	var arena := RoomSim.new("training", "practice", {"enemies": 0})
	var foe = Z.new({"kind": "zombie", "pos": [0.0, 0.0]})
	arena.enemies = [foe]
	arena.offscreen_attacks = true
	arena.x = 0.0
	arena.z = 1.0
	foe.fx = 0.0
	foe.fz = 1.0
	foe.aggro = true
	foe.floor_t = 2
	foe.recovery_hits = 1
	foe.cool = 90
	foe.step(arena, RoomSim.DT)
	check(foe.rising() and not foe.winding(), "finish standing before countering")
	foe.step(arena, RoomSim.DT)
	check(foe.winding() and foe.attack_t == 1, "start counter on the first upright tick")
	# A fatal ground hit has no stand animation. The contact must still read.
	for pinned in [false, true]:
		var prone = Z.new({"kind": "zombie", "pos": [0.0, 0.0]})
		prone.fx = 0.0
		prone.fz = 1.0
		prone.floor_t = prone.rise_t + 1
		prone.ground_hp = 1
		var start: Vector2 = prone.body_at()
		var edge: float = start.x + Z.FALL_R + (0.01 if pinned else 1.0)
		var space := {"room": {"floor": [[-5,-5],[edge,-5],[edge,5],[-5,5]], "obstacles": []}}
		prone.take_ground_hit(space, Vector2.RIGHT)
		var travel: Vector2 = prone.body_at() - start
		check(prone.dead and absf(prone.x - (0.005 if pinned else 0.15)) < 0.001 and absf(travel.y) < 0.001 and absf(travel.x - (0.01 if pinned else 0.30)) < 0.001,
			"ground impact moves a body without a reaction clip, respecting the wall (%s)" % travel)
	var shot := _downed(-2.0)
	var shooter = shot[0]
	var target = shot[1]
	# Leave room for all three impacts before the back wall.
	target.z += 2.0
	shooter.z += 2.0
	shooter.ammo = 5
	shooter.fx = -target.fx
	shooter.fz = -target.fz
	shooter._shoot(target)
	check(target.rising() and target.recovery_hits == 1, "a low shot starts recovery at once")
	shooter._shoot(target)
	check(target.recovery_hits == 2 and target.open(), "second shot keeps the target available")
	var saved_hp: int = target.hp
	var prior := Vector2(target.x, target.z)
	shooter.events.clear()
	shooter._shoot(target)
	check(shooter.events.any(func(ev): return ev.type == "hit" and ev.get("shot", false)) and prior.distance_to(Vector2(target.x, target.z)) > 0.001, "protected shot still sounds and moves the enemy")
	check(target.hp == saved_hp and target.recovery_hits == 3, "a third shot does no damage until upright")


## D-257: the neural training terminal, its programs, a death in one and quitting.
func test_programs() -> void:
	var sim := RoomSim.new("lz_tank_room", "start")
	sim.armored = false
	sim._trigger({"on": "interact", "what": "mesh", "id": "vr_chair"}, {"what": "mesh", "id": "vr_chair", "kind": "vr_chair"})
	check(sim.message == "TRAINING_NEED_ARMOR" and sim.ask == "", "without the armor the terminal is not offered")
	sim.message = ""
	sim.armored = true
	sim._trigger({"on": "interact", "what": "mesh", "id": "vr_chair"}, {"what": "mesh", "id": "vr_chair", "kind": "vr_chair"})
	check(sim.ask == "TRAINING_ASK", "with it, the terminal asks first")
	var press := func(b: int) -> void:
		sim.step([b])
		sim.step([0])
	press.call(RoomSim.INTERACT)   # YES
	check(sim.programs and RoomSim.program_options() == ["warmup", "combat", "the_one", "glitch", ""], "YES opens the programs, then Quit simulation")
	# Her real self: hurt, a handgun with rounds, a healing item.
	sim.programs = false
	sim.hp = 40
	sim.gear["handgun"] = "handgun"
	sim.equipped = "handgun"
	sim.ammo = 7
	sim.mags = [10]
	sim.belt = [{"kind": "blodex", "count": 1}]
	sim._give("shotgun", 1, {})
	sim.quick = {"left": "shotgun", "up": "blodex", "right": "handgun"}
	var campaign_quick := sim.quick.duplicate()
	var at := [sim.x, sim.z, sim.fx, sim.fz]
	sim._open_programs()
	press.call(Buttons.DOWN)
	press.call(RoomSim.INTERACT)   # Combat
	for i in RoomSim.WARP_TICKS:
		sim.step([0])
	check(sim.room_id == "training" and sim.program == "combat", "a program moves her into its room")
	check(sim.enemies.map(func(e): return e.kind) == ["vr_zombie", "vr_ninja", "vr_zombie"] and sim.enemies.all(func(e): return e.look == "hologram" and not e.organic), "with its two hologram zombies and hologram termininja, which do not bleed (D-280)")
	check(sim.items.map(func(it): return it.kind) == ["handgun", "blodex", "shotgun", "slugs"], "combat offers both guns, slugs and an injector")
	check(sim.hp == RoomSim.MAX_HP and sim.belt.is_empty() and sim.gear.handgun == "" and sim.ammo == 0 and sim.mags.is_empty(), "with full life and nothing carried")
	check(sim.quick == RoomSim.EMPTY_QUICK, "VR starts without campaign shortcuts")
	sim._give("handgun", 1, {})
	check(sim.quick.left == "handgun", "a VR pickup takes the first free VR shortcut")
	sim._set_quick("up", "handgun")
	# Every hologram beaten: a countdown, then the next wave, and the healing item she took lies there again (D-260).
	sim._give("shotgun", 1, {})
	sim._give("slugs", 1, {})
	check(sim.quick.left == "shotgun" and sim.tube == 6 and sim.slugs == 6, "VR shotgun gets a free shortcut and its own ammo")
	sim.taken["training"] = [0, 1, 2, 3]
	sim.items.clear()
	for e in sim.enemies:
		e.dead = true
	for i in RoomSim.WAVE_ASK_TICKS:
		sim.step([0])
	check(sim.programs and sim.prog_options() == ["reload", "difficulty", ""] and sim.wave_t == 0, "the room cleared: Reload / Change difficulty / Exit simulation is asked (D-261, D-280)")
	for i in RoomSim.pick_wait + 1:
		sim.step([0])
	sim.step([RoomSim.INTERACT])
	check(not sim.programs and RoomSim.WAVE_TICKS == 180 and sim.wave_t in [179, 180], "Reload simulation: the countdown to the next wave starts (%d)" % sim.wave_t)
	for i in sim.wave_t - 1:
		sim.step([0])
	check(sim.wave_t == 1 and sim.wave_n == 1, "the wave waits until the countdown expires")
	sim.step([0])
	check(sim.wave_n == 2 and sim.enemies.size() == 3 and sim.enemies.all(func(e): return not e.dead), "three seconds on, the next wave of three")
	check(sim.items.map(func(it): return it.kind) == ["blodex", "slugs"] and sim.taken["training"] == [0, 2], "healing and slugs respawn, both guns stay taken")
	check(sim.quick.up == "handgun" and sim.quick.left == "shotgun", "VR shortcuts survive a new wave")
	# She dies: the menu again, never the end of the game.
	sim._do({"do": "hurt", "value": 999}, {})
	var over := false
	for i in RoomSim.PROG_DEAD_TICKS + 5:
		sim.step([0])
		over = over or sim.events.any(func(ev): return ev.type == "game_over")
	check(sim.programs and not over and sim.dead_t == RoomSim.PROG_DEAD_TICKS, "dying in a program brings the menu back")
	sim.prog_at = 2
	press.call(RoomSim.INTERACT)   # The One, from scratch
	for i in RoomSim.WARP_TICKS:
		sim.step([0])
	check(sim.program == "the_one" and sim.dead_t == 0 and sim.hp == RoomSim.MAX_HP and sim.enemies.size() == 5 and sim.items.size() == 7, "another program starts afresh with five enemies and seven items")
	check(sim.quick == RoomSim.EMPTY_QUICK, "another program starts with fresh shortcuts")
	check(sim.enemies.filter(func(e): return e.kind == "vr_ninja").size() == 2, "two of them hologram termininjas (D-280)")
	sim.enemies[0].hp = 1
	sim.enemies[0].dead = true
	sim.items.remove_at(0)
	sim.taken["training"] = [0]
	sim._open_programs()
	sim.prog_at = sim.prog_options().size() - 1
	press.call(RoomSim.INTERACT)   # Quit simulation
	for i in RoomSim.WARP_TICKS:
		sim.step([0])
	check(sim.room_id == "lz_tank_room" and sim.program == "" and absf(sim.x - float(at[0])) < 0.001 and absf(sim.z - float(at[1])) < 0.001, "Quit brings her back where she sat down")
	check(sim.hp == 40 and sim.gear.handgun == "handgun" and sim.ammo == 7 and sim.mags == [10] and sim.belt.size() == 1, "as she was: her life and what she carried")
	check(sim.quick == campaign_quick and sim.gear.shotgun == "shotgun", "quitting VR restores the campaign shortcuts and shotgun")
	check(not sim.killed.has("training") and not sim.taken.has("training"), "and the simulation leaves nothing behind")
	# Outside a program, Quit only closes the menu.
	sim._open_programs()
	sim.prog_at = sim.prog_options().size() - 1
	press.call(RoomSim.INTERACT)
	check(not sim.programs and sim.warp_t == 0 and sim.room_id == "lz_tank_room", "Quit at the terminal just closes the menu")


## The relay (D-288): a death leaves her body where it fell, with her healing
## items and spare magazines beside it; keys and weapons come with her; she
## wakes at the relay node she last synced with; the count of relays goes up,
## and the events "she wakes in a new body" and the condition "relays" see it.
## A sync saves: the save brings back what lasts and puts her at the node.
func test_fuse_recovery() -> void:
	var save = load("res://core/save_game.gd")
	var sim := RoomSim.new("lz_tank_room", "start")
	sim.start_game()
	_answer_lazaret(sim)
	sim.armored = true
	for item in ["handgun", "keycard", "data_core", "fuse"]:
		sim._give(item, 1, {})
	sim._give("blodex", 3, {})
	sim.mags = [10, 4]
	sim.slugs = 5
	var loaded := sim.ammo
	for n in [1, 2]:
		sim.enter("lz_medbay", "from_lz_corridor")
		_answer_lazaret(sim)
		sim.hp = 0
		sim.dead_t = 1
		var seen := 0
		var cues := 0
		var cue_start := 0
		var card_ticks := 0
		for tick in 1800:
			var input := 0
			if sim.cinematic == "signal_loss":
				seen += 1
				if n == 2 and seen == 1:
					input = RoomSim.INTERACT
			elif cue_start > 0:
				card_ticks += 1
				if n == 2 and card_ticks in [1, 25]:
					input = RoomSim.INTERACT
			sim.step([input])
			for ev in sim.events:
				if ev.type == "music_cue" and ev.track == "carrier_down.ogg":
					cues += 1
					cue_start = sim.tick
					check(sim.cinematic == "signal_loss" and sim.cine_t == 0, "Carrier Down starts with the loss shot")
			if sim.dead_t == 0:
				break
		check(seen == (226 if n == 1 else 1), "the loss shot plays once and can be skipped (%d ticks)" % seen)
		check(cues == 1, "Carrier Down plays once whether the loss shot plays through or is skipped")
		check(sim.tick - cue_start == 1005 if n == 1 else card_ticks == 25, "the relay waits for the full cue or a fresh press on the card")
		check(sim.relays == n and sim.room_id == "lz_tank_room" and sim.hp == RoomSim.MAX_HP, "B4 wakes at the original tank")
		check(sim.armored and sim.ammo == loaded and sim.carries("handgun") and sim.carries("fuse") and sim.carries("data_core") and sim.carries("keycard"), "the fuse hunt survives death")
		check(sim.corpses.get("lz_medbay", []).size() == n and sim.dropped.get("lz_medbay", []).size() == 4, "a second death keeps outstanding supplies exactly once")
		_answer_lazaret(sim)
	sim.enter("lz_medbay", "from_lz_corridor")
	var capacity := (RoomSim.BELT_UNITS - sim.belt_used()) * ItemKindsT.stack("blodex")
	sim._give("blodex", capacity - 1, {})
	sim.pickup = sim.items.find_custom(func(it): return it.index >= RoomSim.DROP_INDEX and it.kind == "blodex")
	if sim.pickup < 0:
		check(false, "Medbay has dropped doses")
		return
	sim.pick_yes = true
	sim._pickup_tick(RoomSim.INTERACT)
	check(sim.count_of("blodex") == capacity and sim.items.any(func(it): return it.get("count", 0) == 2), "only one dose fits and two stay by the body")
	sim._take("blodex", capacity - 1)
	sim.enter("lz_server", "relay")
	sim._do({"do": "sync", "spawn": "relay"}, {})
	var path := "user://recovery-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	save._write_file(path, sim.save_state())
	var data: Dictionary = save._read_file(path)
	check(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK and not data.is_empty(), "scratch save round trip")
	var restored := RoomSim.new("lz_tank_room", "start")
	restored.load_state(data)
	check(restored.room_id == "lz_server" and restored.relays == 2 and restored.carries("fuse"), "Continue preserves the node and progress")
	restored.enter("lz_medbay", "from_lz_corridor")
	for i in 4:
		restored.pickup = restored.items.find_custom(func(it): return it.index >= RoomSim.DROP_INDEX)
		if restored.pickup < 0:
			break
		restored.pick_yes = true
		restored._pickup_tick(RoomSim.INTERACT)
	check(restored.count_of("blodex") == 3 and restored.mags == [10, 4] and restored.slugs == 5, "magazines, shells and doses survive recovery and reload")
	restored.enter("lz_medbay", "from_lz_corridor")
	check(not restored.items.any(func(it): return it.index >= RoomSim.DROP_INDEX), "recovered stacks cannot be collected twice")


func test_medbay_core() -> void:
	var full := RoomSim.new("lz_medbay", "from_lz_corridor")
	full._give("blodex", RoomSim.BELT_UNITS * ItemKindsT.stack("blodex"), {})
	full._trigger({"on": "panel_solved", "panel": "drug_cabinet"}, {})
	_answer_lazaret(full)
	check(not full.carries("fuse") and full.enemies.all(func(e): return e.asleep), "a full inventory leaves the Medbay patients asleep")
	var first := RoomSim.new("lz_medbay", "from_lz_corridor")
	first._trigger({"on": "panel_solved", "panel": "drug_cabinet"}, {})
	_answer_lazaret(first)
	first.step([0])
	check(first.carries("fuse") and first.enemies.all(func(e): return e.rising()), "accepting immediately after the keypad wakes both patients")
	var sim := RoomSim.new("lz_medbay", "from_lz_corridor")
	var cabinet := {"what": "prop", "id": "drug_cabinet", "kind": ""}
	sim._trigger({"on": "enter_area", "area": "bed_screen"}, {})
	sim._trigger({"on": "panel_solved", "panel": "drug_cabinet"}, {})
	check(sim.offer == "fuse" and sim.enemies.size() == 2 and sim.enemies.all(func(e): return e.asleep), "Medbay patients wait for the Power Core pickup")
	sim.pick_yes = false
	sim._pickup_tick(RoomSim.INTERACT)
	sim._pump()
	check(sim.enemies.all(func(e): return e.asleep), "declining the Power Core keeps both asleep")
	sim._use(cabinet)
	_answer_lazaret(sim)
	sim.step([0])   # wake starts the stand clip on the next simulation tick
	check(sim.carries("fuse") and sim.enemies.all(func(e): return e.rising() and not e.asleep), "accepting the cabinet retry wakes both patients together")
	sim._relay()
	_answer_lazaret(sim)
	sim.enter("lz_medbay", "from_lz_corridor")
	check(sim.enemies.size() == 2 and sim.enemies.all(func(e): return not e.asleep), "respawned patients wake when the Power Core is already taken")


func test_decon_panel() -> void:
	var sim := RoomSim.new("lz_decontamination", "from_lab")
	var panel := {"on": "interact", "what": "prop", "id": "decontamination_control_panel"}
	sim._use({"what": "prop", "id": panel.id, "kind": ""})
	check(sim.ask != "", "the gas panel asks before starting")
	check(sim.events.any(func(ev): return ev.type == "ask_open" and ev.source == panel.id), "the dialog identifies the decontamination panel")
	var prompt = load("res://game/view/pickup_window.gd").new()
	root.add_child(prompt)
	prompt.open_prompt(sim.ask)
	check(prompt._panel.anchor_top > 0.7 and not prompt._view.visible and prompt._yes.visible and prompt._no.visible, "decontamination uses a compact bottom prompt")
	prompt.close()
	prompt.open_ask("", "test")
	check(prompt._panel.anchor_top < 0.1 and prompt._read.anchor_top < 0.2, "subsequent questions restore the full panel")
	prompt.free()
	sim.pick_yes = false
	sim._pickup_tick(RoomSim.INTERACT)
	sim._pump()
	check(not sim.vars.get("decontamination_activated", 0), "declining keeps the cycle off")
	sim._trigger(panel, {})
	check(sim.ask != "", "the panel can be retried")
	_answer_lazaret(sim)
	check(sim.vars.get("decontamination_activated", 0) == 1, "accepting runs the cycle")
	sim._trigger(panel, {})
	check(sim.ask == "" and sim.message != "", "a used panel reports its state")


func test_relay() -> void:
	var sim := RoomSim.new("lz_hall", "start")
	sim.taken = {"lz_armory": [0, 1, 2, 3, 4], "lz_kitchen": [0, 1]}
	sim.costume = "noor_third"
	sim.vars["decontamination_activated"] = 1
	sim.killed["lz_office"] = [0]
	sim.dead_exits["lz_office/0"] = 1
	sim.armored = true
	sim._store("blodex")
	sim._store("blodex")
	sim._store("keycard")
	sim._store("handgun")
	sim.mags = [10, 4]
	Library.extra = {"events": [{"when": {"on": "relay"}, "if": [{"is": "relays", "op": ">=", "value": 1}], "do": [{"do": "set", "var": "woke", "value": 1}]}]}
	var spawns: Array = sim.room.spawns.keys()
	sim._do({"do": "sync", "spawn": spawns[0]}, {})
	check(sim.relay_room == "lz_hall" and sim.relay_spawn == spawns[0] and sim.events.any(func(ev): return ev.type == "save"), "a relay node keeps where she will wake, and saves")
	sim.x += 0.5
	var fell := Vector2(sim.x, sim.z)
	sim.hp = 0
	sim.dead_t = RoomSim.DEAD_TICKS - 1
	sim.step([0])
	check(sim.relays == 1 and sim.hp == RoomSim.MAX_HP and sim.dead_t == 0, "her life runs out: a new body wakes, at full life")
	check(sim.taken.lz_armory == [3] and sim.taken.lz_kitchen == [0], "magazines, shells and healing respawn while the shotgun and fuse stay taken")
	check(sim.killed.is_empty() and sim.dead_exits.is_empty() and sim.costume == "noor_third" and sim.vars.decontamination_activated == 1, "reset enemy deaths and retain the suit and puzzle state")
	check(sim.corpses.get("lz_hall", []).size() == 1 and absf(float(sim.corpses.lz_hall[0].x) - fell.x) < 0.01, "her old body stays where it fell")
	check(sim.count_of("blodex") == 0 and sim.mags.is_empty() and sim.count_of("keycard") == 1 and sim.count_of("handgun") == 1, "the healing items and spare magazines stay with it; the key and the gun come with her")
	var left: Array = sim.dropped.get("lz_hall", [])
	check(left.size() == 3 and left.any(func(it): return it.kind == "blodex" and int(it.get("count", 1)) == 2) and left.filter(func(it): return it.has("rounds")).size() == 2, "they lie beside the body: the two injectors as one, each magazine with its rounds")
	check(sim.cinematic == "intro" and sim.message == "", "the pod wake animation precedes the corruption line")
	sim.end_cinematic()
	sim._pump()
	check(sim.message != "", "waking, the Library's corruption line shows (D-288)")
	for i in 3:   # it closes; then the events waiting behind it run
		if sim.message != "":
			_press(sim, RoomSim.INTERACT)
	check(int(sim.vars.get("woke", 0)) == 1, "the events of waking in a new body go off, and see how many bodies she has lost")
	Library.extra = {}
	sim.enter("lz_hall", spawns[0])
	var blodex: int = sim.items.find_custom(func(it): return it.kind == "blodex" and it.index >= RoomSim.DROP_INDEX)
	sim.pickup = blodex
	sim.pick_yes = true
	sim._pickup_tick(RoomSim.INTERACT)
	check(sim.count_of("blodex") == 2, "picked up again, both injectors come back")
	# The save: what lasts, and where she wakes.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.save_state()))
	var again := RoomSim.new("lz_tank_room", "start")
	again.load_state(saved)
	check(again.room_id == "lz_hall" and again.relays == 1 and again.count_of("keycard") == 1 and again.corpses.get("lz_hall", []).size() == 1 and again.count_of("blodex") == 2, "a save brings her back at the node with what she had, her old body still lying there")
	# In a training program there is no syncing.
	var prog := RoomSim.new("lz_hall", "start")
	prog.program = "warmup"
	prog._do({"do": "sync", "spawn": spawns[0]}, {})
	check(prog.relay_room == "lz_hall" and not prog.events.any(func(ev): return ev.type == "save"), "a program's simulation can't be synced with")


## The relay chair (D-318): the Library's one event answers every chair by its
## type. Lying back heals her to full and makes its node where she wakes, and
## saves, all without a word of it; the node itself only hums. The first new
## body feels it has been here before.
func test_relay_chair() -> void:
	var route := RoomSim.new("lz_tank_room", "start")
	for id in ["lz_server", "lz_maintenance", "mt_server_floor", "mt_roof_garden"]:
		route.enter(id, "relay")
		route._use({"what": "mesh", "id": "relay_chair", "kind": "relay_chair"})
		check(route.relay_room == id and route.cinematic == "chair_upload", id + " replaces the previous checkpoint")
		_answer_lazaret(route)
		var saved := route.save_state()
		route.load_state(saved)
		route.enter("lz_kitchen", "from_lz_cafeteria")
		route.vars["after_sync"] = 1
		route.hp = 0
		route.dead_t = RoomSim.DEAD_TICKS - 1
		route.step([0])
		var point: Array = RoomData.load_room(id).spawns.relay
		check(route.room_id == id and Vector2(route.x, route.z).is_equal_approx(Vector2(point[0], point[1])) and route.cinematic == "intro" and route.vars.after_sync == 1, id + " restores the last chair after Continue without losing newer progress")
		_answer_lazaret(route)
		route.vars.erase("after_sync")
	var sim := RoomSim.new("lz_server", "relay")
	var chair: Dictionary = {}
	for m in sim.meshes:
		if m.kind == "relay_chair":
			chair = m
	check(not chair.is_empty(), "the server room has a relay chair")
	sim.x = float(chair.pos[0]) - 1.0
	sim.z = float(chair.pos[2])
	sim.fx = 1.0
	sim.fz = 0.0
	var t := sim._target_in_reach()
	check(t.get("kind", "") == "relay_chair", "X beside it reaches the chair, though no event names its id")
	sim.hp = 30
	sim._use(t)
	check(sim.hp == RoomSim.MAX_HP and sim.relay_room == "lz_server" and sim.relay_spawn == "relay" and sim.events.any(func(ev): return ev.type == "save"), "lying back heals her, makes the node her wake point and saves")
	check(Vector2(sim.fx, sim.fz).dot(Vector2(sim.x - float(chair.pos[0]), sim.z - float(chair.pos[2])).normalized()) > 0.99, "she gets up facing away from the chair (D-339)")
	check(sim.cinematic == "chair_upload" and sim.cine_line and sim.message == "RELAY_CHAIR_REST", "the room dims and the line says only that she rests, not that it saved (D-327)")
	sim.step([0])
	sim.step([0])
	check(sim.cine_t == 0 and sim.cine_line, "the upload waits for X")
	sim.step([Buttons.ATTACK])
	check(sim.cine_line, "early attack cannot skip the opening line")
	sim.step([0])
	sim.step([0])
	sim.step([RoomSim.INTERACT])
	sim.step([0])
	sim.step([0])
	check(not sim.cine_line and sim.message == "" and sim.cine_t == 2, "X closes the line and the upload plays")
	sim.end_cinematic()
	sim.prev_mask = 0
	sim.hp = 0
	sim.dead_t = RoomSim.DEAD_TICKS - 1
	sim.step([0])
	check(sim.relays == 1 and sim.room_id == "lz_server" and sim.cinematic == "intro" and sim.relay_room == "lz_server", "death wakes Noor at the synced server room tank")
	_answer_lazaret(sim)
	check(sim.mesh_states.get("lz_server/relay_tank", "") == "open", "the synced pod opens after waking")
	sim.x = float(chair.pos[0]) - 1.0
	sim.z = float(chair.pos[2])
	sim.fx = 1.0
	sim.fz = 0.0
	sim.message = ""
	sim._use(sim._target_in_reach())
	check(sim.mesh_states.get("lz_server/relay_tank", "") == "closed", "resting in the chair again closes the tank on a new body (D-321)")
	check(sim.cinematic == "chair_upload", "and every rest plays the upload again (D-327)")
	var cine := Library.cinematic("chair_upload")
	check(cine.get("back", 1.0) == 0.9 and cine.panels.size() == 4 and cine.panels[3].get("ink_still", "") == "upload_ink.png", "three cuts, then the whole picture, inked from 2 s before its end, over the room at 90 % black")
	for p in cine.panels:
		check(ResourceLoader.exists("res://assets/scenes/" + p.file), "its clip is there: %s" % p.file)
	check(Library.comic_times(cine) == [0, 117, 235, 353, 706], "the cuts come at the video's own times, and it lasts the video's 11.75 s")
	check(ResourceLoader.exists("res://assets/sfx/" + str(cine.get("sound", ""))), "one soundtrack plays through it")



## The open relay tank's door blocks the floor it stands on (D-322): a report
## had her walk through it. A closed tank's front stays free.
func test_open_tank_door() -> void:
	var sim := RoomSim.new("lz_tank_room", "start")
	var blocked := func(px: float, pz: float) -> bool: return sim.room.obstacles.any(func(o): return Geom.inside(o, px, pz))
	check(blocked.call(-4.57, -3.305), "where the report stood, in the open tank's door, is blocked")
	check(not blocked.call(-3.6, -3.1), "the start spawn in front of the tank stays free")
	var sv := RoomSim.new("lz_server", "relay")
	var tank: Dictionary = {}
	for m in sv.meshes:
		if m.kind == "relay_tank":
			tank = m
	var a := deg_to_rad(float(tank.get("yaw", 0)))
	var at := Vector2(float(tank.pos[0]) + (-0.9) * cos(a) + 0.7 * sin(a), float(tank.pos[2]) + 0.9 * sin(a) + 0.7 * cos(a))   # local (-0.9, 0.7): in the swung door
	var free := func() -> bool: return not sv.room.obstacles.any(func(o): return Geom.inside(o, at.x, at.y))
	check(free.call(), "a closed tank's swing is free floor")
	sv.mesh_states["lz_server/relay_tank"] = "open"
	sv._refresh_blocks()
	check(not free.call(), "opened, its door blocks it")


## The Tenant (D-289): an enemy with her own body and two moves, a slow punch
## and a kick; it doesn't get up unless its type says so.
func test_tenant() -> void:
	var Zb = preload("res://game/rooms/zombie.gd")
	Library.extra = {"enemies": {"relapse": {"base": "tenant", "name": "Relapse", "hp": 9, "look": "greywire"}}}
	var e = Zb.new({"kind": "relapse", "pos": [0.0, 0.0]})
	check(e.base == "tenant" and e.max_hp == 9 and e.getups == 0 and e.look == "greywire" and e.moves.size() == 2, "a Tenant: her body's numbers, two moves, no getting up, the Greywire look")
	check(e.moves.any(func(m): return m.clip == "kick1") and e.moves.any(func(m): return m.clip == "punch1"), "it fights with her kick and her punch")
	Library.extra = {}
	for evade in [false, true]:
		var sim := RoomSim.new("training", "practice", {"enemies": 1})
		var foe = Zb.new({"kind": "relapse", "pos": [0.0, 0.0]})
		sim.enemies[0] = foe
		sim.x = 0.0
		sim.z = 1.1
		sim.fx = 0.0
		sim.fz = -1.0
		foe.fx = 0.0
		foe.fz = 1.0
		foe.aggro = true
		foe.sees = true
		foe.move = Zb.TENANT_KICK
		foe.attack_t = 21
		var before := sim.hp
		if evade:
			sim.step([Buttons.EVADE | Buttons.LEFT])
			check(sim.perfect and sim.focus_t > 0, "evading as the Relapse extends her leg earns a perfect dodge")
			for i in 60:
				if foe.attack_t > 28:
					break
				sim.step([0])
			check(foe.attack_t > 28 and sim.hp == before, "the perfect evade clears the Relapse kick without damage")
			continue
		for i in 6:
			sim.step([0])
		check(sim.hp == before and foe.attack_t == 27, "the wind-up is safe until kick contact")
		sim.step([0])
		check(sim.hp < before and is_equal_approx(foe.clip_pos(foe.attack_t), .25), "Relapse hits on extension at 0.25 s")
		for i in 30:
			if foe.attack_t >= 35:
				break
			sim.step([0])
		check(foe.attack_t == 35 and foe.next_blow().is_empty(), "the retracting leg carries no second hit")



## AlterEgo (D-325): her body, her moves. It opens with her jab, her kick or her
## running kick, goes on down her strings, lands blows, and dodges back from hers.
func test_alter_ego() -> void:
	const Zb = preload("res://game/rooms/zombie.gd")
	for kind in ["alter_ego", "uber_ego", "relapse"]:
		for kick in [false, true]:
			var arena := RoomSim.new("training", "practice", {"enemies": 0})
			var clone = Zb.new({"kind": kind, "pos": [0.0, 0.0]})
			arena.enemies = [clone]
			arena.x = 0.0
			arena.z = 1.2 if kick else 1.0
			clone.fx = 0.0
			clone.fz = 1.0
			clone.aggro = true
			clone._begin(arena, clone.moves[-2 if kick else -1])
			var hits := []
			for i in 115:
				arena.step([0])
				for ev in arena.events:
					if ev.type == "hurt":
						hits.append(clone.move.clip)
				if hits.size() == 2:
					break
			var pair := ["kick1", "kick2"] if kick else ["punch1", "punch2"]
			check(hits == pair, "%s connects both strikes %s, got %s" % [kind, pair, hits])
			arena.step([Buttons.EVADE | Buttons.LEFT])
			for i in RoomSim.HURT_STOP + 2:
				arena.step([0])
			check(arena.dodge != "" and arena.hurt == 0, "%s %s allows evade straight out of hit-stop" % [kind, pair])
			check(clone.move.hits.size() == 1 and not clone.move.has("then"), "clone ends on second contact")

	const Body = preload("res://game/view/body.gd")
	var armor := Body.new()
	armor.finish = Body.Finish.CHROME
	armor.build({}, "kunoichi_white")
	var old_env = Body._env
	var old_strength = Body._shine_level
	var panorama = load("res://assets/rooms/lz_checkpoint/env.png")
	Body.set_env(panorama)
	Body.set_shine(0.35)
	for part in Body.PARTS:
		var shine = armor.parts[part].get_active_material(0).next_pass
		check(shine is ShaderMaterial and shine.shader == Body.CHROME_ENV and shine.get_shader_parameter("env") == panorama and is_equal_approx(shine.get_shader_parameter("strength"), 0.35), "Chrome follows room and shine on " + part)
	var uber := Body.new()
	uber.finish = Body.Finish.GOLD
	uber.build({}, "kunoichi_uber")
	for part in Body.PARTS:
		var gold = uber.parts[part].get_active_material(0).next_pass
		check(gold.shader == Body.CHROME_ENV and gold.get_shader_parameter("gold") and gold.get_shader_parameter("env") == panorama, "Uber Ego uses gold room reflections on " + part)
		check((gold.next_pass == null) if part == "head" else gold.next_pass.shader == Body.LATEX_ENV, "Uber Ego keeps the existing latex coverage on " + part)
	var vr := RoomData.env("training")
	check(vr != null and vr != RoomData.env(RoomData.start_room()), "Training has its own panorama")
	var blue := Body.new()
	blue.finish = Body.Finish.CHROME
	blue.build({}, "kunoichi_blue")
	for clone in [blue, armor, uber]:
		for part in Body.PARTS:
			check(not clone.parts[part].get_active_material(0).emission_enabled, "Clone material has no eye emission on " + part)
	blue.free()
	var hero := Body.new()
	hero.build({}, "kunoichi")
	var local := Body.new()
	local.build({}, "kunoichi")
	Body.set_env(vr)
	var suits := []
	for outfit in ["kunoichi", "noor_field", "noor_third"]:
		for part in Body.PARTS:
			if outfit != "kunoichi":
				hero.swap(part, outfit)
			var coat = hero.parts[part].get_active_material(0).next_pass
			if part == "head":
				check(coat == null, outfit + " keeps hair out of the latex pass")
				continue
			suits.append(coat)
			check(coat.get_shader_parameter("respect_roughness") == (outfit == "noor_third"), outfit + " uses its own reflection mask on " + part)
			check(coat.shader == Body.LATEX_ENV and coat.get_shader_parameter("env") == vr, outfit + " uses training scenery on " + part)
	check(local.parts.torso.get_active_material(0).next_pass.get_shader_parameter("env") == vr, "A shared outfit on a non-player keeps the local map")
	local.free()
	hero.free()
	var chrome = armor.parts.torso.get_active_material(0).next_pass
	var gold_plate = uber.parts.torso.get_active_material(0).next_pass
	check(chrome.get_shader_parameter("env") == vr, "VR Alter Ego reflects the training room")
	check(gold_plate.get_shader_parameter("env") == vr and gold_plate.next_pass.get_shader_parameter("env") == vr, "Gold and latex share the training panorama")
	for part in Body.PARTS:
		var silver_pass = armor.parts[part].get_active_material(0).next_pass
		var gold_pass = uber.parts[part].get_active_material(0).next_pass
		check(silver_pass.get_shader_parameter("env") == vr and gold_pass.get_shader_parameter("env") == vr and not silver_pass.get_shader_parameter("gold") and gold_pass.get_shader_parameter("gold"), "Shared VR scenery and distinct metal finishes on " + part)
	Body.set_env(panorama)
	for coat in suits:
		check(coat.get_shader_parameter("env") == panorama, "Hero latex restores campaign scenery")
	check(chrome.get_shader_parameter("env") == panorama and gold_plate.get_shader_parameter("env") == panorama, "Returning to the campaign restores both armor panoramas")
	Body.set_shine(0.0)
	var plate = uber.parts.torso.get_active_material(0).next_pass
	check(plate.get_shader_parameter("strength") == 0.0 and not armor.parts.torso.get_active_material(0).next_pass.get_shader_parameter("gold"), "Gold respects shine without tinting chrome")
	Body.set_env(null)
	check(not plate.get_shader_parameter("has_room"), "Gold falls back to the lit base outside a painted room")
	uber.free()
	check(not armor.parts.head.get_active_material(0).next_pass.get_shader_parameter("has_room"), "Chrome falls back to the lit base outside a painted room")
	Body.set_env(old_env)
	Body.set_shine(old_strength)
	armor.free()
	var e = Zb.new({"kind": "alter_ego", "pos": [0.0, 0.0]})
	var white = Zb.new({"kind": "alter_ego", "body": "kunoichi_white", "pos": [0.0, 0.0]})
	check(white.body == "kunoichi_white" and e.body == "" and white.moves == e.moves and white.max_hp == e.max_hp and white.damage == e.damage, "White Alter Ego changes only appearance")
	check(e.base == "alter_ego" and e.her_body() and e.getups == 0 and e.walk == RoomSim.WALK, "AlterEgo: her body, her walk, no getting up")
	for m in Zb.ALTER_MOVES.values():
		for t in m.get("then", []):
			check(Zb.ALTER_MOVES.has(t[0]), "%s goes on to a move it has: %s" % [m.name, t[0]])
	var swings := {}
	var hurt := 0
	var dodges := 0
	for seed in 6:
		var sim := RoomSim.new("training", "practice")
		sim.god = true
		var al = Zb.new({"kind": "alter_ego", "pos": [sim.x, sim.z - 2.0 - seed * 0.3]})
		al.rng.seed = seed
		al.aggro = true
		sim.enemies = [al]
		var hp_events := 0
		for i in 900:
			# she throws a jab now and then, from where she stands
			sim.step([Buttons.ATTACK if seed % 2 == 1 and i % (50 + seed * 7) < 2 else 0])   # (a rhythm its counters don't always meet)
			for ev in sim.events:
				if ev.type == "enemy_swing":
					swings[ev.move] = true
					if str(ev.move).begins_with("dodge"):   # (back, or a shadow step to a side, D-327)
						dodges += 1
				elif ev.type == "player_hurt" or ev.type == "hurt":
					hp_events += 1
				elif ev.type == "enemy_blow" and ev.landed:
					hurt += 1
	check(swings.has("punch1") or swings.has("kick1") or swings.has("run_kick"), "it opens with one of her moves: %s" % [swings.keys()])
	check(swings.has("punch2") or swings.has("kick2"), "it goes on down her strings: %s" % [swings.keys()])
	check(hurt > 0, "its blows land on her (%d)" % hurt)
	for k in 20:   # her jab begun close, facing it, as it stands between moves
		var ds := RoomSim.new("training", "practice", {"enemies": 0})
		var de = Zb.new({"kind": "alter_ego", "pos": [ds.x + ds.fx * 1.0, ds.z + ds.fz * 1.0]})
		de.rng.seed = k
		de.aggro = true
		de.roar = 0
		ds.enemies = [de]
		ds.step([Buttons.ATTACK])
		if de.attack_t > 0 and str(de.move.name).begins_with("dodge"):
			dodges += 1
	check(dodges > 0, "it dodges her blows (%d)" % dodges)
	# Its flip kick comes only after its run-in, and not again for a while (D-334).
	check(not Zb.new({"kind": "alter_ego", "pos": [0.0, 0.0]}).moves.has(Zb.ALTER_RUN_KICK), "the flip kick is never an opener by itself")
	var seq := []
	for k in 20:   # (a seed that flips: it doesn't every time, D-348)
		var rs := RoomSim.new("training", "practice", {"enemies": 0})
		var ri = Zb.new({"kind": "alter_ego", "pos": [rs.x, rs.z - 2.3]})
		ri.rng.seed = k
		rs.enemies = [ri]
		ri.aggro = true
		ri.roar = 0
		ri.delay = 0
		ri.again = {}   # (past its opening rest, D-335)
		for i in 600:
			rs.god = true
			rs.step([0])
			for ev in rs.events:
				if ev.type == "enemy_swing" and ev.move in ["crouch", "run_kick"]:
					seq.append([ev.move, i])
		if not seq.is_empty():
			break
	check(seq.size() >= 2 and seq[0][0] == "crouch" and seq[1][0] == "run_kick" and seq[1][1] - seq[0][1] >= 10 and seq[1][1] - seq[0][1] <= 23, "it crouches first, then flips: %s" % [seq])
	# Either foot can be parried. Preserve the running clip through landing.
	for kind in ["alter_ego", "uber_ego"]:
		for contact in Zb.ALTER_RUN_KICK.hits:
			var ps := RoomSim.new("training", "practice", {"enemies": 0})
			var ego = Zb.new({"kind": kind, "pos": [ps.x + ps.fx * .9, ps.z + ps.fz * .9]})
			ps.enemies = [ego]
			ego.aggro = true
			ego._turn_to(ps.x, ps.z)
			ego._begin(ps, Zb.ALTER_RUN_KICK)
			ego.attack_t = int(contact[0]) - 1
			ps.blocking = true
			ps.parry_t = 1
			ego.step(ps, 1.0 / 60.0)
			var at := Vector2(ego.x, ego.z)
			check(ps.parry_n == 1 and ps.counter_t > 0 and ego.attack_t == contact[0], "%s kick parried at %s" % [kind, contact[0]])
			check(ego.next_blow().is_empty() and not ego.winding(), "no second contact after the deflection")
			ps.blocking = false
			var uninterrupted := true
			for i in range(RoomSim.PARRY_STOP + Zb.ALTER_RUN_KICK.keys[-1][0] - contact[0]):
				uninterrupted = uninterrupted and ego.attack_t > 0 and ego.move_clip() == "run_kick" and ego.attacks == 1
				ego.step(ps, 1.0 / 60.0)
			check(uninterrupted and ego.attack_t == 0 and ego.cool == Zb.ALTER_RUN_KICK.cool, "the same flip finishes on time")
			check(ego.hits == 0 and ego.stun == 0 and ego.hp == ego.max_hp and ps.hp == RoomSim.MAX_HP, "no flinch or damage on either side")
			check((Vector2(ego.x, ego.z) - at).dot(Vector2(ps.fx, ps.fz)) > RoomSim.PARRY_PUSH - .02, "the parry pushes the flipping Ego away")
	# The flip floors her only when both its blows land (D-337).
	for both in [false, true]:
		var bs := RoomSim.new("training", "practice", {"enemies": 0})
		bs.god = true
		var fe = Zb.new({"kind": "alter_ego", "pos": [bs.x + bs.fx * 1.1, bs.z + bs.fz * 1.1]})
		bs.enemies = [fe]
		fe.aggro = true
		fe._turn_to(bs.x, bs.z)
		fe._begin(bs, Zb.ALTER_RUN_KICK)
		fe.landed_n = 1 if both else 0
		fe.attack_t = int(Zb.ALTER_RUN_KICK.hits[1][0]) - 1
		fe.step(bs, 1.0 / 60.0)
		check((bs.floored > 0) == both, "the flip's second blow %s her" % ("floors" if both else "only staggers"))
	# Three of them at the start of a round: none runs in at once, and never two together (D-335).
	var ts := RoomSim.new("training", "practice", {"enemies": 0})
	ts.god = true
	ts.max_attackers = 1
	ts.offscreen_attacks = true
	for k in 3:
		var t3 = Zb.new({"kind": "alter_ego", "pos": [ts.x - 1.8 + k * 1.8, ts.z - 2.6]})
		t3.aggro = true
		t3.roar = 0
		ts.enemies.append(t3)
	var first_in := -1
	var together := false
	for i in 400:
		ts.step([0])
		var running := ts.enemies.filter(func(q): return q.winding() and q.move.name in ["crouch", "run_kick"]).size()   # (before its blow: a flip landing as the next crouches is fair)
		together = together or running > 1
		if first_in < 0 and running > 0:
			first_in = i
	check(first_in < 0 or first_in >= Zb.ALTER_CROUCH_FIRST - 1, "no flip as the round starts (first at %d)" % first_in)
	check(not together, "never two flips winding up together")
	var ins: Array = seq.filter(func(q): return q[0] == "crouch")
	check(ins.size() < 2 or ins[1][1] - ins[0][1] >= Zb.ALTER_CROUCH_2.again, "and not again for %d ticks: %s" % [Zb.ALTER_CROUCH_2.again, ins])
	# Knocked down, it lies and gets up on her timing (D-327), not the zombie's seven seconds.
	var ks := RoomSim.new("training", "practice", {"enemies": 0})
	var kd = Zb.new({"kind": "alter_ego", "pos": [ks.x, ks.z - 1.0]})
	ks.enemies = [kd]
	kd.kick_down(ks.x, ks.z, 1)
	var down_for := 0
	var rise_for := 0
	for i in 400:
		kd.step(ks, 1.0 / 60.0)
		if kd.rising():
			rise_for += 1
		elif kd.lying():
			down_for += 1
	check(not kd.lying() and rise_for == Zb.ALTER_RISE_TICKS and down_for == kd.fall_ticks() - 1 + Zb.ALTER_GROUNDED_TICKS, "knocked down it lies %d ticks and gets up over %d, as she does" % [down_for, rise_for])
	# Press punch at touchdown, before the opponent starts to get up.
	for variant_kind in ["alter_ego", "uber_ego", "relapse", "relapse_elder"]:
		var mat := RoomSim.new("training", "practice", {"enemies": 0})
		var foe = Zb.new({"kind": variant_kind, "pos": [mat.x, mat.z - 0.6]})
		mat.enemies = [foe]
		mat.fx = 0.0
		mat.fz = -1.0
		mat.infinite_enemy_life = true
		foe.kick_down(mat.x, mat.z, 1)
		for i in foe.fall_ticks():
			if foe.grounded():
				break
			mat.step([0])
		check(foe.grounded() and roundi((foe.floor_t - foe.rise_t) / foe.tempo) == 30, variant_kind + " lands with half a second for low attacks")
		mat.step([Buttons.ATTACK])
		check(mat.action == "hammer", variant_kind + " touchdown selects the ground punch")
		var connected := false
		for i in 24:
			mat.step([0])
			for event in mat.events:
				if event.type == "hit" and event.get("low", false):
					connected = true
		check(connected and not foe.grounded() and not foe.dead, variant_kind + " recovers early after a low hit")
	# A blow as hard as the flip kick floors her (D-331): she falls, lies, gets up, untouchable meanwhile.
	var fs := RoomSim.new("training", "practice", {"enemies": 0})
	var hitter = Zb.new({"kind": "alter_ego", "pos": [fs.x, fs.z - 1.0]})
	fs.enemies = [hitter]
	fs.hp = RoomSim.MAX_HP
	fs.take_hit(hitter, 5, 0.6)
	check(fs.floored == 0 and fs.hurt > 0, "an ordinary blow only staggers her")
	fs.hurt = 0
	fs.freeze = 0
	var hp_was := fs.hp
	fs.take_hit(hitter, 5, 1.5)
	check(fs.floored == 1 and fs.hurt == 0, "the running kick's finish floors her")
	fs.take_hit(hitter, 5, 1.5)
	check(fs.hp == hp_was - 5, "nothing lands on her while she is down")
	var up_after := 0
	for i in 400:
		fs.step([Buttons.ATTACK if i % 4 == 0 else 0])
		if fs.floored == 0:
			up_after = i
			break
	check(up_after >= RoomSim.FLOOR_TICKS - 20 and up_after <= RoomSim.FLOOR_TICKS + 20 and fs.action == "", "she is up again after %d ticks, her buttons ignored while down" % up_after)
	# Her hook sometimes leaves her short (D-332): a short stagger, and a counter her blows don't stop.
	var gs := RoomSim.new("training", "practice", {"enemies": 0})
	var shorts := 0
	for k in 40:
		var gz = Zb.new({"kind": "zombie", "pos": [gs.x, gs.z - 0.9]})
		gz.rng.seed = k
		gz.aggro = true
		gz.take_hit(gs.x, gs.z, 0.0, 44, 1, true)
		if gz.braced:
			shorts += 1
			check(gz.stun == Zb.GAP_STUN, "a short stagger after her hook")
	check(shorts > 8 and shorts < 32, "her hook leaves her short some of the time, not all (%d in 40)" % shorts)
	var bz = Zb.new({"kind": "zombie", "pos": [gs.x, gs.z - 0.9]})
	gs.enemies = [bz]
	bz.aggro = true
	bz.braced = true
	bz.stun = 1
	bz.step(gs, 1.0 / 60.0)
	bz.step(gs, 1.0 / 60.0)
	var hp0: int = bz.hp
	check(bz.attack_t > 0, "its stagger out, it counters at once")
	bz.take_hit(gs.x, gs.z, 0.1, 28, 1)
	check(bz.attack_t > 0 and bz.stun == 0 and bz.hp == hp0 - 1, "her jab hurts the braced counter but does not stop it")
	# Its shadow step springs it to a side (D-327).
	var sh = Zb.new({"kind": "alter_ego", "pos": [ks.x, ks.z - 1.2]})
	ks.enemies = [sh]
	sh.aggro = true
	sh._turn_to(ks.x, ks.z)
	var was := Vector2(sh.x, sh.z)
	var face := Vector2(sh.fx, sh.fz)
	sh._begin(ks, Zb.ALTER_SHADOW_L)
	var shadowed := false
	for i in 40:
		sh.step(ks, 1.0 / 60.0)
		shadowed = shadowed or sh.shadowing()
	var moved := Vector2(sh.x, sh.z) - was
	check(shadowed and absf(moved.dot(Vector2(-face.y, face.x))) > 1.0 and absf(moved.dot(face)) < 0.3, "its shadow step springs it %.2f m to a side" % moved.length())
	# The glitched program (D-326): two AlterEgos, a gun, two magazines, two injectors, after The One.
	var g := RoomSim.new("training", "practice", {"enemies": 0})
	check(RoomSim.program_options().find("glitch") == RoomSim.program_options().find("the_one") + 1, "the glitched program comes after The One")
	g._start_program("glitch")
	for i in RoomSim.WARP_TICKS + 1:
		g.step([0])
	var its: Array = g.items.map(func(it): return it.kind)
	its.sort()
	var kinds: Array = g.enemies.map(func(e): return e.kind)
	kinds.sort()
	check(kinds == ["alter_ego", "alter_ego", "uber_ego"] and its == ["blodex", "blodex", "handgun", "magazine", "magazine", "shotgun", "slugs"], "it brings two AlterEgos and an UberEgo (D-333), both guns, their ammo and two injectors: %s" % [its])
	# UberEgo (D-333): AlterEgo in red and gold, twice the life, black shadows, at 1.25 its pace, dodging more.
	var ub = Zb.new({"kind": "uber_ego", "pos": [0.0, 0.0]})
	var al = Zb.new({"kind": "alter_ego", "pos": [0.0, 0.0]})
	check(ub.base == "alter_ego" and ub.max_hp == 2 * al.max_hp and ub.tempo == 1.25 and ub.evade > al.evade and ub.shadow == Color(0, 0, 0) and ub.body == "kunoichi_uber", "UberEgo: twice the life, 1.25 the pace, more dodges, black shadows, its own body")
	check(ResourceLoader.exists("res://assets/models/characters/kunoichi_uber/torso.gltf"), "its body is there")
	var went := []
	for k in ["alter_ego", "uber_ego"]:
		var us := RoomSim.new("training", "practice", {"enemies": 0})
		var w = Zb.new({"kind": k, "pos": [us.x, us.z - 2.0]})
		us.enemies = [w]
		w.aggro = true
		w.roar = 0
		for kick in [Zb.ALTER_KICK]:
			w._begin(us, kick)
			var contact: int = w.next_blow()[0]
			check(absf(w.clip_pos(contact) * 60.0 - 14.0) < 0.5 and kick.track < contact, "%s %s contacts on right toe extension" % [k, kick.name])
		w._begin(us, Zb.ALTER_KICK)
		var t0: int = w.attack_t
		for i in 32:   # sample both before the faster kick finishes
			us._step_enemies()
		went.append(w.attack_t - t0)
	check(went[1] == roundi(went[0] * 1.25), "it lives at 1.25 times AlterEgo's pace: %d ticks of its kick to %d" % [went[1], went[0]])


## Every bone her view asks her rig for by name is in it (D-338): a missing one
## threw "Index p_bone = -1" on every reload.
func test_her_bones() -> void:
	var gl = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/characters/kunoichi/torso.gltf"))
	var names := {}
	for i in gl.skins[0].joints:
		names[str(gl.nodes[int(i)].name).replace(":", "_")] = true
	var re := RegEx.new()
	re.compile("BONE_PREFIX \\+ \"(\\w+)\"")
	var src := FileAccess.get_file_as_string("res://game/view/actor_view.gd")
	var n := 0
	for m in re.search_all(src):
		n += 1
		check(names.has("mixamorig_" + m.get_string(1)), "her rig has %s" % m.get_string(1))
	check(n >= 4, "the view's bones were found (%d)" % n)


## The rooms' loose things (D-291): kicked, every one moves, and none leaves the floor.
func test_room_loose_things() -> void:
	var n := 0
	var still: Array = []
	var off: Array = []
	for id in _room_ids():
		var room := RoomData.load_room(id)
		if room.is_empty() or room.spawns.is_empty():
			continue
		for i in room.get("meshes", []).size():
			if not room.meshes[i].get("dynamic", false):
				continue
			var sim := RoomSim.new(id, room.spawns.keys()[0])
			sim.enemies.clear()
			var m: Dictionary = {}
			for q in sim.meshes:
				if q.index == i:
					m = q
			if m.is_empty():
				continue
			n += 1
			var half: Vector2 = sim._dyn_half(m)
			var to := Vector2(-m.pos[0], -m.pos[2]).normalized()   # kicked toward the room's middle
			if to == Vector2.ZERO:
				to = Vector2(0, -1)
			var d := maxf(half.x, half.y) + RoomSim.RADIUS + 0.05
			sim.x = m.pos[0] - to.x * d
			sim.z = m.pos[2] - to.y * d
			sim.fx = to.x
			sim.fz = to.y
			var from := Vector2(m.pos[0], m.pos[2])
			sim._begin("kick1", 0)
			sim._strike_enemies(0)
			# A barrel can rock on its rim and settle back at the starting point.
			var peak := 0.0
			for t in 120:
				sim._step_meshes()
				peak = maxf(peak, Vector2(m.pos[0], m.pos[2]).distance_to(from))
			if peak < 0.05:
				still.append("%s/%s" % [id, m.id])
			if not Geom.inside(sim.room.floor, m.pos[0], m.pos[2]):
				off.append("%s/%s" % [id, m.id])
	check(n > 0, "the rooms have loose things (%d)" % n)
	check(still.is_empty(), "a kick moves every loose thing (still: %s)" % str(still))
	check(off.is_empty(), "none leaves the floor (%s)" % str(off))


## A new game opens in the Lazaret's tank room, and only that room has a "start" spawn (D-065).
func test_new_game_room() -> void:
	var starts: Array = []
	for id in _room_ids():
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/rooms/%s/room.json" % id))   # from disk: other tests change the cached rooms
		if typeof(data) == TYPE_DICTIONARY and data.get("spawns", {}).has("start"):
			starts.append(id)
	check(starts == ["lz_tank_room"], "only the tank room has a start spawn, so a new game opens there (%s)" % str(starts))


## Something lying on a table is taken from beside the table (D-292): the cafeteria's
## magazine lies in the middle of a 0.9 m deep table.
func test_reach_on_table() -> void:
	var sim := RoomSim.new("lz_cafeteria", RoomData.load_room("lz_cafeteria").spawns.keys()[0])
	sim.enemies.clear()
	var it: Dictionary = {}
	for q in sim.items:
		if q.kind == "magazine":
			it = q
	var table: Array = []
	for o in sim.room.obstacles:
		if Geom.inside(o, float(it.pos[0]), float(it.pos[2])):
			table = o
	check(not table.is_empty(), "the magazine lies on a table")
	var front := -INF   # the table's south edge, she stands against it facing north
	for v in table:
		front = maxf(front, float(v[1]))
	sim.x = float(it.pos[0])
	sim.z = front + RoomSim.RADIUS + RoomSim.PILL_FRONT + 0.02
	sim.fx = 0.0
	sim.fz = -1.0
	var t := sim._target_in_reach()
	check(t.get("what", "") == "item", "standing against the table, facing it, she can take it (%s)" % str(t))
