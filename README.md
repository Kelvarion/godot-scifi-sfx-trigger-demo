# Sci-fi SFX trigger demo for Godot 4

Sound effects that do not clip, do not sound like a machine gun and do not repeat every frame. One small GDScript,
ten sci-fi and UI sounds, and a screen where you can compare it with plain `AudioStreamPlayer` nodes.

If this saved you an hour, a quick star rating or 1-line comment on our itch.io page helps a tiny indie studio show up in search.
[Rate or comment on itch.io](https://kelvarion.itch.io/free-sci-fi-sound-effects-for-games)

The sounds are ten of the 789 in our paid libraries: [Sci-Fi & Tactical SFX, 314 sounds](https://kelvarion.itch.io/sci-fi-tactical-sfx?utm_source=godot-sfx-demo) | [all three libraries, 789 sounds](https://itch.io/s/247290/complete-indie-sfx-bundle-789-game-sounds?utm_source=godot-sfx-demo)

**Listen in your browser:** [20 free sounds from the sci-fi library](https://kelvarionworks.com/assets/sound-previews/sci-fi-tactical-sfx/?utm_source=github)

![The demo after the crowded fight test](docs/demo.png)

Tested on Godot 4.3, 4.7.2 and 4.8 (standard build, Windows).

## Try it

Open `project.godot` and press F5. Keys `1` to `0` play the sounds, Tab switches between the script and plain players,
`Q`, `W` and `E` start the two-second tests. Turn your volume down before you run them through plain players.

| Test, 2 seconds | Plain players | SfxTrigger |
| --- | --- | --- |
| Shield hit asked for 60 times a second | 120 played, +10.6 dB | 15 played, -4.7 dB |
| Lasers, explosions, shield hits and an alarm | 160 played, about +16 dB | 31 played, -1.0 dB |

Loudest sample leaving the Master bus, measured in Godot 4.8. Everything above 0 dB is cut off by the sound card output,
and you hear that as a crackle. Your numbers will differ a little, because pitch and volume vary at random.

## The three problems

**Many sounds at once clip.** Sounds add up, and past 0 dB the output distorts. `audio_buses.tres` has an SFX bus with a
hard limiter at -4 dB and a Master bus with one at -1 dB. Interface sounds and alarms have a UI bus of their own, so the
SFX limiter does not turn them down when a fight gets loud.

**The same shot ten times a second sounds like a machine gun.** Each trigger gets its own pitch (up to 6 % higher or
lower) and volume (up to 1.5 dB louder or quieter).

```gdscript
player.pitch_scale = 1.0 + randf_range(-event.pitch_jitter, event.pitch_jitter)
player.volume_db = event.volume_db + randf_range(-event.volume_jitter_db, event.volume_jitter_db)
```

**A shield under fire asks for its sound every frame.** Each event has a cooldown, a priority and an optional group:

- Inside the cooldown, the same event is refused.
- When all voices are busy, an event may take the voice of a lower priority, never of an equal or higher one.
- Only one event of a group plays at a time. Here the alarm cuts off a radio message, and no message starts over an alarm.

## Add it to your game

1. Copy `addons/sfx_trigger/` and `audio_buses.tres` into your project.
2. Project Settings > Audio > Buses: set `audio_buses.tres` as the default bus layout. If you have a layout already, add
   an SFX and a UI bus to it, with the limiters on SFX and Master.
3. Make a scene with one `SfxTrigger` node and fill its `events` list with `SfxEvent` resources, or copy `sfx.tscn` and
   `sounds/` and change those.
4. Project Settings > Globals > Autoload: add that scene under the name `Sfx`.

```gdscript
Sfx.play(&"laser")

if Sfx.play(&"alarm") == null:
	pass # refused: on cooldown, its group is taken, or all voices are busy
```

The signals `played` and `refused` tell you what happened and why, which helps when you tune the cooldowns.

## What Godot has built in

If you only need random pitch and volume, `AudioStreamRandomizer` does that without a script. `max_polyphony` on a player
limits how many copies overlap. Cooldowns, priorities and groups are what this script adds. It plays without a position;
for sounds in a 2D or 3D level, the same rules work with `AudioStreamPlayer2D` or `AudioStreamPlayer3D` in the pool.

## Tests

`godot --headless --path . res://tests/test.tscn` checks the rules and records the Master bus to measure the levels above.

## License

Code: [MIT](LICENSE). The ten sounds: free to use in your own games, no credit needed, but not to be shared as sound
files or packs. See [sounds/LICENSE.txt](sounds/LICENSE.txt).
