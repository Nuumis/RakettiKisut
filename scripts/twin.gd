extends Node
## Two players on one computer, each with a screen of her own. Reachable
## everywhere as `Twin`.
##
## Each player has a whole copy of the game to herself, with her own coins,
## clothes, story and save slot. The first copy starts the second one (the
## button on the start screen or in the pause menu) and then the two tell each
## other, many times a second, where their girl is and what she is doing.
## friend.gd shows the other girl when both are on the same planet.
##
## The two talk over UDP inside this computer only (127.0.0.1); nothing goes
## out to the network. Each message is an Array: [the secret word of this pair,
## what it is, the rest]:
##   "state"  _my_state(): where she is, what she wears, what she rides
##   "pad"    (first copy to second) how the second player's controller is held
##   "swap"   (second copy to first) please change controllers with me
##   "bye"    this copy is closing
##
## Controllers: both copies would see every controller, so the first copy
## alone reads them. It keeps one for itself and sends what the other one does
## to the second copy, which plays it back as the make-believe controller PAD.
## This also works for the window that is not in front. The keyboard and the
## mouse always go to the window that is in front.

## The other player came or went, chose a save slot or got another controller.
signal changed
## Something the other player did just now (see tell()).
signal told(what: String, data: Variant)

enum Role { ALONE, FIRST, SECOND }

const PlaygroundAct := preload("res://scripts/playground/act.gd")
const Look := preload("res://scripts/look.gd")

const HOST := "127.0.0.1"
const PORT := 47810
const PORTS := 20
## Messages about her state each second.
const RATE := 30.0
## After this many silent seconds the other girl is not shown, and her buttons
## are let go. (The other copy is quiet for a while when it builds the planets.)
const SILENT := 2.0
## After this many the second copy believes that the first is gone for good.
const GONE := 25.0
## How long the second copy may take to start, in seconds.
const START := 30.0
## News (see tell()) are sent again and again for this long, in case a message gets lost.
const NEWS_FOR := 1.0
## The number of the make-believe controller in the second copy, and a number no controller has.
const PAD := 100
const NO_PAD := 99
const BUTTONS := 21
const AXES := 6

var role := Role.ALONE
## Set by main.gd once the planets are there.
var space
## The last state the other copy told ({} before the first).
var their := {}
## True when the second copy was started by a full-screen game.
var full_screen := false

var _line := PacketPeerUDP.new()
var _word := ""
var _heard := INF       # seconds since the other copy said something
var _met := false       # it has said something at least once
var _child := -1        # the second copy, as the first one knows it
var _waited := 0.0
var _until_state := 0.0
var _until_look := 1.0
var _busy := false
var _news: Array = []   # [number, what, data, when]
var _number := 0
var _newest := 0
var _shown := []        # what `changed` was last about

# The controllers, as the first copy sees them.
var _my_pad := NO_PAD
var _their_pad := NO_PAD
var _tapped := 0
# The make-believe controller, as the second copy has it.
var _buttons := 0
var _axes := PackedFloat32Array()
var _has_pad := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100  # the controller first, then everything that listens to it
	_axes.resize(AXES)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--second="):
			_join(arg.trim_prefix("--second="))
		elif arg == "--full":
			full_screen = true
	Input.joy_connection_changed.connect(_on_pad_changed)


# ------------------------------------------------------------ who is there

## True while the other copy of the game is there (perhaps still starting).
func with_friend() -> bool:
	return role != Role.ALONE and _met


## True while the first copy waits for the second one to start.
func is_waiting() -> bool:
	return role == Role.FIRST and not _met


## True while the other copy answers at all (not when it is busy building the planets).
func is_awake() -> bool:
	return with_friend() and _heard < SILENT


## True while the other girl is on some planet, and not on the start screen.
func is_playing() -> bool:
	return is_awake() and int(their.get("planet", 0)) > 0


## True if the other player is playing in save slot `which`.
func has_taken(which: int) -> bool:
	return with_friend() and int(their.get("slot", -1)) == which


## True if this player has a controller, as far as is known.
func has_pad() -> bool:
	return _has_pad if role == Role.SECOND else _my_pad != NO_PAD


# ------------------------------------------------------------ starting the second copy

## Starts a second copy of the game on the other screen. False if that does not work.
func invite() -> bool:
	if role != Role.ALONE or Controls.in_browser:
		return false
	var port := 0
	for k in PORTS:
		if _line.bind(PORT + k, HOST) == OK:
			port = PORT + k
			break
	if port == 0:
		return false
	_word = "%08x" % randi()
	var args := PackedStringArray()
	if DisplayServer.get_name() == "headless":
		args.append("--headless")  # (tests)
	if OS.has_feature("editor"):
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	var window := get_window()
	args.append_array(["--position", "4000,3000"] if Controls.testing else ["--screen", str(_other_screen())])
	args.append_array(["--", "--second=%d:%s" % [port, _word]])
	if window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		args.append("--full")
	for arg: String in OS.get_cmdline_user_args():
		if arg in ["--nosave", "--offscreen", "--title=slots"] or arg.begins_with("--twin"):
			args.append(arg)  # (tests)
	_child = OS.create_process(OS.get_executable_path(), args)
	if _child <= 0:
		_line.close()
		return false
	role = Role.FIRST
	_met = false
	_waited = 0.0
	_heard = INF
	_newest = 0
	their = {}
	# The controller she pressed the button with is hers, and the other player
	# gets another one. If she used the mouse and there is only one, the other player gets it.
	var pads := Input.get_connected_joypads()
	_my_pad = NO_PAD
	if pads.has(Controls.last_pad):
		_my_pad = Controls.last_pad
	elif pads.size() > 1:
		_my_pad = pads[0]
	_find_their_pad()
	Controls.use_pad(_my_pad)
	changed.emit()
	return true


func _join(where: String) -> void:
	var parts := where.split(":")
	if parts.size() != 2 or _line.bind(0, HOST) != OK:
		return
	_line.set_dest_address(HOST, int(parts[0]))
	_word = parts[1]
	role = Role.SECOND
	_heard = 0.0
	Controls.use_pad(PAD)
	Sfx.set_music(false)  # the first copy plays the music


## The other one is gone: this copy goes on by itself.
func _left() -> void:
	var was := role
	var knew := _met
	role = Role.ALONE
	_met = false
	_child = -1
	their = {}
	_news.clear()
	_line.close()
	if was == Role.SECOND:
		_feel(0, 0, PackedFloat32Array())
		Input.flush_buffered_events()
		Sfx.set_music(Sfx.music.chosen_on)
	Controls.use_pad(Controls.ANY_PAD)
	if knew:
		Game.toast.emit("Kaverisi lähti. Voit jatkaa yksin.")
	changed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		if role != Role.ALONE:
			_send("bye", null)


# ------------------------------------------------------------ the windows

func _other_screen() -> int:
	var mine := get_window().current_screen
	for k in DisplayServer.get_screen_count():
		if k != mine:
			return k
	return mine


## Puts this copy's window where it belongs: each on its own screen, or side by
## side if there is only one screen. False if it can stay as it is.
func place_window() -> bool:
	if role == Role.ALONE or Controls.testing:
		return false
	var window := get_window()
	if role == Role.SECOND:
		DisplayServer.window_set_title("RakettiKisut · Pelaaja 2")
	if DisplayServer.get_screen_count() > 1:
		if role == Role.SECOND:
			window.mode = Window.MODE_FULLSCREEN if full_screen else Window.MODE_MAXIMIZED
		return true
	var room := DisplayServer.screen_get_usable_rect(window.current_screen)
	window.mode = Window.MODE_WINDOWED
	@warning_ignore("integer_division")
	var half := room.size.x / 2
	window.size = Vector2i(half - 8, room.size.y - 44)
	window.position = room.position + Vector2i(4 + (half if role == Role.SECOND else 0), 38)
	return true


# ------------------------------------------------------------ talking

## Tells the other copy about something that happened just now: friend.gd does
## the same there. `data` may hold numbers, words, vectors and lists of them.
func tell(what: String, data: Variant = null) -> void:
	if not with_friend():
		return
	_number += 1
	_news.append([_number, what, data, _now()])


## Call this before something that takes many seconds, so that the other copy knows.
func say_busy(on: bool) -> void:
	_busy = on
	if role != Role.ALONE:
		_send("state", _my_state())


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _send(what: String, data: Variant) -> void:
	if role == Role.FIRST and not _met:
		return  # (where to is known only when it has called)
	_line.put_packet(var_to_bytes([_word, what, data]))


func _process(delta: float) -> void:
	if role == Role.ALONE:
		return
	_heard += delta
	_listen()
	if role == Role.ALONE:
		return
	if role == Role.FIRST:
		_waited += delta
		_until_look -= delta
		if _until_look <= 0.0:
			_until_look = 1.0
			if not OS.is_process_running(_child) or (not _met and _waited > START):
				_left()
				return
		_send_pad()
	elif _heard > GONE:
		_left()
		return
	elif _heard > SILENT:
		_feel(0, 0, PackedFloat32Array())  # nobody holds the buttons down meanwhile
	_until_state -= delta
	if _until_state <= 0.0:
		_until_state = maxf(_until_state + 1.0 / RATE, 0.0)
		_send("state", _my_state())
	_tell_if_changed()


func _listen() -> void:
	while _line.get_available_packet_count() > 0:
		var packet := _line.get_packet()
		var message = bytes_to_var(packet) if packet.size() > 3 else null
		if typeof(message) != TYPE_ARRAY or message.size() != 3 or typeof(message[0]) != TYPE_STRING or message[0] != _word:
			continue  # not from the other copy
		var first := not _met
		_met = true
		_heard = 0.0
		if role == Role.FIRST:
			_line.set_dest_address(HOST, _line.get_packet_port())
		if first:
			_hello()
		match message[1]:
			"state":
				if typeof(message[2]) == TYPE_DICTIONARY:
					their = message[2]
					_read_news(their.get("news", []))
			"pad":
				var held = message[2]
				if role == Role.SECOND and typeof(held) == TYPE_ARRAY and held.size() == 4:
					_has_pad = bool(held[3])
					_feel(int(held[0]), int(held[1]), held[2])
			"swap":
				if role == Role.FIRST:
					swap_pads()
			"bye":
				_left()
				return


func _hello() -> void:
	place_window()
	if role == Role.FIRST and _my_pad == NO_PAD and not Controls.testing:
		DisplayServer.window_move_to_foreground()  # her keyboard and mouse come back to her own window
	changed.emit()


func _read_news(list: Variant) -> void:
	if typeof(list) != TYPE_ARRAY:
		return
	for piece in list:
		if typeof(piece) == TYPE_ARRAY and piece.size() == 3 and int(piece[0]) > _newest:
			_newest = int(piece[0])
			told.emit(String(piece[1]), piece[2])


## `changed` goes out when something the menus show is different.
func _tell_if_changed() -> void:
	var now := [role, _met, is_awake(), their.get("slot", -1), has_pad()]
	if now != _shown:
		_shown = now
		changed.emit()
		if is_instance_valid(space) and not Game.ui_open:
			Controls.capture()  # the mouse is hers, or not needed


## All the other copy needs to know to show her.
func _my_state() -> Dictionary:
	var now := _now()
	_news = _news.filter(func(piece: Array) -> bool: return now - float(piece[3]) < NEWS_FOR)
	var state := {
		"slot": Game.slot, "time": now, "planet": 0, "busy": _busy,
		"news": _news.map(func(piece: Array) -> Array: return piece.slice(0, 3)),
	}
	if not is_instance_valid(space) or Game.slot < 0:
		return state
	var player = space.player
	var girl = player.girl
	var craft := _my_craft()
	var wear: Dictionary = Game.wearing.duplicate()
	if Game.extra.get("jungle_baby", false) and not wear.has("back"):
		wear["back"] = "monkey_pal"  # she is carrying it to its mother
	var still := get_tree().paused  # (in the pause menu she stands still, whatever she was doing)
	state.merge({
		"planet": space.planet_number(),
		"shown": not player.indoors,
		"at": girl.global_position, "turn": girl.global_basis.get_rotation_quaternion(),
		"speed": 0.0 if still else girl.speed, "floor": girl.on_floor, "swim": girl._swimming, "sit": girl._sitting or (girl._posture.is_valid() and float(girl._posture_now.get("up", 0.0)) < -0.15), "cheer": girl._cheer > 0.0,
		"tricks": girl.tricks, "trick": girl.trick_name, "glide": girl.gliding, "rope": [girl.roped, girl.rope_slope],
		"look": Look.pack(girl.look), "wear": wear, "held": girl._held_id, "aim": [girl.raised, girl.aim_pitch], "rod": girl._has_rod, "fish": girl._holding,
		"glow": girl._glow, "tint": girl._glow_tint, "jet": player.jetpack.burning and not still, "stone": Game.extra.get("sky_stone", false),
		"craft": craft[0], "craft_at": craft[1],
		"flies": space.rocket.in_flight(), "rocket": space.rocket.global_transform, "power": space.rocket._power,
	}, true)
	return state


## What carries her: [its name, where it is]. friend.gd knows what each looks like.
func _my_craft() -> Array:
	var player = space.player
	if space.rocket.in_flight():
		return ["rocket", space.rocket.global_transform]
	if not player.riding:
		return ["", Transform3D.IDENTITY]
	if space.sled != null:
		return ["sled", space.sled._model.global_transform]
	if space.bike() != null:
		return ["bike", space.bike()._model.global_transform]
	if space.vehicle() != null:
		return ["bike" if space.vehicle() == space.my_bike else "rover", space.vehicle()._shell.global_transform]
	if player.boat != null:
		var number := get_tree().get_nodes_in_group("boat").find(player.boat)
		if number >= 0:
			return ["boat %d" % number, player.boat._hull.global_transform]
	# (leikkipuisto) The slide, the ladder and what else stands in the same place in both copies.
	if player._seat != null and player._seat.get_parent() is PlaygroundAct and not player._seat.get_parent().carries:
		return ["", Transform3D.IDENTITY]
	# The train, the swings and the like: each copy has its own, so the other
	# one shows her on a little cloud.
	return ["cloud", player.girl.global_transform.orthonormalized()]


# ------------------------------------------------------------ the controllers

## The two players change controllers (or one gives hers to the other).
func swap_pads() -> void:
	if role == Role.SECOND:
		_send("swap", null)
	elif role == Role.FIRST:
		var mine := _my_pad
		_my_pad = _their_pad
		_their_pad = mine
		Controls.use_pad(_my_pad)
		changed.emit()


## For the other player: whichever controller the first one does not use.
func _find_their_pad() -> void:
	_their_pad = NO_PAD
	for pad in Input.get_connected_joypads():
		if pad != _my_pad:
			_their_pad = pad
			return


func _on_pad_changed(pad: int, connected: bool) -> void:
	if role != Role.FIRST:
		return
	if not connected:
		# It may only be out of battery: when one comes back, whoever is without gets it.
		if pad == _my_pad:
			_my_pad = NO_PAD
		elif pad == _their_pad:
			_their_pad = NO_PAD
	elif pad != _my_pad and pad != _their_pad:
		if _their_pad == NO_PAD:
			_their_pad = pad
		elif _my_pad == NO_PAD:
			_my_pad = pad
	Controls.use_pad(_my_pad)


## A quick tap must not be lost between two messages.
func _input(event: InputEvent) -> void:
	if role == Role.FIRST and event is InputEventJoypadButton and event.pressed and event.device != _my_pad and event.button_index < BUTTONS:
		_their_pad = event.device
		_tapped |= 1 << event.button_index


func _send_pad() -> void:
	var held := 0
	var axes := PackedFloat32Array()
	axes.resize(AXES)
	if _their_pad != NO_PAD:
		for button in BUTTONS:
			if Input.is_joy_button_pressed(_their_pad, button):
				held |= 1 << button
		for axis in AXES:
			axes[axis] = Input.get_joy_axis(_their_pad, axis)
	_send("pad", [held, _tapped, axes, _their_pad != NO_PAD])
	_tapped = 0


## Plays back what the real controller did: every button and stick that has changed.
func _feel(held: int, tapped: int, axes: Variant) -> void:
	var now := held | tapped
	for button in BUTTONS:
		var bit := 1 << button
		if (now & bit) != (_buttons & bit):
			var press := InputEventJoypadButton.new()
			press.device = PAD
			press.button_index = button as JoyButton
			press.pressed = (now & bit) != 0
			press.pressure = 1.0 if press.pressed else 0.0
			Input.parse_input_event(press)
	_buttons = now
	for axis in AXES:
		var value: float = axes[axis] if typeof(axes) == TYPE_PACKED_FLOAT32_ARRAY and axes.size() > axis else 0.0
		if absf(value - _axes[axis]) > 0.004 or (value == 0.0 and _axes[axis] != 0.0):
			_axes[axis] = value
			var move := InputEventJoypadMotion.new()
			move.device = PAD
			move.axis = axis as JoyAxis
			move.axis_value = value
			Input.parse_input_event(move)


# ------------------------------------------------------------ meeting

## Takes her to the other girl, with her rocket if that is on another planet.
func go_to_friend() -> void:
	if not is_playing() or not is_instance_valid(space):
		return
	var player = space.player
	if player.indoors:
		_cannot("Mene ensin ulos talosta!")
		return
	if player.riding or space.in_flight() or space.sled != null:
		_cannot("Nouse ensin pois kyydistä!")
		return
	var number := int(their["planet"])
	var quests: Node = space.home.get_node("Quests")
	if number == space.planet_number():
		var spot := _beside_friend()
		if spot == Vector3.ZERO:
			_cannot("Kaverisi on nyt sellaisessa paikassa, johon et pääse.")
			return
		_take_her_to(spot)
		Game.toast.emit("Olet kaverisi luona!")
		return
	if number > 1 and quests.visited().is_empty():
		_cannot("Lennä ensin itse raketilla toiselle planeetalle!" if quests.can_fly() else "Korjaa ensin raketti ja lennä sillä!")
		return
	var world = space
	space._change_planet(space.lands[number - 1])
	space.rocket.stand_at(space.here.rocket_home())
	Game.extra["planet"] = number
	Game.extra.erase("rocket_at")
	Game.extra.erase("rocket_planet")
	_take_her_to(space.rocket.beside())
	quests.has_landed(number)
	# The houses and trees have just moved here with their planet, and can be
	# asked about a moment later.
	for k in 3:
		await get_tree().physics_frame
	if not is_instance_valid(world) or world != space or not is_playing() or space.planet_number() != number \
			or int(their["planet"]) != number or space.player.riding or space.player.indoors or space.in_flight():
		return
	var beside := _beside_friend()
	if beside != Vector3.ZERO:
		_take_her_to(beside)


func _take_her_to(spot: Vector3) -> void:
	var at: Vector3 = their.get("at", Vector3.ZERO)
	space.player.place(spot, at.normalized() if at.length() > 1.0 else Vector3.UP)
	Sfx.play("sparkle")
	Game.save_game()


## An open place near the other girl: beside her, on the nearest shore, or
## outside the house she is in. Zero if there is none.
func _beside_friend() -> Vector3:
	if not their.get("shown", false):
		return space.here.house.way_out()
	var at: Vector3 = their.get("at", Vector3.ZERO)
	if at.length() < 1.0:
		return Vector3.ZERO
	var dir := at.normalized()
	var side := dir.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	# (If she is out at sea, that is the beach nearest to her, however far.)
	return space.open_ground((dir + side * 1.6 / space.here.planet.ground_radius).normalized(), 0.4, 126.0, false, at)


func _cannot(words: String) -> void:
	Sfx.play("nope")
	Game.toast.emit(words)
