extends SceneTree

class RoutingProbe extends "res://core/audio.gd":
	var speaker_calls := 0
	var main_calls := 0
	var available := true

	func dualsense_active() -> bool:
		return true

	func _speaker_sample(_stream: AudioStream, _level: float, _pitch: float) -> bool:
		speaker_calls += 1
		return available

	func play(_sfx: String, _level: float = 0.0, _pitch: float = 1.0) -> void:
		main_calls += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var feedback = ClassDB.instantiate("RelayFeedback")
	assert(feedback != null and feedback.has_method("update_pad"))
	feedback.update_pad(-1, 0)
	var audio = root.get_node("Audio")
	assert(audio._pools.beep.size() == 9)
	for wav in audio._pools.beep:
		assert(wav.format == AudioStreamWAV.FORMAT_16_BITS and not wav.stereo and wav.mix_rate == 48000)
		assert(not feedback.play_beep(wav.data, 0.3, 1.0))
	assert(audio.play_pool("beep", -80.0) >= 0)
	var probe := RoutingProbe.new()
	probe.register_pool("beep", audio._pools.beep)
	probe.play_pool("beep", -8.0)
	assert(probe.main_calls == 1 and probe.speaker_calls == 0)
	probe.terminal_beep(-15.0, 0.9)
	assert(probe.main_calls == 1 and probe.speaker_calls == 1)
	probe.available = false
	probe.terminal_beep(-8.0)
	assert(probe.main_calls == 2 and probe.speaker_calls == 2)
	probe.danger_heartbeat()
	assert(probe.main_calls == 2 and probe.speaker_calls == 3)
	var beat = load("res://assets/sfx/danger_heartbeat.wav")
	assert(beat.format == AudioStreamWAV.FORMAT_16_BITS and not beat.stereo and beat.mix_rate == 48000 and beat.get_length() < 0.6)
	probe.free()
	var room = load("res://game/rooms/room_main.gd").new()
	room.sim = room.RoomSim.new("training", "practice")
	for hp in [0, 1, 25, 26, 100]:
		room.sim.hp = hp
		assert(room._heartbeat_interval_ms() == {0:0, 1:600, 25:750, 26:0, 100:0}[hp])
	room.sim.hp = 10
	room.sim.menu = true
	assert(room._heartbeat_interval_ms() == 0)
	room.sim.menu = false
	room._combat_rumble_until = 2000
	for t in [1000, 1054, 1055, 1304, 1305]:
		room._heartbeat_tick(t, 750)
		assert(room._beat_pulse == int(t >= 1055) + int(t >= 1305))
	for t in [1000, 1054, 1055, 1169, 1170, 1304, 1305, 1389, 1390]:
		var bright: bool = (t >= 1055 and t < 1170) or (t >= 1305 and t < 1390)
		assert(room._heartbeat_light(t) == (0 if bright else 8))
	room._heartbeat_tick(1400, 0)
	assert(room._heartbeat_light(1400) == 0)
	assert(room._next_heartbeat_ms == 0 and room._beat_start_ms == -1)
	room.sim.hp = 100
	room.sim._store("handgun")
	room.sim.equipped = "handgun"
	room.sim.aiming = true
	assert(room._gun_feedback() == 5)
	assert(room._trigger_input(0, 1.0) == 0)
	assert(room._trigger_input(0, 0.0) == 0)
	assert(room._trigger_input(0, 0.56) == room.Buttons.ATTACK)
	assert(room._trigger_input(0, 1.0) == 0)
	room.sim._store("shotgun")
	room.sim.equipped = "shotgun"
	assert(room._gun_feedback() == 6)
	room._trigger_input(0, 0.0)
	assert(room._trigger_input(0, 0.56) == 0)
	assert(room._trigger_input(0, 0.7) == room.Buttons.ATTACK)
	room.sim.menu = true
	assert(room._gun_feedback() == 0)
	room.free()
	print("DualSense checks passed")
	quit()
