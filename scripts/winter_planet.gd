extends "res://scripts/world.gd"
## The winter planet (Talviplaneetta). When she first comes it is pitch dark:
## all the Christmas lights have gone out. A path goes right round the planet,
## past eight big buttons (winter_quest.gd). Each lights up the strings, trees
## and houses round it, and it gets lighter there; a row of small lights then
## runs along the path to the next one. The eighth button makes a giant
## Christmas tree grow on the square, and the whole planet lights up.
##
## Places are given with round(): metres along the path from the landing place,
## and metres to the left or right of that line.

const Critter := preload("res://scripts/critter.gd")
const FairyLights := preload("res://scripts/fairy_lights.gd")
const WinterQuest := preload("res://scripts/winter_quest.gd")
const RingPlanet := preload("res://scripts/ring_planet.gd")

const SNOW := [Color("f7fafd"), Color("c3d2ea")]
const DRIFT := [Color("ffffff"), Color("d3dff2")]
const TRODDEN := [Color("dfe6f1"), Color("a9b9d6")]
const ICE := [Color("c4e6f5"), Color("8dbfe0")]
const CASTLE := [Color("b5dcf2"), Color("7ba9d6")]
const LOG := [Color("a5673f"), Color("74432c")]

## The path round the planet, through places as round() takes them.
const WAY := [Vector2(0.0, 0.0), Vector2(9.5, 1.0), Vector2(25.0, -6.0), Vector2(41.0, -4.0), Vector2(57.0, 6.0), Vector2(72.0, 4.0), Vector2(88.0, -5.0),
		Vector2(103.0, -2.0), Vector2(119.0, 6.0), Vector2(134.0, 3.0), Vector2(149.0, -6.0), Vector2(163.0, -3.0), Vector2(179.0, 5.0), Vector2(194.0, 2.0), Vector2(214.0, 0.0)]
## The eight buttons: beside the path, and which point of WAY each is at.
const BUTTONS := [Vector2(10.5, 3.4), Vector2(41.0, -1.9), Vector2(72.5, 1.5), Vector2(103.0, -4.6), Vector2(134.0, 5.4), Vector2(163.0, -0.7), Vector2(194.0, 4.5), Vector2(213.5, 2.4)]
const BUTTON_ON_WAY := [1, 3, 5, 7, 9, 11, 13, 14]

const TIUKU_AT := Vector2(5.4, -2.6)
const LAKE := Vector2(41.0, 8.5)
const LAKE_SIZE := 8.0
const CASTLE_AT := Vector2(103.0, 10.5)
const IGLOO_AT := Vector2(165.0, 7.5)
const SLEIGH_AT := Vector2(195.0, -6.0)
const TREE_AT := Vector2(227.0, 0.0)
const SQUARE := 10.5
## The giant tree.
const TREE_HIGH := 22.0

## How light it is: all dark, and with every light on. In between, it depends
## on how near she is to a button that she has pressed.
const DARK_TINT := Vector3(0.03, 0.036, 0.085)
const LIGHT_TINT := Vector3(0.6, 0.55, 0.67)
const DARK_SKY := [Color("0c1226"), Color("03040a"), Color("0a0f1f")]
const LIGHT_SKY := [Color("b06e9d"), Color("1f2b6c"), Color("6a659f")]

## How bright her own little light is. (Lamps are dimmed by the tint too, so it is made up for.)
const LANTERN := 0.42

## How brightly the planet is lit where she is, from 0 to 1.
var level := 0.0
## The eight places: {dir, lights, trail, windows, lamps, glow, lit}.
var places: Array[Dictionary] = []
var tree_lights: FairyLights
var finished := false
## The middle of the square, where the tree grows.
var square := Vector3.UP

var _clear: Array = []  # [place, how far round it nothing may grow]
var _tree: Node3D
var _star: Node3D
var _lantern: OmniLight3D
var _flakes: CPUParticles3D
var _shown_level := -1.0
var _pines: Array = []  # [direction, size] of the trees that get lights


func _init() -> void:
	title = "Talviplaneetta"
	house_at = Vector2(-13.5, -1.5)
	house_faces = Vector2(0.0, 1.0)
	sky = {
		"day_horizon": LIGHT_SKY[0], "day_zenith": LIGHT_SKY[1], "dusk_horizon": LIGHT_SKY[0], "dusk_zenith": LIGHT_SKY[1],
		"night_horizon": DARK_SKY[0], "night_zenith": DARK_SKY[1],
		"cloud_day": LIGHT_SKY[2], "cloud_day_under": LIGHT_SKY[2], "cloud_dusk": LIGHT_SKY[2], "cloud_night": DARK_SKY[2],
		"sun_color": Color("eef1ff"), "star_color": Color("fff6d8"), "space_edge": Color("33406e"),
	}
	always = 0.0
	sun_slope = deg_to_rad(38.0)
	night_tint = DARK_TINT
	dusk_tint = DARK_TINT
	day_tint = DARK_TINT
	mote_color = Color("cfe0ff")


func _ready() -> void:
	_build_snow_ground()
	await rest()
	square = round_dir(TREE_AT)
	_clear = [[village(Vector2.ZERO), 6.0], [village(house_at), House.SIZE + 1.5], [round_dir(LAKE), LAKE_SIZE + 2.5], [round_dir(CASTLE_AT), 8.5],
			[round_dir(IGLOO_AT), 5.5], [round_dir(SLEIGH_AT), 4.5], [square, SQUARE + 2.5], [round_dir(TIUKU_AT), 3.0]]
	for at in BUTTONS:
		_clear.append([round_dir(at), 3.2])
	_build_house()
	await rest()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2412
	_make_lights()
	await rest()
	_build_elf_village(rng)
	await rest()
	_build_lake()
	await rest()
	_build_deep_forest(rng)
	await rest()
	_build_castle()
	await rest()
	_build_candy_lane()
	await rest()
	_build_snow_cats()
	await rest()
	_build_sleigh()
	await rest()
	_build_square()
	await rest()
	_build_trails()
	await rest()
	await _build_woods(rng)
	await rest()
	_hang_on_pines()
	await rest()
	_build_tree()
	await rest()
	for place in places:
		place["lights"].finish()
		place["trail"].finish()
	tree_lights.finish()
	await rest()
	await _add_life()
	await rest()
	_build_air()
	await rest()
	quest = add_part(WinterQuest.new(), "WinterQuest")
	await rest()
	await preload("res://scripts/far/far_places.gd").build(self, preload("res://scripts/far/winter_places.gd").new())
	add_part(preload("res://scripts/far/far_digs.gd").new(), "Digs")  # (there are things in the ground here too)
	await rest()
	built = true


func rocket_home() -> Vector3:
	return village(Vector2.ZERO)


func hello() -> String:
	return "Tervetuloa takaisin Talviplaneetalle!"


## `at.x` metres along the great circle that the path follows, `at.y` to its side.
func round_dir(at: Vector2) -> Vector3:
	var a := at.x / planet.ground_radius
	var b := at.y / planet.ground_radius
	var base := planet.plaza_dir * cos(a) + planet.plaza_south * sin(a)
	return (base * cos(b) + planet.plaza_east * sin(b)).normalized()


func may_land(dir: Vector3) -> bool:
	return planet.arc(dir, square) > SQUARE + 4.0


## The rocket goes round the giant tree.
func push_out(at: Vector3) -> Vector3:
	if not finished:
		return Vector3.ZERO
	var high := at.dot(square)
	if high < 0.0 or high > planet.ground_radius + TREE_HIGH + 5.0:
		return Vector3.ZERO
	var aside := at - square * high
	var need := 10.5
	if aside.length() > need:
		return Vector3.ZERO
	var over := square * (planet.ground_radius + TREE_HIGH + 5.0 - high)
	var out := (aside.normalized() if aside.length() > 0.1 else planet.plaza_east) * (need - aside.length())
	return out if out.length() < over.length() else over


func is_free(dir: Vector3, from_day_plaza: float, from_path: float) -> bool:
	if planet.arc(dir, planet.plaza_dir) < from_day_plaza:
		return false
	for entry in _clear:
		if planet.arc(dir, entry[0]) < entry[1]:
			return false
	return planet.path_distance(dir) > from_path


func _build_snow_ground() -> void:
	planet = Planet.new()
	planet.name = "Planet"
	planet.hill_seed = 24
	planet.hill_height = 2.6
	planet.pond_radius = 0.0
	planet.flat_spots = [[planet.plaza_dir, 12.0], [village(house_at), House.SIZE + 1.0], [round_dir_on(LAKE), LAKE_SIZE + 2.0], [round_dir_on(CASTLE_AT), 8.0],
			[round_dir_on(IGLOO_AT), 5.0], [round_dir_on(SLEIGH_AT), 4.5], [round_dir_on(TREE_AT), SQUARE + 3.0]]
	add_child(planet)
	var pieces := []
	for i in range(1, WAY.size()):
		pieces.append([round_dir(WAY[i - 1]), round_dir(WAY[i])])
	pieces.append([round_dir(TREE_AT), village(Vector2.ZERO)])
	pieces.append([village(Vector2.ZERO), village(house_at * 0.6)])
	planet.set_paths(pieces, [[village(Vector2.ZERO), 4.0], [round_dir(TREE_AT), SQUARE]])
	var ground: ShaderMaterial = planet.ground_material
	for paint in [["grass", SNOW], ["clover", DRIFT], ["path", TRODDEN], ["sand", TRODDEN]]:
		ground.set_shader_parameter(paint[0] + "_lit", paint[1][0])
		ground.set_shader_parameter(paint[0] + "_shade", paint[1][1])


## The same as round_dir(), for before the ground has been made.
func round_dir_on(at: Vector2) -> Vector3:
	return round_dir(at)


# ------------------------------------------------------------ the lights

func _make_lights() -> void:
	for i in BUTTONS.size():
		var dir := round_dir(BUTTONS[i])
		var lights := FairyLights.new()
		lights.name = "Lights%d" % i
		lights.source = planet.ground_point(dir)
		add_child(lights)
		var trail := FairyLights.new()
		trail.name = "Trail%d" % i
		trail.source = lights.source
		trail.runs = true
		trail.speed = 11.0
		add_child(trail)
		var windows := StandardMaterial3D.new()
		windows.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		windows.albedo_color = Color("141a30")
		var lamp := _lamp(9.0)
		add_child(lamp)
		lamp.position = lights.source + dir * 2.6
		places.append({"dir": dir, "lights": lights, "trail": trail, "windows": windows, "lamps": [lamp], "glow": 0.0, "lit": false})
	tree_lights = FairyLights.new()
	tree_lights.name = "TreeLights"
	tree_lights.speed = 7.5
	tree_lights.visible = false
	add_child(tree_lights)


## A lamp that stays off until its button is pressed.
func _lamp(reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.82, 0.58)
	lamp.light_energy = 0.0
	lamp.omni_range = reach
	lamp.omni_attenuation = 0.6
	lamp.shadow_enabled = false
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 34.0
	lamp.distance_fade_length = 8.0
	return lamp


## Button number `i` has been pressed (or was pressed in an earlier game).
func light_place(i: int, at_once := false) -> void:
	var place := places[i]
	if place["lit"]:
		return
	place["lit"] = true
	place["lights"].switch_on(at_once)
	if at_once:
		place["trail"].switch_on(true)
		place["windows"].albedo_color = Color("ffd77a")
		place["glow"] = 1.0
		return
	var t := create_tween()
	t.tween_property(place["windows"], "albedo_color", Color("ffd77a"), 0.8).set_delay(0.5)
	get_tree().create_timer(1.1, false).timeout.connect(place["trail"].switch_on)


func all_lit() -> bool:
	for place in places:
		if not place["lit"]:
			return false
	return true


## Everything is on: the tree grows up out of the snow, and its lights climb to the star.
func finish_lights(at_once := false) -> void:
	finished = true
	_tree.visible = true
	tree_lights.visible = true
	_tree.process_mode = Node.PROCESS_MODE_INHERIT
	for body in _tree.find_children("*", "StaticBody3D", true, false):
		body.process_mode = Node.PROCESS_MODE_INHERIT
	if at_once:
		_tree.scale = Vector3.ONE
		tree_lights.switch_on(true)
		_star.visible = true
		return
	_star.visible = false
	_tree.scale = Vector3(0.2, 0.02, 0.2)
	var t := create_tween()
	t.tween_property(_tree, "scale", Vector3(1.12, 0.9, 1.12), 2.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_tree, "scale", Vector3(0.95, 1.05, 0.95), 0.25).set_trans(Tween.TRANS_SINE)
	t.tween_property(_tree, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_SINE)
	t.tween_callback(tree_lights.switch_on)
	t.tween_interval(TREE_HIGH / tree_lights.speed)
	t.tween_callback(_light_star)


func _light_star() -> void:
	_star.visible = true
	Sfx.play("sparkle")
	var t := create_tween()
	t.tween_property(_star, "scale", Vector3.ONE, 0.5).from(Vector3.ONE * 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The colours of all lights on the planet, see bulb.gdshader.
func set_mode(mode: int) -> void:
	for place in places:
		place["lights"].set_mode(mode)
	tree_lights.set_mode(mode)


func _process(delta: float) -> void:
	var up: Vector3 = player.global_position.normalized()
	var lit := 0
	var near := 0.0
	for place in places:
		if place["lit"]:
			lit += 1
			place["glow"] = move_toward(place["glow"], 1.0, delta * 0.6)
		for lamp: OmniLight3D in place["lamps"]:
			lamp.light_energy = float(place["glow"]) * 0.75 / maxf(night_tint.x, 0.06)
		near = maxf(near, float(place["glow"]) * (1.0 - smoothstep(13.0, 34.0, planet.arc(up, place["dir"]))))
	var goal := 1.0 if finished else clampf(0.02 * lit + 0.34 * near, 0.0, 0.6)
	if _shown_level < 0.0:
		level = goal  # at the very beginning
	level = move_toward(level, goal, delta * 0.22)
	if absf(level - _shown_level) > 0.002 or (level == goal and _shown_level != level):
		_shown_level = level
		_set_level()
	# Her own little light, so that she sees where she steps in the dark.
	_lantern.global_position = player.global_position + up * 1.7
	_lantern.light_energy = LANTERN / maxf(lerpf(night_tint.x, 1.0, space.spaceness), 0.03) * (1.0 - smoothstep(0.1, 0.6, level))
	_lantern.visible = _lantern.light_energy > 0.05 and not player.indoors
	_flakes.visible = not player.indoors and player.global_position.length() < planet.ground_radius + 45.0
	if _flakes.visible:
		_flakes.global_transform = Transform3D(planet.upright_basis(up, up.cross(Vector3(0.31, 0.2, 0.93))), player.global_position + up * 7.0)
		_flakes.gravity = -up * 0.3
		_flakes.direction = Vector3.DOWN


func _set_level() -> void:
	night_tint = DARK_TINT.lerp(LIGHT_TINT, level)
	dusk_tint = night_tint
	day_tint = night_tint
	for part in [["horizon", 0], ["zenith", 1]]:
		var color: Color = DARK_SKY[part[1]].lerp(LIGHT_SKY[part[1]], level)
		for time in ["day_", "dusk_", "night_"]:
			sky[time + part[0]] = color
	var cloud: Color = DARK_SKY[2].lerp(LIGHT_SKY[2], level)
	for time in ["cloud_day", "cloud_day_under", "cloud_dusk", "cloud_night"]:
		sky[time] = cloud
	if space.here == self:
		space._dress_sky()


# ------------------------------------------------------------ building: what is beside each button

## Stands `node` at `at` and hangs `bulbs` ([place in the node, colour, size, halo]) that belong to button `i`.
func _put(i: int, node: Node3D, at: Vector3, toward: Vector3, bulbs: Array, strings: Array = []) -> void:
	stand(node, at, toward)
	var lights: FairyLights = places[i]["lights"]
	for bulb in bulbs:
		lights.add(node.transform * (bulb[0] as Vector3), bulb[1], bulb[2], bulb[3])
	for line in strings:
		lights.string_up(node.transform * (line[0] as Vector3), node.transform * (line[1] as Vector3), line[2], 0.4, 0.065)


func _build_elf_village(_rng: RandomNumberGenerator) -> void:
	var walls := [Pal.RED, Pal.YELLOW, Pal.DENIM]
	var at := [Vector2(17.0, 10.5), Vector2(20.5, -13.0), Vector2(5.5, 13.5)]
	for k in 3:
		var cottage := _cottage(walls[k], 0, k)
		_clear.append([round_dir(at[k]), 4.2])
		_things.append(round_dir(at[k]))
		_put(0, cottage[0], round_dir(at[k]), round_dir(Vector2(11.0, 0.0)), [], cottage[1])
		var lamp := _lamp(6.0)
		lamp.position = cottage[0].transform * Vector3(0.0, 1.7, -2.4)
		add_child(lamp)
		places[0]["lamps"].append(lamp)
	# Strings of lights from post to post round the landing place.
	_posts(0, [Vector2(-4.5, 4.0), Vector2(1.5, 5.8), Vector2(7.0, 5.6), Vector2(12.5, 6.4)])
	_posts(0, [Vector2(-3.5, -5.0), Vector2(2.5, -5.4), Vector2(8.5, -4.6), Vector2(14.5, -6.6)])


## A row of striped posts with strings of lights between them.
func _posts(i: int, row: Array, high := 2.7) -> void:
	var before := Vector3.ZERO
	for k in row.size():
		var dir := round_dir(row[k])
		var post := Node3D.new()
		for part in 8:
			Build.cylinder(post, 0.07, 0.07, high / 8.0, Mat.pair(Pal.RED if part % 2 == 0 else Pal.WHITE), Vector3(0.0, high * (part + 0.5) / 8.0 - 0.05, 0.0), Vector3.ZERO, 9)
		Build.sphere(post, 0.13, Mat.pair(Pal.YELLOW), Vector3(0.0, high + 0.05, 0.0), Vector3.ONE, 10)
		Decor.solid_cylinder(post, 0.09, high)
		stand(post, dir, planet.plaza_dir)
		_things.append(dir)
		_clear.append([dir, 1.6])
		var top := planet.ground_point(dir) + dir * (high - 0.1)
		if before != Vector3.ZERO:
			places[i]["lights"].string_up(before, top, 0.55, 0.45, 0.075, k * 2)
		before = top


## A log cottage with snow on its roof: [node, strings of lights].
func _cottage(wall: Array, zone: int, kind: int) -> Array:
	var c := Node3D.new()
	var paint := Mat.pair(wall)
	var white := Mat.pair(Pal.WHITE)
	var snow := Mat.pair(DRIFT)
	Build.box(c, Vector3(3.4, 2.5, 2.8), paint, Vector3(0.0, 0.9, 0.0))
	# The gable: the wall goes on up under the roof in three steps.
	for k in 4:
		Build.box(c, Vector3(3.3 - k * 0.86, 0.42, 2.78), paint, Vector3(0.0, 2.25 + k * 0.36, 0.0))
	for x: float in [-1.7, 1.7]:
		for z: float in [-1.4, 1.4]:
			Build.box(c, Vector3(0.2, 2.6, 0.2), white, Vector3(x, 0.9, z))
	for side: float in [-1.0, 1.0]:
		Build.box(c, Vector3(2.62, 0.14, 3.5), Mat.pair(Pal.DARK), Vector3(0.98 * side, 2.83, 0.0), Vector3(0.0, 0.0, -42.0 * side))
		Build.box(c, Vector3(2.66, 0.26, 3.6), snow, Vector3(1.07 * side, 2.96, 0.0), Vector3(0.0, 0.0, -42.0 * side))
		for k in 4:
			Build.sphere(c, 0.2, snow, Vector3(1.98 * side, 2.05, -1.35 + k * 0.9), Vector3(1.0, 0.75, 1.5), 9)
	Build.sphere(c, 0.3, snow, Vector3(0.0, 3.84, 0.0), Vector3(0.9, 0.6, 6.0), 12)
	Build.box(c, Vector3(0.5, 1.3, 0.5), Mat.pair(Pal.ROCK), Vector3(0.9, 3.6, 0.6))
	Build.box(c, Vector3(0.62, 0.2, 0.62), snow, Vector3(0.9, 4.3, 0.6))
	# The door with a wreath on it, and windows that light up.
	Build.box(c, Vector3(0.95, 1.65, 0.1), Mat.pair(Pal.WOOD), Vector3(0.0, 0.75, -1.42))
	Build.torus(c, 0.14, 0.25, Mat.pair(Pal.PINE), Vector3(0.0, 1.15, -1.5), Vector3(90.0, 0.0, 0.0))
	for k in 5:
		Build.sphere(c, 0.035, Mat.pair(Pal.RED), Vector3(sin(k * 1.26) * 0.2, 1.15 + cos(k * 1.26) * 0.2, -1.56), Vector3.ONE, 7)
	var glass: Material = places[zone]["windows"]
	for x: float in [-1.12, 1.12]:
		Build.box(c, Vector3(0.74, 0.84, 0.08), white, Vector3(x, 1.2, -1.41))
		Build.box(c, Vector3(0.58, 0.68, 0.1), glass, Vector3(x, 1.2, -1.42))
		Build.box(c, Vector3(0.05, 0.68, 0.12), white, Vector3(x, 1.2, -1.43))
		Build.box(c, Vector3(0.58, 0.05, 0.12), white, Vector3(x, 1.2, -1.43))
		Build.sphere(c, 0.1, snow, Vector3(x, 0.8, -1.5), Vector3(4.0, 0.7, 1.0), 9)
	Build.cylinder(c, 0.24, 0.24, 0.1, glass, Vector3(0.0, 2.6, -1.4), Vector3(90.0, 0.0, 0.0), 16)
	for side: float in [-1.0, 1.0]:
		Build.box(c, Vector3(0.1, 0.8, 1.0), glass, Vector3(1.69 * side, 1.2, 0.0))
	if kind == 1:
		Build.box(c, Vector3(1.6, 0.4, 0.7), Mat.pair(Pal.WOOD), Vector3(2.6, 0.15, -0.5))
		for k in 5:
			Build.cylinder(c, 0.12, 0.12, 0.8, Mat.pair(Pal.SAND), Vector3(2.1 + (k % 3) * 0.28, 0.45 + (k / 3) * 0.2, -0.5), Vector3(90.0, 0.0, 0.0), 8)
	Decor.solid_box(c, Vector3(3.5, 3.0, 2.9), Vector3(0.0, 1.0, 0.0))
	Decor.solid_box(c, Vector3(2.0, 1.3, 3.4), Vector3(0.0, 3.0, 0.0))
	# Lights along the edges of the roof, front and back.
	var strings := []
	for z: float in [-1.84, 1.84]:
		strings.append([Vector3(-2.0, 2.02, z), Vector3(0.0, 3.82, z), 0.0])
		strings.append([Vector3(0.0, 3.82, z), Vector3(2.0, 2.02, z), 0.0])
	for side: float in [-1.0, 1.0]:
		strings.append([Vector3(2.05 * side, 1.98, -1.84), Vector3(2.05 * side, 1.98, 1.84), 0.1])
	return [c, strings]


## A round frozen lake. She slides on it.
func _build_lake() -> void:
	var middle := round_dir(LAKE)
	add_child(_sheet(middle, LAKE_SIZE, 0.035, Mat.pair(ICE)))
	add_child(_sheet(round_dir(LAKE + Vector2(-1.6, -1.8)), LAKE_SIZE * 0.45, 0.045, Mat.pair([Color("dcf2fb"), Color("a9d2ea")])))
	for k in 15:
		# Low snow banks round it, with gaps to walk through.
		if k % 5 == 4:
			continue
		var a := k * TAU / 15.0 + 1.75
		var bank := Node3D.new()
		Build.sphere(bank, 1.0, Mat.pair(DRIFT), Vector3.ZERO, Vector3(1.75, 0.42, 0.8), 14)
		stand(bank, round_dir(LAKE + Vector2(cos(a), sin(a)) * (LAKE_SIZE + 0.7)), middle)
	var ring := []
	for k in 9:
		var a := k * TAU / 8.0 + 0.3
		ring.append(LAKE + Vector2(cos(a), sin(a)) * (LAKE_SIZE + 1.6))
	_posts(1, ring, 3.0)
	# And strings right across, from opposite posts to a pole in the middle of the ice.
	var pole := Node3D.new()
	for part in 10:
		Build.cylinder(pole, 0.08, 0.08, 0.52, Mat.pair(Pal.RED if part % 2 == 0 else Pal.WHITE), Vector3(0.0, part * 0.5 + 0.2, 0.0), Vector3.ZERO, 9)
	Build.sphere(pole, 0.22, Mat.pair(Pal.YELLOW), Vector3(0.0, 5.2, 0.0), Vector3.ONE, 12)
	Decor.solid_cylinder(pole, 0.12, 5.0)
	stand(pole, middle, planet.plaza_dir)
	_things.append(middle)
	for k in 8:
		var dir := round_dir(ring[k])
		places[1]["lights"].string_up(planet.ground_point(middle) + middle * 4.95, planet.ground_point(dir) + dir * 2.9, 0.7, 0.55, 0.08, k)


## A flat round patch lying on the ground (a piece of a ball).
func _sheet(middle: Vector3, wide: float, lift: float, mat: Material) -> MeshInstance3D:
	var basis_here := planet.upright_basis(middle, planet.plaza_dir if absf(middle.dot(planet.plaza_dir)) < 0.99 else planet.plaza_south)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var high := planet.ground_point(middle).length() + lift
	var rings := 8
	var around := 48
	for r in rings + 1:
		for k in around:
			var out := wide / planet.ground_radius * r / rings
			var a := k * TAU / around
			var dir := (basis_here * Vector3(sin(a) * sin(out), cos(out), cos(a) * sin(out))).normalized()
			tool.set_normal(dir)
			tool.add_vertex(dir * high)
	for r in rings:
		for k in around:
			var a := r * around + k
			var b := r * around + (k + 1) % around
			for corner in [a, b, a + around, b, b + around, a + around]:
				tool.add_index(corner)
	var arrays := tool.commit_to_arrays()
	Hedges._turn_outward(arrays)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var sheet := MeshInstance3D.new()
	sheet.mesh = mesh
	sheet.material_override = mat
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sheet


const Hedges := preload("res://scripts/hedges.gd")


## True where she slides (asked by player.gd).
func is_ice(dir: Vector3) -> bool:
	return planet.arc(dir, round_dir(LAKE)) < LAKE_SIZE


## Big pines on both sides of the path, with strings from one side to the other.
func _build_deep_forest(rng: RandomNumberGenerator) -> void:
	var before := Vector3.ZERO
	for k in 12:
		var s := 59.0 + k * 2.35
		var middle := _way_at(s)
		var side := 1.0 if k % 2 == 0 else -1.0
		var dir := round_dir(Vector2(s, middle + side * 3.9))
		if planet.arc(dir, places[2]["dir"]) < 2.4:
			dir = round_dir(Vector2(s, middle + side * 5.0))
		_plant(dir, rng.randf_range(1.45, 1.75), rng)
		var top := planet.ground_point(dir) + dir * 3.6
		if before != Vector3.ZERO:
			places[2]["lights"].string_up(before, top, 0.5, 0.5, 0.08, k)
		before = top


## How far aside the path is at `s` metres along it.
func _way_at(s: float) -> float:
	for i in range(1, WAY.size()):
		if s <= WAY[i].x:
			return lerpf(WAY[i - 1].y, WAY[i].y, (s - WAY[i - 1].x) / (WAY[i].x - WAY[i - 1].x))
	return 0.0


## A castle of ice blocks: four towers, walls, and steps up to the highest place.
func _build_castle() -> void:
	var ice := Mat.pair(CASTLE)
	var pale := Mat.pair(ICE)
	var snow := Mat.pair(DRIFT)
	var roof := Mat.pair(Pal.DENIM)
	var c := Node3D.new()
	var bulbs := []
	var strings := []
	var colors := FairyLights.COLORS
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var at := Vector3(5.0 * x, 0.0, 4.6 * z)
			Build.cylinder(c, 1.15, 1.35, 4.6, ice, at + Vector3(0.0, 1.9, 0.0), Vector3.ZERO, 14)
			Build.cylinder(c, 1.42, 1.3, 0.5, pale, at + Vector3(0.0, 4.2, 0.0), Vector3.ZERO, 14)
			Build.cylinder(c, 0.0, 1.6, 2.4, roof, at + Vector3(0.0, 5.65, 0.0), Vector3.ZERO, 16)
			Build.cylinder(c, 0.0, 0.86, 1.3, snow, at + Vector3(0.0, 6.24, 0.0), Vector3.ZERO, 16)
			Build.sphere(c, 0.16, Mat.pair(Pal.YELLOW), at + Vector3(0.0, 6.95, 0.0), Vector3.ONE, 9)
			Build.box(c, Vector3(0.5, 0.8, 0.1), places[3]["windows"], at + Vector3(0.0, 2.6, -1.22))
			var body := StaticBody3D.new()
			var shape := CollisionShape3D.new()
			var round_one := CylinderShape3D.new()
			round_one.radius = 1.3
			round_one.height = 6.0
			shape.shape = round_one
			shape.position = at + Vector3(0.0, 2.4, 0.0)
			body.add_child(shape)
			c.add_child(body)
			for k in 12:
				var a := k * TAU / 12.0
				bulbs.append([at + Vector3(sin(a) * 1.62, 4.42, cos(a) * 1.62), colors[k % 5], 0.09, 0.9 if k % 2 == 0 else 0.0])
			for k in 20:
				var part := k / 20.0
				bulbs.append([at + Vector3(sin(part * 15.0) * 1.62 * (1.0 - part), 4.6 + part * 2.2, cos(part * 15.0) * 1.62 * (1.0 - part)), colors[k % 5], 0.08, 0.7 if k % 3 == 0 else 0.0])
	# The walls: the front one has a gate in it.
	for wall in [[Vector3(-3.1, 0.0, -4.6), Vector3(2.0, 2.3, 0.8)], [Vector3(3.1, 0.0, -4.6), Vector3(2.0, 2.3, 0.8)], [Vector3(0.0, 0.0, 4.6), Vector3(7.8, 2.3, 0.8)],
			[Vector3(-5.0, 0.0, 0.0), Vector3(0.8, 2.3, 7.0)], [Vector3(5.0, 0.0, 0.0), Vector3(0.8, 2.3, 7.0)]]:
		var at: Vector3 = wall[0]
		var size: Vector3 = wall[1]
		Build.box(c, size, ice, at + Vector3(0.0, 0.9, 0.0))
		Decor.solid_box(c, size, at + Vector3(0.0, 0.9, 0.0))
		var long := maxf(size.x, size.z)
		var count := int(long / 1.1)
		for k in count:
			var along := (k + 0.5) / count * long - long * 0.5
			Build.box(c, Vector3(0.56, 0.5, 0.56), pale, at + (Vector3(along, 2.25, 0.0) if size.x > size.z else Vector3(0.0, 2.25, along)))
	Build.torus(c, 1.75, 2.3, pale, Vector3(0.0, 1.9, -4.6), Vector3(90.0, 0.0, 0.0), Vector3(1.0, 1.4, 1.0))
	for k in 13:
		var a := PI * k / 12.0
		bulbs.append([Vector3(-cos(a) * 2.05, 1.9 + sin(a) * 2.05, -5.1), colors[k % 5], 0.1, 1.0 if k % 2 == 0 else 0.0])
	# Blocks to jump up on, each higher than the one before.
	for block in [[Vector3(0.0, 0.0, 1.2), Vector3(5.4, 1.4, 4.6)], [Vector3(0.3, 1.4, 1.5), Vector3(3.9, 1.5, 3.4)], [Vector3(-0.2, 2.9, 1.8), Vector3(2.6, 1.6, 2.4)]]:
		var at: Vector3 = block[0] + Vector3(0.0, (block[1] as Vector3).y * 0.5 - 0.2, 0.0)
		Build.box(c, block[1], pale if at.y > 1.0 and at.y < 2.6 else ice, at)
		Build.box(c, (block[1] as Vector3) * Vector3(1.03, 0.0, 1.03) + Vector3(0.0, 0.14, 0.0), snow, at + Vector3(0.0, (block[1] as Vector3).y * 0.5, 0.0))
		Decor.solid_box(c, block[1] + Vector3(0.0, 0.08, 0.0), at)
		var half := (block[1] as Vector3) * 0.5
		for k in 4:
			var corner := [Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(-1, 1, 1)]
			strings.append([at + half * corner[k] * 1.03, at + half * corner[(k + 1) % 4] * 1.03, 0.12])
	for side: float in [-1.0, 1.0]:
		strings.append([Vector3(5.0 * side, 4.0, -3.4), Vector3(5.0 * side, 4.0, 3.4), 0.6])
	strings.append([Vector3(-3.7, 4.0, 4.6), Vector3(3.7, 4.0, 4.6), 0.7])
	_put(3, c, round_dir(CASTLE_AT), round_dir(Vector2(CASTLE_AT.x, 0.0)), bulbs, strings)
	var lamp := _lamp(9.0)
	lamp.position = c.transform * Vector3(0.0, 5.6, -1.5)
	add_child(lamp)
	places[3]["lamps"].append(lamp)


## The top of the castle's highest block, where a present waits.
func castle_top() -> Vector3:
	var dir := round_dir(CASTLE_AT)
	var frame := Transform3D(planet.upright_basis(dir, round_dir(Vector2(CASTLE_AT.x, 0.0))), planet.ground_point(dir))
	return frame * Vector3(-0.2, 4.38, 1.8)


## Candy canes as tall as trees on both sides of the path, with strings between them.
func _build_candy_lane() -> void:
	var before := {}
	for k in 9:
		var s := 120.5 + k * 3.3
		var middle := _way_at(s)
		for side: float in [-1.0, 1.0]:
			var dir := round_dir(Vector2(s, middle + side * 3.1))
			if planet.arc(dir, places[4]["dir"]) < 1.6:
				dir = round_dir(Vector2(s, middle + side * 4.4))
			var cane := candy_cane(3.4)
			Decor.solid_cylinder(cane, 0.16, 3.2)
			stand(cane, dir, round_dir(Vector2(s, middle)))
			_things.append(dir)
			_clear.append([dir, 1.8])
			var top: Vector3 = cane.transform * Vector3(0.0, 3.4, -0.5)
			if before.has(side):
				places[4]["lights"].string_up(before[side], top, 0.6, 0.45, 0.08, k)
			if side > 0.0 and before.has(-1.0):
				pass
			before[side] = top
			if side > 0.0:
				places[4]["lights"].string_up(before[-1.0], top, 0.5, 0.5, 0.08, k + 2)


## A striped candy cane, its hook toward -Z.
static func candy_cane(high: float) -> Node3D:
	var c := Node3D.new()
	var line: Array[Vector3] = []
	for k in 8:
		line.append(Vector3(0.0, (high - 0.7) * k / 7.0 - 0.1, 0.0))
	for k in range(1, 8):
		var a := PI * k / 7.0
		line.append(Vector3(0.0, high - 0.8 + sin(a) * 0.62, -0.55 + cos(a) * 0.55))
	for k in line.size() - 1:
		var mat := Mat.pair(Pal.RED if k % 2 == 0 else Pal.WHITE)
		Critter.stick(c, line[k], line[k + 1], 0.15, 0.15, mat)
		Build.sphere(c, 0.15, mat, line[k + 1], Vector3.ONE, 8)
	return c


## An igloo, and a family of snow cats round it.
func _build_snow_cats() -> void:
	var g := Node3D.new()
	var snow := Mat.pair(DRIFT)
	var line := Mat.pair(ICE)
	Build.sphere(g, 2.6, snow, Vector3(0.0, 0.0, 0.0), Vector3(1.0, 0.95, 1.0), 24)
	for k in 4:
		var high := 0.25 + k * 0.6
		var out := 2.6 * sqrt(1.0 - pow(high / 2.47, 2.0))
		Build.torus(g, out - 0.03, out + 0.025, line, Vector3(0.0, high, 0.0))
	Build.cylinder(g, 1.0, 1.0, 1.6, snow, Vector3(0.0, 0.2, -2.7), Vector3(90.0, 0.0, 0.0), 18)
	Build.torus(g, 0.82, 1.08, line, Vector3(0.0, 0.2, -3.48), Vector3(90.0, 0.0, 0.0))
	Build.cylinder(g, 0.8, 0.8, 0.08, places[5]["windows"], Vector3(0.0, 0.2, -3.5), Vector3(90.0, 0.0, 0.0), 18)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 2.5
	shape.shape = ball
	body.add_child(shape)
	g.add_child(body)
	Decor.solid_box(g, Vector3(1.9, 1.7, 1.6), Vector3(0.0, 0.3, -2.7))
	var bulbs := []
	for k in 80:
		# A string winding round and round, up to the top.
		var part := k / 80.0
		var up := 0.12 + part * 0.86
		var out := sqrt(1.0 - up * up)
		var a := part * TAU * 4.2
		if absf(wrapf(a - PI, -PI, PI)) < 0.45 and up < 0.5:
			continue
		bulbs.append([Vector3(sin(a) * out * 2.66, up * 2.54, cos(a) * out * 2.66), FairyLights.COLORS[k % 5], 0.085, 0.8 if k % 2 == 0 else 0.0])
	_put(5, g, round_dir(IGLOO_AT), places[5]["dir"], bulbs)
	var family := [Vector2(158.0, -8.5), Vector2(161.0, -9.8), Vector2(164.5, -9.4), Vector2(159.6, 5.2), Vector2(170.5, 2.6), Vector2(168.5, -7.2)]
	for k in family.size():
		var dir := round_dir(family[k])
		var cat := Node3D.new()
		cat.add_child(RingPlanet.snow_cat())
		(cat.get_child(0) as Node3D).scale = Vector3.ONE * [1.9, 1.35, 1.0, 1.5, 1.15, 2.2][k]
		Build.melt(cat)
		Decor.solid_cylinder(cat, 0.45 * [1.9, 1.35, 1.0, 1.5, 1.15, 2.2][k], 1.4)
		stand(cat, dir, places[5]["dir"])
		_things.append(dir)
		_clear.append([dir, 1.8])
	_posts(5, [Vector2(155.0, -7.4), Vector2(160.0, -11.6), Vector2(167.0, -10.6), Vector2(172.5, -6.0)], 3.0)


## Father Christmas's sleigh, full of presents, waiting for its reindeer.
func _build_sleigh() -> void:
	var s := Node3D.new()
	var red := Mat.pair(Pal.RED)
	var gold := Mat.pair(Pal.YELLOW)
	for side: float in [-1.0, 1.0]:
		Build.rope(s, [Vector3(0.62 * side, 0.1, 1.5), Vector3(0.62 * side, 0.06, 0.0), Vector3(0.62 * side, 0.08, -1.5), Vector3(0.62 * side, 0.35, -2.1), Vector3(0.62 * side, 0.75, -2.1), Vector3(0.62 * side, 0.8, -1.8)],
				[0.06, 0.06, 0.06, 0.06, 0.06, 0.06], gold, 8)
		for z: float in [-1.0, 0.9]:
			Build.cylinder(s, 0.045, 0.045, 0.5, gold, Vector3(0.6 * side, 0.3, z), Vector3.ZERO, 7)
		Build.box(s, Vector3(0.12, 0.75, 2.6), red, Vector3(0.75 * side, 0.9, 0.0))
		Build.box(s, Vector3(0.16, 0.1, 2.7), gold, Vector3(0.75 * side, 1.3, 0.0))
	Build.box(s, Vector3(1.5, 0.14, 2.8), red, Vector3(0.0, 0.56, 0.0))
	Build.box(s, Vector3(1.6, 1.4, 0.14), red, Vector3(0.0, 1.2, 1.35), Vector3(12.0, 0.0, 0.0))
	Build.rope(s, [Vector3(0.0, 0.56, -1.3), Vector3(0.0, 0.75, -1.65), Vector3(0.0, 1.25, -1.6)], [0.62, 0.62, 0.5], red, 10, 3, 0.2)
	Build.box(s, Vector3(1.4, 0.3, 0.6), Mat.pair(Pal.DENIM), Vector3(0.0, 0.8, -0.4))
	var paints := [Pal.LEAF, Pal.DENIM, Pal.PINK, Pal.YELLOW, Pal.PLUM, Pal.WHITE]
	for k in 8:
		var present := Build.pivot(s, Vector3([-0.4, 0.32, 0.0, -0.3, 0.38, 0.05, -0.2, 0.25][k], [0.85, 0.85, 1.3, 1.35, 1.35, 1.75, 0.85, 1.75][k], [0.4, 0.5, 0.45, 0.95, 0.9, 0.7, 0.95, 1.0][k]), Vector3(0.0, k * 37.0, 0.0))
		gift_box(present, 0.4 + 0.08 * (k % 3), paints[k % 6], Pal.RED if k % 2 == 0 else Pal.YELLOW)
	Build.melt(s)
	Decor.solid_box(s, Vector3(1.6, 1.8, 2.9), Vector3(0.0, 0.8, 0.0))
	var bulbs := []
	for side: float in [-1.0, 1.0]:
		for k in 9:
			bulbs.append([Vector3(0.86 * side, 1.28 - 0.1 * sin(k * PI / 2.0), -1.25 + k * 0.31), FairyLights.COLORS[k % 5], 0.065, 0.6 if k % 2 == 0 else 0.0])
	_put(6, s, round_dir(SLEIGH_AT), round_dir(SLEIGH_AT + Vector2(8.0, 3.0)), bulbs)
	_posts(6, [Vector2(187.0, 6.8), Vector2(193.0, 9.0), Vector2(199.5, 8.0), Vector2(205.0, 5.0)], 2.8)
	_posts(6, [Vector2(187.5, -4.0), Vector2(191.0, -9.6), Vector2(197.5, -10.4), Vector2(203.0, -6.6)], 2.8)


## A present: a box `size` metres wide with a ribbon and a bow.
static func gift_box(parent: Node3D, size: float, paper: Array, ribbon: Array) -> void:
	Build.box(parent, Vector3(size, size * 0.8, size), Mat.pair(paper))
	Build.box(parent, Vector3(size * 1.06, size * 0.18, size * 1.06), Mat.pair(paper), Vector3(0.0, size * 0.36, 0.0))
	Build.box(parent, Vector3(size * 0.18, size * 0.94, size * 1.08), Mat.pair(ribbon), Vector3(0.0, size * 0.02, 0.0))
	Build.box(parent, Vector3(size * 1.08, size * 0.94, size * 0.18), Mat.pair(ribbon), Vector3(0.0, size * 0.02, 0.0))
	for side: float in [-1.0, 1.0]:
		Build.sphere(parent, size * 0.17, Mat.pair(ribbon), Vector3(size * 0.15 * side, size * 0.56, 0.0), Vector3(1.3, 0.85, 0.6), 9)
	Build.sphere(parent, size * 0.1, Mat.pair(ribbon), Vector3(0.0, size * 0.53, 0.0), Vector3.ONE, 8)


func _build_square() -> void:
	var ring := []
	for k in 13:
		var a := k * TAU / 12.0 + PI / 12.0
		ring.append(TREE_AT + Vector2(cos(a), sin(a)) * SQUARE)
	_posts(7, ring, 3.4)


## Small lights on sticks, on both sides of the path, from each button to the next.
func _build_trails() -> void:
	for i in BUTTONS.size():
		var line: Array[Vector3] = []
		if i == 7:
			line = [round_dir(TREE_AT + Vector2(SQUARE, 0.0)), round_dir(Vector2(planet.ground_radius * TAU - 4.0, 0.0))]
		else:
			for k in range(BUTTON_ON_WAY[i], BUTTON_ON_WAY[i + 1] + 1):
				line.append(round_dir(WAY[k]))
		var gone := 0.0
		for k in line.size() - 1:
			var long: float = planet.arc(line[k], line[k + 1])
			var steps := maxi(1, int(long / 1.7))
			for n in steps:
				var dir := line[k].slerp(line[k + 1], (n + 0.5) / steps).normalized()
				var aside := dir.cross(line[k + 1] - line[k]).normalized()
				for side: float in [-1.0, 1.0]:
					var at := (dir + aside * side * 1.75 / planet.ground_radius).normalized()
					var foot := planet.ground_point(at)
					places[i]["trail"].cord(foot - at * 0.1, foot + at * 0.3)
					places[i]["trail"].add(foot + at * 0.36, FairyLights.WARM, 0.085, 1.0, gone + long * (n + 0.5) / steps)
			gone += long


# ------------------------------------------------------------ trees

func _build_woods(rng: RandomNumberGenerator) -> void:
	var placed := 0
	for attempt in 4000:
		if placed >= 78:
			break
		var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if not is_free(dir, 9.0, 3.4):
			continue
		var crowded := false
		for trunk in _trees:
			crowded = crowded or planet.arc(dir, trunk) < 4.2
		if crowded:
			continue
		_plant(dir, rng.randf_range(0.85, 1.5), rng)
		placed += 1
	await _sprinkle(60, rng, func() -> Node3D:
		var drift := Node3D.new()
		var wide := rng.randf_range(0.7, 1.9)
		Build.sphere(drift, wide, Mat.pair(DRIFT), Vector3(0.0, -0.06, 0.0), Vector3(1.0, rng.randf_range(0.18, 0.34), rng.randf_range(0.6, 1.0)), 14)
		Build.no_shadows(drift)
		return drift, 6.5, 4.0, false)
	await rest()
	await _sprinkle(40, rng, func() -> Node3D:
		# A berry bush under the snow.
		var bush := Node3D.new()
		Build.sphere(bush, 0.36, Mat.pair(Pal.PINE), Vector3(0.0, 0.18, 0.0), Vector3(1.2, 0.8, 1.1), 11)
		Build.sphere(bush, 0.33, Mat.pair(DRIFT), Vector3(0.0, 0.3, 0.0), Vector3(1.15, 0.6, 1.05), 11)
		for k in 8:
			Build.sphere(bush, 0.05, Mat.pair(Pal.RED), Vector3(cos(k * 2.4) * 0.4, 0.16 + 0.05 * (k % 3), sin(k * 2.4) * 0.37), Vector3.ONE, 6)
		Build.no_shadows(bush)
		return bush, 6.5, 4.0, false)
	await rest()


## A snowy pine `size` times as big as a small one, 4.1 metres high.
func _plant(dir: Vector3, size: float, rng: RandomNumberGenerator) -> void:
	var t := Node3D.new()
	var needles := Mat.pair(Pal.PINE)
	var snow := Mat.pair(DRIFT)
	Build.cylinder(t, 0.11, 0.17, 1.3, Mat.pair(Pal.WOOD), Vector3(0.0, 0.5, 0.0), Vector3.ZERO, 8)
	for layer: Array in PINE_LAYERS:
		Build.cylinder(t, 0.0, layer[0], layer[1], needles, Vector3(0.0, layer[2], 0.0), Vector3.ZERO, 11)
		Build.cylinder(t, 0.0, layer[0] * 0.62, layer[1] * 0.56, snow, Vector3(0.0, layer[2] + layer[1] * 0.25, 0.0), Vector3.ZERO, 11)
	Build.melt(t)
	t.scale = Vector3.ONE * size
	var holder := Node3D.new()
	holder.add_child(t)
	Decor.solid_cylinder(holder, 0.3 * size, 3.2 * size)
	stand(holder, dir, (dir + Vector3(rng.randfn(), rng.randfn(), rng.randfn())).normalized())
	_trees.append(dir)
	_things.append(dir)
	_pines.append([dir, size])


## The three skirts of a pine: how wide, how high, and where its middle is.
const PINE_LAYERS := [[1.15, 1.5, 1.55], [0.9, 1.3, 2.4], [0.6, 1.1, 3.2]]


## Every pine gets lights, which belong to the button nearest to it.
func _hang_on_pines() -> void:
	var count := 0
	for pine in _pines:
		var dir: Vector3 = pine[0]
		var size: float = pine[1]
		var nearest := 0
		for i in places.size():
			if planet.arc(dir, places[i]["dir"]) < planet.arc(dir, places[nearest]["dir"]):
				nearest = i
		var foot := planet.ground_point(dir)
		var frame := planet.upright_basis(dir, planet.plaza_south if absf(dir.dot(planet.plaza_south)) < 0.9 else planet.plaza_east)
		for layer: Array in PINE_LAYERS:
			for k in 8:
				var part := 0.06 + 0.5 * k / 8.0
				var a := k * TAU / 8.0 + float(layer[2]) * 2.0
				var out: float = layer[0] * (1.0 - part) + 0.05
				count += 1
				places[nearest]["lights"].add(foot + frame * (Vector3(sin(a) * out, layer[2] + layer[1] * (part - 0.5), cos(a) * out) * size), FairyLights.COLORS[count % 5], 0.085, 0.85 if k % 3 == 0 else 0.0)
		places[nearest]["lights"].add(foot + dir * 3.85 * size, Color("ffe27a"), 0.16, 1.7)


## The giant tree: seven skirts with snow on their edges, balls, and a star.
## It is hidden until every button has been pressed.
func _build_tree() -> void:
	_tree = Node3D.new()
	_tree.name = "GiantTree"
	var foot := planet.ground_point(square)
	_tree.transform = Transform3D(planet.upright_basis(square, round_dir(Vector2(214.0, 0.0))), foot)
	tree_lights.source = foot
	var snow := Mat.pair(DRIFT)
	var balls := [Pal.RED, Pal.YELLOW, Pal.DENIM, Pal.PINK, Pal.WHITE]
	Build.cylinder(_tree, 0.7, 1.05, 4.6, Mat.pair(Pal.WOOD), Vector3(0.0, 1.6, 0.0), Vector3.ZERO, 16)
	var count := 0
	for k in 7:
		var low := 2.15 + k * 2.5
		var wide := 7.0 * (1.0 - k / 7.9)
		var folds := 16 - k
		Build.lathe(_tree, [Vector3(0.12, low + 4.3, 0.0), Vector3(wide * 0.42, low + 2.5, 0.02 * wide), Vector3(wide * 0.76, low + 1.0, 0.04 * wide), Vector3(wide, low, 0.05 * wide), Vector3(wide * 0.94, low - 0.25, 0.05 * wide), Vector3(0.3, low - 0.2, 0.0)],
				Mat.pair(Pal.PINE if k % 2 == 0 else Pal.LEAF), Vector3.ZERO, Vector3.ZERO, 112, folds, k * 1.3)
		Build.lathe(_tree, [Vector3(wide * 0.955, low + 0.26, 0.05 * wide), Vector3(wide * 1.012, low + 0.1, 0.055 * wide), Vector3(wide * 1.02, low - 0.1, 0.055 * wide), Vector3(wide * 1.0, low - 0.24, 0.05 * wide), Vector3(wide * 0.95, low + 0.1, 0.05 * wide)],
				snow, Vector3.ZERO, Vector3.ZERO, 112, folds, k * 1.3)
		var many := int(wide * 2.0)
		for n in many:
			var a := (n + 0.5 * (k % 2)) * TAU / many
			Build.sphere(_tree, 0.36, Mat.pair(balls[(n + k) % 5]), Vector3(sin(a) * wide * 1.0, low - 0.5, cos(a) * wide * 1.0), Vector3.ONE, 14)
			Build.cylinder(_tree, 0.08, 0.08, 0.14, Mat.pair(Pal.YELLOW), Vector3(sin(a) * wide * 1.0, low - 0.12, cos(a) * wide * 1.0), Vector3.ZERO, 8)
		for row in 2:
			var part: float = [0.34, 0.72][row]
			var out := lerpf(wide * 0.98, wide * 0.4, part) + 0.14
			var high := lerpf(low + 0.1, low + 2.6, part)
			var bulbs := int(out * 4.6)
			for n in bulbs:
				var a := n * TAU / bulbs + row * 0.3
				var droop := 0.16 * sin(a * folds * 0.5)
				count += 1
				tree_lights.add(_tree.transform * Vector3(sin(a) * out, high + droop, cos(a) * out), FairyLights.COLORS[count % 5], 0.17, 1.9 if n % 2 == 0 else 0.0, high + n * 0.004)
	Build.melt(_tree)
	_star = Build.pivot(_tree, Vector3(0.0, 22.2, 0.0))
	var gold := Mat.glow(Color("ffd83a"))
	var pale := Mat.glow(Color("fff2a6"))
	for side: float in [-1.0, 1.0]:
		Build.sphere(_star, 0.62, pale, Vector3(0.0, 0.0, 0.08 * side), Vector3(1.0, 1.0, 0.5), 12)
	for k in 5:
		var a := k * TAU / 5.0
		Critter.stick(_star, Vector3(sin(a), cos(a), 0.0) * 0.2, Vector3(sin(a), cos(a), 0.0) * 1.6, 0.5, 0.02, gold)
	Critter.halo(_star, Color("ffd36a"), Vector3.ZERO, 11.0)
	Critter.halo(_star, Color("fff0b0"), Vector3.ZERO, 5.0)
	# Solid enough to bump into. The camera goes through the branches.
	Decor.solid_cylinder(_tree, 1.0, 4.0)
	for k in 7:
		var low := 2.15 + k * 2.5
		var wide := 7.0 * (1.0 - k / 7.9)
		var body := StaticBody3D.new()
		body.collision_layer = 4  # (the camera sees through it)
		body.collision_mask = 0
		body.add_to_group("slippery")
		var shape := CollisionShape3D.new()
		var cone := ConvexPolygonShape3D.new()
		var corners := PackedVector3Array([Vector3(0.0, low + 4.2, 0.0)])
		for n in 14:
			corners.append(Vector3(sin(n * TAU / 14.0) * wide, low - 0.2, cos(n * TAU / 14.0) * wide))
		cone.points = corners
		shape.shape = cone
		body.add_child(shape)
		_tree.add_child(body)
	add_child(_tree)
	_tree.visible = false
	for body in _tree.find_children("*", "StaticBody3D", true, false):
		body.process_mode = Node.PROCESS_MODE_DISABLED
	places[7]["lamps"].append(_high_lamp(4.5))
	places[7]["lamps"].append(_high_lamp(1.2))


func _high_lamp(high: float) -> OmniLight3D:
	var lamp := _lamp(13.0)
	lamp.position = planet.ground_point(square) + square * high
	add_child(lamp)
	return lamp


# ------------------------------------------------------------ animals, hidden things and snow in the air

func _add_life() -> void:
	var life := Wildlife.new()
	life.add_herd("penguin", 6, [0, 1, 2], round_dir(LAKE), 6.0)
	life.add_herd("penguin", 4, [1, 2, 0], round_dir(IGLOO_AT + Vector2(0.0, -8.0)), 5.0)
	life.add_herd("deer", 3, [1, 1, 0], round_dir(SLEIGH_AT + Vector2(5.0, 2.0)), 4.0)
	life.add_herd("doe", 2, [1, 0], round_dir(Vector2(190.0, -13.0)), 5.0)
	life.add_herd("fawn", 1, [1], round_dir(Vector2(200.0, -3.0)), 4.0)
	for at in [Vector2(28.0, 8.0), Vector2(84.0, 8.0), Vector2(146.0, 4.0), Vector2(214.0, -14.0)]:
		life.add_herd("rabbit", 3, [1, 1, 0], round_dir(at), 4.0)
	life.add_herd("fox", 2, [1], round_dir(Vector2(88.0, -14.0)), 5.0)
	life.add_herd("bird", 4, [1, 0], round_dir(Vector2(8.0, -2.0)), 5.0)
	life.add_herd("bird", 4, [0, 1], round_dir(Vector2(134.0, -8.0)), 6.0)
	preload("res://scripts/critters/more_life.gd").add(life, self, "winter", round_dir, LAKE)  # (area elaimet2)
	wildlife = add_part(life, "Wildlife")
	await rest()
	var hidden := Secrets.new()
	hidden.number = 9
	hidden.hide_thing("tiny_snowman", round_dir(Vector2(30.0, -15.0)))
	hidden.hide_thing("ice_fish", round_dir(LAKE + Vector2(8.6, 9.0)))
	hidden.hide_thing("gingerbread", round_dir(Vector2(76.0, 14.5)))
	hidden.hide_thing("nutcracker", round_dir(Vector2(127.0, -12.0)))
	hidden.hide_thing("sleigh_bell", round_dir(Vector2(181.0, -12.0)))
	secrets = add_part(hidden, "Secrets")
	await rest()


func _build_air() -> void:
	_lantern = _lamp(7.5)
	_lantern.name = "Lantern"
	_lantern.distance_fade_enabled = false
	_lantern.light_color = Color(1.0, 0.86, 0.66)
	add_child(_lantern)
	var flake := SphereMesh.new()
	flake.radius = 0.03
	flake.height = 0.06
	flake.radial_segments = 5
	flake.rings = 2
	_flakes = CPUParticles3D.new()
	_flakes.name = "Flakes"
	_flakes.mesh = flake
	_flakes.material_override = Mat.pair(Pal.WHITE)
	_flakes.amount = 220
	_flakes.lifetime = 8.0
	_flakes.preprocess = 8.0
	_flakes.local_coords = false
	_flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_flakes.emission_box_extents = Vector3(15.0, 2.0, 15.0)
	_flakes.spread = 35.0
	_flakes.initial_velocity_min = 0.5
	_flakes.initial_velocity_max = 1.0
	_flakes.scale_amount_min = 0.7
	_flakes.scale_amount_max = 1.5
	_flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flakes)
