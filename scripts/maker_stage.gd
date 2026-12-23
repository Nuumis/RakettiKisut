extends SubViewport
## The living picture on the page where the hero is made (ui_maker.gd): the top of a little planet in the
## evening, a girl and a boy, her rocket behind them, and a kitten who is a tailor and watches it all.
##
##   var stage := Stage.new()
##   stage.begin({"girl": look, "boy": look}, wearing)     before it is in the tree
##   stage.look_at_both() / stage.look_at_one("boy")        both side by side, or one of them big
##   stage.view("hair")                                     how near, see VIEWS
##   stage.change(look, "hair")                             that child becomes this at once, and likes it
##   stage.surprise(look)                                   the same in a cloud of stars
##   stage.room = Vector2(0.0, 0.44)                        the part of the picture's width that is free for the child
##
## looks.gd paints it like the world of the game (what_is_seen()).

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Girl := preload("res://scripts/girl.gd")
const Look := preload("res://scripts/look.gd")
const Cat := preload("res://scripts/walking_cat.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Props := preload("res://scripts/props.gd")
const Nature := preload("res://scripts/nature.gd")
const RocketModel := preload("res://scripts/rocket_model.gd")
const SKY := preload("res://shaders/maker_sky.gdshader")

## How big the planet is, and how narrow the view (a long lens, as for a portrait).
const RADIUS := 5.0
const FIELD := 24.0
## The light here is nearly white, so that skin and hair have the colours they will have by day.
const TINT := Vector3(1.0, 0.965, 0.93)
const SUN := Vector3(-0.42, 0.62, 0.66)

## What is in the middle of the picture (metres above the child's feet), and how many metres the picture is
## high. `up`: how much above the middle of the screen that is (a part of its height).
const VIEWS := {
	"both": {"mid": 0.54, "high": 2.02, "up": 0.070},
	"whole": {"mid": 0.565, "high": 1.52, "up": 0.0},
	"hair": {"mid": 0.755, "high": 1.10, "up": 0.0},
	"face": {"mid": 0.815, "high": 0.80, "up": 0.0},
	"ears": {"mid": 0.90, "high": 0.88, "up": 0.0},
	"tail": {"mid": 0.535, "high": 1.32, "up": 0.0},
}
## Where each of the two stands, in metres from the top of the planet; the chosen one comes to the top.
const PLACES := {"girl": -0.60, "boy": 0.60}
## Where one runs who is not chosen this time.
const GONE := 3.4
## The kitten: between the two, or beside the one.
const KITTEN_AT := Vector2(0.0, 0.42)
const KITTEN_BESIDE := Vector2(-0.35, 0.10)
## ... and closer to her while only their heads are in the picture.
const KITTEN_NEARER := Vector2(-0.30, -0.12)
const KITTEN_SIZE := 0.88

var kids := {}
## Which one is chosen.
var who := "girl"
var camera: Camera3D
var kitten: Cat
## The part of the width of the picture where nothing lies over it.
var room := Vector2(0.0, 1.0)
## How far she has been turned with the stick or the mouse, in radians.
var spin := 0.0
## True while she is to be seen from behind, with her tail.
var from_behind := false

var _wearing := {}
var _wears := ""     # which one of the two has it on
var _looks := {}
var _both := true
var _view := "both"
var _at := {}        # where each of them is (metres), where to, and which way: [now, to, yaw]
var _deep := KITTEN_BESIDE.y     # how far in front of the child the kitten is
var _now := [0.52, 1.98, 0.095]
var _focus := 0.0
var _room_now := Vector2(0.0, 1.0)
var _spun := 0.0     # how long ago she was turned
var _time := 0.0
var _idle := 0.0
var _next_idle := 5.0
var _busy := 0.0     # how long a reaction still goes on
var _sky: ShaderMaterial
var _moon := Vector3(0.0, 7.4, 2.3)
var _wish := -1.0
var _flag: Node3D
var _rocket: Node3D
var _star: Mesh


func begin(looks: Dictionary, wearing := {}) -> void:
	_looks = looks
	_wearing = wearing


func _ready() -> void:
	_wears = who
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("8a6fa6")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	var around := WorldEnvironment.new()
	around.environment = env
	add_child(around)
	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(-SUN.normalized())
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 14.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	camera = Camera3D.new()
	camera.fov = FIELD
	camera.far = 200.0
	add_child(camera)
	_build_sky()
	_build_planet()
	for kind: String in PLACES:
		var kid := Girl.new()
		kid.look = Look.of(_looks.get(kind, {"kind": kind}))
		kid.only_rod = ""
		kid.on_floor = true
		add_child(kid)
		kid.set_outfit(_wearing if kind == who else {})
		kids[kind] = kid
		_at[kind] = [PLACES[kind], PLACES[kind], 0.0]
	kitten = Cat.new()
	Cast.dress(kitten, {"build": "kitten", "fur": Pal.GINGER, "belly": Pal.WHITE, "stripes": [Color("d0743a"), Color("a4532c")], "socks": Pal.WHITE, "bib": 0.8,
			"tail_tip": Pal.WHITE, "gear": "tape", "always": true})
	kitten.sitting = true
	kitten.watching = true
	add_child(kitten)
	_at["kitten"] = [KITTEN_AT.x, KITTEN_AT.x, 0.0]
	_settle()


## At once where it all belongs, without going there first.
func _settle() -> void:
	for one: String in _at:
		_at[one][0] = _at[one][1]
	var to: Dictionary = VIEWS[_view]
	_now = [to["mid"], to["high"], to["up"]]
	_focus = 0.0
	_room_now = room
	_process(0.0)


# ------------------------------------------------------------ what the page asks for

## Both of them side by side: which is it to be?
func look_at_both(at_once := false) -> void:
	_both = true
	from_behind = false
	_view = "both"
	for kind: String in PLACES:
		_wake(kind)
		_at[kind][1] = PLACES[kind]
	_at["kitten"][1] = KITTEN_AT.x
	if at_once:
		_settle()


## This one comes to the top of the planet, and the other one runs off, waving.
func look_at_one(kind: String, at_once := false) -> void:
	_both = false
	who = kind
	_view = "whole" if _view == "both" else _view
	for other: String in PLACES:
		_wake(other)
		_at[other][1] = 0.0 if other == kind else signf(PLACES[other]) * GONE
	_at["kitten"][1] = KITTEN_BESIDE.x
	if at_once:
		_settle()


func view(called: String) -> void:
	_view = called
	if not _both:
		_at["kitten"][1] = (KITTEN_NEARER if called == "hair" else KITTEN_BESIDE).x


## The chosen child while both are there.
func mark(kind: String) -> void:
	if who != kind:
		who = kind
	greet("wave")


func hero() -> Girl:
	return kids[who]


## The chosen child looks like this from now on. `part` is what has changed (a part of the look): she looks at it.
func change(look: Dictionary, part := "") -> void:
	var kid := hero()
	kid.set_look(look)
	if part == "tail" and look["tail"] != "none":
		return  # (she is shown from behind for as long as tails are chosen: _show_tail())
	if part != "":
		greet(part)


## Without what she has from the shop, while her own clothes are chosen (in the mirror).
func dress(with_all: bool) -> void:
	var wears := _wearing if with_all and who == _wears else {}
	if not _wearing.is_empty() and hero()._dressed != wears:
		hero().set_outfit(wears)


## A whole other child, in a cloud of stars.
func surprise(look: Dictionary) -> void:
	var kid := hero()
	puff(true)
	kid.set_look(look)
	greet(["laugh", "wave", "clothes", "laugh"].pick_random())


## Stars fly out round her, and with `clouds` a soft cloud hides her for a moment.
func puff(clouds := false) -> void:
	var middle: Vector3 = hero().global_position + hero().global_basis.y.normalized() * float(_now[0])
	var wide: float = _now[1] * 0.30
	var start := randf() * TAU
	for k in 13:
		var a := start + k * TAU / 13.0 + randf_range(-0.16, 0.16)
		var way := Vector3(cos(a), sin(a) * 1.12, 0.0)
		var star := MeshInstance3D.new()
		star.mesh = _star
		star.material_override = Mat.pair([Pal.YELLOW, Pal.WHITE, Pal.ROSE][k % 3])
		var big: float = randf_range(0.034, 0.062) * float(_now[1]) / 1.1
		_fly(star, middle + way * wide * 0.55 + Vector3(0.0, 0.0, 0.30), middle + way * wide * randf_range(1.15, 1.75) + Vector3(0.0, 0.05, 0.34), big, randf_range(0.55, 0.85), randf_range(-4.0, 4.0))
	if not clouds:
		return
	for k in 26:
		var a := start + k * TAU / 26.0
		var way := Vector3(cos(a) * 0.8, sin(a) * 1.25, 0.0) * (1.0 if k % 2 == 0 else 0.72)
		var cloud := MeshInstance3D.new()
		cloud.mesh = Build.sphere_mesh(1.0, 24)
		cloud.material_override = Mat.pair([Pal.WHITE, Pal.CREAM, Pal.WHITE][k % 3])
		_fly(cloud, middle + way * wide * 0.42 + Vector3(0.0, 0.0, 0.26 + 0.02 * (k % 3)), middle + way * wide * randf_range(1.0, 1.45) + Vector3(0.0, 0.06, 0.20), wide * randf_range(0.09, 0.21), randf_range(0.36, 0.62), 0.0)


## One star or cloud from here to there: it swells, slows down and shrinks to nothing.
func _fly(what: MeshInstance3D, from: Vector3, to: Vector3, big: float, seconds: float, spins: float) -> void:
	what.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(what)
	what.position = from
	what.rotation.z = randf() * TAU
	what.scale = Vector3.ONE * big * 0.5
	var tween := what.create_tween().set_parallel()
	tween.tween_property(what, "position", to, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	tween.tween_property(what, "rotation:z", what.rotation.z + spins, seconds)
	tween.tween_property(what, "scale", Vector3.ONE * big, seconds * 0.25).set_ease(Tween.EASE_OUT)
	tween.tween_property(what, "scale", Vector3.ONE * 0.001, seconds * 0.6).set_delay(seconds * 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.chain().tween_callback(what.queue_free)


## She does something: a name from REACTIONS or REACTS_TO in girl.gd.
func greet(what: String) -> void:
	_idle = 0.0
	_next_idle = randf_range(6.0, 10.0)
	_busy = hero().react(what)


## She is ready to go.
func cheer() -> void:
	var kid := hero()
	kid.pose_as()
	kid.celebrate()
	_wish = 0.0
	kitten.glad()
	puff()


## She has been turned this much, in radians.
func turn_by(much: float) -> void:
	spin = wrapf(spin + much, -PI, PI)
	_spun = 0.0


## Where a child is in the picture, from 0 to 1 across and down it: for the red ring, and for a finger that taps on it.
func box_of(kind: String) -> Rect2:
	var kid: Node3D = kids[kind]
	var up := kid.global_basis.y.normalized()
	var foot := camera.unproject_position(kid.global_position)
	var crown := camera.unproject_position(kid.global_position + up * 1.16)
	var high := foot.y - crown.y
	var middle := (foot + crown) * 0.5
	return Rect2((middle - Vector2(high * 0.315, high * 0.548)) / Vector2(size), Vector2(high * 0.63, high * 1.08) / Vector2(size))


## For looks.gd: see what_is_seen() in main.gd.
func what_is_seen() -> Dictionary:
	return {"camera": camera, "girl": Vector3(_focus, 0.6, 0.0), "sun": SUN.normalized(), "day": 0.62, "spaceness": 0.0, "indoors": false,
			"sky": {"day_horizon": Color("f6d2b0"), "dusk_horizon": Color("e9b79f"), "night_horizon": Color("8a6fa6")}}


# ------------------------------------------------------------ living

func _process(delta: float) -> void:
	_time += delta
	_spun += delta
	if _spun > 2.6 and spin != 0.0:
		spin = lerpf(spin, 0.0, 1.0 - exp(-3.0 * delta))
		if absf(spin) < 0.002:
			spin = 0.0
	_look_on(delta)
	_go(delta)
	_live(delta)
	if _wish >= 0.0:
		_wish += delta / 1.5
		if _wish > 1.0:
			_wish = -1.0
	_sky.set_shader_parameter(&"wish", _wish)
	_flag.rotation.y = sin(_time * 1.7) * 0.22 + sin(_time * 3.1) * 0.10


## The camera glides: nearer for the face, and over to the side where nothing covers the child.
func _look_on(delta: float) -> void:
	var to: Dictionary = VIEWS[_view]
	var k := 1.0 - exp(-6.0 * delta)
	_now = [lerpf(_now[0], to["mid"], k), lerpf(_now[1], to["high"], k), lerpf(_now[2], to["up"], k)]
	_room_now = _room_now.lerp(room, k)
	var aspect := float(size.x) / maxf(size.y, 1.0)
	# (In a narrow window both must fit in from side to side.)
	var high: float = maxf(_now[1], 2.35 / aspect) if _both else maxf(_now[1], 0.62 / maxf(aspect * (_room_now.y - _room_now.x), 0.2))
	# (Beside one child the rocket is further down behind the hill: only its tip would show over the shelves.)
	_stand(_rocket, 2.05, -2.5, 0.5, 0.30 + 0.75 * clampf((2.0 - _now[1]) / 0.5, 0.0, 1.0), 0.62)
	var away := high * 0.5 / tan(deg_to_rad(FIELD * 0.5))
	var aside := (_room_now.x + _room_now.y) - 1.0
	var wide := high * aspect
	if not _both and _view == "whole":
		# (The kitten comes nearer to her where the picture ends so soon that it would be cut in two: 4:3, and beside the name.)
		_at["kitten"][1] = clampf(0.15 - (room.x + room.y) * 0.5 * float(to["high"]) * aspect, KITTEN_BESIDE.x, -0.26)
	camera.position = Vector3(_focus - aside * wide * 0.5 + sin(_time * 0.31) * 0.012, _now[0] - _now[2] * high + sin(_time * 0.43) * 0.006, away)
	# The sky goes with it, but only a little; the moon finds a place beside her ear.
	var sheet := 2.0 * (away + 60.0) * tan(deg_to_rad(FIELD * 0.5))
	_sky.set_shader_parameter(&"pan", aside * 7.0 * -1.0)
	var moon_to := Vector3(0.0, 0.265 * sheet, 0.088 * sheet) if _both else Vector3((aside * 0.5 + (_room_now.y - _room_now.x) * 0.36) * sheet * aspect, 0.37 * sheet, 0.062 * sheet)
	_moon = _moon.lerp(moon_to, k) if delta > 0.0 else moon_to
	_sky.set_shader_parameter(&"moon", Vector3(_moon.x + camera.position.x, _moon.y + camera.position.y - 0.5, _moon.z))


## Everybody goes where they belong, on the round top of the planet.
func _go(delta: float) -> void:
	for kind: String in PLACES:
		var kid: Girl = kids[kind]
		if not kid.visible:
			continue
		var at: Array = _at[kind]
		var left: float = at[1] - at[0]
		var fast := 5.2 if absf(at[1]) > 1.0 or absf(at[0]) > 1.0 else 2.6
		var step := clampf(left, -fast * delta, fast * delta)
		at[0] += step
		var going := absf(left) > 0.03
		kid.speed = fast if going else 0.0
		# To the side while she goes there, otherwise to the one who looks.
		var facing := (-PI * 0.5 if left > 0.0 else PI * 0.5) if going else PI + atan2(camera.position.x - at[0], camera.position.z) * 0.9 + (spin if kind == who else 0.0)
		if delta == 0.0 or not going and absf(angle_difference(at[2], facing)) > 9.0:
			at[2] = facing
		at[2] = lerp_angle(at[2], facing, 1.0 - exp(-13.0 * delta)) if delta > 0.0 else facing
		_stand(kid, at[0], 0.10 if _both and kind == who else 0.0, at[2])
		if not _both and kind != who and absf(left) < 0.05:
			kid.visible = false
			kid.process_mode = Node.PROCESS_MODE_DISABLED
	var cat: Array = _at["kitten"]
	var way: float = cat[1] - cat[0]
	var moving := absf(way) > 0.02
	cat[0] += clampf(way, -0.9 * delta, 0.9 * delta)
	kitten.sitting = not moving
	kitten.pace = 0.9 if moving else 0.0
	var look_way := (-PI * 0.5 if way > 0.0 else PI * 0.5) if moving else PI + (0.0 if _both else 0.62)
	cat[2] = lerp_angle(cat[2], look_way, 1.0 - exp(-9.0 * delta)) if delta > 0.0 else look_way
	var beside := KITTEN_NEARER.y if _view == "hair" else KITTEN_BESIDE.y
	_deep = move_toward(_deep, beside, 0.5 * delta) if delta > 0.0 else beside
	_stand(kitten, cat[0], lerpf(KITTEN_AT.y, _deep, clampf(cat[0] / KITTEN_NEARER.x, 0.0, 1.0)), cat[2], 0.0, KITTEN_SIZE)
	var kid_at := hero().global_position + hero().global_basis.y * 0.85
	# It looks up at the child, and sometimes at the one who looks at them.
	kitten.watch_point = kid_at if fmod(_time, 9.0) < 6.4 else camera.position


## On the ground `x` metres to the right of the top and `z` metres nearer, turned this way.
func _stand(node: Node3D, x: float, z: float, yaw: float, deeper := 0.0, size := 1.0) -> void:
	var up := Vector3(sin(x / RADIUS), 1.0, sin(z / RADIUS)).normalized()
	var frame := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, yaw)
	node.transform = Transform3D(frame.scaled(Vector3.ONE * size), up * (RADIUS - deeper) - Vector3(0.0, RADIUS, 0.0))


## Small things they do of their own accord.
func _live(delta: float) -> void:
	_idle += delta
	_busy -= delta
	if from_behind and _busy <= 0.0 and not _both and hero().look["tail"] != "none":
		if not hero().get_meta("tail_shown", false):
			hero().set_meta("tail_shown", true)
			hero().pose_as(_show_tail, 0.3)
	elif hero().get_meta("tail_shown", false) and (not from_behind or hero().look["tail"] == "none"):
		hero().set_meta("tail_shown", false)
		hero().pose_as()
	if _idle < _next_idle or from_behind:
		return
	_idle = 0.0
	_next_idle = randf_range(6.0, 11.0)
	if _both and randf() < 0.45:
		# The other one waves too: me, me!
		(kids["boy" if who == "girl" else "girl"] as Girl).react("wave")
	elif randf() < 0.2:
		kitten.glad()
	else:
		var glad := ["wave", "laugh", "hair", "clothes", "wave"]
		if hero().look["tail"] != "none":
			glad.append("tail")
		_busy = hero().react(glad.pick_random())


## Half turned away, looking back over the shoulder at the tail, for as long as tails are chosen.
func _show_tail(t: float, _who: Node3D) -> Dictionary:
	var glad := maxf(0.0, 1.0 - t * 0.5)
	return {"pose": [0.05, -0.05, 0.05, 0.1, -0.35, 0.1, 0.45, 0.4, 0.35, 0.4, 0.03, 0.0], "turn": Vector3(0.0, -2.0, 0.0),
		"head": Vector3(-0.08 + 0.03 * sin(t * 1.3), 1.05, 0.08), "gaze": Vector2(0.7, -0.1), "laugh": t < 1.6, "tail": 0.35 + 0.65 * glad}


func _wake(kind: String) -> void:
	var kid: Girl = kids[kind]
	kid.process_mode = Node.PROCESS_MODE_INHERIT
	kid.visible = true


# ------------------------------------------------------------ building

func _build_sky() -> void:
	_sky = ShaderMaterial.new()
	_sky.shader = SKY
	var quad := QuadMesh.new()
	quad.size = Vector2(110.0, 46.0)
	var sheet := MeshInstance3D.new()
	sheet.mesh = quad
	sheet.material_override = _sky
	sheet.position = Vector3(0.0, 0.5, -60.0)
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)


func _build_planet() -> void:
	var ground := Node3D.new()
	add_child(ground)
	var one := Build.plate(ground, Build.star(5, 1.0, 0.52), 0.34, Mat.pair(Pal.YELLOW), Vector3.ZERO, Vector3.ZERO, 0.12)
	_star = one.mesh
	one.queue_free()
	Build.sphere(ground, RADIUS, Mat.pair(Pal.GRASS), Vector3(0.0, -RADIUS, 0.0), Vector3.ONE, 96)
	# Lighter grass where many have stood, like a stage.
	var worn := Build.cylinder(ground, 1.12, 1.18, 0.10, Mat.pair(Pal.CLOVER), Vector3(0.0, -0.166, 0.0), Vector3.ZERO, 48)
	worn.scale.z = 0.62
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# The rocket they are going to fly with, a little way behind them.
	var rocket := RocketModel.whole()
	for body in rocket.find_children("*", "StaticBody3D", true, false):
		body.free()
	ground.add_child(rocket)
	_rocket = rocket
	for thing: Array in [["lamp", -1.72, -0.85, 0.3, 0.62], ["mailbox", 1.62, -0.35, 2.7, 0.8], ["basket:apples", -1.22, 0.10, 0.4, 0.62],
			["signpost", 0, 0, 0, 0]]:
		if thing[4] == 0:
			continue
		var made := Props.make(thing[0])
		_only_a_picture(made)
		ground.add_child(made)
		_stand(made, thing[1], thing[2], thing[3], 0.0, thing[4])
	for plant: Array in [["apple", -2.75, -2.3, 0.55], ["spruce", -3.5, -3.0, 0.42], ["young_spruce", -3.1, -1.7, 0.55], ["birch", 3.3, -2.9, 0.42], ["young_spruce", 3.05, -1.6, 0.6],
			["bush", -2.25, -1.2, 0.5], ["fern", 2.35, -0.9, 0.7], ["fern", -1.9, -0.2, 0.55], ["stone", 1.30, 0.42, 0.42], ["stone", -1.52, 0.66, 0.36], ["toadstool", 1.18, 0.62, 0.9],
			["toadstool", 1.28, 0.78, 0.62], ["lupin", -1.45, -0.62, 0.7], ["lupin", -1.62, -0.55, 0.6], ["lupin", 1.86, -0.52, 0.66]]:
		_plant(ground, plant[0], plant[1], plant[2], plant[3], rng)
	# Flowers in three groups with open grass between them, and tufts here and there.
	for group: Array in [[-1.18, 0.46, "daisy", 6], [1.52, 0.20, "poppy", 5], [-1.70, 0.30, "harebell", 6], [0.62, 1.10, "daisy", 4], [2.05, 0.10, "buttercup", 5], [-0.16, 1.28, "clover", 4]]:
		for k in int(group[3]):
			_plant(ground, group[2], group[0] + rng.randfn() * 0.13, group[1] + rng.randfn() * 0.09, rng.randf_range(0.34, 0.50), rng)
	for k in 26:
		var a := rng.randf() * TAU
		var far := rng.randf_range(1.0, 2.3)
		_plant(ground, "grass", cos(a) * far * 1.15, sin(a) * far * 0.75, rng.randf_range(0.35, 0.6), rng)
	# A flag on a pole that the wind moves.
	var pole := Build.pivot(ground)
	_stand(pole, 0.0, -2.1, 0.0, 0.0, 0.62)
	Build.cylinder(pole, 0.022, 0.034, 2.7, Mat.pair(Pal.WOOD), Vector3(0.0, 1.35, 0.0), Vector3.ZERO, 8)
	Build.sphere(pole, 0.06, Mat.pair(Pal.YELLOW), Vector3(0.0, 2.72, 0.0))
	_flag = Build.pivot(pole, Vector3(0.0, 2.44, 0.0))
	var cloth := []
	for k in 13:
		cloth.append(Vector2(0.03 + k * 0.055, 0.19 - k * 0.0135 + sin(k * 0.95) * 0.022))
	for k in range(12, -1, -1):
		cloth.append(Vector2(0.03 + k * 0.055, -0.19 + k * 0.0135 + sin(k * 0.95) * 0.022))
	Build.plate(_flag, cloth, 0.016, Mat.pair(Pal.RED))


func _plant(ground: Node3D, kind: String, x: float, z: float, size: float, rng: RandomNumberGenerator) -> void:
	var plant := Nature.model(kind, {"turn": rng.randf() * TAU}, rng)
	_only_a_picture(plant)
	ground.add_child(plant)
	_stand(plant, x, z, rng.randf() * TAU, 0.0, size)


## Nothing here is bumped into or sat on.
func _only_a_picture(node: Node3D) -> void:
	for body in node.find_children("*", "CollisionObject3D", true, false):
		body.free()
	for rest in node.find_children("Rest*", "", true, false):
		rest.free()
