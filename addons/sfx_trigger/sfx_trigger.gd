## Plays named sound events through one small pool of AudioStreamPlayers.
##
##     Sfx.play(&"laser")
##
## Safe to call every frame: each event has its own cooldown, priority and random variation.
class_name SfxTrigger
extends Node

signal played(id: StringName, player: AudioStreamPlayer)
## [param reason] is "cooldown", "group" or "voices".
signal refused(id: StringName, reason: StringName)

@export var events: Array[SfxEvent] = []
## Sounds that can play at the same time.
@export_range(1, 64) var voices: int = 12

var _events: Dictionary = {}        # id -> SfxEvent
var _ready_at: Dictionary = {}      # id -> time in ms when the event may play again
var _pool: Array[AudioStreamPlayer] = []
var _current: Dictionary = {}       # player -> the SfxEvent it plays or played last
var _started: Dictionary = {}       # player -> running number, the lowest is the oldest
var _count: int = 0


func _ready() -> void:
	for event in events:
		if event != null:
			_events[event.id] = event
	for i in voices:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_pool.append(player)


## Returns the player that is used, or null if the event was refused.
func play(id: StringName) -> AudioStreamPlayer:
	var event: SfxEvent = _events.get(id)
	if event == null or event.stream == null:
		push_warning("SfxTrigger: no event with a sound is called '%s'." % id)
		return null

	var now := Time.get_ticks_msec()
	if now < int(_ready_at.get(id, 0)):
		return _refuse(id, &"cooldown")

	var player := _group_player(event.group)
	if player != null and _current[player].priority >= event.priority:
		return _refuse(id, &"group")
	if player == null:
		player = _find_voice(event.priority)
	if player == null:
		return _refuse(id, &"voices")

	player.stop()
	player.stream = event.stream
	player.bus = event.bus
	player.pitch_scale = 1.0 + randf_range(-event.pitch_jitter, event.pitch_jitter)
	player.volume_db = event.volume_db + randf_range(-event.volume_jitter_db, event.volume_jitter_db)
	player.play()

	_count += 1
	_started[player] = _count
	_current[player] = event
	_ready_at[id] = now + int(event.cooldown * 1000.0)
	played.emit(id, player)
	return player


func stop_all() -> void:
	for player in _pool:
		player.stop()
	_ready_at.clear()


func _refuse(id: StringName, reason: StringName) -> AudioStreamPlayer:
	refused.emit(id, reason)
	return null


func _group_player(group: StringName) -> AudioStreamPlayer:
	if group.is_empty():
		return null
	for player in _pool:
		if player.playing and _current[player].group == group:
			return player
	return null


# A free voice, else the oldest one among those with the lowest priority below ours.
func _find_voice(priority: int) -> AudioStreamPlayer:
	var victim: AudioStreamPlayer = null
	for player in _pool:
		if not player.playing:
			return player
		var other: int = _current[player].priority
		if other >= priority:
			continue
		if victim == null or other < _current[victim].priority \
				or (other == _current[victim].priority and _started[player] < _started[victim]):
			victim = player
	return victim
