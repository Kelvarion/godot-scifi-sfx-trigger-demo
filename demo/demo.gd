# Ten sounds and three stress tests. Every test runs through SfxTrigger or through plain
# AudioStreamPlayers, so you can hear and read the difference.
extends Control

const INK := Color("10151c")
const PANEL := Color("1a232d")
const PANEL_HOVER := Color("243140")
const TEXT := Color("e6edf1")
const DIM := Color("9dabb6")
const AMBER := Color("ffb84d")
const RED := Color("ff6a55")

const Meter := preload("res://demo/meter.gd")

var plain := false
var asked := 0
var played := 0
var running := false

@onready var sfx: SfxTrigger = $Sfx

var _mode_buttons: Array[Button] = []
var _asked_label: Label
var _played_label: Label
var _loudest_label: Label
var _verdict: Label
var _meter: Control


func _ready() -> void:
	RenderingServer.set_default_clear_color(INK)
	_build()
	set_plain(false)


func _process(_delta: float) -> void:
	_asked_label.text = str(asked)
	_played_label.text = str(played)
	var loudest: float = _meter.loudest
	_loudest_label.text = "-" if loudest < -70.0 else "%+.1f dB" % loudest
	_loudest_label.add_theme_color_override("font_color", RED if loudest > 0.0 else TEXT)
	_verdict.text = "Over 0 dB: the output clips." if loudest > 0.0 else ""


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key := (event as InputEventKey).keycode
	if key >= KEY_0 and key <= KEY_9:
		request(sfx.events[(key - KEY_0 + 9) % 10].id)
	elif key == KEY_TAB:
		set_plain(not plain)
	elif key == KEY_Q:
		run_test(&"laser")
	elif key == KEY_W:
		run_test(&"shield")
	elif key == KEY_E:
		run_test(&"pile")


# The one place where sounds are asked for.
func request(id: StringName) -> void:
	asked += 1
	if plain:
		_play_plain(id)
		played += 1
	elif sfx.play(id) != null:
		played += 1


# What many projects start with: a new player per sound, straight to Master.
func _play_plain(id: StringName) -> void:
	for event: SfxEvent in sfx.events:
		if event.id == id:
			var player := AudioStreamPlayer.new()
			player.stream = event.stream
			player.volume_db = event.volume_db
			player.finished.connect(player.queue_free)
			add_child(player)
			player.play()


func set_plain(value: bool) -> void:
	plain = value
	AudioServer.set_bus_effect_enabled(0, 0, not plain)
	_mode_buttons[0].button_pressed = not plain
	_mode_buttons[1].button_pressed = plain
	reset()


func reset() -> void:
	asked = 0
	played = 0
	_meter.loudest = -80.0


func run_test(test: StringName) -> void:
	if running:
		return
	running = true
	sfx.stop_all()
	reset()
	# Steps of 1/60 s, so that a fast and a slow PC ask for the same number of sounds.
	var start := Time.get_ticks_msec()
	var step := 0
	while step < 120:
		while step < 120 and step <= (Time.get_ticks_msec() - start) * 60 / 1000:
			match test:
				&"laser":
					if step % 6 == 0:
						request(&"laser")
				&"shield":
					request(&"shield_hit")
				&"pile":
					if step % 6 == 0:
						request(&"laser")
						request(&"explosion")
					if step % 3 == 0:
						request(&"shield_hit")
					if step >= 40:
						request(&"alarm")
			step += 1
		await get_tree().process_frame
	running = false


# --- screen ----------------------------------------------------------------

func _build() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 48)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	add_child(margin)

	var page := _column(24)
	margin.add_child(page)
	var head := _column(4)
	page.add_child(head)
	head.add_child(_label("Sci-fi SFX trigger", 32, TEXT))
	head.add_child(_label("Ten sounds behind one script. Switch to plain players and run the same tests to hear what it does.", 16, DIM))

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 40)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)

	var left := _column(12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(left)
	left.add_child(_label("Sounds (keys 1 to 0)", 18, AMBER))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(grid)
	for i in sfx.events.size():
		var event: SfxEvent = sfx.events[i]
		var rules := "%s bus, priority %d\ncooldown %s s" % [event.bus, event.priority, String.num(event.cooldown, 2)]
		if not event.group.is_empty():
			rules += ", group %s" % event.group
		grid.add_child(_button(String(event.id), rules, str((i + 1) % 10), request.bind(event.id)))

	var right := _column(12)
	right.custom_minimum_size.x = 500
	body.add_child(right)
	right.add_child(_label("Play through (Tab)", 18, AMBER))
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 10)
	right.add_child(modes)
	for i in 2:
		var mode := _button(["SfxTrigger", "Plain players"][i], "", "", set_plain.bind(i == 1))
		mode.toggle_mode = true
		mode.custom_minimum_size.y = 44
		modes.add_child(mode)
		_mode_buttons.append(mode)

	right.add_child(_label("Two-second tests", 18, AMBER))
	right.add_child(_button("Ten laser shots a second", "Listen for the machine-gun effect.", "Q", run_test.bind(&"laser")))
	right.add_child(_button("Shield hit asked for 60 times a second", "Count how many are played.", "W", run_test.bind(&"shield")))
	right.add_child(_button("A crowded fight, then an alarm", "Watch the level. Can you still hear the alarm?", "E", run_test.bind(&"pile")))

	var numbers := HBoxContainer.new()
	numbers.add_theme_constant_override("separation", 36)
	right.add_child(numbers)
	_asked_label = _number(numbers, "asked for")
	_played_label = _number(numbers, "played")
	_loudest_label = _number(numbers, "loudest")
	_meter = Meter.new()
	_meter.custom_minimum_size.y = 50
	right.add_child(_meter)
	_verdict = _label("", 15, RED)
	right.add_child(_verdict)


func _column(gap: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", gap)
	return box


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _number(parent: Control, caption: String) -> Label:
	var box := _column(0)
	box.custom_minimum_size.x = 110
	parent.add_child(box)
	var value := _label("0", 30, TEXT)
	box.add_child(value)
	box.add_child(_label(caption, 14, DIM))
	return value


func _button(title: String, note: String, key: String, action: Callable) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 58 if note.count("\n") == 0 else 78
	button.pressed.connect(action)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = PANEL if state == "normal" else PANEL_HOVER
		box.set_corner_radius_all(4)
		if state.ends_with("pressed"):
			box.border_color = AMBER
			box.set_border_width_all(2)
		button.add_theme_stylebox_override(state, box)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	var words := _column(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	words.add_child(_label(title, 17, TEXT))
	if note != "":
		words.add_child(_label(note, 13, DIM))
	if key != "":
		row.add_child(_label(key, 17, AMBER))
	return button
