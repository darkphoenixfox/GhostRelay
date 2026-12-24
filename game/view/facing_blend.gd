## Smooth abrupt facing changes without delaying continuous steering or combat logic.
extends RefCounted

const HIT_BLEND := 0.085
const TURN_THRESHOLD := 0.35
var _target := INF
var _shown := 0.0
var _offset := 0.0
var _elapsed := 0.0
var _duration := 0.0


func step(yaw: float, dt: float, hit := false, falling := false, immediate := false) -> float:
	if immediate or not is_finite(_target):
		_duration = 0.0
	elif absf(angle_difference(_target, yaw)) > TURN_THRESHOLD:
		_offset = angle_difference(yaw, _shown)
		var amount := absf(_offset) / PI
		_duration = lerpf(0.055, 0.13, amount)
		_elapsed = 0.0
		if hit:
			# Let the initial recoil read from behind. Finish sooner on a fall
			# so the body settles along the simulation's knockback axis.
			_duration = lerpf(0.09, 0.18 if falling else 0.26, amount)
			if not falling and amount > 0.5:
				_elapsed = -0.075
	_target = yaw
	_shown = yaw
	if _duration > 0.0:
		_elapsed += dt
		_shown += _offset * (1.0 - smoothstep(0.0, _duration, _elapsed))
		if _elapsed >= _duration:
			_duration = 0.0
	return _shown
