## The panel every window and dialog is drawn on (D-155, the director's
## reference; it replaces D-093's rounded neon tube): a holographic plate with
## straight cut corners, a thin bright frame, a second brighter line outside it
## at the corners, and blue scan-lined glass over the blurred room. Content
## goes in as children, over the glass.
##   var p := NeonPanel.new()                 # a window or dialog
##   var p := NeonPanel.new(NeonPanel.SMALL)  # a panel inside a window
##   var p := NeonPanel.new(NeonPanel.HUD)    # a small plate over the game (the weapon panel)
extends Control

const SHADER = preload("res://game/view/shaders/holo_panel.gdshader")

## [corner cut, frame line, glow, margin, inner frame inset, corner lines, how dark the room under it, glass tint]
const BIG := [26.0, 2.5, 1.0, 36.0, 22.0, true, 0.5, Color(0.03, 0.26, 0.42, 0.66)]
const SMALL := [10.0, 1.5, 0.4, 14.0, 0.0, false, 0.5, Color(0.03, 0.26, 0.42, 0.5)]
const HUD := [16.0, 3.0, 0.9, 30.0, 0.0, true, 0.6, Color(0.02, 0.42, 0.66, 0.6)]

var _glass: ColorRect
var _look: Array


func _init(look: Array = BIG) -> void:
	_look = look
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass = ColorRect.new()
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("cut", look[0])
	m.set_shader_parameter("line", look[1])
	m.set_shader_parameter("glow", look[2])
	m.set_shader_parameter("margin", look[3])
	m.set_shader_parameter("pane", look[4])
	m.set_shader_parameter("brackets", 1.0 if look[5] else 0.0)
	m.set_shader_parameter("dim", look[6])
	m.set_shader_parameter("tint", look[7])
	if look == HUD:
		m.set_shader_parameter("gap", 8.0)
		m.set_shader_parameter("arm", 60.0)
	_glass.material = m
	add_child(_glass)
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
