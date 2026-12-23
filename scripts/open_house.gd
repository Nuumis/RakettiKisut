extends Node3D
## A house she can walk into. A script of its own extends this one and builds the house in _build() with the kit
## (building.gd); the shops do it (shop_house.gd, and shop_goods.gd as the great example), but it can be a barn, a mill
## or a cottage with an open door just as well. scripts/tests/talot.gd has the smallest one there is (class Hut).
##
##     var barn := preload("res://scripts/barn.gd").new()        # its front is toward -Z
##     barn.settle(world, place, toward)
##
## SEEING IN. While she is inside, the camera is behind her, often behind a wall. So the walls
## let it pass, and whatever side of the house is between the two fades away like paint in
## water, and comes back when it is not in the way. Every shape of the house belongs to one of
## eight sides (Building.PART: front, back, left, right, roof, up, porch; 0 stays always), and
## `cuts` tells where they are: when the camera is beyond one of those planes and she is not (or the
## other way round), the sides that belong to it are gone. While she is outside the walls stop the camera; but over a
## low one it comes in (the kiosk), and then what is between it and her goes in the same way.
##
## A NEW HOUSE: in _build() write `b = Building.new(seed)`, `b.room(...)`, the house itself (into `b.out` what is outside,
## into `b.inner` what is inside), and then
##   plot                       the ground it stands on, veranda and all
##   b.solid_walls()            what she bumps into, with the doors left open (and a "floor" under her feet)
##   room, room_camera          the inside as a box, and how far behind her the camera may be there
##   cut_room(), cut_roof()     which sides go when the camera is behind a wall or over the roof
##   porches                    boxes outside but against a wall where she can stand (a veranda, its roof)
##   lamps, door_bell()         a warm light, and the bell over the door
##   a_cat(), a_seat(), a_springy(), b.extra(), fires       cats, places to sit, soft things, what moves by itself
##   in_the_way                 somebody big who hides while the camera looks at her right through them
##   yard                       what stands beside the house, so that animals go round it
##   cat_places                 where a visiting cat may stand
## _come_in(), _go_out() and _near() are called when something is to happen.
## Things that are put on the ground outside stand at Building.ground(x, z): the planet is round. What she walks on is
## solid as "floor", walls and roofs as "wall" (the camera goes through them while she is inside), furniture as "thing"
## (the camera always goes through it). A step higher than 8 cm stops her: use b.steps() or b.solid_mound(). A door is
## at least 1.6 m wide with nothing in the way, a passage inside at least 0.9 m.

const Pal := preload("res://scripts/pal.gd")
const Painted := preload("res://scripts/painted.gd")
const Building := preload("res://scripts/building.gd")
const WalkingCat := preload("res://scripts/walking_cat.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Seat := preload("res://scripts/seat.gd")
## So near (metres from the middle of the house) one sees every small thing in it.
const FINE := 13.0
const Springy := preload("res://scripts/springy.gd")
const OPEN_SHADER := preload("res://shaders/painted_open.gdshader")

## The camera looks at things on this layer from the outside in: she bumps into them, it does not (player.gd).
const PASS_LAYER := 4
## Further than this from its middle nothing in the house is awake (metres).
const NEAR := 16.0

var world  # may be missing (in the studio)

## The house while it is being built.
var b: Building
## The ground it stands on, veranda and all: x to the side and y to the back, metres. Animals go round it, no grass
## grows on it.
var plot := Rect2(-4.3, -4.6, 8.6, 8.3)
## The room, in the house: she is inside when her feet are in it.
var room := AABB()
## Places outside, but so close to a wall that the camera must be able to go through it there as well: a veranda,
## its roof, a doorstep.
var porches: Array[AABB] = []
## What must go when the camera is beyond a wall: [the way out through it, how far it is from the
## middle of the house, which sides go (numbers of Building.PART), and which go only when the camera is
## out there and she is in here (a veranda: she may be standing on it)]. A fifth number: how deep it is what stands
## on that wall (a counter with jars); while she is outside, the camera is not out before it is past that.
var cuts: Array = []
## How far behind her the camera may be inside.
var room_camera := 3.5
## How bouncy its cloth is ("tent"): 0.8 throws her about 2.5 m up from a jump on it, 1 like a trampoline.
var bouncy := 0.8
## A warm lamp: where, how far its light reaches (metres), its colour.
var lamps: Array = []
## Good places for cats who have come to visit, by name ("bench", "porch" ...): where they stand and which way
## they look (-Z), in the house. Whoever fills the village may put cats there.
var cat_places := {}
## Somebody who hides while the camera looks right through them at her: a big cat behind a counter, seen from behind.
var in_the_way: Array[Node3D] = []
## Things outside the house that animals must go round, metres to the side and back.
var yard: Array[Vector2] = []
## Small fires that flicker while she is near (Building.flames).
var fires: Array[Node3D] = []
## True while she is inside, and while the camera may pass through the walls (which is a little longer).
var inside := false
var open := false

var _shown: Array[MeshInstance3D] = []
var _plain: Array[Material] = []
var _open: Array[ShaderMaterial] = []
var _gone := PackedFloat32Array()
var _fading := false  # something is still gone
var _go_with: Array[Node] = []  # things with a node of their own that are on one of those sides
var _walls: StaticBody3D
var _tent_top: StaticBody3D
var _far_camera := 0.0  # how far the camera was before she went in
var _near_camera := 0.0
var _bell: MeshInstance3D  # over the door
var _ringing := 0.0  # seconds since it was touched
var _rang_at := -100000


## Puts it on the planet of `in_world`, its front turned toward the place `toward`. Animals go round it, nothing flies
## or lands there, no grass that is sown later grows through its floor (home_planet.gd `floors`), and it is not drawn
## while it is behind the edge of the planet. `high`: how high it is.
func settle(in_world: Node, dir: Vector3, toward: Vector3, high := 9.0) -> void:
	world = in_world
	world.stand(self, dir, toward)
	var reach := plot.size.length() * 0.5 + 0.5
	for at: Vector2 in footprint():
		world.note_thing((transform * Vector3(at.x, 0.0, at.y)).normalized())
	if world.get("horizon") != null:
		world.horizon.watch(self, dir, reach, high, true)
	if world.get("floors") != null:
		world.floors.append([dir, cos((reach + 1.0) / world.planet.ground_radius), self])


func _ready() -> void:
	add_to_group("keep_clear")
	_gone.resize(8)
	_build()
	set_meta("radius", plot.size.length() * 0.5 + 0.5)
	_put_up()
	b = null


## Each house is built here, into `b`.
func _build() -> void:
	b = Building.new(1)


# ------------------------------------------------------------ the ground under it

## The spots of ground the house stands on, metres to the side and back: animals keep off them.
func footprint() -> Array[Vector2]:
	var list: Array[Vector2] = yard.duplicate()
	var under := plot.grow(-0.4)
	var many := Vector2i((under.size / 1.5).ceil())
	for i in many.x + 1:
		for j in many.y + 1:
			var at := under.position + under.size * Vector2(float(i) / many.x, float(j) / many.y)
			if covers(at):
				list.append(at)
	return list


## True if this place on the ground is under the floor: grass and flowers would come up through it (home_planet.gd).
func covers(at: Vector2) -> bool:
	return plot.has_point(at)


# ------------------------------------------------------------ helpers for those who build one

## A cat that lives here and rests: "sleep", "loaf", "sit" or "wash". `looks`: as in cat_cast.gd; `side`: the part of
## the house it is on (it goes with it when that is taken away to see in).
func a_cat(at: Vector3, turn: float, looks: Dictionary, rest := "sleep", side := "middle") -> Node3D:
	var cat := WalkingCat.new()
	Cast.dress(cat, looks)
	cat.sitting = true
	cat.rest = rest
	cat.position = b.crooked(at)
	cat.rotation_degrees.y = turn
	cat.set_meta("side", Building.PART[side])
	add_child(cat)
	return cat


## A place where she can sit (seat.gd): `at` is on the floor, -Z the way she looks.
func a_seat(at: Transform3D, high := 0.3) -> Seat:
	var seat := Seat.new()
	seat.world = world
	seat.high = high
	seat.transform = Transform3D(at.basis, b.crooked(at.origin))
	add_child(seat)
	return seat


## Something soft to jump on (springy.gd), `size` big, on `at`; `paint` is what one sees of it.
func a_springy(at: Transform3D, size: Vector3, paint: Painted) -> Springy:
	var soft := Springy.new()
	soft.world = world
	soft.size = size
	soft.transform = Transform3D(at.basis, b.crooked(at.origin))
	soft.moving.add_child(paint.shown(true))
	add_child(soft)
	return soft


## A little bell on a spring over the door, inside: it rings when she comes in.
func door_bell(at: Vector3) -> void:
	var paint := Painted.new()
	paint.put(Painted.bar([Vector3(0, 0, 0), Vector3(0, 0.03, 0.09), Vector3(0, -0.01, 0.16), Vector3(0, -0.08, 0.16)], 0.022, 0.006, Vector3.UP, 0.002), Vector3.ZERO, Building.IRON)
	paint.put(Painted.lathe([Vector2(0.075, -0.2), Vector2(0.068, -0.19), Vector2(0.052, -0.12), Vector2(0.03, -0.085), Vector2(0.0, -0.075)], 11), Vector3(0, 0, 0.16), Building.GILT)
	paint.put(Painted.ball(0.017, 7, 5), Vector3(0, -0.205, 0.16), Building.IRON)
	_bell = paint.shown(false)
	_bell.position = b.crooked(at)
	_bell.name = "Bell"
	_bell.visibility_range_end = 14.0
	add_child(_bell)


## The four walls of the building's room hide what is behind them. `more`: other sides that
## go together with one, e.g. {"front": ["porch"]}. `inset`: how thick the walls are.
func cut_room(more := {}, inset := 0.25) -> void:
	for side: String in ["front", "back", "left", "right"]:
		var way := -b.on(side).basis.z
		var with_it: Array[int] = []
		for also: String in more.get(side, []):
			with_it.append(Building.PART[also])
		cuts.append([way, b.on(side).origin.dot(way) - inset, [Building.PART[side]], with_it])


## ... and its roof with two slopes.
func cut_roof(gone: Array[String] = ["roof"], inset := 0.25) -> void:
	var list: Array[int] = []
	for part: String in gone:
		list.append(Building.PART[part])
	for slope: Callable in b.slopes:
		var p: Vector3 = b.roof_at * (slope.call(0.5, 0.05) as Vector3)
		var q: Vector3 = b.roof_at * (slope.call(0.5, 0.95) as Vector3)
		var along: Vector3 = b.roof_at.basis * ((slope.call(1.0, 0.5) as Vector3) - (slope.call(0.0, 0.5) as Vector3))
		var way := along.cross(p - q).normalized()
		if way.y < 0.0:
			way = -way
		var far := maxf(p.dot(way), q.dot(way)) - 0.05
		cuts.append([way, far - inset, list, []])


# ------------------------------------------------------------ putting it up

func _put_up() -> void:
	for shown in b.out.shown_all():
		_show("Outside", shown, 0.0, b.damp)
	# What is small inside is only there when one is near: from further away there is a plain box in its place. Both
	# are given the same bounds, for that is where the distance is measured from: so one of them is always there.
	var both := AABB()
	for it: Array in [["Inside", b.inner, 0.0, 34.0], ["Fine", b.fine, 0.0, FINE], ["Far", b.far, 0.0, 34.0], ["Cloth", b.cloth, 0.035, 0.0]]:
		var paint: Painted = it[1]
		if paint.is_empty():
			continue
		var shown := paint.shown(false, it[2])
		if it[3] > 0.0:
			shown.visibility_range_end = it[3]
		if it[0] == "Fine":
			both = shown.mesh.get_aabb()
		elif it[0] == "Far":
			both = both.merge(shown.mesh.get_aabb())
			shown.visibility_range_begin = FINE
			for other: MeshInstance3D in [_shown[-1], shown]:
				other.custom_aabb = both
		_show(it[0], shown, it[2])
	if not b.caster.is_empty():
		var shadow := b.caster.shown(true)
		shadow.name = "Shadow"
		shadow.material_override = _plain[0]
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(shadow)
	for it in b.extras:
		it.position = b.crooked(it.position)
		add_child(it)
	for it in get_children():
		if int(it.get_meta("side", 0)) > 0:
			_go_with.append(it)
	_walls = b.body("wall")
	add_child(_walls)
	# A roof of cloth: she can bounce on it.
	_tent_top = b.body("tent")
	_tent_top.set_meta("bounce", bouncy)
	add_child(_tent_top)
	if _tent_top.get_child_count() > 0:
		_tent_top.add_to_group("trampoline")
	add_child(b.body("floor"))
	var things := b.body("thing")
	things.collision_layer = PASS_LAYER
	add_child(things)
	for lamp: Array in lamps:
		var light := OmniLight3D.new()
		light.position = lamp[0]
		light.light_color = lamp[2] if lamp.size() > 2 else Color(1.0, 0.9, 0.72)
		light.light_energy = 1.0
		# The light has a clear edge (cel.gdshaderinc): it is there where more than half of it is left.
		light.omni_attenuation = 0.001
		light.omni_range = float(lamp[1]) / 0.735
		light.shadow_enabled = false
		light.distance_fade_enabled = true
		light.distance_fade_begin = 26.0
		light.distance_fade_length = 6.0
		add_child(light)


## One of the painted meshes of the house, with its two coats: the plain one, and one whose sides can fade away.
func _show(called: String, shown: MeshInstance3D, wind := 0.0, damp := 0.0) -> void:
	_shown.append(shown)
	for k in 2:
		var coat := ShaderMaterial.new()
		coat.shader = Painted.SHADER if k == 0 else OPEN_SHADER
		coat.set_shader_parameter(&"crook", b.crook)
		coat.set_shader_parameter(&"wind", wind)
		coat.set_shader_parameter(&"damp", damp)
		if k == 0:
			_plain.append(coat)
			shown.material_override = coat
		else:
			coat.set_shader_parameter(&"gone", _gone)
			_open.append(coat)
	add_child(shown)
	shown.name = called


# ------------------------------------------------------------ inside and outside

func _process(delta: float) -> void:
	var girl: Node3D = world.player if world != null else null
	if girl == null:
		return
	var at := to_local(girl.global_position)
	if at.length() > NEAR and not inside and not open and not _fading:
		return
	var eye := to_local(get_viewport().get_camera_3d().global_position)
	var here: bool = girl.is_inside_tree() and world.space.here == world
	var is_in := here and _within(at)
	if is_in != inside:
		inside = is_in
		_camera_in(girl)
		if inside:
			_ring()
			_come_in()
		else:
			_go_out()
	var middle := at + Vector3(0.0, 0.6, 0.0)
	var through := inside or here and at.length() < NEAR * 0.6 and _through_the_room(middle, eye)
	# When she goes out the camera comes after her, through the walls as well, for as long as it looks through the room.
	var lets := inside or open and through
	for box in porches:
		lets = lets or here and box.has_point(at)
	if lets != open:
		open = lets
		_walls.collision_layer = PASS_LAYER if open else 1
		_tent_top.collision_layer = _walls.collision_layer
	through = through or open
	_see_in(delta, middle, eye, through)
	for it in in_the_way:
		it.visible = not (through and _covers_her(it.position, middle, eye, 0.0 if it.visible else 0.12))
	var time := Time.get_ticks_msec() * 0.001
	for it in fires:
		var t := time + it.position.x
		it.scale = Vector3(1.0 + 0.05 * sin(t * 8.3), 1.0 + 0.12 * sin(t * 6.1) + 0.08 * sin(t * 15.7), 1.0)
	_near(delta, at)
	if _ringing > 0.0:
		_ringing -= delta
		_bell.rotation = Vector3(sin(_ringing * 21.0) * 0.32, 0.0, sin(_ringing * 27.0) * 0.12) * maxf(_ringing, 0.0) / 1.4


## Is this place (in the house) in the room? A little further in than out, or she would flicker on the doorstep.
func _within(at: Vector3) -> bool:
	return (AABB(room.position + Vector3(0.2, 0.0, 0.3), room.size - Vector3(0.4, 0.0, 0.5)) if not inside else room).has_point(at)


## Does the camera (`eye`) look at her (`at`) through the room?
func _through_the_room(at: Vector3, eye: Vector3) -> bool:
	for i in 6:
		if _within(eye.lerp(at, i / 6.0)):
			return true
	return false


## Is somebody a metre high who sits at `it` right between the camera (`eye`) and her (`at`)? `more`: a little wider, for
## one who has already gone, or they would come and go all the time.
static func _covers_her(it: Vector3, at: Vector3, eye: Vector3, more: float) -> bool:
	var past := Geometry3D.get_closest_point_to_segment(it + Vector3(0.0, 0.5, 0.0), eye, at) - it
	return Vector2(past.x, past.z).length() < 0.34 + more and past.y > -0.2 - more and past.y < 1.05 + more


## A house with a roof of its own kind may say itself what hides her (`want`: 1.0 for a side that must go).
func _more_cuts(_want: Array, _at: Vector3, _eye: Vector3) -> void:
	pass


## The bell over the door. Not again and again when she runs in and out.
func _ring() -> void:
	if _bell == null or to_local(world.player.global_position).y > _bell.position.y:
		return
	_ringing = 1.4
	if Time.get_ticks_msec() - _rang_at < 6000:
		return
	_rang_at = Time.get_ticks_msec()
	var pitch := randf_range(0.97, 1.03)
	Sfx.play("doorbell", -9.0, pitch)


## A house can do something when she comes in or goes out.
func _come_in() -> void:
	pass


func _go_out() -> void:
	pass


## Every frame while she is not far away. `at`: where she is, in the house.
func _near(_delta: float, _at: Vector3) -> void:
	pass


## In a room the camera comes a little closer, and goes back afterwards.
func _camera_in(girl: Node3D) -> void:
	var rig: Variant = girl.get("rig")
	if rig == null:
		return
	if inside:
		_far_camera = rig.distance
		_near_camera = minf(rig.distance, room_camera)
		rig.distance = _near_camera
	elif is_equal_approx(rig.distance, _near_camera):
		rig.distance = _far_camera


## Fades away what is between her (`at`) and the camera (`eye`), both in the house. `through`: false when all of the
## house is to be seen.
func _see_in(delta: float, at: Vector3, eye: Vector3, through: bool) -> void:
	var want := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	if through:
		for it: Array in cuts:
			var she_out: bool = at.dot(it[0]) > float(it[1])
			var edge: float = float(it[1]) + (float(it[4]) if she_out and it.size() > 4 else 0.0)
			var eye_out: bool = eye.dot(it[0]) > edge - (0.0 if _gone[it[2][0]] < 0.5 else 0.15)
			if eye_out == she_out:
				continue
			for side: int in it[2]:
				want[side] = 1.0
			if eye_out:
				for side: int in it[3]:
					want[side] = 1.0
		_more_cuts(want, at, eye)
	var changed := false
	var any := false
	for i in 8:
		if _gone[i] != want[i]:
			_gone[i] = move_toward(_gone[i], want[i], delta * 4.5)
			changed = true
		any = any or _gone[i] > 0.0
	_fading = any
	if not changed:
		return
	for it: Node3D in _go_with:
		it.visible = _gone[it.get_meta("side")] < 0.5
	for i in _shown.size():
		_shown[i].material_override = _open[i] if any else _plain[i]
		if any:
			_open[i].set_shader_parameter(&"gone", _gone)
