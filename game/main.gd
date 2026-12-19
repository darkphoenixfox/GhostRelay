## GHOST RELAY's app (slice 1): the title with a demo fight behind it, then
## stage 1. It steps the sim at a fixed 60 a second and draws it: the 3D street
## renders into a SubViewport at the window's resolution with 4x MSAA (HD,
## D-014); --gr-pixel brings back the chunky-pixel look of D-008, and
## --gr-sprite is that plus toon shading, ink outlines and held poses (D-016).
## The HUD is drawn on top.
extends Node

const Sim = preload("res://game/sim/sim.gd")
const Bot = preload("res://game/sim/bot.gd")
const Buttons = preload("res://game/sim/buttons.gd")
const Rig = preload("res://game/view/rig.gd")
const Street = preload("res://game/view/street.gd")
const Fx = preload("res://game/view/fx.gd")
const Hud = preload("res://game/view/hud.gd")
const Sounds = preload("res://game/view/sounds.gd")
const Synth = preload("res://core/util/synth.gd")
const Dev = preload("res://core/dev.gd")
const UI = preload("res://core/ui/ui.gd")
const Body = preload("res://game/view/body.gd")
const FighterView = preload("res://game/view/fighter_view.gd")
const PLAYER_BODY := "kunoichi"   # the player's character (D-015); --gr-boxes keeps the box rig

const PIXEL_H := 270          # the world's height in pixels (about; scaled by a whole number)
# The camera (D-016): the arcade framing, fighters about 42% of the screen tall
# with their feet near the bottom; a long lens from a little above, so bodies
# read nearly side-on and the street's depth is a band in the lower quarter.
const CAM_PITCH := 15.0       # degrees down
const CAM_DIST := 16.0        # from the point it looks at
const LOOK_Y := 1.55          # the height it looks at, over the middle of the strip
const FIGHT_Z := -1.5         # the middle of the fighting strip, where the view is Sim.HALF_W wide
const END_SECONDS := 6.0
const ENEMY_NAMES := {"punk": "GR_ENEMY_PUNK"}

var sim: RefCounted
var phase := "title"          # title | play
var _vp: SubViewport
var _world: Node3D
var _cam: Camera3D
var _fx: Node3D
var _hud: Control
var _rigs := {}
var _acc := 0.0
var _time := 0.0
var _end_t := 0.0
var _shake := 0.0
var _view_x := 0.0
var _prev_mask := 0
var _shake_rng := RandomNumberGenerator.new()
var _model: Node3D            # --gr-model=<character>: a part-built body standing in the street (D-013)


func _ready() -> void:
	for s in Sounds.SOUNDS:
		Audio.register_sfx(s, Synth.make(Sounds.SOUNDS[s]))
	_build_view()
	var dev := Dev.new()
	dev.world_viewport = _vp
	add_child(dev)
	get_window().size_changed.connect(_fit)
	_fit()
	if Config.flag("gr-play") or Config.flag("gr-wave"):
		_start_game()
	else:
		_start_demo()


func _build_view() -> void:
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_world = Node3D.new()
	_vp.add_child(_world)
	var we := WorldEnvironment.new()
	we.environment = _environment()
	_world.add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-50, 30, 0)
	moon.light_color = Color(0.55, 0.6, 1.0)
	moon.light_energy = 0.45
	_world.add_child(moon)
	_world.add_child(Street.new())
	_cam = Camera3D.new()
	_cam.keep_aspect = Camera3D.KEEP_WIDTH
	# The fov across the width that shows exactly Sim.HALF_W either side at the fighters.
	_cam.fov = rad_to_deg(2.0 * atan(Sim.HALF_W / CAM_DIST))
	_cam.far = 200.0
	_world.add_child(_cam)
	_fx = Fx.new()
	_world.add_child(_fx)
	if Config.flag("gr-model"):
		_model = Body.new()
		_world.add_child(_model)   # in the tree first: its parts bind to the skeleton there
		_model.build({}, Config.value("gr-model", "kunoichi"))
		_model.rotation_degrees.y = -25.0
	var back := CanvasLayer.new()
	back.layer = 0
	add_child(back)
	var screen := TextureRect.new()
	screen.texture = _vp.get_texture()
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.stretch_mode = TextureRect.STRETCH_SCALE
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if Config.flag("gr-pixel") or Config.flag("gr-sprite") \
			else CanvasItem.TEXTURE_FILTER_LINEAR
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.add_child(screen)
	var front := CanvasLayer.new()
	front.layer = 1
	add_child(front)
	_hud = Hud.new()
	front.add_child(_hud)


func _environment() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color(0.02, 0.01, 0.06)
	psm.sky_horizon_color = Color(0.32, 0.1, 0.34)
	psm.ground_horizon_color = Color(0.2, 0.07, 0.2)
	psm.ground_bottom_color = Color(0.02, 0.01, 0.04)
	psm.sun_angle_max = 0.0
	sky.sky_material = psm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.4, 0.33, 0.6)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.fog_enabled = true
	env.fog_light_color = Color(0.24, 0.1, 0.32)
	env.fog_density = 0.012
	env.fog_sky_affect = 0.25
	env.ssr_enabled = true   # the wet street mirrors the neon (Forward+ only)
	env.ssr_max_steps = 48
	return env


## The world's pixels: the window's size over the nearest whole scale to PIXEL_H.
## HD by default (D-014): the world at the window's own resolution, smoothed.
## --gr-pixel: about PIXEL_H pixels tall, scaled up by a whole number (D-008).
func _fit() -> void:
	var win := get_window().size
	var scale := 1
	Settings.apply_aa(_vp)   # the player's antialiasing (D-342)
	if Config.flag("gr-pixel") or Config.flag("gr-sprite"):
		scale = maxi(1, roundi(win.y / float(PIXEL_H)))
		_vp.msaa_3d = Viewport.MSAA_DISABLED
		_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_vp.size = Vector2i(maxi(64, win.x / scale), maxi(36, win.y / scale))


func _start_demo() -> void:
	sim = Sim.new(1234)
	sim.god = true
	phase = "title"
	_reset_view()
	_hud.show_title(true)


func _start_game() -> void:
	var seed_value := int(Config.value("seed", str(Time.get_ticks_usec() % 1000003)))
	sim = Sim.new(seed_value)
	sim.god = Config.flag("gr-god")
	if Config.flag("gr-wave"):
		sim.start_at_lock(int(Config.value("gr-wave")))
	phase = "play"
	_end_t = 0.0
	_reset_view()
	_hud.show_title(false)
	_hud.message(tr("GR_STAGE_1"), tr("GR_STAGE_1_NAME"), 2.5)
	Audio.play("gr_start")


func _reset_view() -> void:
	for id in _rigs:
		_rigs[id].queue_free()
	_rigs.clear()
	_view_x = sim.cam_x
	_acc = 0.0


func _process(delta: float) -> void:
	_time += delta
	var m: int = PlayerInput.mask(0)
	var start_pressed := (m & Buttons.START) != 0 and (_prev_mask & Buttons.START) == 0
	_prev_mask = m
	if PlayerInput.back_pressed():
		if phase == "title":
			get_tree().quit()
		else:
			_start_demo()
		return
	if phase == "title" and start_pressed:
		_start_game()
	_acc += minf(delta, 0.1)
	while _acc >= Sim.DT:
		_acc -= Sim.DT
		var input: int = m
		if phase == "title" or Config.flag("gr-bot"):
			input = Bot.input(sim, sim.players[0])
		sim.step([input])
		_on_events()
	if sim.phase != "play":
		_end_t += delta
		if _end_t > (3.0 if phase == "title" else END_SECONDS):
			_start_demo()
			_end_t = 0.0
	_draw_world(delta)
	if _model != null:
		_model.position = Vector3(_view_x + 1.8, 0, -1.2)   # stays in view while the demo scrolls
		_model.turn("RightArm", Vector3(1, 0, 0), -60.0 + 25.0 * sin(_time * 3.0))
		_model.turn("RightForeArm", Vector3(1, 0, 0), -40.0 + 30.0 * sin(_time * 3.0 + 1.0))
		_model.turn("Spine1", Vector3(0, 1, 0), 15.0 * sin(_time * 1.5))


func _sound(sfx: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if phase == "play":   # the demo is silent: the title's sounds are its own
		Audio.play(sfx, volume_db, pitch)


func _on_events() -> void:
	var by_id := {}
	for f in sim.players + sim.enemies:
		by_id[f.id] = f
	for ev in sim.events:
		match ev.type:
			"hit":
				var target = by_id.get(ev.to)
				var mine: bool = target != null and target.team == 1
				_fx.hit(Vector3(ev.x, ev.y, -ev.z), ev.heavy, UI.CYAN if mine else UI.RED)
				if _rigs.has(ev.to):
					_rigs[ev.to].flash()
				_shake = maxf(_shake, 0.3 if ev.heavy else 0.12)
				_sound("gr_hit_heavy" if ev.heavy else "gr_hit", 0.0, 0.95 + 0.1 * _shake_rng.randf())
				if target != null and mine:
					_hud.enemy(ENEMY_NAMES.get(target.kind, "GR_ENEMY_PUNK"), target.hp, target.hp_max)
				elif target != null:
					_sound("gr_hurt_player", -3.0)
			"swing":
				_sound("gr_swing_heavy" if ev.heavy else "gr_swing", -6.0)
			"thud":
				_fx.thud(Vector3(ev.x, 0.05, -ev.z))
				_shake = maxf(_shake, 0.15)
				_sound("gr_thud")
			"ko":
				_sound("gr_ko", -2.0)
			"jump":
				_sound("gr_jump", -4.0)
			"land":
				_sound("gr_land", -6.0)
			"windup":
				_sound("gr_windup", -8.0)
			"lock":
				if phase == "play":
					_hud.message(tr("GR_FIGHT"), "", 1.2)
				_sound("gr_lock", -4.0)
			"go":
				if phase == "play":
					_hud.go(true)
				_sound("gr_go")
			"clear":
				if phase == "play":
					_hud.message(tr("GR_STAGE_CLEAR"), tr("GR_BONUS") % ev.bonus, -1.0)
				_sound("gr_clear")
			"over":
				if phase == "play":
					_hud.message(tr("GR_GAME_OVER"), tr("GR_GAME_OVER_SUB"), -1.0, true)
				_sound("gr_over")


func _draw_world(dt: float) -> void:
	var seen := {}
	for f in sim.players + sim.enemies:
		if not f.active or f.gone:
			continue
		seen[f.id] = true
		if not _rigs.has(f.id):
			var r: Node3D
			if f.kind == "player" and not Config.flag("gr-boxes"):
				r = FighterView.new()
				r.sprite_look = Config.flag("gr-sprite")
				_world.add_child(r)
				r.setup(PLAYER_BODY)
			else:
				r = Rig.new()
				r.setup(f.kind)
				_world.add_child(r)
			_rigs[f.id] = r
		_rigs[f.id].show_fighter(f, Sim.ATTACKS, dt, _time)
	for id in _rigs.keys():
		if not seen.has(id):
			_rigs[id].queue_free()
			_rigs.erase(id)
	_view_x = lerpf(_view_x, sim.cam_x, 1.0 - exp(-8.0 * dt))
	_shake = maxf(0.0, _shake - dt * 1.4)
	var off := Vector2(_shake_rng.randf_range(-1, 1), _shake_rng.randf_range(-1, 1)) * _shake * 0.2
	var look := Vector3(_view_x + off.x, LOOK_Y + off.y, FIGHT_Z)
	var p := deg_to_rad(CAM_PITCH)
	_cam.position = look + Vector3(0.0, sin(p), cos(p)) * CAM_DIST
	_cam.look_at(look)
	var pl = sim.players[0]
	_hud.update_player(pl.hp, pl.hp_max, sim.score, dt)
