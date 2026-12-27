# godot --headless --path . res://tests/test.tscn
# Checks the rules of SfxTrigger and records the Master bus to measure levels. Takes about 25 seconds.
extends Node

var failed := 0
var sfx: SfxTrigger
var demo: Node


func _ready() -> void:
	seed(7)
	sfx = load("res://sfx.tscn").instantiate()
	add_child(sfx)
	await get_tree().process_frame
	await _rules()
	await _variation()
	demo = load("res://demo/demo.tscn").instantiate()
	add_child(demo)
	await _levels()
	print("FAILED %d" % failed if failed > 0 else "ALL PASSED")
	demo.sfx.stop_all()
	await _wait(0.3)
	get_tree().quit(mini(failed, 1))


func check(condition: bool, text: String) -> void:
	print("%s %s" % ["ok  " if condition else "FAIL", text])
	if not condition:
		failed += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _event(id: StringName, priority: int, cooldown := 0.0, group := &"") -> SfxEvent:
	var event := SfxEvent.new()
	event.id = id
	event.stream = load("res://sounds/SCIFI_UI_Radar_Ping_01.wav")   # 1.84 s, long enough to stay busy
	event.volume_db = -30.0
	event.priority = priority
	event.cooldown = cooldown
	event.group = group
	return event


func _rules() -> void:
	check(sfx.events.size() == 10, "ten events in sfx.tscn")
	for event in sfx.events:
		check(event.stream != null and event.stream.get_length() > 0.05, "%s has a sound, %.2f s" % [event.id, event.stream.get_length()])
		check(AudioServer.get_bus_index(event.bus) > 0, "%s plays on the %s bus" % [event.id, event.bus])

	var trigger := SfxTrigger.new()
	trigger.voices = 3
	trigger.events = [_event(&"low", 0), _event(&"mid", 1), _event(&"high", 2), _event(&"slow", 9, 0.2),
			_event(&"notice", 3, 0.0, &"alert"), _event(&"alarm", 5, 0.0, &"alert")] as Array[SfxEvent]
	add_child(trigger)
	var reasons: Array[StringName] = []
	trigger.refused.connect(func(_id: StringName, reason: StringName) -> void: reasons.append(reason))

	var first := trigger.play(&"low")
	var second := trigger.play(&"mid")
	trigger.play(&"mid")
	check(trigger.play(&"low") == null and _only(reasons, &"voices"), "three voices busy: an equal or lower priority is refused")
	check(trigger.play(&"high") == first, "a higher priority takes the voice with the lowest priority")
	check(trigger.play(&"high") == second, "then the oldest of the next lowest")
	trigger.stop_all()
	reasons.clear()

	check(trigger.play(&"slow") != null and trigger.play(&"slow") == null and _only(reasons, &"cooldown"), "the second trigger inside the cooldown is refused")
	await _wait(0.25)
	check(trigger.play(&"slow") != null, "after the cooldown it plays again")
	trigger.stop_all()
	reasons.clear()

	var notice := trigger.play(&"notice")
	check(trigger.play(&"alarm") == notice, "the alarm cuts into the notice of the same group")
	check(trigger.play(&"notice") == null and _only(reasons, &"group"), "the notice is refused while the alarm sounds")
	trigger.stop_all()
	trigger.queue_free()


func _variation() -> void:
	var trigger := SfxTrigger.new()
	trigger.voices = 1
	trigger.events = [_event(&"laser", 0)] as Array[SfxEvent]
	add_child(trigger)
	var pitch := [9.0, 0.0]
	var volume := [99.0, -99.0]
	for i in 500:
		trigger.stop_all()
		var player := trigger.play(&"laser")
		pitch = [minf(pitch[0], player.pitch_scale), maxf(pitch[1], player.pitch_scale)]
		volume = [minf(volume[0], player.volume_db + 30.0), maxf(volume[1], player.volume_db + 30.0)]
	check(pitch[0] >= 0.94 and pitch[0] < 0.945 and pitch[1] <= 1.06 and pitch[1] > 1.055, "500 plays: pitch %.3f to %.3f" % pitch)
	check(volume[0] >= -1.5 and volume[0] < -1.4 and volume[1] <= 1.5 and volume[1] > 1.4, "500 plays: volume %.2f to %+.2f dB" % volume)
	trigger.stop_all()
	trigger.queue_free()


func _levels() -> void:
	for test: StringName in [&"laser", &"shield", &"pile"]:
		for plain: bool in [true, false]:
			demo.set_plain(plain)
			var peak := await _record(test)
			print("     %s, %s: asked %d, played %d, loudest %+.1f dB" % [test, "plain players" if plain else "SfxTrigger", demo.asked, demo.played, peak])
			if plain:
				check(demo.played == demo.asked, "plain players play every request")
				if test == &"pile":
					check(peak > 0.0, "and the pile-up goes over 0 dB")
			else:
				check(peak <= -0.9, "SfxTrigger with the limiters stays at or below -1 dB")
				if test == &"shield":
					check(demo.played <= 17, "at most one shield hit per 0.12 s")
			await _wait(1.6)


# Records what leaves the Master bus, after its limiter.
func _record(test: StringName) -> float:
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 4.0
	AudioServer.add_bus_effect(0, capture)
	await _wait(0.1)
	capture.clear_buffer()
	await demo.run_test(test)
	await _wait(0.2)
	var peak := 0.0
	for frame in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	check(capture.get_discarded_frames() == 0, "nothing lost from the recording")
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	return linear_to_db(peak)


func _only(reasons: Array[StringName], reason: StringName) -> bool:
	return reasons.size() == 1 and reasons[0] == reason
