extends Node3D
## A surface-mounted bolt exists only on the side that releases it.
## "plate" identifies the obstructed face in the editor and draws nothing.
const STEEL := Color("aabac1")
const IRON := Color("293641")
const SAFETY := Color("ef9a22")
var door: Dictionary
var bar: Node3D
var locked: bool

static func fits(d: Dictionary) -> bool:
	return d.get("bolt", "") == "release"

func setup(sim, d: Dictionary) -> void:
	door = d
	# The first edge of the interaction zone lies on the wall.
	var a := Vector3(d.zone[0][0], 0, d.zone[0][1])
	var b := Vector3(d.zone[1][0], 0, d.zone[1][1])
	var inward := (Vector3(d.zone[3][0], 0, d.zone[3][1]) - a).normalized()
	position = (a+b)*.5 + inward*.104 + Vector3.UP*1.03
	rotation.y = atan2(inward.x, inward.z)
	if d.has("hatch"):
		position.y = .84
		if d.look.get("hinge", 0) > 360:
			scale.x = -1.0
	_part(self, .10,.0,.0, .87,.25,.034, IRON)
	_part(self, .59,.0,.0, .15,.26,.045, IRON)
	for x in [-.27,.14,.44,.59]:
		for y in [-.085,.085]:
			_part(self, x,y,.024, .034,.034,.027, STEEL)
	bar = Node3D.new()
	add_child(bar)
	_part(bar, .24,0,.057, .80,.08,.063, STEEL)
	_part(bar, .24,0,.12, .05,.05,.1, IRON)
	_part(bar, .24,-.088,.17, .066,.247,.067, SAFETY)
	_part(bar, .24,-.208,.17, .073,.033,.075, IRON)
	for x in [-.155,.4,.59]:
		_part(self, x,0,.071, .084,.154,.104, SAFETY)
		_part(self, x,0,.126, .037,.106,.008, IRON)
	locked = sim._locked(d)
	bar.position.x = 0 if locked else -.31

func update_lock(sim) -> void:
	var now: bool = sim._locked(door)
	if locked != now:
		locked = now
		bar.position.x = 0 if locked else -.31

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
	piece.position = Vector3(x,y,z)
	parent.add_child(piece)
