extends Node
## The control scheme, all in one place. Reachable everywhere as `Controls`.
##
##   Move        W A S D            left stick
##   Look        mouse, arrow keys  right stick
##   Zoom        mouse wheel
##   Jump        Space              A
##   Run         Shift              B
##   Shoot       left mouse button  right trigger
##   Take aim    right mouse button left trigger
##   Use         E                  X
##   Action bar  Q / R choose, F uses, 1-9 use a slot   L1 / R1 choose, triangle uses
##   Pause       Esc                Start
##   Music       M
##   Fullscreen  F11
##   In menus    arrows + Enter     D-pad + A, B closes
##
## The mouse button is deliberately not "use": the click that closes a menu or
## brings the window back to the front must never also do something in the world.

const KEY_LOOK_SPEED := 2.2
## For use_pad(): every controller does what it always does.
const ANY_PAD := -2
## What Godot calls that.
const EVERY_DEVICE := -1
## The number keys that use action bar slots 1, 2, 3 ... straight away.
const SLOT_KEYS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]  # radians per second for arrow keys and the right stick

var mouse_sensitivity := 0.0024
## Turned off during automatic tests so they never grab the mouse.
var capture_allowed := true
## True when the game was started by a test rather than by a person.
var testing := false
## True when the game is played on a web page.
var in_browser := OS.has_feature("web")
## True when the drawing should be light work: a browser draws many times more
## slowly than the Windows game. (--light does the same in a test.)
var light := in_browser
## The controller whose button was pressed last, or -1 if a key or the mouse was used after that.
var last_pad := -1

var _look := Vector2.ZERO
var _zoom := 0
var _pad := ANY_PAD
var _pad_events: Array = []  # every controller button and stick in the game's actions: [action, event]
var _held := false  # in a browser: the game has the mouse, and nobody has asked it to let go


## The game closes. This script came first, so it leaves last: everything is saved and a friend has been told by now. The
## finished game then ends at once, because the engine crashed while it was clearing away the ready-made trees,
## furniture and houses that the scripts keep (`static var`) after the world itself was gone.
func _exit_tree() -> void:
	if not OS.is_debug_build() and OS.has_feature("windows"):
		OS.kill(OS.get_process_id())


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		var text: String = arg
		if text.begins_with("--shot") or text == "--selftest" or text == "--walktest" or text == "--perf":
			capture_allowed = false
			testing = true
		if text == "--light":
			light = true
		if text == "--offscreen":
			# For test pictures: keep the window where nobody sees it and never
			# let it take the keyboard away from whatever the person is doing.
			capture_allowed = false
			testing = true
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
			get_window().position = Vector2i(20000, 20000)

	_action("move_forward", [KEY_W], [], [[JOY_AXIS_LEFT_Y, -1.0]])
	_action("move_back", [KEY_S], [], [[JOY_AXIS_LEFT_Y, 1.0]])
	_action("move_left", [KEY_A], [], [[JOY_AXIS_LEFT_X, -1.0]])
	_action("move_right", [KEY_D], [], [[JOY_AXIS_LEFT_X, 1.0]])
	_action("look_left", [KEY_LEFT], [], [[JOY_AXIS_RIGHT_X, -1.0]])
	_action("look_right", [KEY_RIGHT], [], [[JOY_AXIS_RIGHT_X, 1.0]])
	_action("look_up", [KEY_UP], [], [[JOY_AXIS_RIGHT_Y, -1.0]])
	_action("look_down", [KEY_DOWN], [], [[JOY_AXIS_RIGHT_Y, 1.0]])
	_action("jump", [KEY_SPACE], [JOY_BUTTON_A])
	_action("run", [KEY_SHIFT], [JOY_BUTTON_B])
	# Shooting the toy blaster (△ shoots too, when the blaster is chosen).
	_action("fire", [], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]], [MOUSE_BUTTON_LEFT])
	_action("aim", [], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]], [MOUSE_BUTTON_RIGHT])
	_action("interact", [KEY_E], [JOY_BUTTON_X])
	_action("eat", [KEY_F], [JOY_BUTTON_Y])
	_action("bar_prev", [KEY_Q], [JOY_BUTTON_LEFT_SHOULDER])
	_action("bar_next", [KEY_R], [JOY_BUTTON_RIGHT_SHOULDER])
	for i in SLOT_KEYS.size():
		_action("slot_%d" % (i + 1), [SLOT_KEYS[i]])
	_action("lures", [KEY_U], [JOY_BUTTON_DPAD_UP])
	_action("pause", [KEY_ESCAPE], [JOY_BUTTON_START])
	_action("back", [], [JOY_BUTTON_B])
	_action("music", [KEY_M])
	_action("fullscreen", [KEY_F11])
	# Godot's own "press the highlighted button" action is keyboard-only, so add the A button.
	# □ too, because □ is "use" everywhere else in the game and that is what she presses.
	_action("ui_accept", [], [JOY_BUTTON_A, JOY_BUTTON_X])
	for action in InputMap.get_actions():
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				event.device = EVERY_DEVICE
				_pad_events.append([action, event])


## When two play (twin.gd), only the controller with this number works in this
## copy of the game. ANY_PAD: back to normal.
func use_pad(number: int) -> void:
	if number == _pad:
		return
	_pad = number
	for pair in _pad_events:
		(pair[1] as InputEvent).device = EVERY_DEVICE if number == ANY_PAD else number
	# Godot hears no more of the old controller, not even that its buttons come
	# up. So everything is let go of here, or she would walk on for ever.
	for pair in _pad_events:
		Input.action_release(pair[0])


## False for a button of the other player's controller.
func is_mine(event: InputEvent) -> bool:
	return _pad == ANY_PAD or not (event is InputEventJoypadButton or event is InputEventJoypadMotion) or event.device == _pad


func _action(action: StringName, keys: Array, buttons: Array = [], axes: Array = [],
		mouse_buttons: Array = []) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.3)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
	for button in buttons:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		InputMap.action_add_event(action, event)
	for axis in axes:
		var event := InputEventJoypadMotion.new()
		event.axis = axis[0]
		event.axis_value = axis[1]
		InputMap.action_add_event(action, event)
	for mouse_button in mouse_buttons:
		var event := InputEventMouseButton.new()
		event.button_index = mouse_button
		InputMap.action_add_event(action, event)


## In a browser Esc always sets the mouse free, and the browser does not tell the
## game that Esc was pressed. So when the mouse has got away, that means a pause.
func _process(_delta: float) -> void:
	if not in_browser:
		return
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_held = true
	elif _held:
		_held = false
		if Game.slot >= 0 and not Game.ui_open:
			var pause := InputEventAction.new()
			pause.action = "pause"
			pause.pressed = true
			Input.parse_input_event(pause)


func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		if event is InputEventJoypadButton:
			last_pad = event.device
		elif event is InputEventKey or event is InputEventMouseButton:
			last_pad = -1
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_look += event.screen_relative * mouse_sensitivity
	elif event is InputEventMouseButton:
		if event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				_zoom += 1
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_zoom -= 1
		# Clicking the game window grabs the mouse again after it was let go
		# (but not on the start screen, where it is for pressing buttons).
		if event.pressed and Game.slot >= 0 and not Game.ui_open and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			capture()
	elif event.is_action_pressed("fullscreen"):
		toggle_fullscreen()
	elif event.is_action_pressed("music"):
		Sfx.toggle_music()


## How far to turn the camera this frame: x is right, y is down, in radians.
func take_look(delta: float) -> Vector2:
	var out := _look
	_look = Vector2.ZERO
	out += Input.get_vector("look_left", "look_right", "look_up", "look_down") * KEY_LOOK_SPEED * delta
	return out


## How many notches the mouse wheel has turned since last asked: + is closer, - is further.
func take_zoom() -> int:
	var out := _zoom
	_zoom = 0
	return out


func toggle_fullscreen() -> void:
	var window := get_window()
	if window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		window.mode = Window.MODE_WINDOWED if in_browser else Window.MODE_MAXIMIZED
	else:
		window.mode = Window.MODE_FULLSCREEN


## Hides the mouse pointer and uses the mouse for looking around.
func capture() -> void:
	if not capture_allowed:
		return
	if Twin.role != Twin.Role.ALONE:
		if Twin.has_pad():
			# She plays with a controller: the mouse may go to the other player's window.
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
			return
		if not get_window().has_focus():
			return  # (it is taken when this window comes to the front)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_inside_tree() and Twin.role != Twin.Role.ALONE \
			and is_instance_valid(Twin.space) and not Game.ui_open:
		capture()


## Shows the mouse pointer again, for menus.
func release() -> void:
	_held = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
