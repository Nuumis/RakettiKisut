extends Control
## The root of the game. It draws the 3D world small and scales it up with
## hard-edged pixels (the chunky look), while menus and text on top stay sharp.

const World := preload("res://scripts/world.gd")
const Hud := preload("res://scripts/hud.gd")
const Title := preload("res://scripts/title.gd")
const WorldTwo := preload("res://scripts/world_two.gd")

## Roughly how many rows of big pixels the 3D picture has. Lower is chunkier;
## set it very high (say 4000) to switch the chunky look off.
const TARGET_ROWS := 400

var world: World
var hud: Hud

var _world_view: SubViewport
var _picture: TextureRect


func _ready() -> void:
	# A person playing gets a window that fills the screen; tests keep a small one.
	if not Controls.testing:
		get_window().mode = Window.MODE_MAXIMIZED
	# Without this the window title ends in "(DEBUG)" when started from the editor program.
	DisplayServer.window_set_title("RakettiKisut")
	if Game.slot < 0:
		# Nobody has chosen a save slot yet: show the start screen first.
		Controls.release()
		var title := Title.new()
		title.name = "Title"
		add_child(title)
		title.chosen.connect(func(which: int) -> void:
			title.queue_free()
			Game.choose_slot(which)
			_start_game())
	else:
		_start_game()


## Builds the world and everything on screen, for the chosen save slot.
func _start_game() -> void:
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

	# Planet 2 is where the fixed rocket flies to (see flight.gd).
	world = WorldTwo.new() if int(Game.extra.get("planet", 1)) == 2 else World.new()
	world.name = "World"
	_world_view.add_child(world)

	hud = Hud.new()
	hud.name = "Hud"
	add_child(hud)

	get_tree().root.size_changed.connect(_fit)
	_fit()
	Controls.capture()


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
