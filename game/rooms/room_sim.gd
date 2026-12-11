## The fixed-camera game's rules (D-021): pure logic, 60 ticks a second, one
## input bitmask per player, same inputs = same game (state_hash()).
##
## Movement is camera-relative (director's choice): the stick pushes toward
## where you want to go on screen. When the camera cuts, the old camera's
## directions hold until the stick changes, so a cut never turns you round.
## The body turns smoothly toward where it walks. It stays on the room's floor
## and out of its obstacles. Walking into a door's zone takes you through:
## DOOR_TICKS of fade, the room changes halfway.
extends RefCounted

const Buttons = preload("res://game/sim/buttons.gd")
const RoomData = preload("res://game/rooms/room_data.gd")
const Geom = preload("res://game/rooms/geom.gd")

const DT := 1.0 / 60.0
const WALK := 1.07           # m/s; the slow-walk clip's planted foot moves at this (D-022, slowed D-023)
const RUN := 3.55            # m/s, holding RUN (R1 / Shift); the run clip's stride
const RADIUS := 0.28         # the body's footprint
const TURN := 0.22           # how much of the way to its heading the body turns each tick
const DOOR_TICKS := 40
const DIRS := Buttons.UP | Buttons.DOWN | Buttons.LEFT | Buttons.RIGHT

var room: Dictionary
var room_id := ""
var tick := 0
var x := 0.0
var z := 0.0
var fx := 0.0                # facing, a unit vector on the floor
var fz := 1.0
var moving := false
var running := false
var cam := 0                 # the camera in use (its index in room.cameras)
var hold_cam := -1           # the camera whose directions the held stick follows
var hold_mask := 0
var door_t := 0              # counts down through a door
var door: Dictionary = {}
var events: Array = []


func _init(start_room: String = "hall", spawn: String = "start") -> void:
	enter(start_room, spawn)


## Puts the player in `id` at spawn point `spawn`.
func enter(id: String, spawn: String) -> void:
	room = RoomData.load_room(id)
	room_id = id
	var s: Array = room.spawns[spawn]
	x = s[0]
	z = s[1]
	# Yaw (degrees, 0 = toward +z) as a vector, without trig: the four room axes and between.
	var yaw := int(s[2]) % 360
	var dirs := {0: [0.0, 1.0], 90: [1.0, 0.0], 180: [0.0, -1.0], 270: [-1.0, 0.0]}
	var f: Array = dirs.get((yaw + 360) % 360, [0.0, 1.0])
	fx = f[0]
	fz = f[1]
	moving = false
	cam = _camera_at(-1)
	hold_cam = -1
	hold_mask = 0
	events.append({"type": "room", "id": id})


func step(inputs: Array) -> void:
	events.clear()
	tick += 1
	var m: int = inputs[0] if inputs.size() > 0 else 0
	if door_t > 0:
		door_t -= 1
		if door_t == DOOR_TICKS / 2:
			enter(door.to, door.spawn)
		moving = false
		running = false
		return
	_move(m)
	var c := _camera_at(cam)
	if c != cam:
		cam = c
		events.append({"type": "cut", "cam": c})
	for d in room.doors:
		if Geom.inside(d.zone, x, z):
			door = d
			door_t = DOOR_TICKS
			events.append({"type": "door", "to": d.to})
			break


func _move(m: int) -> void:
	var dirs := m & DIRS
	running = false
	if dirs == 0:
		moving = false
		hold_mask = 0
		hold_cam = -1
		return
	if dirs != hold_mask or hold_cam < 0:
		hold_mask = dirs
		hold_cam = cam
	var sx := (1.0 if m & Buttons.RIGHT else 0.0) - (1.0 if m & Buttons.LEFT else 0.0)
	var sy := (1.0 if m & Buttons.UP else 0.0) - (1.0 if m & Buttons.DOWN else 0.0)
	var basis := camera_basis(hold_cam)
	var wx: float = basis[0] * sx + basis[2] * sy
	var wz: float = basis[1] * sx + basis[3] * sy
	var ln := sqrt(wx * wx + wz * wz)
	if ln < 0.001:
		moving = false
		return
	wx /= ln
	wz /= ln
	moving = true
	running = (m & Buttons.RUN) != 0
	# Turn toward the heading; straight behind turns through the side first.
	if fx * wx + fz * wz < -0.9:
		var t := fx
		fx = -fz
		fz = t
	fx += (wx - fx) * TURN
	fz += (wz - fz) * TURN
	var fl := sqrt(fx * fx + fz * fz)
	fx /= fl
	fz /= fl
	var speed := RUN if running else WALK
	var nx := x + wx * speed * DT
	var nz := z + wz * speed * DT
	for i in 3:
		var p: Array = Geom.push_out(room.floor, nx, nz, RADIUS)
		nx = p[0]
		nz = p[1]
		for o in room.obstacles:
			p = Geom.push_out(o, nx, nz, RADIUS)
			nx = p[0]
			nz = p[1]
	var blocked := not Geom.inside(room.floor, nx, nz)
	for o in room.obstacles:
		if Geom.inside(o, nx, nz):
			blocked = true
	if not blocked:
		x = nx
		z = nz


## A camera's screen right and screen up as directions on the floor: [rx, rz, ux, uz].
func camera_basis(i: int) -> Array:
	var c: Dictionary = room.cameras[i]
	var ux: float = c.look[0] - c.pos[0]
	var uz: float = c.look[2] - c.pos[2]
	var ln := sqrt(ux * ux + uz * uz)
	if ln < 0.001:
		return [1.0, 0.0, 0.0, -1.0]
	ux /= ln
	uz /= ln
	return [-uz, ux, ux, uz]


## The camera for where the player stands: the current one while its zone
## still holds the player, else the first whose zone does.
func _camera_at(current: int) -> int:
	if current >= 0 and Geom.inside(room.cameras[current].zone, x, z):
		return current
	for i in room.cameras.size():
		if Geom.inside(room.cameras[i].zone, x, z):
			return i
	return maxi(current, 0)


func state_hash() -> int:
	return hash([room_id, tick, snappedf(x, 0.0001), snappedf(z, 0.0001), snappedf(fx, 0.0001),
		snappedf(fz, 0.0001), cam, hold_cam, door_t, running])
