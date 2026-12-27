# Level of the Master bus, with the 0 dB line that no output may cross.
extends Control

const FLOOR_DB := -36.0
const TOP_DB := 18.0

var level := -80.0
var loudest := -80.0


func _process(delta: float) -> void:
	var now := maxf(AudioServer.get_bus_peak_volume_left_db(0, 0), AudioServer.get_bus_peak_volume_right_db(0, 0))
	loudest = maxf(loudest, now)
	level = maxf(now, level - 40.0 * delta)
	queue_redraw()


func _draw() -> void:
	var zero := _x(0.0)
	draw_rect(Rect2(0, 0, size.x, 22), Color("0b0f14"))
	draw_rect(Rect2(0, 0, minf(_x(level), zero), 22), Color("5ed1c0"))
	if level > 0.0:
		draw_rect(Rect2(zero, 0, _x(level) - zero, 22), Color("ff6a55"))
	if loudest > FLOOR_DB:
		draw_rect(Rect2(_x(loudest) - 1.0, 0, 3, 22), Color("ff6a55") if loudest > 0.0 else Color("e6edf1"))
	var font := get_theme_default_font()
	for db: int in [-36, -24, -12, 0, 12]:
		var x := _x(db)
		draw_line(Vector2(x, 24), Vector2(x, 30), Color("8c9ba7"), 1.0)
		var text := "%d dB" % db
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, Vector2(clampf(x - width / 2.0, 0.0, size.x - width), 45), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13,
				Color("e6edf1") if db == 0 else Color("8c9ba7"))
	draw_line(Vector2(zero, -4), Vector2(zero, 24), Color("e6edf1"), 1.0)


func _x(db: float) -> float:
	return clampf(remap(db, FLOOR_DB, TOP_DB, 0.0, size.x), 0.0, size.x)
