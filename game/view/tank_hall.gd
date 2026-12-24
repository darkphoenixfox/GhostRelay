## Live containment equipment. The plinths, landing, camera and release timer
## belong to the room. No combat body exists until the release event fires.
extends Node3D

const Glass = preload("res://game/view/shaders/vat.gdshader")
const ZombieView = preload("res://game/view/zombie_view.gd")
const ItemView = preload("res://game/view/item_view.gd")
const BREAK := 1.02
const LAND := 1.96
var config: Dictionary
var _linked: Array = []

var _glass: ShaderMaterial
var _actor: Node3D
var _origin: Vector3
var _landing: Vector3
var _exit := Vector3.RIGHT
var _facing := 0.0
var _alarm: StandardMaterial3D
var _pool: MeshInstance3D
var _fragments: Array = []
var _steel := _metal("778383",.72)
var _seal := _metal("1c252a",.38)
var _teal := _metal("144643",.52)
var _lamp := _metal("80c9ce",.0,.48)
var _open := false
var _settled := false
var _duration := 2.4


func _metal(hex: String, metallic: float, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.metallic = metallic
	m.roughness = .33
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = glow
	return m


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.position = pos
	part.layers = 1 | ItemView.FIXED_LAYER
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part


func _ring(vat: Node3D, y: float, r: float, h: float, mat: Material, taper := 0.0) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = r+taper
	shape.bottom_radius = r
	shape.height = h
	shape.radial_segments = 48
	shape.rings = 0
	if mat is ShaderMaterial:
		shape.cap_top = false
		shape.cap_bottom = false
	_part(vat, shape, Vector3.UP*y, mat)


func _bar(vat: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _part(vat, box, pos, mat)


func setup(sim) -> void:
	var group: Dictionary = sim.room.get("containment", {})
	var occupied := {}
	for pair in group.get("linked", []):
		var other = get_script().new()
		add_child(other)
		_linked.append(other)
		occupied[pair.subject] = other
		other._configure(sim, pair)
	_configure(sim, group)
	var number := 0
	for p in sim.room.props:
		if not p.get("vessel", false):
			continue
		number += 1
		var owner_view = occupied.get(p.name, self)
		owner_view._build_vat(p, number)
	_prepare_actor(sim)
	for other in _linked:
		other._prepare_actor(sim)
	update_scene(sim)


func _configure(sim, pair: Dictionary) -> void:
	config = sim.room.get("containment", {}).merged(pair, true)
	_alarm = _metal("ffa344",.1,1.4)
	for ev in sim.room.get("events", []):
		for a in ev.do:
			if a.get("do") == "timer" and a.get("timer") == config.get("timer",""):
				_duration = float(a.seconds)


func _build_vat(p: Dictionary, number: int) -> void:
	var vat := Node3D.new()
	add_child(vat)
	vat.position = Vector3(p.pos[0],p.size[1]+p.pos[1],p.pos[2])
	var subject: bool = p.name == config.get("subject","")
	var side := -1.0 if vat.position.x > 0 else 1.0
	var glass := ShaderMaterial.new()
	glass.shader = Glass
	glass.set_shader_parameter("phase", number*19.7)
	glass.set_shader_parameter("level", .983+.007*sin(number*1.6))
	if subject:
		_origin = vat.position
		_glass = glass
		glass.set_shader_parameter("occupied",true)
	_ring(vat,1.5,.68,2.50,glass)
	for end in 2:
		var y := 3.0*end
		var s := 1.0-2.0*end
		_ring(vat,y+s*.09,.79,.18,_seal)
		_ring(vat,y+s*.19,.77,.08,_steel)
		_ring(vat,y+s*.242,.718,.034,_teal)
		_ring(vat,y+s*.269,.691,.024,_alarm if subject else _lamp)
		_ring(vat,y+s*.284,.628,.012,_teal)
		_ring(vat,y+s*.295,.39,.015,_seal)
	_ring(vat,3.07,.69,.14,_steel,-.14)
	_ring(vat,3.2,.35,.13,_seal)
	_ring(vat,3.93,.19,1.4,_steel)
	_ring(vat,3.41,.24,.1,_teal)
	for k in [-1,1]:
		_bar(vat,Vector3(-side*.43,1.5,k*.553),Vector3(.095,2.6,.11),_steel)
		_bar(vat,Vector3(-side*.378,1.5,k*.553),Vector3(.014,2.5,.036),_lamp)
	_bar(vat,Vector3(-side*.723,1.5,0),Vector3(.13,2.6,.36),_seal)
	var plate := _bar(vat,Vector3(side*.71,.18,0),Vector3(.18,.36,.53),_seal)
	var label := Label3D.new()
	label.font = preload("res://assets/fonts/oxanium.ttf")
	label.font_size = 58
	label.pixel_size = .0024
	label.text = "V / %02d" % number
	label.modulate = Color("ffc279" if subject else "acf6ed")
	label.rotation.y = side*PI*.5
	label.position.x = side*.093
	plate.add_child(label)


func _prepare_actor(sim) -> void:
	if not _glass:
		return
	for e in sim.room.enemies:
		if e.get("id") != config.enemy:
			continue
		_landing = Vector3(e.pos[0],0,e.pos[1])
		var offset := (_landing - _origin) * Vector3(1, 0, 1)
		if not offset.is_zero_approx():
			_exit = offset.normalized()
		_glass.set_shader_parameter("breach_angle", atan2(_exit.z, _exit.x))
		_open = sim.killed.get(sim.room_id,[]).has(sim.room.enemies.find(e)) or sim.vars.get(config.state,0) == 2
		if not _open:
			var body = preload("res://game/rooms/zombie.gd").new(e)
			var actor := ZombieView.new()
			_facing = atan2(body.fx, body.fz)
			actor.base = body.base
			actor.look = body.look
			actor.model = body.body
			add_child(actor)
			_actor = actor
		var puddle := ImmediateMesh.new()
		puddle.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		puddle.surface_set_normal(Vector3.UP)
		for i in 96:
			puddle.surface_add_vertex(Vector3.ZERO)
			for j in [i,i+1]:
				var a: float = j*TAU/96
				var r := .86+.12*sin(5*a)+.08*cos(9*a)+.045*sin(19*a)
				puddle.surface_add_vertex(Vector3(cos(a),0,sin(a))*r)
		puddle.surface_end()
		var wet := ShaderMaterial.new()
		wet.shader = preload("res://game/view/shaders/vat_spill.gdshader")
		var spill := _origin + _exit * minf(1.82, offset.length())
		spill.y = .009
		_pool = _part(self, puddle, spill, wet)
		_pool.rotation.y = atan2(_exit.x, _exit.z)
		_pool.visible = false
		break


func _burst() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 702 + str(config.subject).hash()
	var shard := PrismMesh.new()
	shard.size = Vector3(.075,.16,.012)
	var drop := SphereMesh.new()
	drop.radius = .025
	drop.height = .115
	var ice := _metal("9ebfc4",.6,.2)
	var fluid := _metal("65a9af",.25,.25)
	for i in 114:
		var water := i >= 54
		var across := _exit.cross(Vector3.UP)
		var start := _origin + _exit * .56 + Vector3.UP * rng.randf_range(.43, 2.65) + across * rng.randf_range(-.34, .34)
		var m := _part(self,drop if water else shard,start,fluid if water else ice)
		m.scale *= rng.randf_range(.29,1.15)
		var velocity := _exit * rng.randf_range(1.2, 4.7) + Vector3.UP * rng.randf_range(-1.6, 2.3) + across * rng.randf_range(-2.8, 2.8)
		_fragments.append([m,start,velocity,rng.randf_range(-15,15),water])


func update_scene(sim) -> void:
	for other in _linked:
		other.update_scene(sim)
	if not _glass or not _pool or _settled:
		return
	var state := int(sim.vars.get(config.state,0))
	var t := _duration-float(sim.timers.get(config.get("timer",""),0))/60.0 if state == 1 else (_duration if _open or state == 2 else -1.0)
	var age := t-BREAK
	_glass.set_shader_parameter("charge",smoothstep(.41,.54,t))
	_glass.set_shader_parameter("opening",smoothstep(0,.1,age))
	_glass.set_shader_parameter("level",.983-1.03*smoothstep(.0,.65,age))
	_alarm.emission = Color("ff4522") if t >= 0 else Color("ffaa32")
	_alarm.emission_energy_multiplier = 1.2+.65*sin(sim.tick*.13)
	if age >= 0.0:
		_pool.visible = true
		_pool.material_override.set_shader_parameter("age", age)
		_pool.scale = Vector3(.85,1,1.24)*maxf(.001,smoothstep(.1,1.25,age))
		if not _open:
			_open = true
			_burst()
		for f in _fragments:
			var velocity: Vector3 = f[2]
			var m: MeshInstance3D = f[0]
			var p: Vector3 = f[1]+velocity*age+Vector3.DOWN*4.905*age*age
			m.rotation = Vector3(age*f[3],velocity.x*age,age*9)
			if p.y < .015:
				if f[4]:
					m.visible = false
				else:
					m.rotation.x = PI*.5
					m.rotation.z = 0
					p.y = .016
					var end := (velocity.y+sqrt(velocity.y*velocity.y+19.62*(f[1].y-.015)))/9.81
					p.x = f[1].x+velocity.x*end
					p.z = f[1].z+velocity.z*end
			m.position = p
	if state == 2 or (_open and not _actor):
		# The resting fragments remain in the scene without further integration.
		_fragments.clear()
		_settled = true
	if not _actor:
		return
	if state == 2:
		_actor.queue_free()
		_actor = null
		return
	var leap := clampf(age/(LAND-BREAK),0,1)
	var phase: float = sim.tick * .024
	var suspension := 1.0 - smoothstep(0, .21, t)
	var launch := _origin + Vector3.UP * (.46 + .12 * suspension + .045 * sin(phase))
	# The flip clip already supplies most of the lift.
	_actor.position = launch.lerp(_landing,leap)+Vector3.UP*1.35*leap*(1.0-leap)
	_actor.rotation.y = lerp_angle(atan2(_exit.x, _exit.z), _facing, smoothstep(1.6, 2.34, t))
	_actor.show_contained(t, phase)
