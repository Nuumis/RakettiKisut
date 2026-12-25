extends TextureRect
## A little picture of the hero as in one save: the real child, with the clothes,
## the rod and the things there (Game.slot_look()). On the start screen each save
## has one.
##
## Most of the time it is only a picture, drawn once. While its card is marked
## it is alive: she breathes, turns a little and is glad (see live()).

const Girl := preload("res://scripts/girl.gd")
const Look := preload("res://scripts/look.gd")
const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Wings := preload("res://scripts/wings.gd")

const ROUNDED := preload("res://shaders/rounded.gdshader")

## The colour behind her: dusk, so that what glows can be seen to glow.
const SKY := Color("8a80b4")
## Which way she stands, in degrees: a little to one side, so that what is on
## her back shows too.
const TURNED := 152.0
## She is drawn for this long before the picture is left as it is, in seconds:
## until then her hair and her hands are still finding their places.
const SETTLES := 0.7
## How far from her the camera is, and how much must be in the picture: so wide
## and so high, in metres.
const AWAY := 3.4
const ROOM := Vector2(0.84, 1.42)
## With antlers she needs more.
const ANTLERS := 1.68
## (area vaatteet) And with these: the highest of what is on decides.
const TALL := {"antlers": ANTLERS, "wizard": 1.80, "cone": 1.78, "chef": 1.56, "pirate": 1.52, "cowboy": 1.50, "unicorn": 1.62, "mouse_ears": 1.56, "boppers": 1.66, "star_boppers": 1.68, "party": 1.64, "knight": 1.60, "space": 1.62,
	"hood_rabbit": 1.74, "rabbit": 1.74, "balloon": 1.84, "star_balloon": 1.84}

var girl: Girl
## Which way she stands in this picture (see TURNED).
var turned := TURNED
var _view: SubViewport
var _camera: Camera3D
var _look := {}
var _alive := false
var _time := 0.0


## `look` is what Game.slot_look() says: {"look": who it is (look.gd; without it the child who plays now), "wearing",
## "rod", "held"}.
func _init(look: Dictionary) -> void:
	_look = look
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = ROUNDED


func _ready() -> void:
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var env := Environment.new()
	# (Not see-through: the glow round lamps and antlers needs something to shine on.)
	env.background_mode = Environment.BG_COLOR
	env.background_color = SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	var surroundings := WorldEnvironment.new()
	surroundings.environment = env
	_view.add_child(surroundings)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32.0, -28.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 12.0
	_view.add_child(sun)
	_camera = Camera3D.new()
	_camera.position = Vector3(0.0, 0.76, AWAY)
	_camera.rotation_degrees.x = -2.0
	_view.add_child(_camera)
	# The top of a grassy little planet, with a few flowers.
	var ground := Node3D.new()
	_view.add_child(ground)
	Build.sphere(ground, 2.2, Mat.pair(Pal.GRASS), Vector3(0.0, -2.2, 0.0), Vector3.ONE, 40)
	for flower: Array in [[-0.42, 0.25, Pal.RED], [0.46, 0.1, Pal.WHITE], [-0.52, -0.3, Pal.YELLOW], [0.34, 0.5, Pal.ROSE]]:
		var at := Vector3(flower[0], 0.0, flower[1])
		at.y = sqrt(2.2 * 2.2 - at.length_squared()) - 2.2
		Build.cylinder(ground, 0.008, 0.008, 0.1, Mat.pair(Pal.LEAF), at + Vector3(0.0, 0.04, 0.0), Vector3.ZERO, 4)
		Build.sphere(ground, 0.033, Mat.pair(flower[2]), at + Vector3(0.0, 0.1, 0.0), Vector3(1.0, 0.7, 1.0), 8)

	girl = Girl.new()
	girl.only_rod = _look["rod"]
	if _look.has("look"):
		girl.look = Look.of(_look["look"])
	girl.on_floor = true
	girl.rotation_degrees.y = TURNED
	_view.add_child(girl)
	girl.set_outfit(_look["wearing"])
	girl.set_rod(_look["rod"] != "")
	girl.hold_item(_look["held"])
	texture = _view.get_texture()
	resized.connect(_fit)
	get_tree().root.size_changed.connect(_fit)
	_fit()


## As many dots as the picture has room for on this screen, and all of her in it.
func _fit() -> void:
	if size.x < 1.0 or size.y < 1.0:
		return
	var tall := ROOM.y
	var wide := ROOM.x
	for part: String in _look["wearing"]:
		var style: String = Game.Items.ITEMS.get(_look["wearing"][part], {}).get("style", "")
		tall = maxf(tall, TALL.get(style, 0.0))
		if style in ["pirate", "cowboy", "wizard", "angel_wings", "flippers"] and part in ["head", "pack"]:
			wide = 0.98
	var high := maxf(tall, wide * size.y / size.x)
	_camera.position.y = 0.76 + (tall - ROOM.y) * 0.5
	_camera.fov = rad_to_deg(2.0 * atan(high * 0.5 / AWAY))
	(material as ShaderMaterial).set_shader_parameter(&"size", size)
	var scaled := get_viewport_transform().get_scale().x
	var dots := Vector2i((size * maxf(scaled, 1.0)).ceil()).clampi(16, 1024)
	if _view.size != dots:
		_view.size = dots
		_wake()


## On: she moves. Off: the picture stays as it is.
func live(on: bool) -> void:
	if on == _alive:
		return
	_alive = on
	if on:
		girl.celebrate()
	_wake()


func _wake() -> void:
	_time = 0.0
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	girl.process_mode = Node.PROCESS_MODE_INHERIT


func _process(delta: float) -> void:
	_time += delta
	var turn := turned + (sin(_time * 1.1) * 24.0 if _alive else 0.0)
	girl.rotation_degrees.y = lerpf(girl.rotation_degrees.y, turn, minf(1.0, delta * 5.0))
	Wings.pose(girl, 0.45 + 0.12 * sin(_time * 2.2))
	if not _alive and _time > SETTLES and girl.process_mode != Node.PROCESS_MODE_DISABLED:
		girl.process_mode = Node.PROCESS_MODE_DISABLED
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
