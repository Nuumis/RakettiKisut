extends Node3D
## What every planet is made with. Each planet has its own script that builds on
## this one: home_planet.gd (the first, where she lives), mushroom_planet.gd,
## ring_planet.gd, water_planet.gd, sakura_planet.gd, mars_planet.gd,
## jungle_planet.gd, maze_planet.gd, winter_planet.gd, cube_planet.gd and
## climb_planet.gd. The sky, the light, the girl, her camera and the rocket
## belong to space.gd, which holds all the planets.
##
## While she is on a planet its centre is at (0, 0, 0). While she is on
## another one, all of it is moved far away and stands still.
##
## Bigger things live in their own scripts, called parts. Each part is a Node3D
## script with a `world` variable; add_part() sets it to the planet's script and
## adds the part, which then builds itself in _ready(). A part can use everything
## here: `planet`, `player`, `rig`, `day`, `sun_dir`, village(), night(), stand(),
## scatter() and the positions of its planet.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Planet := preload("res://scripts/planet.gd")
const Player := preload("res://scripts/player.gd")
const CameraRig := preload("res://scripts/camera_rig.gd")
const Shop := preload("res://scripts/shop.gd")
const Pond := preload("res://scripts/pond.gd")
const Fishing := preload("res://scripts/fishing.gd")
const Campfire := preload("res://scripts/campfire.gd")
const House := preload("res://scripts/house.gd")
const StoryCat := preload("res://scripts/story_cat.gd")
const Wildlife := preload("res://scripts/wildlife.gd")
const Secrets := preload("res://scripts/secrets.gd")
const BridgeTrain := preload("res://scripts/bridge_train.gd")

## Which way the sun is. It never moves, so one side of the planet is always
## day and the far side is always night. A planet can have another `sun_dir`.
const SUN_DIR := Vector3(0.4, 0.67, 0.62)

## The sky's colours here: straight ahead and straight up, by day, at the
## sunset line and at night, and the clouds. space.gd hands them to the sky.
## By day it is pale, nearly white, so the cream clouds show against it.
var sky := {
	"day_horizon": Color("fdfbee"), "day_zenith": Color("faf5de"),
	"dusk_horizon": Color("f29a62"), "dusk_zenith": Color("7c4a5c"),
	"night_horizon": Color("4a2f3d"), "night_zenith": Color("21161f"),
	"cloud_day": Pal.LEMON, "cloud_day_under": Pal.CREAM[1],
	"cloud_dusk": Color("fac299"), "cloud_night": Color("5c4257"),
	"sun_color": Pal.WHITE[0], "star_color": Pal.LEMON,
	"space_edge": Color("6b80bd"),
}
## How everything is tinted by day, at the sunset line and at night.
var day_tint := Vector3(1.0, 1.0, 1.0)
var dusk_tint := Vector3(1.0, 0.84, 0.72)
var night_tint := Vector3(0.46, 0.42, 0.6)
## The great night sky: the Milky Way, northern lights, a full moon and falling stars
## where it is night. Empty: a plain one. "moon", "lights" (which way they are) and
## "milky" (the axis the band goes round) are directions from the planet's middle.
var night_sky := {}
## The most daylight there is anywhere on this planet: 1 is full day, 0.5 an
## everlasting sunset.
var most_day := 1.0
## Above 0 means that it is always this time of day, wherever she walks: 0.5
## is an everlasting twilight. The sun then hangs low in the sky all the time.
var always := -1.0
## How high the sun then stands above the edge of the world.
var sun_slope := deg_to_rad(24.0)
## True for petals that float by on the wind.
var petals := false
## The colour of the specks drifting in the air.
var mote_color := Pal.WHITE[0]
## What the planet is called on the arrow that points to it from space.
var title := "Kotiplaneetta"
## The same as in "Löysit Sieniplaneetan!". Empty for names that end in -ta: those just get an n.
var title_found := ""
## False where the jetpack does nothing at all.
var jetpack_works := true
## What is said when the rocket has to fly a long way to a landing place.
var no_landing_here := "Etsitään hyvä laskeutumispaikka…"

## Where her house is on this planet, and what its front is turned toward, in
## metres from the plaza.
var house_at := Vector2.ZERO
var house_faces := Vector2.ZERO

## Everything the planets share (space.gd). Set before this is added to it.
var space
var sun_dir := SUN_DIR.normalized()
## 1 on the sunny side, 0.5 at the sunset line, 0 on the night side (where she is now).
var day := 1.0
## Everything on it is there (space.gd builds the far planets piece by piece).
var built := false

var planet: Planet
var player: Player
var rig: CameraRig
var house: House
var pond: Pond
var fishing: Fishing
var shops := {}

## The story of this planet (planet_quest.gd), its wild animals and its hidden
## things, if it has them.
var quest: Node3D
## A smaller job somewhere on the planet, beside its story (Piilo on the mushroom planet).
var side_quest: Node3D
var wildlife: Node3D
var secrets: Node3D

# ---- Two planets that hang so close together that she can jump from one to the other. ----

## Which way the second one lies from the first, and how far apart their middles are. The way is at right angles to the
## sunlight, so where they face each other it is evening on both, and neither takes the sun from the other.
const ACROSS := Vector3(-0.364448, 0.740319, -0.564894)
const GAP := 8.5
const APART := Planet.RADIUS * 2.0 + GAP
## The open place under the other planet, from its middle to its edge, in metres. Above it things weigh less and less, so
## that an ordinary jump takes her over: from FLOATS metres up nearly nothing pulls at her.
const CLEARING := 9.0
const FLOATS := 2.4
## The rocket does not land nearer to the middle of it than this: the other planet would be in its way.
const NO_ROCKET := 18.5

## The planet next door, or null (space.gd sets it).
var neighbour

var _trees: Array[Vector3] = []
## Trunks a squirrel can run up, each [dir, the foot, the way it stands, how thick, how high] (planting.gd, wildlife.gd).
var trunks: Array = []
## Every tree, bush and stone, so that animals and hidden things do not stand in them.
var _things: Array[Vector3] = []


## Where the rocket stands when it has never been flown anywhere.
func rocket_home() -> Vector3:
	return planet.plaza_dir


## False where the rocket must not land although the ground is open.
func may_land(_dir: Vector3) -> bool:
	return true


## Where to look for a landing place when the rocket is above `dir`: right
## there, except on a planet that is mostly water.
func nearest_land(dir: Vector3) -> Vector3:
	return dir


## False where she must not fly yet, and what is said if she tries with the jetpack.
func may_fly() -> bool:
	return true


func why_no_flying() -> String:
	return ""


## If something big is in the rocket's way at `at`, how far to move the rocket
## so that it is beside it. Otherwise zero.
func push_out(_at: Vector3) -> Vector3:
	return Vector3.ZERO


## What is said when the game starts here.
func hello() -> String:
	return "Tervetuloa! Mennään katsomaan vanhaa rakettia." if is_new_game() else "Tervetuloa takaisin!"


## True until she has looked at the old rocket for the first time.
func is_new_game() -> bool:
	return int(Game.extra.get("story", 0)) == 0 and Game.best_rod() == "" and not Game.extra.get("rocket_fixed", false)


## The middle of the clearing under the planet next door, or a place this many metres from it (toward the plaza).
func clearing(aside := 0.0) -> Vector3:
	var middle := ACROSS.normalized() * (1.0 if neighbour_is_ahead() else -1.0)
	if aside == 0.0:
		return middle
	var way := (planet.plaza_dir - middle * planet.plaza_dir.dot(middle)).normalized()
	return (middle + way * tan(aside / planet.ground_radius)).normalized()


## True on the first planet of the pair.
func neighbour_is_ahead() -> bool:
	return neighbour == null or (neighbour.position - position).dot(ACROSS) > 0.0


## True when she is at the clearing, or nearly.
func by_the_clearing(at: Vector3) -> bool:
	return neighbour != null and planet.arc(at.normalized(), clearing()) < 20.0


## How much things weigh at `at`: 1 everywhere but over the clearing.
func lightness(at: Vector3) -> float:
	if neighbour == null:
		return 1.0
	var dir := at.normalized()
	var near := 1.0 - smoothstep(CLEARING - 1.0, CLEARING + 5.0, planet.arc(dir, clearing()))
	if near <= 0.0:
		return 1.0
	var light := clampf(1.0 - (at.length() - planet.ground_radius) / FLOATS, 0.0, 1.0)
	return lerpf(1.0, maxf(light * light, 0.04), near)


## True where somebody who flies by jetpack is taken down to an open place: where the jetpack does nothing, or may not
## be used yet.
func takes_her_down() -> bool:
	return not jetpack_works or not may_fly()


# ------------------------------------------------------------ for parts to use

## Between two pieces of work in the _ready() of a planet: `await rest()`. The planets she is not on are built piece by
## piece while she already plays (space.gd, _build_the_rest()); otherwise this does nothing.
func rest() -> void:
	if space.slowly:
		if not OS.get_cmdline_user_args().is_empty():
			var from: Array = get_stack()
			space.rested = "%s:%d" % [from[1].source.get_file(), from[1].line] if from.size() > 1 else ""
		await space.next_piece



## Turns a day-town position (metres east and south of its plaza) into a place on the planet.
func village(at: Vector2) -> Vector3:
	return planet.plaza_to_dir(at)


## Turns a night-town position (metres from its plaza) into a place on the planet.
func night(at: Vector2) -> Vector3:
	return planet.offset_dir(-planet.plaza_dir, planet.plaza_east, -planet.plaza_south, at)


## Stands something on the ground at `dir`, with its front (-Z) turned toward
## the place `toward`, and adds it to the world.
func stand(node: Node3D, dir: Vector3, toward: Vector3) -> void:
	node.transform = Transform3D(planet.upright_basis(dir, toward), planet.ground_point(dir))
	if node.get_script() == null:
		Build.bake(node, true)
	add_child(node)


## Stands something on the ground at `dir`, turned by `turn` radians and resized.
func scatter(node: Node3D, dir: Vector3, turn: float, size := 1.0) -> void:
	var frame := planet.upright_basis(dir, planet.plaza_dir).rotated(dir, turn).scaled(Vector3.ONE * size)
	node.transform = Transform3D(frame, planet.ground_point(dir))
	if node.get_script() == null:
		Build.bake(node, true)
	add_child(node)


## Puts a cat with a name at `dir`. It sits there and watches her, and tells her
## `lines` when she talks to it.
func add_cat(cat_name: String, dir: Vector3, coat: Dictionary, lines: Array) -> StoryCat:
	var cat := StoryCat.new()
	cat.cat_name = cat_name
	cat.coat = coat
	cat.player = player
	cat.talk = func() -> void:
		var hud := get_tree().root.find_child("Hud", true, false)
		if hud != null:
			hud.say(cat_name, lines)
	stand(cat, dir, planet.plaza_dir)
	return cat


## Adds the planet's story, animals or hidden things: anything with a `world`.
## She goes to another planet (space.gd): what the story has under way ends here.
func left() -> void:
	if quest != null and quest.has_method("left"):
		quest.left()
	if side_quest != null and side_quest.has_method("left"):
		side_quest.left()


func add_part(part: Node3D, part_name: String) -> Node3D:
	var began := Time.get_ticks_msec()
	part.set("world", self)
	part.name = part_name
	add_child(part)
	var took := Time.get_ticks_msec() - began
	if Controls.testing and took >= 60:
		print("%s took %d ms to build" % [part_name, took])
	return part


## Something stands at `dir` and reaches `size` metres from there: animals and
## hidden things keep off it, and may_walk() is false there.
func note_thing(dir: Vector3, size := 1.05) -> void:
	_put_in_cells(dir, size)


## What stands on the ground, sorted into cubes of CELL metres, so that asking
## what is at one place is quick however many things there are.
const CELL := 3.0
var _cells := {}
var _sorted := 0  # how many of _things are in _cells


func _put_in_cells(dir: Vector3, size: float) -> void:
	var at := dir * planet.ground_radius
	var from := Vector3i(((at - Vector3.ONE * size) / CELL).floor())
	var to := Vector3i(((at + Vector3.ONE * size) / CELL).floor())
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			for z in range(from.z, to.z + 1):
				var key := Vector3i(x, y, z)
				if not _cells.has(key):
					_cells[key] = []
				_cells[key].append([dir, cos(size / planet.ground_radius)])


## True if a tree, a building or anything else stands at `dir`.
func is_taken(dir: Vector3) -> bool:
	while _sorted < _things.size():
		_put_in_cells(_things[_sorted], 1.05)
		_sorted += 1
	for thing: Array in _cells.get(Vector3i((dir * planet.ground_radius / CELL).floor()), []):
		if dir.dot(thing[0]) > thing[1]:
			return true
	return false


## True if an animal may walk at `dir`.
func may_walk(dir: Vector3) -> bool:
	if planet.bank_distance(dir) < 0.5 or planet.track_distance(dir) < 2.6:
		return false
	if planet.arc(dir, village(house_at)) < House.SIZE:
		return false
	if planet.high_distance(dir) < 1.8:
		return false  # the legs of the high bridge stand there
	for shop in shops.values():
		if planet.arc(dir, shop.position.normalized()) < 2.3:
			return false
	return not is_taken(dir)


## True if a big thing (tree, bush, rock) may stand at `dir`: not within
## `from_day_plaza` metres of the first town, not on a path, not in or beside
## water, not on the track. Most planets have more to keep clear.
func is_free(dir: Vector3, from_day_plaza: float, from_path: float) -> bool:
	return planet.arc(dir, planet.plaza_dir) > from_day_plaza and planet.bank_distance(dir) > 1.2 \
			and planet.track_distance(dir) > 3.4 and planet.path_distance(dir) > from_path


## True if a small plant (flower, grass tuft) may grow at `dir`.
func is_plantable(dir: Vector3, from_path: float) -> bool:
	if planet.bank_distance(dir) < 0.4:
		return false
	if planet.track_distance(dir) < 1.5:
		return false
	return planet.path_distance(dir) > from_path


# ------------------------------------------------------------ building

func _build_house() -> void:
	house = House.new()
	house.name = "House"
	house.space = space
	house.planet_radius = 4000.0 if planet.cube_edge > 0.0 else planet.ground_radius  # (kyla: the cube is flat; its fence was in the ground)
	stand(house, village(house_at), village(house_faces))


## Places `count` things made by `make` at random spots, at least `from_day_plaza`
## metres from the day plaza and `spacing` metres from each other. (`await` it: far planets are built piece by piece.)
func _sprinkle(count: int, rng: RandomNumberGenerator, make: Callable, from_day_plaza: float,
		spacing: float, is_tree: bool) -> void:
	var placed: Array[Vector3] = []
	var tries := 0
	while placed.size() < count and tries < count * 40:
		tries += 1
		var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if not is_free(dir, from_day_plaza, 2.0):
			continue
		var crowded := false
		for other in placed:
			if planet.arc(dir, other) < spacing:
				crowded = true
				break
		for trunk in _trees:
			if planet.arc(dir, trunk) < 1.6:
				crowded = true
				break
		if crowded:
			continue
		placed.append(dir)
		_things.append(dir)
		if is_tree:
			_trees.append(dir)
		scatter(make.call(), dir, rng.randf() * TAU, rng.randf_range(0.85, 1.2))
		if placed.size() % 9 == 0:
			await rest()


## Picks random spots for small plants as [direction, size, turn] entries.
## `near_plaza` 0 means anywhere on the planet; otherwise within that many metres of the day plaza.
func _spots(count: int, rng: RandomNumberGenerator, near_plaza: float, from_path: float) -> Array:
	var spots := []
	var tries := 0
	while spots.size() < count and tries < count * 30:
		tries += 1
		var dir: Vector3
		if near_plaza > 0.0:
			var bearing := rng.randf() * TAU
			dir = village(Vector2(cos(bearing), sin(bearing)) * sqrt(rng.randf()) * near_plaza)
		else:
			dir = Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if not is_plantable(dir, from_path):
			continue
		spots.append([dir, rng.randf_range(0.8, 1.35), rng.randf() * TAU])
	return spots


## Draws one small shape at every spot in a single batch, lifted `lift` metres off the ground.
func _carpet(mesh: Mesh, mat: Material, spots: Array, lift: float) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = spots.size()
	for i in spots.size():
		var dir: Vector3 = spots[i][0]
		var size: float = spots[i][1]
		var turn: float = spots[i][2]
		var frame := planet.upright_basis(dir, planet.plaza_dir).rotated(dir, turn).scaled(Vector3.ONE * size)
		batch.set_instance_transform(i, Transform3D(frame, planet.ground_point(dir) + dir * lift * size))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = batch
	instance.material_override = mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


## A tuft of grass at every spot: three thin blades leaning apart, all drawn in one batch.
func _tufts(spots: Array) -> void:
	_tufts_in(spots, Mat.cel(Pal.GRASS[1], Pal.LEAF[1]))


func _tufts_in(spots: Array, mat: Material) -> void:
	var blade := CylinderMesh.new()
	blade.top_radius = 0.0
	blade.bottom_radius = 0.034
	blade.height = 0.24
	blade.radial_segments = 4
	blade.rings = 1
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = blade
	batch.instance_count = spots.size() * 3
	for i in spots.size():
		var dir: Vector3 = spots[i][0]
		var size: float = spots[i][1]
		var turn: float = spots[i][2]
		var frame := planet.upright_basis(dir, planet.plaza_dir).rotated(dir, turn).scaled(Vector3.ONE * size)
		var clump := Transform3D(frame, planet.ground_point(dir))
		for b in 3:
			var lean := Basis.from_euler(Vector3(0.4, b * TAU / 3.0, 0.0))
			batch.set_instance_transform(i * 3 + b, clump * Transform3D(lean, lean * Vector3(0.0, 0.11, 0.0)))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = batch
	instance.material_override = mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
