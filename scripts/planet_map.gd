extends SubViewport
## Draws a map of the home planet by hand, once, into a picture: watercolour ground from the
## true shape of the planet (map_land.gdshader), and on it the little drawings of its houses,
## trees and beasts (treasure/map_pictures.gd). Afterwards the picture costs nothing.
##
##     var map := PlanetMap.make(world, PlanetMap.whole(Vector2(1180, 660), 1.5))
##     add_child(map)                          # it is drawn in the next frame
##     await map.drawn
##     draw_texture_rect(map.get_texture(), Rect2(at, map.sheet), false)
##     map.place(player.global_position)       # where on the sheet somewhere is, in dots
##     map.dir_at(Vector2(400, 200))           # and what is there, as a direction
##
## How a map is made (the words in `how`):
##   size     how big the sheet is, in dots of the screen (720 from top to bottom)
##   fine     how many real dots one of those is
##   centre   the place in the middle, as a direction; metre: dots for one metre
##   rim      metres from the middle to the edge of the planet (0: the map goes on to its edges)
##   old      0 to 1: how old the paper is; burnt: its edges are burnt; ring: a mug has stood on it
##   ways     draw the roads and the rails; woods: the trees; names: the names of the places
##   show     "all" landmarks, or a list of the names of those to draw
##   grow     how much larger than life the drawings are
##   trail    a list of places to draw a dotted line through; cross: where the red cross is
##   sign     the drawing beside the cross; number: another number, other blots and trees
##   frames   no ground, but some small maps side by side on one paper: [[Rect2, the words of each], …]
##   steps    no ground, but a count of steps: {"from": landmark, "to": landmark, "many": 8}
##   scrap    where the other half of a torn map lies; tear: 1 only the left half is there, 2 only the
##            right one, 3 both, mended with a strip of tape

const Pictures := preload("res://scripts/treasure/map_pictures.gd")
const Landmarks := preload("res://scripts/treasure/landmarks.gd")
const Pen := preload("res://scripts/treasure/pen.gd")
const Style := preload("res://scripts/ui_style.gd")
const LAND := preload("res://shaders/map_land.gdshader")
const AGE := preload("res://shaders/map_age.gdshader")
static var _roomy: Shader
const GRAIN := preload("res://ui/paper.png")

signal drawn

## So far from the village the whole map reaches, in metres.
const RIM := 78.0

## Small landmarks that would only be in the way on the whole map.
const TOO_SMALL := ["statue", "jetty", "campfire", "owl"]

## The names on the map of the whole planet: [name, village metres, dots right and down].
const NAMES := [
	["Kylä", Vector2(0.0, 0.0), Vector2(0.0, 31.0)],
	["Koti", Vector2(-26.0, -22.0), Vector2(-6.0, 21.0)],
	["Leikkipuisto", Vector2(-34.5, -1.0), Vector2(-3.0, 24.0)],
	["Laiva", Vector2(-52.0, -4.0), Vector2(-24.0, 13.0)],
	["Puisto", Vector2(27.0, -32.0), Vector2(0.0, -2.0)],
	["Kuusimetsä", Vector2(-3.0, -50.0), Vector2(-1.0, 40.0)],
	["Koivikko", Vector2(57.0, -27.0), Vector2(-8.0, 26.0)],
	["Taikametsä", Vector2(-47.0, -44.0), Vector2(12.0, 38.0)],
	["Niitty", Vector2(-6.0, 38.0), Vector2(16.0, 27.0)],
	["Maatila", Vector2(-41.0, 53.0), Vector2(6.0, 24.0)],
	["Järvi", Vector2(30.0, 46.0), Vector2(-14.0, 44.0)],
	["Leiri", Vector2(51.0, 41.0), Vector2(4.0, 23.0)],
	["Mylly", Vector2(57.0, -1.0), Vector2(-4.0, 33.0)],
	["Asema", Vector2(0.0, 20.0), Vector2(27.0, 29.0)],
]

var world: Node3D
var how := {}
## The size of the sheet in dots of the screen.
var sheet := Vector2.ZERO

var _metre := 4.0
var _fine := 1.0
var _middle := Vector2.ZERO
var _centre := Vector3.UP
var _east := Vector3.RIGHT
var _south := Vector3.BACK
var _waits := 0


## What the map of the whole planet is like, on a sheet of this size.
static func whole(size: Vector2, fine: float) -> Dictionary:
	return {"size": size, "fine": fine, "metre": (size.y * 0.5 - 34.0) / RIM, "rim": RIM, "ways": true, "woods": true, "names": true, "show": "all", "grow": 1.5}


static func make(of_world: Node3D, of_what: Dictionary) -> SubViewport:
	var map: SubViewport = load("res://scripts/planet_map.gd").new()
	map.world = of_world
	map.how = of_what
	map._take_measure()
	return map


func _take_measure() -> void:
	sheet = how["size"]
	_fine = how.get("fine", 1.0)
	_metre = how["metre"]
	_middle = how.get("middle", sheet * 0.5)
	var planet: Node3D = world.planet
	_centre = how.get("centre", planet.plaza_dir)
	_south = (planet.plaza_south - _centre * planet.plaza_south.dot(_centre)).normalized()
	_east = _centre.cross(_south).normalized()
	size = Vector2i((sheet * _fine).ceil())


func _ready() -> void:
	transparent_bg = true
	disable_3d = true
	gui_disable_input = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	if not Controls.light:
		msaa_2d = Viewport.MSAA_2X
	var canvas := Control.new()
	canvas.size = sheet
	canvas.scale = Vector2.ONE * _fine
	add_child(canvas)
	var land := ColorRect.new()
	land.size = sheet
	var bare: bool = how.has("frames") or how.has("steps")
	if bare:
		land.color = Color("ecd6a0")
	else:
		land.material = _land()
	canvas.add_child(land)
	for frame: Array in how.get("frames", []):
		var small: SubViewport = make(world, frame[1])
		add_child(small)
		var window := TextureRect.new()
		window.texture = small.get_texture()
		window.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		window.position = frame[0].position
		window.size = frame[0].size
		canvas.add_child(window)
		_waits += 1
		small.drawn.connect(func() -> void: _waits -= 1)
	var ink := Drawings.new()
	ink.map = self
	ink.size = sheet
	# (It draws in real dots, so that its lines are as fine as they can be.)
	ink.scale = Vector2.ONE / _fine
	canvas.add_child(ink)
	if how.get("old", 0.0) > 0.0 and not how.get("clean", false):
		var age := ColorRect.new()
		age.size = sheet
		var paint := ShaderMaterial.new()
		paint.shader = AGE
		paint.set_shader_parameter("dots", sheet)
		paint.set_shader_parameter("number", float(how.get("number", 1)))
		paint.set_shader_parameter("ring_at", how.get("ring", Vector2(-1000.0, 0.0)))
		paint.set_shader_parameter("grain", GRAIN)
		paint.set_shader_parameter("fresh", 1.0 if how.get("night", false) else 0.0)
		paint.set_shader_parameter("tear", int(how.get("tear", 0)))
		age.material = paint
		canvas.add_child(age)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if how.has("frames"):
		# Once more, when its small maps are there.
		for k in 30:
			if _waits <= 0:
				break
			await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	drawn.emit()


# ------------------------------------------------------------ where things are

## Where on the sheet a place is, in dots of the screen from its upper left corner.
func place(dir: Vector3) -> Vector2:
	dir = dir.normalized()
	var a := _centre.angle_to(dir)
	if a < 0.00001:
		return _middle
	var along := (dir - _centre * dir.dot(_centre)).normalized()
	return _middle + Vector2(along.dot(_east), along.dot(_south)) * a * float(world.planet.ground_radius) * _metre


## What place is there on the sheet, as a direction from the middle of the planet.
func dir_at(at: Vector2) -> Vector3:
	return world.planet.offset_dir(_centre, _east, _south, (at - _middle) / _metre)


## Which way something that looks toward `ahead` at `dir` looks on the sheet, as an angle (0 is right).
func turn_of(dir: Vector3, ahead: Vector3) -> float:
	var from := dir.normalized()
	return (place((from + ahead.normalized() * 0.02).normalized()) - place(from)).angle()


## True if the place is on the map, at least `edge` dots from its edge.
func shows(dir: Vector3, edge := 0.0) -> bool:
	if how.get("rim", 0.0) > 0.0:
		return _centre.angle_to(dir) * float(world.planet.ground_radius) < float(how["rim"]) - edge / _metre
	return Rect2(Vector2.ZERO, sheet).grow(-edge).has_point(place(dir))


# ------------------------------------------------------------ the ground

func _land() -> ShaderMaterial:
	var planet: Node3D = world.planet
	var from: ShaderMaterial = planet.ground_material
	var paint := ShaderMaterial.new()
	paint.shader = _land_for(int(planet.MAX_PATHS))
	for word: String in ["planet_radius", "pool_count", "pool_dir", "islet_count", "islets", "river_count", "river_a", "river_b", "river_n", "track_axis",
			"plaza_count", "plaza_dir", "plaza_radius", "path_count", "path_a", "path_b", "zone_count", "zone_at", "zone_how"]:
		var value: Variant = from.get_shader_parameter(word)
		if value != null:
			paint.set_shader_parameter(word, value)
	# How far from the middle of each water its shore is.
	var shores := PackedFloat32Array()
	for pool: Array in planet._pools:
		shores.append(float(pool[1]) - float(pool[2]) * (1.0 - _dry_part(float(planet.WATER_DROP) / float(pool[3]))))
	shores.resize(12)
	paint.set_shader_parameter("pool_shore", shores)
	paint.set_shader_parameter("river_shore", float(planet.river_half_width) - float(planet.river_bank) * (1.0 - _dry_part(float(planet.WATER_DROP) / float(planet.river_depth))))
	var dry := PackedFloat32Array()
	for islet: Array in planet.islets:
		dry.append(float(islet[1]) + 2.2 * _dry_part(1.0 - float(planet.WATER_DROP) / 2.7))
	dry.resize(4)
	paint.set_shader_parameter("islet_shore", dry)
	paint.set_shader_parameter("dots", sheet)
	paint.set_shader_parameter("fine", _fine)
	paint.set_shader_parameter("number", float(how.get("number", 0)))
	paint.set_shader_parameter("centre", _centre)
	paint.set_shader_parameter("east", _east)
	paint.set_shader_parameter("south", _south)
	paint.set_shader_parameter("middle", _middle)
	paint.set_shader_parameter("metre", _metre)
	paint.set_shader_parameter("rim", float(how.get("rim", 0.0)))
	paint.set_shader_parameter("sun", world.sun_dir)
	paint.set_shader_parameter("ways", 1.0 if how.get("ways", false) else 0.0)
	paint.set_shader_parameter("high_axis", planet.high_axis)
	paint.set_shader_parameter("track_start", planet.track_start)
	paint.set_shader_parameter("high_start", planet.high_start)
	paint.set_shader_parameter("grain", GRAIN)
	var old: float = how.get("old", 0.0)
	var faded := Color("e9cf98")
	var zones := PackedVector3Array()
	for zone: Array in planet.zones:
		# The colour of the ground there, as thin paint.
		var lit: Color = (zone[2] as Array)[0]
		zones.append(_rgb(lit.lerp(Color.WHITE, 0.2).lerp(faded, old * 0.62)))
	while zones.size() < 14:
		zones.append(Vector3.ONE)
	paint.set_shader_parameter("zone_paint", zones)
	paint.set_shader_parameter("paper", _rgb(Color("fbf4d6").lerp(Color("ecd6a0"), old)))
	paint.set_shader_parameter("ink", _rgb(Color("43291f").lerp(Color("5a3520"), old)))
	paint.set_shader_parameter("paint_land", _rgb(Color("c6e5a6").lerp(faded, old * 0.7)))
	paint.set_shader_parameter("paint_land_2", _rgb(Color("dcec9f").lerp(faded, old * 0.7)))
	paint.set_shader_parameter("paint_water", _rgb(Color("8ccbd2").lerp(Color("b9c9b0"), old * 0.75)))
	paint.set_shader_parameter("paint_road", _rgb(Color("f6e2ab").lerp(faded, old * 0.4)))
	paint.set_shader_parameter("paint_sky", _rgb(Color("adc6ee")))
	paint.set_shader_parameter("paint_dusk", _rgb(Color("bda9dc")))
	paint.set_shader_parameter("paint_rail", _rgb(Color("e0c3a0").lerp(faded, old * 0.5)))
	return paint


## How far up a bank (0 at its foot, 1 at its top) the ground has risen out of the water, when
## it must rise by all but `left` of the depth.
static func _dry_part(left: float) -> float:
	var low := 0.0
	var high := 1.0
	for i in 20:
		var mid := (low + high) * 0.5
		if smoothstep(0.0, 1.0, mid) < 1.0 - left:
			low = mid
		else:
			high = mid
	return low


static func _rgb(color: Color) -> Vector3:
	return Vector3(color.r, color.g, color.b)


# ------------------------------------------------------------ the trees

## Which drawing suits a sculpted model, by the words in its name.
const WOODS := {"spruce": "spruce", "pine": "pine", "birch": "birch", "magic": "magic", "oak": "tree", "linden": "tree", "apple": "apple", "rowan": "apple",
		"willow": "tree", "tree": "tree"}
## Where trees grow for certain, even if nobody has told of them: [place, radius, drawing, metres between them].
const FORESTS := [["spruces", 14.5, "spruce", 3.5], ["birches", 11.5, "birch", 3.7], ["magic", 12.0, "magic", 3.7]]


## Every tree there is, as [where, drawing].
func trees() -> Array:
	var list := []
	var radius: float = world.planet.ground_radius
	for shown: MultiMeshInstance3D in world.find_children("*", "MultiMeshInstance3D", true, false):
		var many := shown.multimesh
		if many == null or many.mesh == null or not many.mesh.resource_path.begins_with("res://models/"):
			continue
		var called := many.mesh.resource_path.get_file()
		for word: String in WOODS:
			if called.contains(word):
				for i in many.instance_count:
					var there := many.get_instance_transform(i)
					if many.mesh.get_aabb().size.y * there.basis.y.length() > 2.2:
						list.append([(shown.global_transform * there.origin).normalized(), WOODS[word]])
				break
	for dir: Vector3 in world._trees:
		var north: float = world.planet.arc(dir, world.village(Vector2(-4.0, -60.0)))
		var chance := absf(fmod(dir.x * 917.3 + dir.z * 311.7, 1.0))
		list.append([dir, "spruce" if chance < clampf(1.25 - north / 60.0, 0.2, 0.9) else "tree"])
	# The forests have trees all over, whoever plants them.
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for wood: Array in FORESTS:
		var middle: Vector2 = world.AREAS[wood[0]][0]
		for i in int(pow(float(wood[1]) / float(wood[3]), 2.0) * 7.0):
			var out := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * float(wood[1])
			var dir: Vector3 = Landmarks.near(world, middle, out)
			if world.planet.path_distance(dir) > 1.6 and world.planet.bank_distance(dir) > 0.6 and world.planet.track_distance(dir) > 2.5 and world.planet.high_distance(dir) > 2.5:
				list.append([dir, wood[2] if rng.randf() > 0.12 else ("mushroom" if wood[0] == "magic" else "bush")])
	return list


# ------------------------------------------------------------ the drawings

class Drawings extends Control:
	var map: SubViewport
	var _taken: Array[Rect2] = []  # what no tree may cover
	var _feet: Array[float] = []
	var _item: RID
	var _fine := 1.0
	var _old := 0.0

	func _draw() -> void:
		var started := Time.get_ticks_usec()
		_item = get_canvas_item()
		_fine = map._fine
		_old = map.how.get("old", 0.0)
		RenderingServer.canvas_item_set_default_texture_repeat(_item, RenderingServer.CANVAS_ITEM_TEXTURE_REPEAT_ENABLED)
		if map.how.has("frames"):
			_frames(map.how["frames"])
			return
		if map.how.has("steps"):
			_steps(map.how["steps"])
			return
		var metre: float = map._metre * _fine
		var grow: float = map.how.get("grow", 1.0)
		var whole: bool = map.how.get("rim", 0.0) > 0.0
		if whole:
			_sky()
		_bridges(metre)
		_on_the_ground(metre, grow)
		var standing := []  # [foot, drawing, number, dots for a metre, turned the other way]
		var show: Variant = map.how.get("show", "all")
		for id: String in Landmarks.LIST:
			if not (show is String or id in show) or (whole and id in map.TOO_SMALL) or not Landmarks.maybe(map.world, id):
				continue
			var row: Array = Landmarks.LIST[id]
			var dir := Landmarks.dir_of(map.world, id)
			if map.shows(dir, 0.0 if whole else 12.0):
				var foot: Vector2 = map.place(dir) * _fine
				var large: float = metre * grow * float(row[3])
				if not whole and not map.how.get("clean", false):
					# (Half a house at the edge tells nothing.)
					var all: Rect2 = Pictures.of(row[0], large, 0, _fine, _old * 0.32).bounds()
					all.position += foot
					if all.intersection(Rect2(Vector2.ZERO, map.sheet * _fine)).get_area() < all.get_area() * 0.66:
						continue
				standing.append([foot, row[0], 0, large, false])
		for name_of: Array in (map.NAMES if map.how.get("names", false) else []):
			var box := _name_box(name_of)
			_taken.append(Rect2(box.position * _fine, box.size * _fine).grow(1.0 * _fine))
			_feet.append(INF)
		for thing: Array in standing:
			var box: Rect2 = Pictures.of(thing[1], thing[3], thing[2], _fine, _old * 0.32).bounds()
			box.position += thing[0]
			_taken.append(box.grow(-box.size.x * 0.06))
			_feet.append((thing[0] as Vector2).y)
		if map.how.has("cross"):
			var cross: Vector2 = map.place(map.how["cross"]) * _fine
			_taken.append(Rect2(cross - Vector2(30.0, 30.0) * _fine, Vector2(60.0, 56.0) * _fine))
			_feet.append(INF)
		if map.how.has("compass"):
			_taken.append(Rect2(((map.how["compass"] as Vector2) - Vector2(56.0, 56.0)) * _fine, Vector2(112.0, 112.0) * _fine))
			_feet.append(INF)
		if map.how.has("doodles"):
			_doodles(map.how["doodles"])
		if map.how.get("woods", false):
			standing.append_array(_woods(metre, grow))
		if not map.how.get("clean", false):
			standing.append_array(_beasts(metre, grow))
		standing.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y < b[0].y)
		for thing: Array in standing:
			Pictures.of(thing[1], thing[3], thing[2], _fine, _old * 0.32).stamp(_item, thing[0], 1.0, thing[4])
		if whole:
			_rim_trees(metre)
		if map.how.has("trail"):
			_trail(map.how["trail"])
		if map.how.has("scrap"):
			Pictures.of("scrap", 22.0 * _fine, 0, _fine).stamp(_item, map.place(map.how["scrap"]) * _fine)
		if map.how.has("cross"):
			_cross(map.place(map.how["cross"]) * _fine)
		if map.how.get("names", false):
			for name_of: Array in map.NAMES:
				_write(name_of)
		_compass(whole)
		if map.how.get("tell", false):
			print("the drawings on a map: %d ms, %d things" % [(Time.get_ticks_usec() - started) / 1000, standing.size()])

	# -------------------- trees and beasts

	func _woods(metre: float, grow: float) -> Array:
		var list := []
		var gap: float = (3.0 if map.how.get("rim", 0.0) > 0.0 else 2.6) * metre * float(map.how.get("sparse", 1.0))
		var cells := {}
		var tree_size := metre * lerpf(1.0, grow, 0.32)
		var number := 0
		for tree: Array in map.trees():
			if not map.shows(tree[0], 9.0):
				continue
			number += 1
			var foot: Vector2 = map.place(tree[0]) * _fine
			var cell := Vector2i((foot / gap).floor())
			var near := false
			for x in range(cell.x - 1, cell.x + 2):
				for y in range(cell.y - 1, cell.y + 2):
					for other: Vector2 in cells.get(Vector2i(x, y), []):
						# (Trees may stand nearer one behind another than side by side.)
						if ((other - foot) * Vector2(1.0, 1.15)).length() < gap:
							near = true
			if near or _covered(foot, tree_size):
				continue
			if not cells.has(cell):
				cells[cell] = []
			cells[cell].append(foot)
			var chance := posmod(number * 53, 97)
			list.append([foot, tree[1], chance % 4, snappedf(tree_size * (0.9 + 0.08 * (chance % 3)), 0.5), chance % 2 == 1])
		return list

	## True if a tree here would hide a landmark or a name.
	func _covered(foot: Vector2, tree_size: float) -> bool:
		var box := Rect2(foot + Vector2(-1.3, -5.2) * tree_size, Vector2(2.6, 5.2) * tree_size)
		var apart: bool = map.how.get("clean", false)  # (in the small pictures no tree grows out of a roof)
		if apart and box.position.y < 0.0:
			return true
		for i in _taken.size():
			if box.intersects(_taken[i].grow(16.0 * _fine if apart else 0.0)) and (apart or foot.y > _feet[i] - 1.2 * tree_size or _taken[i].has_point(foot) or _feet[i] == INF):
				return true
		return false

	## What the captain has scribbled in the empty places of an old map, with ink alone, so that nobody takes it for a landmark:
	## `many` of the wind, his hat, a fish bone, his anchor.
	func _doodles(many: int) -> void:
		var number := int(map.how.get("number", 0))
		var things := [["wind", 21.0, Vector2(172.0, 116.0)], ["hat", 21.0, Vector2(120.0, 92.0)], ["bones", 20.0, Vector2(130.0, 74.0)], ["anchor", 19.0, Vector2(84.0, 110.0)]]
		_taken.append(Rect2(((map.how.get("ring", Vector2(-900.0, 0.0)) as Vector2) - Vector2(52.0, 52.0)) * _fine, Vector2(104.0, 104.0) * _fine))
		_feet.append(-INF)  # (trees may stand under it)
		for turn in many:
			var thing: Array = things[0 if turn == 0 else 1 + (number + turn) % 3]
			var half: Vector2 = (thing[2] as Vector2) * 0.5
			var best := Vector2.ZERO
			var most := 26.0
			for x in 13:
				for y in 7:
					var spot: Vector2 = (Vector2(48.0, 52.0) + half).lerp(map.sheet - Vector2(48.0, 52.0) - half, 0.5)
					spot += (map.sheet - Vector2(96.0, 104.0) - half * 2.0) * Vector2(x / 12.0 - 0.5, y / 6.0 - 0.5)
					var room := 90.0
					for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0), Vector2(1.0, 1.0), Vector2.ZERO]:
						room = minf(room, 26.0 + (map.world.planet.bank_distance(map.dir_at(spot + half * corner)) - 0.6) * map._metre)
					var box := Rect2((spot - half) * _fine, half * 2.0 * _fine)
					for other in _taken:
						var off := Vector2(maxf(other.position.x - box.end.x, box.position.x - other.end.x), maxf(other.position.y - box.end.y, box.position.y - other.end.y))
						room = minf(room, maxf(off.x, off.y) / _fine)
					# (Rather near the edge than between the landmarks.)
					room += 14.0 * absf(x / 12.0 - 0.5) + 14.0 * absf(y / 6.0 - 0.5)
					if room > most:
						most = room
						best = spot
			if best == Vector2.ZERO:
				return
			Pictures.of(thing[0], float(thing[1]) * _fine, 0, _fine, _old * 0.25).stamp(_item, best * _fine, 1.0, best.x > map.sheet.x * 0.5 and thing[0] == "wind", 0.1 * sin(number + turn * 2.0))
			_taken.append(Rect2((best - half) * _fine, half * 2.0 * _fine))
			_feet.append(INF)

	func _beasts(metre: float, grow: float) -> Array:
		var list := []
		var home: GDScript = Landmarks.Home
		var herd := [["monster", home.LAKE_AT, Vector2(-3.6, -3.0), 0.72, false], ["sheep", home.FARM_AT, Vector2(1.5, 3.5), 0.9, false], ["sheep", home.FARM_AT, Vector2(4.4, 5.0), 0.9, true],
				["cow", home.FARM_AT, Vector2(-2.8, 6.3), 0.9, false], ["duck", home.DAY_WATERS[1][0], Vector2(-0.8, 0.2), 0.7, false], ["duck", home.DAY_WATERS[1][0], Vector2(1.4, 1.6), 0.6, true],
				["boat", home.LAKE_AT, Vector2(-6.5, 6.6), 0.85, false], ["lily", home.DAY_WATERS[3][0], Vector2(-1.2, 0.4), 1.0, false], ["lily", home.DAY_WATERS[4][0], Vector2(0.4, 0.6), 1.0, false]]
		if map.how.get("ways", false):
			herd.append(["train", home.STATION_AT, Vector2(-26.0, 0.2), 0.88, false])
		for beast: Array in herd:
			var dir: Vector3 = Landmarks.near(map.world, beast[1], beast[2])
			if map.shows(dir, 26.0):
				var foot: Vector2 = map.place(dir) * _fine
				var clear := true
				for box in _taken:
					clear = clear and not box.has_point(foot)
				if clear:
					list.append([foot, beast[0], 0, metre * grow * float(beast[3]), beast[4]])
		return list

	# -------------------- what lies on the ground

	func _bridges(metre: float) -> void:
		if not map.how.get("ways", false):
			return
		for i in map.world.bridges.size():
			var dir: Vector3 = map.world.bridges[i]
			if not map.shows(dir, 8.0):
				continue
			var ahead: Vector3 = (map.world._bridge_nodes[i] as Node3D).global_basis.z
			var turn: float = map.turn_of(dir, ahead)
			if absf(angle_difference(turn, 0.0)) > PI * 0.5:
				turn += PI
			Pictures.of("bridge", maxf(metre, 5.0 * _fine), 6, _fine, _old * 0.32).stamp(_item, map.place(dir) * _fine, 1.0, false, turn)

	## Hills, tufts of grass and flowers where nothing else is.
	func _on_the_ground(metre: float, grow: float) -> void:
		var planet: Node3D = map.world.planet
		var rng := RandomNumberGenerator.new()
		rng.seed = 31 + int(map.how.get("number", 0))
		var size_of := metre * lerpf(1.0, grow, 0.5)
		var step := 5.0 * metre
		var y := step * 0.5
		while y < map.sheet.y * _fine:
			var x := step * 0.5
			while x < map.sheet.x * _fine:
				var at := Vector2(x, y) + Vector2(rng.randf() - 0.5, rng.randf() - 0.5) * step * 0.9
				x += step
				var dir: Vector3 = map.dir_at(at / _fine)
				if not map.shows(dir, 14.0) or planet.bank_distance(dir) < 1.0 or planet.path_distance(dir) < 1.6 or planet.track_distance(dir) < 3.0 or planet.high_distance(dir) < 3.0:
					continue
				var high: float = planet.height(dir) - planet.ground_radius
				var kind := ""
				if high > 1.35:
					kind = "hill"
				elif map.world.is_in("meadow", dir, 1.0) or rng.randf() < 0.16:
					kind = "flowers"
				elif rng.randf() < 0.4:
					kind = "tuft"
				if kind != "":
					Pictures.of(kind, size_of * (1.0 if kind != "hill" else 0.9), rng.randi() % 5, _fine, _old * 0.32).stamp(_item, at)
			y += step

	# -------------------- round the planet

	func _sky() -> void:
		var wide: float = map.sheet.x * _fine
		var high: float = map.sheet.y * _fine
		var things := [["moon", 0.075, 0.2, 30.0, 0, -0.2], ["star", 0.17, 0.12, 11.0, 0, 0.2], ["star", 0.045, 0.34, 7.0, 0, -0.1], ["star", 0.215, 0.42, 7.0, 0, 0.3],
				["star", 0.8, 0.1, 9.0, 0, 0.1], ["star", 0.94, 0.36, 10.0, 0, -0.2], ["star", 0.87, 0.55, 7.0, 0, 0.25], ["star", 0.79, 0.93, 8.0, 0, 0.0], ["star", 0.2, 0.93, 7.0, 0, 0.2],
				["planet", 0.9, 0.18, 24.0, 0, -0.25], ["planet", 0.925, 0.82, 17.0, 1, 0.0], ["planet", 0.835, 0.79, 10.0, 2, 0.0]]
		for thing: Array in things:
			Pictures.of(thing[0], float(thing[3]) * _fine, thing[4], _fine).stamp(_item, Vector2(wide * float(thing[1]), high * float(thing[2])), 1.0, false, thing[5])
		_cat_of_stars(Rect2(Vector2(wide * 0.055, high * 0.33), Vector2(wide * 0.115, high * 0.27)))
		for cloud: Array in [[0.225, 0.78, 13.0, 0], [0.77, 0.27, 11.0, 1], [0.255, 0.075, 9.0, 1]]:
			Pictures.of("cloud", float(cloud[2]) * _fine, cloud[3], _fine).stamp(_item, Vector2(wide * float(cloud[0]), high * float(cloud[1])))
		# The rocket is on its way out along a dotted line.
		var way: PackedVector2Array = Pen.curve(PackedVector2Array([Vector2(0.745, 0.8), Vector2(0.8, 0.68), Vector2(0.87, 0.67), Vector2(0.9, 0.52), Vector2(0.86, 0.4)]), false, 9)
		var dash: RefCounted = Pen.new(1.0, 3, _fine)
		for k in range(0, way.size() - 1, 2):
			dash.line(PackedVector2Array([way[k] * Vector2(wide, high), way[k].lerp(way[k + 1], 0.75) * Vector2(wide, high)]), 1.7, false, Color(Pen.INK, 0.7))
		dash.stamp(_item, Vector2.ZERO)
		Pictures.of("rocket", 9.0 * _fine, 0, _fine).stamp(_item, Vector2(0.862, 0.4) * Vector2(wide, high), 1.0, false, -0.35)

	## A constellation: the great cat.
	func _cat_of_stars(box: Rect2) -> void:
		var body := [Vector2(0.17, 0.0), Vector2(0.27, 0.14), Vector2(0.4, 0.13), Vector2(0.52, 0.0), Vector2(0.55, 0.3), Vector2(0.44, 0.43), Vector2(0.66, 0.72), Vector2(0.62, 1.0),
				Vector2(0.18, 1.0), Vector2(0.24, 0.45), Vector2(0.12, 0.29), Vector2(0.17, 0.0)]
		var tail := [Vector2(0.62, 1.0), Vector2(0.92, 0.93), Vector2(1.0, 0.68), Vector2(0.86, 0.5)]
		var pen: RefCounted = Pen.new(1.0, 5, _fine)
		for chain: Array in [body, tail]:
			for k in range(1, chain.size()):
				var from: Vector2 = box.position + (chain[k - 1] as Vector2) * box.size
				var to: Vector2 = box.position + (chain[k] as Vector2) * box.size
				var steps := maxi(1, int(from.distance_to(to) / (7.0 * _fine)))
				for q in steps:
					pen.line(PackedVector2Array([from.lerp(to, (q + 0.2) / steps), from.lerp(to, (q + 0.75) / steps)]), 1.1, false, Color(0.33, 0.4, 0.6, 0.75))
		pen.stamp(_item, Vector2.ZERO)
		for chain: Array in [body, tail]:
			for k in chain.size() - 1:
				Pictures.of("star", (6.0 if k % 3 == 0 else 4.2) * _fine, 0, _fine).stamp(_item, box.position + (chain[k] as Vector2) * box.size, 1.0, false, k * 0.7)

	## Little trees stand all round the edge of the planet, as on a planet they do.
	func _rim_trees(metre: float) -> void:
		var middle: Vector2 = map._middle * _fine
		var radius: float = float(map.how["rim"]) * metre
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var a := 0.0
		while a < TAU - 0.05:
			a += rng.randf_range(0.035, 0.15) if rng.randf() < 0.75 else rng.randf_range(0.2, 0.34)
			var north := cos(a + PI * 0.5 + PI)  # (1 at the top)
			var kind := "spruce" if rng.randf() < 0.45 + 0.4 * north else ("tree" if rng.randf() < 0.7 else "bush")
			if a > PI and a < PI * 1.36:
				kind = "magic" if rng.randf() < 0.4 else "spruce"
			var out := Vector2.from_angle(a)
			Pictures.of(kind, metre * 0.82, rng.randi() % 4, _fine).stamp(_item, middle + out * (radius - 0.5 * _fine), 1.0, rng.randf() < 0.5, a + PI * 0.5)

	# -------------------- three pictures in a row, and a count of steps

	## An ink line round each of the small maps, paws from one to the next, and under each of
	## them as many paws as it has a number.
	func _frames(frames: Array) -> void:
		var pen: RefCounted = Pen.new(_fine, 11, _fine)
		for k in frames.size():
			var box: Rect2 = frames[k][0]
			var edge := PackedVector2Array()
			var corners := [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
			for i in 4:
				for q in 5:
					edge.append((corners[i] as Vector2).lerp(corners[(i + 1) % 4], 0.03 + q * 0.235))
			pen.line(edge, 12.0, true, Color("f3e2b2"))
			var outer := PackedVector2Array()
			for point in edge:
				outer.append(point + (point - box.get_center()).normalized() * 7.0)
			pen.line(outer, 2.4, true, Color("5a3520"))
			pen.line(edge, 1.8, true, Color("5a3520"))
		pen.stamp(_item, Vector2.ZERO)
		for k in frames.size():
			var box: Rect2 = frames[k][0]
			for q in k + 1:
				Pictures.of("paw", 14.0 * _fine, 0, _fine, 0.1).stamp(_item, Vector2(box.get_center().x + (q - k * 0.5) * 35.0, box.end.y + 38.0) * _fine)

	## A landmark, as large as fits into `box`, standing on its lower edge.
	func _portrait(id: String, box: Rect2) -> void:
		var row: Array = Landmarks.LIST[id]
		var one: Rect2 = Pictures.of(row[0], 10.0 * _fine, 0, _fine, _old * 0.32).bounds()
		var much := snappedf(10.0 * _fine * minf(box.size.x * _fine / one.size.x, box.size.y * _fine / one.size.y), 0.5)
		var pen: RefCounted = Pictures.of(row[0], much, 0, _fine, _old * 0.32)
		var real: Rect2 = pen.bounds()
		pen.stamp(_item, Vector2(box.get_center().x * _fine - real.get_center().x, box.end.y * _fine))

	## From one landmark so and so many paws toward another one, and there is the cross.
	func _steps(what: Dictionary) -> void:
		var many: int = what["many"]
		var wide: float = map.sheet.x
		var high: float = map.sheet.y
		var foot := high * 0.69
		var ground: RefCounted = Pen.new(_fine, 21, _fine)
		var line := PackedVector2Array()
		for k in 25:
			line.append(Vector2(lerpf(66.0, wide - 66.0, k / 24.0), foot + 7.0 + 5.0 * sin(k * 0.8)))
		ground.line(line, 2.2, false, Color("5a3520", 0.55))
		ground.stamp(_item, Vector2.ZERO)
		var wind_right := int(map.how.get("number", 0)) % 2 == 1
		Pictures.of("wind", 23.0 * _fine, 0, _fine, _old * 0.25).stamp(_item, Vector2(wide * (0.74 if wind_right else 0.62), high * 0.2) * _fine, 1.0, wind_right, 0.05)
		_portrait(what["from"], Rect2(72.0, 84.0, 280.0, foot - 84.0))
		_portrait(what["to"], Rect2(wide - 250.0, foot - 176.0, 170.0, 172.0))
		var from := Vector2(262.0, foot + 56.0)
		var to := Vector2(wide - 300.0, foot + 44.0)
		for k in many:
			var t := float(k) / many
			var at := from.lerp(to, t) + Vector2(0.0, (9.0 if k % 2 else -9.0) - 26.0 * sin(t * PI))
			Pictures.of("paw", 13.0 * _fine, 0, _fine).stamp(_item, at * _fine, 1.0, false, (to - from).angle() + PI * 0.5)
		_cross((to + Vector2(12.0, 4.0)) * _fine)

	func _compass(whole: bool) -> void:
		if map.how.get("night", false):
			# The moon over the night side, in the corner where the compass is not.
			var left: bool = (map.how.get("compass", Vector2.ZERO) as Vector2).x > map.sheet.x * 0.5
			Pictures.of("moon", 40.0 * _fine, 0, _fine, 0.0).stamp(_item, Vector2(0.115 if left else 0.885, 0.17) * map.sheet * _fine)
		var half: float = 62.0 if whole else 44.0
		var at: Vector2 = map.how.get("compass", Vector2(half + 52.0, map.sheet.y - half - 34.0) if whole else Vector2(map.sheet.x - half - 40.0, map.sheet.y - half - 44.0))
		if at.x < 0.0 or map.how.get("clean", false):
			return
		Pictures.of("compass", half * _fine, 0, _fine, _old * 0.32).stamp(_item, at * _fine)

	# -------------------- the treasure

	func _trail(places: Array) -> void:
		var line := PackedVector2Array()
		for dir: Vector3 in places:
			line.append(map.place(dir))
		var pen: RefCounted = Pen.new(_fine, 9, _fine)
		# Long strokes of a brush with gaps between them.
		var along := 0.0
		var dash := PackedVector2Array()
		for i in range(1, line.size()):
			var from := line[i - 1]
			var long := from.distance_to(line[i])
			var walked := 0.0
			while walked < long:
				var on := fposmod(along, 21.0) < 12.5
				var here := from.lerp(line[i], walked / long)
				if on:
					dash.append(here)
				elif dash.size() > 1:
					pen.line(dash, 3.6, false, Color("a5342f"))
					dash.clear()
				else:
					dash.clear()
				walked += 2.5
				along += 2.5
		if dash.size() > 1:
			pen.line(dash, 3.6, false, Color("a5342f"))
		pen.stamp(_item, Vector2.ZERO)
		# Two paws where one sets out, toes ahead.
		if line.size() > 3:
			var ahead := (line[3] - line[0]).normalized()
			for side: float in [-1.0, 1.0]:
				var at := (line[0] - ahead * (27.0 + 11.0 * side) + ahead.orthogonal() * 11.0 * side) * _fine
				Pictures.of("paw", 14.0 * _fine, 0, _fine, _old * 0.32).stamp(_item, at, 1.0, false, ahead.angle() + PI * 0.5)

	func _cross(at: Vector2) -> void:
		var sign_of: String = map.how.get("sign", "")
		if sign_of != "":
			Pictures.of(sign_of, 15.0 * _fine, 0, _fine, _old * 0.32).stamp(_item, at + Vector2(33.0, -6.0) * _fine)
		Pictures.of("cross", 17.0 * _fine, 0, _fine).stamp(_item, at)

	# -------------------- the names

	func _name_box(name_of: Array) -> Rect2:
		var wide := Style.font_names().get_string_size(name_of[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
		var at: Vector2 = map.place(map.world.village(name_of[1])) + name_of[2]
		return Rect2(at - Vector2(wide * 0.5, 13.0), Vector2(wide, 25.0))

	func _write(name_of: Array) -> void:
		var box := _name_box(name_of)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _fine)
		var foot := box.position + Vector2(0.0, 21.0)
		draw_string_outline(Style.font_names(), foot, name_of[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 27, 11, Color("fbf4d6", 0.86))
		draw_string(Style.font_names(), foot, name_of[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Style.INK)
		draw_set_transform(Vector2.ZERO)


## The shader of the land with room for all the roads the planet can have, however many somebody has given it.
static func _land_for(many: int) -> Shader:
	if LAND.code.contains("path_a[%d]" % many):
		return LAND
	if _roomy == null or not _roomy.code.contains("path_a[%d]" % many):
		var words := RegEx.create_from_string("(path_[ab])\\[\\d+\\]")
		_roomy = Shader.new()
		_roomy.code = words.sub(LAND.code, "$1[%d]" % many, true)
	return _roomy
