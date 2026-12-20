extends Node3D
## Hardware follows the authored threshold. The back has a through-bolted
## plate and a witness slot, while the handle is only on the release side.
const RELEASE := {
	"lz_service": "lz_hall",
	"lz_pharmacy": "lz_north_b4",
	"lt_orison_post": "lt_server_cafe",
	"mt_rnd_lab": "mt_atrium",
}
const STEEL := Color("aabac1")
const IRON := Color("293641")
const SAFETY := Color("ef9a22")
var door: Dictionary
var bar: Node3D
var direction: float
var locked: bool

static func fits(room: String, d: Dictionary) -> bool:
	return RELEASE.get(room) == d.to or RELEASE.get(d.to) == room

func setup(sim, d: Dictionary) -> void:
	door = d
	var front: bool = RELEASE.get(sim.room_id) == d.to
	direction = 1.0 if front else -1.0
	# The first edge of the interaction zone lies on the wall.
	var a := Vector3(d.zone[0][0], 0, d.zone[0][1])
	var b := Vector3(d.zone[1][0], 0, d.zone[1][1])
	var inward := (Vector3(d.zone[3][0], 0, d.zone[3][1]) - a).normalized()
	position = (a+b)*.5 + inward*.104 + Vector3.UP*1.03
	rotation.y = atan2(inward.x, inward.z)
	_part(self, .10,.0,.0, .87,.25,.034, IRON)
	_part(self, .59,.0,.0, .15,.26,.045, IRON)
	for x in [-.27,.14,.44,.59]:
		for y in [-.085,.085]:
			_part(self, x,y,.024, .034,.034,.027, STEEL)
	bar = Node3D.new()
	add_child(bar)
	_part(bar, .24,0,.057, .80,.08,.063, STEEL if front else SAFETY)
	if front:
		_part(bar, .24,0,.12, .05,.05,.1, IRON)
		_part(bar, .24,-.088,.17, .066,.247,.067, SAFETY)
		_part(bar, .24,-.208,.17, .073,.033,.075, IRON)
	for x in [-.155,.4,.59]:
		_part(self, x,0,.071, .084,.154,.104, SAFETY if front else IRON)
		_part(self, x,0,.126, .037,.106,.008, IRON if front else STEEL)
	locked = sim._locked(d)
	bar.position.x = 0 if locked else -.31*direction

func update_lock(sim) -> void:
	var now: bool = sim._locked(door)
	if locked != now:
		locked = now
		bar.position.x = 0 if locked else -.31*direction

func _part(parent: Node3D, x: float,y: float,z: float, w: float,h: float,d: float, color: Color) -> void:
	var piece := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(w,h,d)
	var surface := StandardMaterial3D.new()
	surface.albedo_color = color
	surface.metallic = .38
	surface.roughness = .39
	shape.material = surface
	piece.mesh = shape
	piece.layers = 1 | preload("res://game/view/item_view.gd").FIXED_LAYER
	piece.position = Vector3(x*direction,y,z)
	parent.add_child(piece)
