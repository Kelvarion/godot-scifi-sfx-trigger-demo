## One named sound and the rules for playing it.
class_name SfxEvent
extends Resource

## The name you pass to SfxTrigger.play().
@export var id: StringName
@export var stream: AudioStream
@export var bus: StringName = &"SFX"
@export_range(-40.0, 24.0, 0.1, "suffix:dB") var volume_db: float = 0.0

@export_group("Variation")
## 0.06 plays each trigger between 94 % and 106 % of the original pitch.
@export_range(0.0, 0.5, 0.01) var pitch_jitter: float = 0.06
## 1.5 makes each trigger up to 1.5 dB louder or quieter.
@export_range(0.0, 6.0, 0.1, "suffix:dB") var volume_jitter_db: float = 1.5

@export_group("Limits")
## After a trigger, the same event is refused for this long.
@export_range(0.0, 30.0, 0.01, "suffix:s") var cooldown: float = 0.08
## When every voice is busy, a higher number takes the voice of a lower one.
@export var priority: int = 0
## Only one event of a group sounds at a time. A higher priority cuts in. Empty means no group.
@export var group: StringName
