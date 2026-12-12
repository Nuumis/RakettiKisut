extends Control
## The root of the game. It draws the 3D world small and scales it up with
## hard-edged pixels (the chunky look), while menus and text on top stay sharp.

const Space := preload("res://scripts/space.gd")
const World := preload("res://scripts/world.gd")
const Hud := preload("res://scripts/hud.gd")
const Title := preload("res://scripts/title.gd")
const Friend := preload("res://scripts/friend.gd")

## Roughly how many rows of big pixels the 3D picture has. Lower is chunkier;
## set it very high (say 4000) to switch the chunky look off.
const TARGET_ROWS := 400

## All the planets and everything on them, and the first planet.
var space: Space
var world: World
var hud: Hud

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
		title.straight_to_slots = OS.get_cmdline_user_args().has("--title=slots") or Twin.role == Twin.Role.SECOND
		add_child(title)
		title.chosen.connect(func(which: int) -> void:
			if Controls.in_browser:
				Controls.capture()  # a browser only gives the mouse right after a click
			title.queue_free()
			Game.choose_slot(which)
			_start_game())
	else:
		_start_game()


## Builds the world and everything on screen, for the chosen save slot.
func _start_game() -> void:
	var started := Time.get_ticks_msec()
	Twin.say_busy(true)
	_world_view = SubViewport.new()
	_world_view.name = "WorldView"
	_world_view.own_world_3d = true
	_world_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_world_view.msaa_3d = Viewport.MSAA_DISABLED
	add_child(_world_view)

	_picture = TextureRect.new()
	_picture.name = "Picture"
	_picture.texture = _world_view.get_texture()
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)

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

	get_tree().root.size_changed.connect(_fit)
	_fit()
	Controls.capture()
	Twin.space = space
	Twin.say_busy(false)
	if Controls.testing:
		print("built in %.1f s" % ((Time.get_ticks_msec() - started) / 1000.0))


## Sizes the small 3D picture so that every one of its pixels covers a whole
## number of screen pixels, whatever size the window is.
func _fit() -> void:
	var canvas := get_viewport_rect().size
	var screen := Vector2(DisplayServer.window_get_size())
	if screen.x < 1.0 or screen.y < 1.0:
		screen = canvas
	if canvas.y < 1.0:
		return
	var screen_per_canvas := screen.y / canvas.y
	var block := clampi(roundi(screen.y / TARGET_ROWS), 1, 8)
	var small := Vector2i(ceili(screen.x / block), ceili(screen.y / block))
	_world_view.size = small
	_picture.position = Vector2.ZERO
	_picture.size = Vector2(small * block) / screen_per_canvas
