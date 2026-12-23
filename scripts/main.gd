extends Control
## The root of the game. It draws the 3D world small and scales it up (usually
## with hard-edged pixels, see looks.gd), while menus and text on top stay sharp.

const Space := preload("res://scripts/space.gd")
const World := preload("res://scripts/world.gd")
const Hud := preload("res://scripts/hud.gd")
const Title := preload("res://scripts/title.gd")
const Friend := preload("res://scripts/friend.gd")
const Looks := preload("res://scripts/looks.gd")

## All the planets and everything on them, and the first planet.
var space: Space
var world: World
var hud: Hud
## How the world is drawn, as she has chosen in the graphics menu.
var looks: Looks

var _world_view: SubViewport
var _picture: TextureRect


func _ready() -> void:
	# A person playing gets a window that fills the screen; tests keep a small one.
	# (When she comes back here to change the save slot, a full screen stays full.)
	# When two play, each copy has a place of its own (twin.gd).
	var placed := Twin.place_window()
	if not placed and not Controls.testing and not Controls.in_browser and get_window().mode == Window.MODE_WINDOWED:
		get_window().mode = Window.MODE_MAXIMIZED
	# Without this the window title ends in "(DEBUG)" when started from the editor program.
	DisplayServer.window_set_title("RakettiKisut" + (" · Pelaaja 2" if Twin.role == Twin.Role.SECOND else ""))
	if Game.slot < 0:
		# Nobody has chosen a save slot yet: show the start screen first.
		Controls.release()
		var title := Title.new()
		title.name = "Title"
		title.straight_to_slots = Array(OS.get_cmdline_user_args()).any(func(arg: String) -> bool: return arg.begins_with("--title=") and arg != "--title=play") or Twin.role == Twin.Role.SECOND
		add_child(title)
		title.chosen.connect(func(which: int, named: String, look: Dictionary) -> void:
			if Controls.in_browser:
				Controls.capture()  # a browser only gives the mouse right after a click
			title.queue_free()
			Game.choose_slot(which, named, look)
			_start_game())
	else:
		_start_game()


## Where the camera and the girl (her middle) are, and what the light is like
## there: the look of the picture follows them (looks.gd).
func what_is_seen() -> Dictionary:
	if space == null:
		return {}
	var at := space.player.global_position
	return {"camera": space.rig.camera, "girl": at + space.here.planet.up_at(at) * 0.6, "sun": space.sun_way(),
			"day": space.here.day, "sky": space.here.sky, "spaceness": space.spaceness, "indoors": space.player.indoors}


## Builds the world and everything on screen, for the chosen save slot.
func _start_game() -> void:
	var started := Time.get_ticks_msec()
	Twin.say_busy(true)
	_world_view = SubViewport.new()
	_world_view.name = "WorldView"
	_world_view.own_world_3d = true
	_world_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_world_view)

	_picture = TextureRect.new()
	_picture.name = "Picture"
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)

	looks = Looks.new()
	looks.name = "Looks"
	add_child(looks)
	looks.begin(self, _world_view, _picture)

	space = Space.new()
	space.name = "Space"
	_world_view.add_child(space)
	world = space.home
	var friend := Friend.new()
	friend.name = "Friend"
	friend.space = space
	space.add_child(friend)
	space.blaster.friend = friend

	hud = Hud.new()
	hud.name = "Hud"
	add_child(hud)

	looks.fit()
	get_tree().root.size_changed.connect(looks.fit)
	Controls.capture()
	Twin.space = space
	Twin.say_busy(false)
	if Controls.testing:
		print("built in %.1f s" % ((Time.get_ticks_msec() - started) / 1000.0))
