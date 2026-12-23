extends Node3D
## The five wonders: when a whole family of eight treasures is found, Kapteeni Kajuutta gives the great thing that belongs to it. They
## stand in a half circle on the meadow behind his ship, and until then there is only a flat stone for each, with a paw in
## the colour of its family: a rocking horse she can ride (Vanhat lelut), a ship's bell full of bubbles (Meren helmet), the
## throne of the cat king (Kissakuninkaan aarteet), a fairy lantern (Metsän salat) and a jar with a falling star (Avaruuden ihmeet).
##
##     hunt.wonders.waiting() -> String      a full family whose wonder she has not been given yet, or ""
##     hunt.wonders.give("sea")              he gives it: it comes out of the ground with a fanfare
##
## Those she has are in Game.extra["wonders"], a list of families. Zero is in the middle of the place, -Z toward the ship.

const Clay := preload("res://scripts/clay.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Props := preload("res://scripts/props.gd")
const Nature := preload("res://scripts/nature.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Treasures := preload("res://scripts/treasures.gd")
const Noises := preload("res://scripts/treasure/noises.gd")
const Feast := preload("res://scripts/treasure/feast.gd")
const Home := preload("res://scripts/home_planet.gd")
const GLASS := preload("res://shaders/treasure_glass.gdshader")

## Metres from the ship's place to the middle of theirs.
const AT := Vector2(-2.7, 7.9)
## How far from there they stand, and where: degrees from the way that leads away from the ship.
const ROUND := 3.1
const ANGLES := {"forest": -84.0, "toys": -42.0, "king": 0.0, "sea": 42.0, "space": 84.0}
## How long the moment is when he gives one.
const SHOWN := 4.6

var world: Node3D
var hunt: Node3D
var dir := Vector3.UP
var things := {}        # family -> the wonder that stands there
var giving := ""

var _stones := {}
var _time := 0.0
var _model: Node3D
var _did := {}


static func lay(of_world: Node3D, of_hunt: Node3D) -> Node3D:
	var yard := new()
	yard.name = "Wonders"
	yard.world = of_world
	yard.hunt = of_hunt
	yard.dir = of_world.around(Home.SHIP_AT, AT)
	of_world.stand(yard, yard.dir, of_world.around(Home.SHIP_AT, Vector2.ZERO))
	return yard


## Which she has been given.
static func given() -> Array:
	var list: Variant = Game.extra.get("wonders")
	return list.filter(func(one: Variant) -> bool: return one is String and ANGLES.has(one)) if list is Array else []


func waiting() -> String:
	var has: Array = given()
	for family: String in ANGLES:
		if not family in has and family != giving and Treasures.is_full(family):
			return family
	return ""


func _ready() -> void:
	for family: String in ANGLES:
		var place := place_of(family)
		var to: Vector3 = (to_global(place) - world.global_position).normalized()
		world.note_thing(to, 1.0)
		var stone := Clay.still(self, "wonder_plinth", {"sign": Treasures.FAMILIES[family]["colors"]})
		stone.transform = _stand(family)
		_stones[family] = stone
	world.note_thing(dir, 1.6)
	world.horizon.watch(self, dir, 4.4, 2.3, true)
	for family: String in given():
		_put(family)


## Where one of them stands, in this node's metres.
func place_of(family: String) -> Vector3:
	var a := deg_to_rad(ANGLES[family])
	return Vector3(sin(a), 0.0, cos(a)) * ROUND


## On the ground there, its front toward the middle.
func _stand(family: String) -> Transform3D:
	var place := place_of(family)
	var there: Vector3 = (to_global(place) - world.global_position).normalized()
	var on: Transform3D = Transform3D(world.planet.upright_basis(there, dir), world.global_position + world.planet.ground_point(there))
	return global_transform.affine_inverse() * on


func _put(family: String) -> Node3D:
	if things.has(family):
		things[family].queue_free()
	var thing: Node3D = {"toys": Kopo, "sea": ShipBell, "king": Throne, "forest": Lantern, "space": Jar}[family].new()
	thing.name = "Wonder_" + family
	if "world" in thing:
		thing.world = world
	thing.transform = _stand(family).translated_local(Vector3(0.0, 0.02 if family in ["king", "forest", "space"] else 0.05, 0.0))
	add_child(thing)
	things[family] = thing
	# (The stone would come through the steps of the throne and the foot of the jar.)
	_stones[family].visible = family in ["toys", "sea"]
	return thing


# ------------------------------------------------------------ the moment

## It is hers from this moment, whatever happens next.
func give(family: String) -> void:
	var list := given()
	if family in list or not ANGLES.has(family):
		return
	list.append(family)
	Game.extra["wonders"] = list
	Game.save_game()
	giving = family
	_time = 0.0
	_did = {}
	visible = true
	_model = _put(family)
	_model.scale = Vector3.ONE * 0.001
	_model.visible = false
	set_process(true)
	world.player.rig.show_from(_view, 1.1)


func _view() -> Transform3D:
	var place := _stand(giving if giving != "" else "king")
	var k := smoothstep(0.0, SHOWN, _time)
	var side := 0.75 if ANGLES.get(giving, 0.0) <= 0.0 else -0.75
	var eye := place * Vector3(lerpf(1.5, 0.7, k) * side, lerpf(1.25, 0.95, k), lerpf(-4.3, -3.4, k))
	var on := place * Vector3(0.0, 0.86, 0.0)
	return Transform3D(Basis(), global_transform * eye).looking_at(global_transform * on, global_basis.y)


func _once(at: float, what: String) -> bool:
	if _time < at or _did.has(what):
		return false
	_did[what] = true
	return true


func _process(delta: float) -> void:
	if giving == "":
		set_process(false)
		return
	_time += delta
	var place := _stand(giving)
	var middle := global_transform * place * Vector3(0.0, 0.1, 0.0)
	var up := global_basis.y.normalized()
	# The stone trembles, light shoots out of it, and there it is: up out of the ground, a little too far, and it settles.
	if _once(0.7, "hum"):
		Noises.play("creak", -9.0, 0.7)
	if _once(1.25, "pop"):
		_model.visible = true
		Noises.play("pop_up", -4.0, 0.7)
		Puffs.ring(world.player, middle, up, 12, 1.2)
		Puffs.stars(world.player, middle + up * 0.6, up)
	var grown := clampf((_time - 1.25) / 0.75, 0.0, 1.0)
	if _time > 1.25:
		var size := 1.0 - pow(1.0 - grown, 3.0) * cos(grown * 9.0)
		var squash := 0.16 * sin(grown * PI * 3.0) * (1.0 - grown)
		_model.scale = Vector3(size * (1.0 - squash * 0.6), size * (1.0 + squash), size * (1.0 - squash * 0.6)) if grown < 1.0 else Vector3.ONE
	if _once(1.7, "fanfare"):
		Noises.play("fanfare", -6.0)
		Puffs.stars(world.player, middle + up * 1.2, up)
		world.player.girl.celebrate()
	for k in 3:
		if _once(1.9 + 0.55 * k, "burst%d" % k):
			var one := Feast.Firework.new()
			one.color = randi() % Feast.COLORS.size()
			one.top = middle + up * (3.0 + 0.6 * k) + global_basis * (place.basis * Vector3([-1.5, 1.7, 0.1][k], 0.0, 1.4))
			one.up = up
			one.size = 1.1
			add_child(one)
	if _time > SHOWN:
		_model.scale = Vector3.ONE
		giving = ""
		_model = null
		world.player.rig.stop_showing(1.1)


func _exit_tree() -> void:
	if giving != "" and is_instance_valid(world.player):
		world.player.rig.stop_showing(0.2)


# ------------------------------------------------------------ what they have in common

class Help:
	## Something solid, so that she does not walk through it: [radius, height, x, z] of upright posts.
	static func solid(node: Node3D, posts: Array) -> void:
		var body := StaticBody3D.new()
		for post: Array in posts:
			var hull := CollisionShape3D.new()
			var shape := CylinderShape3D.new()
			shape.radius = post[0]
			shape.height = post[1]
			hull.shape = shape
			hull.position = Vector3(post[2], float(post[1]) * 0.5, post[3])
			body.add_child(hull)
		node.add_child(body)


	static func glass(node: Node3D, profile: Array, body := 0.10) -> MeshInstance3D:
		var paint := ShaderMaterial.new()
		paint.shader = GLASS
		paint.set_shader_parameter("body", body)
		paint.set_shader_parameter("outline", 0.55)
		var turned := profile.map(func(at: Vector2) -> Vector3: return Vector3(at.x, at.y, 0.0))
		turned.reverse()
		var glass := Build.lathe(node, turned, paint)
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return glass


## Many small things that fly for a while and are gone, all in one draw. `how`(number, seconds) gives where one is
## (its size too), as a Transform3D in the parent's metres.
class Swarm extends MultiMeshInstance3D:
	var how: Callable
	var lasts := 4.0
	var age := 0.0

	static func let_out(parent: Node3D, shape: Mesh, paint: Material, many: int, seconds: float, way: Callable) -> Swarm:
		var one := Swarm.new()
		one.how = way
		one.lasts = seconds
		var all := MultiMesh.new()
		all.transform_format = MultiMesh.TRANSFORM_3D
		all.mesh = shape
		all.instance_count = many
		one.multimesh = all
		if paint != null:
			one.material_override = paint
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.custom_aabb = AABB(Vector3(-5.0, -1.0, -5.0), Vector3(10.0, 12.0, 10.0))
		parent.add_child(one)
		one._process(0.0)
		return one

	func _process(delta: float) -> void:
		age += delta
		if age >= lasts:
			queue_free()
			return
		for k in multimesh.instance_count:
			multimesh.set_instance_transform(k, how.call(k, age))


# ------------------------------------------------------------ Kopo, the rocking horse

class Kopo extends "res://scripts/playground/rider.gd":
	func _ready() -> void:
		kind = "kopo"
		carries = true
		add_to_group("interactable")
		animal = Node3D.new()
		add_child(animal)
		Clay.still(animal, "wonder_kopo")
		_on = Clay.mark("wonder_kopo", "seat")
		_grip = Clay.mark("wonder_kopo", "grip")
		_bar = Clay.mark("wonder_kopo", "foot")

	func prompt() -> String:
		return "[E]  Keinu Kopolla" if not busy else ("[E]  Vauhtia" if _phase == RIDE else "")

	func _answer() -> void:
		if _aim >= MOST - 0.01:
			Sfx.play("neigh", -9.0, randf_range(1.15, 1.3))
			Puffs.stars(player(), animal.to_global(_on + Vector3(0.0, 0.6, 0.0)), global_basis.y.normalized())
		else:
			# Hooves of wood, though he stays where he is.
			for k in 4:
				get_tree().create_timer(0.11 * k).timeout.connect(func() -> void: Sfx.play("wood", -13.0, 0.85 + 0.12 * (k % 2)))

	func _shot() -> Array:
		return [Vector3(0.0, 0.86 + 0.3 * sin(tilt), 0.0), 48.0 * _side, 2.35, 0.34, Vector3(0.0, 0.0, 0.0)]


# ------------------------------------------------------------ the ship's bell

## She pulls its rope with a real hand: it swings and booms, and soap bubbles pour out of it, for it has hung under water.
class ShipBell extends "res://scripts/playground/act.gd":
	const STAND := Vector3(0.24, 0.0, -0.44)
	const REACH := 0.24
	const PULL := 0.42
	const AWAY := 0.95
	const STIFF := 26.0

	var rung := 0
	var _bell: Node3D
	var _cord: Node3D
	var _angle := 0.0
	var _going := 0.0
	var _late := 0.0
	var _since := 0.0
	var _rang := false

	func _ready() -> void:
		add_to_group("interactable")
		Clay.still(self, "wonder_bell_frame")
		_bell = Node3D.new()
		_bell.position = Clay.mark("wonder_bell_frame", "hang")
		add_child(_bell)
		Clay.still(_bell, "wonder_bell")
		_cord = Node3D.new()
		_cord.position = _bell.position
		add_child(_cord)
		Clay.still(_cord, "wonder_clapper")
		Help.solid(self, [[0.16, 1.6, 0.73, 0.0], [0.16, 1.6, -0.73, 0.0]])
		set_process(false)

	func reach_distance(from: Vector3) -> float:
		if busy or world.player.riding:
			return INF
		var at := to_local(from)
		return Vector2(at.x, at.z).length() + 0.1 if absf(at.y) < 1.2 else INF

	func prompt() -> String:
		return "[E]  Soita laivankelloa"

	func interact(_who: Node) -> void:
		if busy:
			return
		begin()
		_since = 0.0
		_rang = false
		set_process(true)

	func _act(delta: float) -> void:
		var there := walk_time(STAND)
		var on := Transform3D(Basis(Vector3.UP, PI), STAND)
		if time < there:
			walk_to(on, time / there, delta)
			return
		seat.transform = on
		_since += delta
		var up := smoothstep(0.0, REACH, _since)
		var pulled := smoothstep(REACH, PULL, _since)
		var over := smoothstep(PULL, PULL + 0.2, _since)
		body.want([0.0, 0.0, 0.03 + 0.2 * pulled * (1.0 - over), 0.03 + 0.2 * pulled * (1.0 - over), 0.10 - 0.35 * pulled * (1.0 - over), 2.2 * (1.0 - over), 0.17, 0.30, 0.16, 0.2, 0.0, 0.04 * up])
		body.up_goal = 0.03 * up - 0.085 * pulled + 0.055 * over
		body.head_goal = Vector3(0.20 * up + 0.12 * over, -0.42 * up + 0.42 * over, 0.0)
		body.laugh = _since > PULL - 0.05
		if _since > REACH * 0.35 and _since < PULL:
			hold(1.0, _cord.transform * Vector3(0.0, -0.71, 0.0))
			_cord.position.y = _bell.position.y - 0.07 * pulled
		if _since >= PULL and not _rang:
			_rang = true
			rung += 1
			_going -= 3.6
			_clang(1.0)
			_bubbles()
		if _since > AWAY:
			let_go(Vector3.ZERO)

	func _stopped() -> void:
		body.laugh = false

	func _clang(how: float) -> void:
		Sfx.play("bell", -7.0 + 14.0 * (how - 1.0), 0.72 * randf_range(0.99, 1.01))

	func _bubbles() -> void:
		var paint := ShaderMaterial.new()
		paint.shader = GLASS
		paint.set_shader_parameter("body", 0.07)
		paint.set_shader_parameter("tint", Color("d9f2ff"))
		paint.set_shader_parameter("outline", 0.30)
		var ways := []
		for k in 26:
			ways.append([randf() * TAU, randf_range(0.5, 1.9), randf_range(0.05, 0.155) * (1.3 if k % 7 == 0 else 1.0), randf_range(0.0, 1.5), randf_range(0.36, 0.66), randf() * TAU, randf_range(3.2, 5.4)])
		var from := _bell.position + Vector3(0.0, -0.45, 0.0)
		Swarm.let_out(self, Build.sphere_mesh(1.0, 12), paint, ways.size(), 7.0, func(k: int, t: float) -> Transform3D:
			var way: Array = ways[k]
			var on: float = t - way[3]
			if on <= 0.0 or on > way[6]:
				return Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), from)
			var far: float = way[1] * (1.0 - exp(-on * 0.9))
			var at := from + Vector3(cos(way[0]) * far + 0.10 * sin(on * 1.9 + way[5]), -0.16 * exp(-on * 3.0) + way[4] * on, sin(way[0]) * far + 0.10 * cos(on * 1.6 + way[5]))
			var swell: float = smoothstep(0.0, 0.5, on) * (1.0 + 0.35 * smoothstep(way[6] - 0.10, way[6], on))
			var wobble := 0.10 * sin(on * 7.0 + way[5]) * exp(-on * 0.6)
			return Transform3D(Basis.from_scale(Vector3(1.0 + wobble, 1.0 - wobble, 1.0 + wobble) * way[2] * swell), at))
		for k in 6:
			get_tree().create_timer(0.2 + 0.28 * k + randf() * 0.2).timeout.connect(func() -> void: Sfx.play("blub", -17.0, randf_range(1.3, 1.9)))

	func _process(delta: float) -> void:
		var was := _going
		_going += (-STIFF * _angle - 0.95 * _going) * delta
		_angle += _going * delta
		if signf(was) != signf(_going) and absf(_angle) > 0.16:
			_clang(clampf(absf(_angle) * 1.3, 0.25, 0.8))
		_late = lerpf(_late, _angle, 1.0 - exp(-delta * 7.0))
		_bell.rotation = Vector3(_angle, 0.0, _angle * 0.18)
		if not (busy and _since > REACH and _since < PULL):
			_cord.rotation = Vector3(_late * 0.8, 0.0, _late * 0.25)
			_cord.position.y = move_toward(_cord.position.y, _bell.position.y, delta * 0.5)
		if not busy and absf(_angle) + absf(_going) < 0.02:
			set_process(false)


# ------------------------------------------------------------ the throne

## She sits down, a trumpet sounds, the red carpet rolls out before her and gold leaf rains from the sky.
class Throne extends Node3D:
	const LONG := 2.5
	var world: Node3D
	var _rest: Node3D
	var _cloth: MeshInstance3D
	var _roll: MeshInstance3D
	var _out := 0.0
	var _wish := 0.0

	func _ready() -> void:
		Clay.still(self, "wonder_throne")
		_rest = Props.rest(self, "sit", [[Clay.mark("wonder_throne", "seat"), 0.0]])
		_rest.word = "Istu valtaistuimelle"
		_rest.sat.connect(func(_seat: int) -> void:
			_wish = 1.0
			set_process(true)
			_hail())
		_rest.rose.connect(func(_seat: int) -> void:
			_wish = 0.0
			set_process(true))
		Help.solid(self, [[0.10, 1.4, -0.33, 0.33], [0.10, 1.4, 0.33, 0.33], [0.10, 1.4, 0.0, 0.40]])
		set_process(false)

	func _hail() -> void:
		Noises.play("fanfare", -7.0, 1.12)
		var ways := []
		for k in 54:
			ways.append([randf_range(-1.7, 1.7), randf_range(-2.6, 0.9), randf_range(3.0, 4.6), randf_range(0.0, 1.8), randf_range(0.55, 0.95), randf() * TAU, randf_range(2.0, 4.5)])
		Swarm.let_out(self, _leaf(), Mat.glow(Color("ffd658")), ways.size(), 9.0, func(k: int, t: float) -> Transform3D:
			var way: Array = ways[k]
			var on: float = maxf(0.0, t - way[3])
			var y: float = maxf(0.03, way[2] - way[4] * on)
			var lies := y <= 0.031
			var gone := smoothstep(8.8, 7.6, t)
			var turn := Basis(Vector3(cos(way[5]), 0.0, sin(way[5])), 0.05 if lies else on * way[6]) * Basis(Vector3.UP, way[5])
			return Transform3D(turn.scaled(Vector3.ONE * gone * smoothstep(0.0, 0.2, on) + Vector3.ONE * 0.0001), Vector3(way[0] + (0.16 * sin(on * 2.4 + way[5]) if not lies else 0.0), y, way[1])))

	static func _leaf() -> Mesh:
		var holder := Node3D.new()
		var mesh: Mesh = Build.plate(holder, Build.star(4, 0.050, 0.024), 0.006, Mat.glow(Color.WHITE), Vector3.ZERO, Vector3.ZERO, 0.002).mesh
		holder.free()
		return mesh

	func _process(delta: float) -> void:
		if _cloth == null:
			_cloth = Build.box(self, Vector3(0.66, 0.012, 1.0), Mat.pair([Color("da2c38"), Color("a31f33")]))
			for side: float in [-1.0, 1.0]:
				Build.box(_cloth, Vector3(0.045, 0.016, 1.0), Mat.pair([Color("f2c94c"), Color("bd8a2a")]), Vector3(side * 0.285, 0.0, 0.0))
			_roll = Build.cylinder(self, 0.10, 0.10, 0.68, Mat.pair([Color("c22437"), Color("8d1a2e")]), Vector3.ZERO, Vector3(0.0, 0.0, 90.0), 14)
		_out = move_toward(_out, _wish, delta / (0.85 if _wish > 0.0 else 0.6))
		var k := 1.0 - pow(1.0 - _out, 2.0)
		var long := maxf(LONG * k, 0.01)
		# (The ground falls away a little under so long a thing.)
		var from := Vector3(0.0, 0.032, -0.76)
		var to := from + Vector3(0.0, -(0.76 + long) * (0.76 + long) / 122.0 + 0.004, -long)
		var way := (to - from).normalized()
		var lies := Basis.looking_at(way, Vector3.UP)
		_cloth.visible = _out > 0.01
		_cloth.transform = Transform3D(lies * Basis.from_scale(Vector3(1.0, 1.0, long)), (from + to) * 0.5)
		var thick := lerpf(1.0, 0.18, k)
		_roll.visible = _out > 0.01 and _out < 0.995
		_roll.transform = Transform3D(Basis.from_scale(Vector3(1.0, thick, thick)) * Basis(Vector3.RIGHT, -long * 8.0) * Basis(Vector3.BACK, PI * 0.5), to + Vector3(0.0, 0.10 * thick, 0.0))
		if _out == _wish:
			set_process(false)


# ------------------------------------------------------------ the fairy lantern

## It flares up: little lights whirl out of it and dance in a ring round her, and where they fly flowers open.
class Lantern extends Node3D:
	var world: Node3D
	var _hang: Node3D
	var _flame: MeshInstance3D
	var _time := 0.0
	var _bright := 0.0
	var _swing := 0.0
	var _flowers: Array = []
	var dancing := 0.0

	func _ready() -> void:
		add_to_group("interactable")
		Clay.still(self, "wonder_lantern_post")
		_hang = Node3D.new()
		_hang.position = Clay.mark("wonder_lantern_post", "hang")
		add_child(_hang)
		Clay.still(_hang, "wonder_lantern")
		Help.glass(_hang, [Vector2(0.095, -0.495), Vector2(0.135, -0.37), Vector2(0.125, -0.27), Vector2(0.085, -0.20)], 0.16)
		_flame = Build.lathe(_hang, [Vector3(0.0, 0.17, 0.0), Vector3(0.025, 0.115, 0.0), Vector3(0.050, 0.055, 0.0), Vector3(0.040, 0.015, 0.0), Vector3(0.0, 0.0, 0.0)], Mat.glow(Color("ffd86b")), Vector3(0.0, -0.44, 0.0))
		_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Help.solid(self, [[0.15, 1.8, 0.0, 0.13]])

	func reach_distance(from: Vector3) -> float:
		var at := to_local(from)
		return Vector2(at.x, at.z + 0.25).length() if absf(at.y) < 1.2 and dancing <= 0.0 else INF

	func prompt() -> String:
		return "[E]  Herätä keijulyhty"

	func interact(who: Node) -> void:
		dancing = 10.0
		_bright = 1.0
		_swing = 0.5
		Sfx.play("chime", -8.0, 1.0)
		who.girl.react("laugh")
		var centre := Vector3(0.0, 0.0, -1.15)
		var ways := []
		for k in 30:
			ways.append([randf() * TAU, randf_range(0.7, 1.7), randf_range(0.25, 1.75), randf_range(0.0, 1.2), randf_range(0.9, 1.7) * (1.0 if k % 5 else -1.0), randf_range(0.020, 0.040), randf() * TAU])
		var from := _hang.position + Vector3(0.0, -0.36, 0.0)
		Swarm.let_out(self, Build.sphere_mesh(1.0, 8), Mat.glow(Color("fff0a0")), ways.size(), 10.0, func(k: int, t: float) -> Transform3D:
			var way: Array = ways[k]
			var on: float = maxf(0.0, t - way[3])
			var there := smoothstep(0.0, 1.5, on) * (1.0 - smoothstep(8.0 - way[3], 9.6 - way[3], on))
			var a: float = way[0] + way[4] * on
			var at := centre + Vector3(cos(a) * way[1], way[2] + 0.22 * sin(on * 1.7 + way[6]), sin(a) * way[1])
			var size: float = way[5] * (0.55 + 0.45 * sin(on * 5.0 + way[6])) * smoothstep(0.0, 0.3, on)
			return Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.0001)), from.lerp(at, there)))
		_bloom(centre)

	func _bloom(centre: Vector3) -> void:
		for one: Node3D in _flowers:
			one.queue_free()
		_flowers.clear()
		var kinds := ["daisy", "harebell", "poppy", "cornflower", "anemone"]
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		for k in 15:
			var a := TAU * k / 15.0 + rng.randf_range(-0.15, 0.15)
			var far := rng.randf_range(0.95, 1.45)
			var at := centre + Vector3(cos(a) * far, 0.0, sin(a) * far)
			if at.z > -0.1 and absf(at.x) < 0.45:
				continue
			var one: Node3D = Nature.model(kinds[k % kinds.size()], {}, rng)
			var there: Vector3 = (to_global(at) - world.global_position).normalized()
			add_child(one)
			one.global_transform = Transform3D(world.planet.upright_basis(there, world.planet.offset_dir(there, global_basis.x.normalized(), global_basis.z.normalized(), Vector2(cos(a * 3.0), sin(a * 3.0)))), world.global_position + world.planet.ground_point(there))
			_flowers.append(one)
			one.scale = Vector3.ONE * 0.001
			var size := rng.randf_range(1.15, 1.6)
			var tween := one.create_tween()
			tween.tween_interval(1.0 + 0.10 * k)
			tween.tween_callback(func() -> void: Sfx.play("pop", -19.0, 1.0 + 0.05 * k))
			tween.tween_property(one, "scale", Vector3.ONE * size, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween.tween_interval(11.0)
			tween.tween_property(one, "scale", Vector3.ONE * 0.001, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

	func _process(delta: float) -> void:
		_time += delta
		dancing = maxf(0.0, dancing - delta)
		_bright = lerpf(_bright, 0.45 if dancing > 0.8 else 0.0, 1.0 - exp(-delta * 1.6))
		_swing *= exp(-delta * 0.5)
		_flame.scale = Vector3(1.0, 1.0 + 0.10 * sin(_time * 9.0), 1.0) * (1.0 + 0.75 * _bright + 0.05 * sin(_time * 13.0))
		_hang.rotation = Vector3(0.05 * sin(_time * 1.1) + _swing * 0.35 * sin(_time * 3.4), 0.25 * sin(_time * 0.4), 0.04 * sin(_time * 0.83 + 1.0))


# ------------------------------------------------------------ the jar with the falling star

## The lid goes up, the star shoots into the sky, bursts into fireworks, and comes sailing home: it likes it in there.
class Jar extends Node3D:
	const UP := 0.36
	const HIGH := 7.0
	const BACK := 3.1
	const HOME := 5.6
	var world: Node3D
	var _lid: Node3D
	var _star: Node3D
	var _rest_at := Vector3.ZERO
	var _top := Vector3.ZERO
	var _time := 0.0
	var _since := -1.0
	var _trail := 0.0
	var _did := {}
	var _shows := false

	func _ready() -> void:
		add_to_group("interactable")
		Clay.still(self, "wonder_jar_foot")
		var on: Vector3 = Clay.mark("wonder_jar_foot", "stand")
		var jar := Node3D.new()
		jar.position = on
		add_child(jar)
		Help.glass(jar, [Vector2(0.0, 0.010), Vector2(0.27, 0.012), Vector2(0.315, 0.07), Vector2(0.325, 0.42), Vector2(0.30, 0.56), Vector2(0.215, 0.66), Vector2(0.212, 0.72)], 0.13)
		_lid = Clay.still(self, "wonder_jar_lid", {}, on + Vector3(0.0, 0.72, 0.0))
		_top = _lid.position
		_star = Node3D.new()
		add_child(_star)
		Build.plate(_star, Build.star(5, 0.165, 0.080), 0.060, Mat.glow(Color("ffe27a")), Vector3.ZERO, Vector3.ZERO, 0.018)
		for side: float in [-1.0, 1.0]:
			Build.sphere(_star, 0.013, Mat.glow(Color("5a3a2c")), Vector3(side * 0.036, 0.018, -0.034), Vector3(1.0, 1.5, 0.6), 7)
		Build.rope(_star, [Vector3(-0.022, -0.016, -0.036), Vector3(0.0, -0.030, -0.038), Vector3(0.022, -0.016, -0.036)], [0.004, 0.0055, 0.004], Mat.glow(Color("5a3a2c")), 5, 3)
		Build.no_shadows(_star)
		_rest_at = on + Vector3(0.0, 0.34, 0.0)
		_star.position = _rest_at
		# Dust of stars at the bottom.
		for k in 9:
			var bit := Build.sphere(self, 0.016 + 0.010 * (k % 3), Mat.glow(Color("fff3c4") if k % 2 else Color("ffd86b")), on + Vector3(cos(k * 2.4) * 0.05 * (k % 5 + 1), 0.035, sin(k * 2.4) * 0.05 * (k % 5 + 1)), Vector3.ONE, 6)
			bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Help.solid(self, [[0.52, 0.9, 0.0, 0.0]])

	func reach_distance(from: Vector3) -> float:
		var at := to_local(from)
		return maxf(0.0, Vector2(at.x, at.z).length() - 0.35) if absf(at.y) < 1.2 and _since < 0.0 else INF

	func prompt() -> String:
		return "[E]  Päästä tähti lentämään"

	func interact(_who: Node) -> void:
		_since = 0.0
		_did = {}
		Noises.play("lock", -8.0, 0.8)
		var who: Node3D = world.player
		_shows = true
		who.rig.show_from(_view, 1.0)

	## From low beside her up to the sky.
	func _view() -> Transform3D:
		var k := smoothstep(0.5, 1.5, _since) * (1.0 - smoothstep(BACK + 0.6, HOME - 0.3, _since))
		var eye := to_global(Vector3(1.2, 1.0, -3.6))
		var on := to_global(Vector3(0.0, lerpf(0.80, 4.6, k), 0.0))
		return Transform3D(Basis(), eye).looking_at(on, global_basis.y)

	func _once(at: float, what: String) -> bool:
		if _since < at or _did.has(what):
			return false
		_did[what] = true
		return true

	func _process(delta: float) -> void:
		_time += delta
		var floats := _rest_at + Vector3(0.05 * sin(_time * 0.9), 0.055 * sin(_time * 1.7), 0.05 * cos(_time * 0.7))
		if _since < 0.0:
			_star.position = floats
			_star.rotation = Vector3(0.10 * sin(_time * 1.3), 0.55 * sin(_time * 0.6), 0.22 * sin(_time * 1.1))
			return
		_since += delta
		var up := global_basis.y.normalized()
		# The lid.
		var lifted := smoothstep(0.10, 0.45, _since) * (1.0 - smoothstep(HOME, HOME + 0.35, _since))
		_lid.position = _top + Vector3(0.30 * lifted, UP * lifted, 0.0)
		_lid.rotation.z = -0.75 * lifted
		# The star squeezes down, shoots up, and is a firework.
		if _since < 0.75:
			var k := smoothstep(0.35, 0.75, _since)
			_star.position = floats.lerp(_rest_at + Vector3(0.0, -0.16, 0.0), k)
			_star.scale = Vector3(1.0 + 0.2 * k, 1.0 - 0.3 * k, 1.0)
		elif _since < 1.7:
			if _once(0.75, "go"):
				Sfx.play("whoosh", -7.0, 1.4)
				Sfx.play("sparkle", -9.0, 1.2)
			var k := (_since - 0.75) / 0.95
			var high := 1.0 - pow(1.0 - k, 2.2)
			_star.position = _rest_at + Vector3(0.9 * sin(k * 7.0) * k * (1.0 - k) * 1.6, HIGH * high, 0.4 * k)
			_star.scale = Vector3(0.85, 1.25, 1.0)
			_star.rotation = Vector3(0.0, 0.0, k * 9.0)
		elif _since < BACK:
			if _once(1.7, "burst"):
				_star.visible = false
				_firework(Vector3(0.0, HIGH, 0.4), 2.6, 0)
			if _once(2.05, "left"):
				_firework(Vector3(-2.9, HIGH - 1.8, 1.4), 1.5, 2)
			if _once(2.30, "right"):
				_firework(Vector3(2.7, HIGH - 1.3, 1.6), 1.7, 3)
		elif _since < HOME:
			# Home again like a falling leaf, wide awake.
			_star.visible = true
			_star.scale = Vector3.ONE
			var k := (_since - BACK) / (HOME - BACK)
			var in_jar := smoothstep(0.86, 1.0, k)
			var y := lerpf(HIGH - 1.0, _rest_at.y + 0.75, smoothstep(0.0, 0.9, k))
			_star.position = Vector3(1.3 * sin(k * 11.0) * (1.0 - k), y, 0.4 * (1.0 - k)).lerp(_rest_at, in_jar)
			_star.rotation = Vector3(0.0, 0.0, -0.7 * cos(k * 11.0) * (1.0 - k))
		else:
			_star.scale = Vector3.ONE * (1.0 + 0.25 * sin(clampf((_since - HOME) / 0.4, 0.0, 1.0) * PI))
			_star.position = _rest_at.lerp(floats, clampf(_since - HOME, 0.0, 1.0))
			if _once(HOME + 0.05, "home"):
				Sfx.play("chime", -12.0, 1.3)
				if _shows:
					_shows = false
					world.player.rig.stop_showing(1.0)
			if _once(HOME + 0.33, "shut"):
				Noises.play("tok", -8.0, 1.5)
			if _since > HOME + 1.0:
				_since = -1.0
				_star.scale = Vector3.ONE
			return
		# Sparks behind it on its way.
		_trail -= delta
		if _star.visible and _since > 0.75 and _since < HOME - 0.3 and _trail <= 0.0:
			_trail = 0.06
			Puffs._fly(world.player, _star.global_position, _star.global_position - up * 0.35 + global_basis.x * randf_range(-0.2, 0.2), 0.055, Mat.glow(Color("fff0b0")), 0.6)

	func _firework(at: Vector3, size: float, color: int) -> void:
		var one := Feast.Firework.new()
		one.color = color
		one.top = to_global(at)
		one.up = global_basis.y.normalized()
		one.size = size
		one._age = 0.40
		add_child(one)

	func _exit_tree() -> void:
		if _shows and is_instance_valid(world.player):
			world.player.rig.stop_showing(0.2)


## For the studio: all five, or one of them.
static func sample(which := "") -> Dictionary:
	var all := {}
	for family: String in ANGLES:
		if which != "" and which != family:
			continue
		var node := Node3D.new()
		match family:
			"toys":
				Clay.still(node, "wonder_kopo")
			"sea":
				Clay.still(node, "wonder_bell_frame")
				for part: String in ["wonder_bell", "wonder_clapper"]:
					Clay.still(node, part, {}, Clay.mark("wonder_bell_frame", "hang"))
			_:
				node.add_child({"king": Throne, "forest": Lantern, "space": Jar}[family].new())
		all[family] = node
	return all
