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
	test_rooms_built()
	_use_fixture_rooms()
	test_room_walls()
	test_camera_hold()
	test_door()
	test_locks()
	test_inventory()
	test_terminal()
	test_cut_cooldown()
	test_greybox_gradient()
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
	test_body_pills()
	test_idle_room_and_punch_box()
	test_air_slide()
	test_hit_stop()
	test_pickup()
	test_editor_rooms()
	test_zombie_hits()
	test_glass()
	test_dead_stay_dead()
	test_cloth()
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
	var base := "res://assets/models/characters"
	for who in DirAccess.get_directories_at(base):
		if ResourceLoader.exists("%s/%s/%s.glb" % [base, who, who]):
			continue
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
	for id in ["hall", "office"]:
		RoomData.fixtures[id] = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/rooms/%s.json" % id))


func test_rooms_built() -> void:
	var ids := _room_ids()
	check(ids.size() >= 2, "at least two rooms (got %d)" % ids.size())
	for id in ids:
		var room := RoomData.load_room(id)
		check(not room.is_empty(), "room %s has a room.json (run build_room.py)" % id)
		if room.is_empty():
			continue
		for c in room.cameras:
			if not RoomData.painted(id, c.id):
				continue   # drawn live as a greybox until painted (D-065): needs no images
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


func _on_floor(sim) -> bool:
	if not Geom.inside(sim.room.floor, sim.x, sim.z):
		return false
	for o in sim.room.obstacles:
		if Geom.inside(o, sim.x, sim.z):
			return false
	return true


func test_room_walls() -> void:
	# Walk every way for a while: never off the floor or into furniture.
	var sim := RoomSim.new("hall", "start")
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
	var sim := RoomSim.new("hall", "start")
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

	# Analog (D-074): after the cut, a small wobble that tips the 8-way direction
	# over its 22.5° boundary keeps camera A's directions; a quick turn takes B's.
	var an := func(deg: float) -> int:
		var r := deg_to_rad(deg)
		var x := sin(r)
		var y := cos(r)
		var m := (Buttons.RIGHT if x > 0.38 else 0) | (Buttons.LEFT if x < -0.38 else 0) | (Buttons.UP if y > 0.38 else 0) | (Buttons.DOWN if y < -0.38 else 0)
		return m | Buttons.ANALOG | ((int(round(fposmod(deg, 360.0) / 360.0 * 256.0)) % 256) << Buttons.ANGLE_SHIFT)
	check(is_equal_approx(Buttons.stick_deg(an.call(45.0)), 45.0) and is_equal_approx(Buttons.stick_deg(Buttons.UP | Buttons.RIGHT), 45.0), "the mask carries the stick's angle")
	var s2 := RoomSim.new("hall", "start")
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
	s2.step([an.call(80.0)])
	check(s2.hold_cam == 0, "a quick steer of 40° keeps them as well (D-099)")
	# A flick (over 60° within 0.2 s) takes the new camera's directions, and her
	# walk turns to them at no more than 12° a tick (D-099).
	var was := Vector2(s2.walk_x, s2.walk_z)
	var worst := 1.0
	var turning := 0
	for i in 30:
		s2.step([an.call(170.0)])
		var now := Vector2(s2.walk_x, s2.walk_z)
		worst = minf(worst, was.dot(now))
		was = now
		if s2.ease:
			turning += 1
	var bb: Array = s2.camera_basis(s2.cam)
	check(s2.hold_cam == s2.cam and s2.cam != 0, "a flick of over 60° takes the new camera's directions")
	check(worst > 0.975, "her walk turns to them without a jump (worst step's cosine %.3f, %d ticks turning)" % [worst, turning])
	check(not s2.ease and was.dot(Vector2(-bb[2], -bb[3])) > 0.99, "and ends on the new camera's direction for the stick")

	# Keyboard (D-099): after the cut, adding a diagonal steers 45° in the old
	# camera's directions; a key 90° or more away takes the new camera's.
	var s3 := RoomSim.new("hall", "start")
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
	check(s3.hold_cam == s3.cam, "and an opposite key takes the new camera's")

	# The hold is followed during an attack too (D-099): letting go and pushing
	# again mid-move is a fresh push, in the camera on screen.
	var s4 := RoomSim.new("hall", "start")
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
	var look: Dictionary = RoomData.door_images("hall", 1, {"id": "to_office", "look": {"type": "slide_up"}})[2]
	check(look.get("type") == "slide_up", "a door's look from the editor is used with its old paintings")
	var paths: Array = RoomData.door_images("hall", 1)
	for t in ["slide_up", "slide_down", "slide_left", "slide_right"]:
		var ds = DoorScene.new()
		root.add_child(ds)
		ds.prepare([paths[0], paths[1], {"type": t}])
		var rest: Vector3 = ds._door_quad.position
		ds.show_door(200.0)
		var moved: Vector3 = ds._door_quad.position - rest
		var want := {"slide_up": Vector3.UP, "slide_down": Vector3.DOWN, "slide_left": Vector3.LEFT, "slide_right": Vector3.RIGHT}[t] as Vector3
		check(moved.normalized().dot(want) > 0.99 and moved.length() > 1.0 and is_zero_approx(ds._hinge.rotation.y), "%s: the door slides its size that way (%s)" % [t, moved])
		ds.free()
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
	var hall_doors: Array = RoomData.load_room("hall").doors
	var to_office: Dictionary = hall_doors.filter(func(d): return d.to == "office")[0]
	var back := RoomData.door_back("hall", to_office)
	check(back.begins_with("res://assets/rooms/office/") and (back.ends_with("/door_to_hall.png") or back.ends_with("/office_door_1.png")), "a door's back is the next room's painting of it (%s)" % back)
	var bk = DoorScene.new()
	root.add_child(bk)
	bk.prepare([paths[0], paths[1], {"type": "swing", "hinge": 20.0}], RoomData.door_back("hall", to_office))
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


func test_greybox_gradient() -> void:
	# D-081: the live greybox shades from the camera.
	var Greybox = load("res://game/view/greybox.gd")
	var sim := RoomSim.new("office", "from_hall")
	var g: Node3D = Greybox.build(sim.room, RoomData.spec("office"))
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
	var sim := RoomSim.new("hall", "start")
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


## A room for the lock tests (D-085): a PIN door, a keycard door, a phone to read.
func _lock_room() -> Dictionary:
	var sq := func(cx: float, cz: float, r: float) -> Array:
		return [[cx - r, cz - r], [cx + r, cz - r], [cx + r, cz + r], [cx - r, cz + r]]
	return {"floor": sq.call(0.0, 0.0, 4.0), "wall_h": 3.0, "obstacles": [], "props": [], "enemies": [], "items": [
		{"kind": "glass_phone", "pos": [0.0, 0.8, -0.5], "yaw": 0, "mode": "interact", "read": "CODE 7193"}],
		"cameras": [{"id": "a", "pos": [0, 3, 4], "look": [0, 0, 0], "fov": 50, "zone": sq.call(0.0, 0.0, 4.0)}],
		"doors": [{"id": "pin_door", "zone": sq.call(2.0, 0.0, 0.5), "to": "lockroom", "spawn": "mid", "lock": {"kind": "pin", "code": "7193"}},
			{"id": "card_door", "zone": sq.call(-2.0, 0.0, 0.5), "to": "lockroom", "spawn": "mid", "lock": {"kind": "item", "item": "keycard"}}],
		"spawns": {"mid": [0.0, 0.0, 180]}, "lights": [], "depth_far": 64.0, "size": [1920, 1080]}


func test_locks() -> void:
	RoomData.fixtures["lockroom"] = _lock_room()
	var sim := RoomSim.new("lockroom", "mid")
	var press := func(b: int) -> void:
		sim.step([b])
		sim.step([0])
	# Reading: facing the phone (-z), X shows its text and the room waits.
	press.call(RoomSim.INTERACT)
	check(sim.reading >= 0 and sim.events.any(func(e): return e.type == "read_open" and e.text == "CODE 7193") or sim.reading >= 0, "X at the phone reads it")
	press.call(RoomSim.INTERACT)
	check(sim.reading == -1 and sim.items.size() == 1, "X closes it; the phone stays where it is")
	# The keycard door says what it needs.
	sim.x = -2.0
	press.call(RoomSim.INTERACT)
	check(sim.message == "LOCK_NEEDS" and sim.message_arg == "keycard" and sim.room_id == "lockroom" and sim.door_t == 0, "a keycard door without the card says it needs one")
	press.call(RoomSim.INTERACT)
	check(sim.message == "", "X closes the message")
	# The PIN door: the keypad; a wrong code clears, the right one unlocks.
	sim.x = 2.0
	press.call(RoomSim.INTERACT)
	check(sim.keypad == 0 and sim.pad_at == 4, "X at the PIN door brings up its keypad on 5")
	var key := func(digit: String) -> void:
		var want: int = RoomSim.PAD_KEYS.find(digit)
		while sim.pad_at != want:   # walk the cursor there: down, then right
			press.call(Buttons.DOWN if sim.pad_at / 3 != want / 3 else Buttons.RIGHT)
		press.call(RoomSim.INTERACT)
	for d in "1234":
		key.call(d)
	key.call("ok")
	check(sim.keypad == 0 and sim.pin == "" and sim.door_t == 0, "a wrong code clears and the door stays locked")
	for d in "7193":
		key.call(d)
	check(sim.keypad == 0 and sim.pin == "7193", "the code waits for OK")
	key.call("ok")
	check(sim.keypad == -1 and sim.message == "LOCK_OPEN" and sim.unlocked.get("lockroom", []).has("pin_door"), "the right code unlocks it")
	press.call(RoomSim.INTERACT)
	press.call(RoomSim.INTERACT)
	check(sim.door_t > 0, "then X opens it")
	# Leaving the keypad with its EXIT key.
	var s2 := RoomSim.new("lockroom", "mid")
	s2.x = 2.0
	s2.step([RoomSim.INTERACT])
	s2.step([0])
	s2.step([Buttons.CANCEL])
	check(s2.keypad == -1 and s2.door_t == 0, "B leaves the keypad")
	# The keycard opens its door once she carries it.
	var s3 := RoomSim.new("lockroom", "mid")
	s3.belt.append({"kind": "keycard", "count": 1})
	s3.x = -2.0
	s3.step([RoomSim.INTERACT])
	s3.step([0])
	check(s3.message == "LOCK_USED" and s3.unlocked.get("lockroom", []).has("card_door"), "with the keycard it unlocks, and says so")
	RoomData.fixtures.erase("lockroom")


## The terminal screen (D-089): START opens it on the inventory and the room
## waits; the cursor, tabs, examine, equip, and leaving.
func test_terminal() -> void:
	RoomData.fixtures["lockroom"] = _lock_room()
	ItemKindsT.extra = {"pistol": {"slot": "handgun", "size": 1, "stack": 1}}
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
	check(sim.menu_at == 3 and sim.menu_kind() == "blodex", "down goes to the belt")
	press.call(Buttons.RIGHT)
	check(sim.menu_kind() == "keycard", "right moves along it")
	check(sim.belt_cells().size() == 5, "the belt shows its stacks then its free units")
	press.call(Buttons.SPECIAL)
	check(sim.examine, "Y examines")
	press.call(Buttons.CANCEL)
	check(not sim.examine and sim.menu, "B puts it back")
	press.call(Buttons.UP)
	press.call(Buttons.LEFT)
	press.call(RoomSim.INTERACT)
	check(sim.equipped == "handgun", "A on the handgun equips it")
	press.call(Buttons.TAB_R)
	check(sim.menu_tab == 0, "RB wraps to the map")
	press.call(Buttons.TAB_L)
	press.call(Buttons.TAB_L)
	check(sim.menu_tab == 1, "LB to the notes")
	press.call(Buttons.CANCEL)
	check(not sim.menu, "B leaves")
	ItemKindsT.extra = {}
	RoomData.fixtures.erase("lockroom")


## The inventory (D-086): a 5-unit belt, 1- or 2-unit items, stacks per kind,
## and the handgun, melee and utility slots.
func test_inventory() -> void:
	ItemKindsT.extra = {"big": {"slot": "belt", "size": 2, "stack": 2}, "pistol": {"slot": "handgun", "size": 1, "stack": 1}}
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
	sim._store("keycard")
	check(sim.belt_used() == 5 and not sim.room_for("keycard") and sim.room_for("blodex") and sim.room_for("big"), "a full belt takes only onto stacks with room")
	sim._store("big")
	check(not sim.room_for("big"), "and not past a stack's size")
	check(sim.room_for("pistol"), "the handgun slot is apart from the belt")
	sim._store("pistol")
	check(sim.gear.handgun == "pistol" and not sim.room_for("pistol") and sim.carries("pistol"), "one item in each gear slot")
	# Picking up with no room says so and leaves it.
	var s2 := RoomSim.new("lockroom", "mid")
	s2.belt = [{"kind": "big", "count": 2}, {"kind": "big", "count": 2}, {"kind": "keycard", "count": 1}]
	s2.items[0] = {"kind": "keycard", "pos": [0.0, 0.8, -0.5], "index": 0}
	s2.step([RoomSim.INTERACT])
	check(s2.pickup == -1 and s2.reading == 0 and s2.events.any(func(e): return e.get("key", "") == "INV_NO_ROOM"), "no room: she looks at it and says her belt is full")
	s2.step([0])
	s2.step([RoomSim.INTERACT])
	check(s2.reading == -1 and s2.items.size() == 1 and s2.belt.size() == 3 and s2.notes.is_empty(), "X closes it; the item stays, nothing noted")
	ItemKindsT.extra = {}
	RoomData.fixtures.erase("lockroom")


func test_door() -> void:
	var sim := RoomSim.new("hall", "from_office")   # just inside the hall's door
	sim.fx = 0.0
	sim.fz = -1.0
	var b: Array = sim.camera_basis(sim.cam)
	# Push toward the door (-z on the floor) in this camera's terms.
	var mask := Buttons.UP if b[3] < 0.0 else Buttons.DOWN
	for i in 200:
		sim.step([mask])
	check(sim.room_id == "hall", "walking into the door alone doesn't open it (D-052)")
	var went := false
	for i in RoomSim.DOOR_TICKS + 20:
		sim.step([(mask | (RoomSim.INTERACT if i == 2 else 0)) if sim.room_id == "hall" else 0])
		if sim.room_id == "office":
			went = true
	check(went, "at the door, the interact button takes you to the office")
	check(RoomSim.DOOR_ENTER < RoomSim.DOOR_TICKS, "the room changes inside the door sequence")
	check(RoomData.door_images("hall", 1).size() == 3 and RoomData.door_images("office", 1).size() == 3, "both doors have their sequence paintings (D-053)")
	check(went and _on_floor(sim), "and you arrive on the office floor")


func test_room_determinism() -> void:
	var hashes := []
	for run in 2:
		var sim := RoomSim.new("hall", "start")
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
	var a := RoomSim.new("hall", "start")
	var b := RoomSim.new("hall", "start")
	for i in 30:
		a.step([Buttons.UP])
		b.step([Buttons.UP | Buttons.RUN])
	var sa := Vector2(a.x, a.z).distance_to(Vector2(-3.0, 0.3))
	var sb := Vector2(b.x, b.z).distance_to(Vector2(-3.0, 0.3))
	check(b.running and not a.running, "RUN held runs, not held walks")
	check(sb > sa * 2.5, "running covers more than 2.5x the ground (%.2f vs %.2f m)" % [sb, sa])


func test_room_attacks() -> void:
	# Square twice: punch1 then punch2. Triangle three times: the three kicks.
	var sim := RoomSim.new("office", "from_hall")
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
	sim = RoomSim.new("office", "from_hall")
	seen.clear()
	for i in 60:
		sim.step([Buttons.ATTACK if i == 0 else 0])
		seen[sim.action] = true
	check(not seen.has("punch2"), "a single press is a single punch")


func test_run_kick() -> void:
	# Triangle after a second of running: the running kick. Sooner: kick1.
	for run_ticks in [70, 30]:
		var sim := RoomSim.new("hall", "start")
		for i in run_ticks:
			sim.step([Buttons.RIGHT | Buttons.RUN])
		sim.step([Buttons.RIGHT | Buttons.RUN | Buttons.SPECIAL])
		var want := "run_kick" if run_ticks >= RoomSim.RUN_KICK_AFTER else "kick1"
		check(sim.action == want, "Triangle after %d ticks of running: %s (got %s)" % [run_ticks, want, sim.action])
	# Travelling moves follow their clip's own forward motion, to the end.
	var sim2 := RoomSim.new("hall", "start")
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
	var sim := RoomSim.new("hall", "start")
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
		var sim := RoomSim.new("office", "from_hall")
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
	var sim := RoomSim.new("office", "from_hall")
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


func test_zombie() -> void:
	var sim := RoomSim.new("hall", "start")
	check(sim.enemies.size() == 1 and sim.enemies[0].kind == "zombie", "the hall has its zombie")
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
	var walk_ticks := 301.0 - RoomSim.Zombie.ROAR   # it screams first (D-049)
	check(walked > RoomSim.Zombie.WALK * (walk_ticks - 60.0) / 60.0 and walked <= RoomSim.Zombie.WALK * (walk_ticks + 1.0) / 60.0, "it screams, then shambles toward her at its walk speed (%.2f m)" % walked)
	for i in 900:
		sim.step([0])
	var gap := Vector2(sim.enemies[0].x, sim.enemies[0].z).distance_to(Vector2(sim.x, sim.z))
	check(gap >= 0.7 and gap < 0.8 and not sim.enemies[0].moving, "it stops at arm's length (%.2f m)" % gap)
	# Seen from straight behind, it turns round and comes, never walks off.
	var sim2 := RoomSim.new("hall", "from_office")
	var d0 := Vector2(sim2.enemies[0].x, sim2.enemies[0].z).distance_to(Vector2(sim2.x, sim2.z))
	var further := false
	for i in 240:
		sim2.step([0])
		if Vector2(sim2.enemies[0].x, sim2.enemies[0].z).distance_to(Vector2(sim2.x, sim2.z)) > d0 + 0.01:
			further = true
	check(not further, "a zombie facing away turns to her instead of walking off")
	# She can't walk through it.
	var ex: float = sim.enemies[0].x
	var ez: float = sim.enemies[0].z
	for i in 120:
		sim.step([Buttons.DOWN])   # camera-relative; whichever way, check no overlap
	check(Vector2(sim.x, sim.z).distance_to(Vector2(sim.enemies[0].x, sim.enemies[0].z)) >= 0.55, "she can't walk through it")


func test_zombie_chase() -> void:
	# Seen from the junction, then she slips round the corner: it follows her
	# trail out of the branch corridor instead of stopping (D-049).
	var sim := RoomSim.new("hall", "start")
	var e = sim.enemies[0]
	sim.x = 4.5
	sim.z = 0.5
	for i in RoomSim.Zombie.ROAR + 90:
		sim.step([0])
	check(e.aggro and e.roar == 0 and e.moving, "spotted, it screams and comes")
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
	check(out and gap < 1.0, "it follows her trail out of the branch to her (%.2f m away)" % gap)


func test_body_pills() -> void:
	# Her footprint is a pill out ahead of her: facing a wall she stops with
	# room for her lean (D-050).
	var sim := RoomSim.new("hall", "start")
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
	var sim := RoomSim.new("hall", "from_office")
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
	var s2 := RoomSim.new("hall", "start")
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
	# Enemy areas (D-058): seeded spots inside the area, clear of scenery and each other.
	var spots := []
	for run in 2:
		var sim := RoomSim.new("office", "from_hall")
		sim.room = sim.room.duplicate(true)
		sim.room["enemy_areas"] = [{"poly": [[-3.5, -2.5], [3.0, -2.5], [3.0, 1.0], [-3.5, 1.0]], "kinds": ["zombie"], "count": 3}]
		sim.enemies.clear()
		sim._spawn_areas("office", 0, sim.room.spawns.from_hall)
		check(sim.enemies.size() == 3, "an enemy area places its zombies")
		var at := []
		for e in sim.enemies:
			at.append(Vector2(snappedf(e.x, 0.001), snappedf(e.z, 0.001)))
			check(Geom.inside(sim.room.enemy_areas[0].poly, e.x, e.z), "inside its area")
			for o in sim.room.obstacles:
				check(not Geom.inside(o, e.x, e.z), "not inside furniture")
		spots.append(at)
	check(spots[0] == spots[1], "the same visit puts them in the same spots")
	# A cylinder (a 12-sided footprint) blocks her pill like a box does.
	var s2 := RoomSim.new("office", "from_hall")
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
	# A model prop with an interact id raises its event on X in front of it.
	var s3 := RoomSim.new("office", "from_hall")
	s3.room = s3.room.duplicate(true)
	s3.room.props.append({"name": "term", "pos": [-1.0, 0, 1.0], "size": [0.5, 1.0, 0.5], "model": "assets/models/items/blodex.glb", "interact": "terminal"})
	s3.enemies.clear()
	s3.x = -1.0
	s3.z = 0.3
	s3.fx = 0.0
	s3.fz = 1.0
	s3.step([0])
	s3.step([RoomSim.INTERACT])
	var got := s3.events.filter(func(ev): return ev.type == "interact")
	check(got.size() == 1 and got[0].id == "terminal", "X by an interactable raises its event")


func test_pickup() -> void:
	# The BLODEX Injector in the office shelf (D-057): X in front of it opens the
	# pickup window, the room waits, NO leaves it, YES takes it for good.
	var sim := RoomSim.new("office", "from_hall")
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
	sim.enter("hall", "from_office")
	sim.enter("office", "from_hall")
	check(sim.items.is_empty(), "taken, it stays gone")


func test_hit_stop() -> void:
	# A landed punch freezes her and the zombie for HIT_STOP ticks (D-056), then both go on.
	var sim := RoomSim.new("hall", "start")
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
		var sim := RoomSim.new("hall", "start")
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
	# Put her in front of the zombie, facing it; the five-move combo drops it.
	var sim := RoomSim.new("hall", "start")
	var e = sim.enemies[0]
	sim.x = e.x
	sim.z = e.z + 0.9
	sim.fx = 0.0
	sim.fz = -1.0
	var presses := {0: Buttons.ATTACK, 6: Buttons.ATTACK, 20: Buttons.SPECIAL}
	var hits := 0
	var stunned := false
	for i in 300:
		var m: int = presses.get(i, 0)
		if sim.action == "kick1" and sim.action_t == 3 or sim.action == "kick2" and sim.action_t == 3:
			m = Buttons.SPECIAL
		sim.step([m])
		for ev in sim.events:
			if ev.type == "hit":
				hits += 1
		if e.stun > 0:
			stunned = true
	check(stunned, "a hit staggers the zombie")
	var Zombie = RoomSim.Zombie
	check(hits == 5 and e.lying() and not e.dead, "five hits drop it, the first time not for good (%d hits)" % hits)
	var hp_down: int = e.hp
	var left: int = e.floor_t   # (punches thrown at it while it's down don't count)
	for i in left:
		sim.step([Buttons.ATTACK if i % 30 == 0 and i < left - 60 else 0])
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
	var sim2 := RoomSim.new("hall", "start")
	var e2 = sim2.enemies[0]
	sim2.x = e2.x
	sim2.z = e2.z + 0.9
	sim2.fx = 0.0
	sim2.fz = 1.0
	for i in 40:
		sim2.step([Buttons.ATTACK if i == 0 else 0])
	check(e2.hp == RoomSim.Zombie.HP, "a punch thrown the other way misses")


func test_glass() -> void:
	# The office's holo screen is see-through glass (D-042) in both views; the hall has none.
	var RoomData = load("res://game/rooms/room_data.gd")
	check(RoomData.glass("office", "b").size() == 2 and RoomData.glass("office", "a").size() == 2, "the office views have glass images")
	check(RoomData.glass("hall", "a").is_empty(), "a view without glass has none")
	var sh: Shader = load("res://game/view/shaders/glass.gdshader")
	check(sh != null and sh.get_code().contains("hint_screen_texture"), "the glass shader loads")
	# The director's own glass mask (D-100): cam_<cam>_glassmask.png, used by both shaders.
	check(RoomData.glass_paint("hall", "a") == "" or RoomData.glass_paint("hall", "a").ends_with("cam_a_glassmask.png"), "a hand-painted glass mask is found by its name")
	var bd: Shader = load("res://game/view/shaders/backdrop.gdshader")
	check(bd.get_code().contains("glass_paint") and sh.get_code().contains("glass_paint"), "the backdrop and glass shaders take the hand-painted mask")
	var pi: String = FileAccess.get_file_as_string("res://tools/paint_imports.gd")
	check(pi.contains("_glassmask.png"), "hand-painted masks get the rooms' import settings")
	# Reflections (D-101): cam_<cam>_reflect.png, shown by the backdrop from the mirror view.
	check(RoomData.reflect("hall", "a") == "" or RoomData.reflect("hall", "a").ends_with("cam_a_reflect.png"), "a reflection mask is found by its name")
	check(bd.get_code().contains("mirror_tex") and bd.get_code().contains("reflect_mask") and pi.contains("_reflect.png"), "the backdrop shader takes the reflection mask and the mirror view")
	var rm = load("res://game/rooms/room_main.gd")
	check(rm.LIGHT_LAYER & rm.FIGHTER_LAYER == 0 and rm.LIGHT_LAYER & rm.CATCHER_LAYER == 0, "the lights have a layer of their own for the mirror camera")


func test_dead_stay_dead() -> void:
	# A zombie killed for good isn't there when she comes back (D-043); one only knocked down is.
	var sim := RoomSim.new("hall", "start")
	var e = sim.enemies[0]
	e.getups = 0
	for i in RoomSim.Zombie.HP:
		e.take_hit(sim.x, sim.z, 0.0)
	check(e.dead, "the zombie is dead")
	sim.enter("office", "from_hall")
	sim.enter("hall", "from_office")
	check(sim.enemies.is_empty(), "a dead zombie doesn't come back when she returns")
	var sim2 := RoomSim.new("hall", "start")
	sim2.enter("office", "from_hall")
	sim2.enter("hall", "from_office")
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
