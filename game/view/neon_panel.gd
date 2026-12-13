## A neon-framed frosted-glass panel (D-093), the look of the game's windows:
## rounded corners, the room behind blurred, a glowing neon tube on the edge,
## small clips holding the tube. Content goes in as children, over the glass.
##   var p := NeonPanel.new()             # the big look (messages, the window)
##   var p := NeonPanel.new(NeonPanel.SMALL)  # a panel inside a window
extends Control

const SHADER = preload("res://game/view/shaders/neon_glass.gdshader")

## [radius, tube, glow, margin, inner pane inset, clips, how dark the room under it]
const BIG := [26.0, 7.0, 1.0, 28.0, 22.0, true, 0.6]
const SMALL := [14.0, 3.0, 0.45, 14.0, 0.0, false, 0.4]

var _glass: ColorRect
var _clips: Control
var _look: Array


func _init(look: Array = BIG) -> void:
	_look = look
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass = ColorRect.new()
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("radius", look[0])
	m.set_shader_parameter("tube", look[1])
	m.set_shader_parameter("glow", look[2])
	m.set_shader_parameter("margin", look[3])
	m.set_shader_parameter("pane", look[4])
	m.set_shader_parameter("dim", look[6])
	_glass.material = m
	add_child(_glass)
	if look[5]:
		_clips = _Clips.new()
		_clips.tube = look[1]
		_clips.radius = look[0]
		add_child(_clips)
	resized.connect(_fit)
	_fit()


## Sizes set before it enters the tree don't send `resized`: fit again then.
func _ready() -> void:
	_fit()


func _fit() -> void:
	var mg: float = _look[3]
	_glass.position = Vector2(-mg, -mg)
	_glass.size = size + Vector2(mg, mg) * 2.0
	(_glass.material as ShaderMaterial).set_shader_parameter("box_size", size)
	if _clips:
		_clips.size = size
		_clips.queue_redraw()


## The small see-through clips on the tube, as in the concept.
class _Clips extends Control:
	var tube := 7.0
	var radius := 26.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := Color(0.82, 0.92, 1.0, 0.55)
		var e := Color(1, 1, 1, 0.7)
		var long := tube + 10.0
		var short := 9.0
		var xs := [radius + 70.0, size.x - radius - 70.0]
		for x in xs:
			for y in [0.0, size.y]:
				var r := Rect2(x - short * 0.5, y - long * 0.5, short, long)
				draw_rect(r, c)
				draw_rect(r, e, false, 1.0)
		for y in [size.y * 0.28, size.y * 0.72]:
			for x in [0.0, size.x]:
				var r := Rect2(x - long * 0.5, y - short * 0.5, long, short)
				draw_rect(r, c)
				draw_rect(r, e, false, 1.0)
