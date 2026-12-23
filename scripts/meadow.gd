extends Node3D
## The flowering meadow south of the station (home_planet.gd MEADOW_AT, MEADOW_WALKS).
##
## In metres from its middle (east, south): the old oak on its rise at (-1, -5.4), with a swing, an arm to sit on and somebody
## in its hollow; Mummo Ruusu knits in its shade (picnic.gd); a trodden path goes round through the flowers; a haystack to
## bounce on (-8.6, 2.6), a kite (-5.4, 9.6), a hat on a post (9.6, -3.4). The strip round (6.5, 2.5) is left free for a game
## of mölkky. Flowers can be picked: scripts/meadow/picking.gd.
##
## home_planet.gd makes this part, sets `world` and adds it to the world.

const Pal := preload("res://scripts/pal.gd")
const Props := preload("res://scripts/props.gd")
const Nature := preload("res://scripts/nature.gd")
const Planting := preload("res://scripts/planting.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Puffs := preload("res://scripts/puffs.gd")
const TreeSwing := preload("res://scripts/tree_swing.gd")
const Springy := preload("res://scripts/springy.gd")
const Spot := preload("res://scripts/park/spot.gd")
const Picking := preload("res://scripts/meadow/picking.gd")
const Guest := preload("res://scripts/picnic/guest.gd")
const Items := preload("res://scripts/items.gd")

const OAK := Vector2(-1.0, -5.4)
const OAK_SIZE := 1.28
const HAY := Vector2(-8.6, 2.6)
const POST := Vector2(9.6, -3.4)
const GAME := Rect2(2.0, 0.2, 9.0, 4.8)     # nothing grows high there
## What stands in which sweep of colour: [where, how wide, what, how thickly].
const SWEEPS := [
	[Vector2(-9.6, -3.4), 3.0, {"poppy": 7, "hay": 3, "cornflower": 2}, 3.6], [Vector2(-10.4, 6.6), 2.7, {"cornflower": 8, "hay": 2, "daisy": 2}, 3.6],
	[Vector2(-1.4, 10.2), 3.0, {"lupin": 7, "grass_tall": 2}, 3.0], [Vector2(-2.7, 3.6), 2.2, {"buttercup": 6, "clover": 4, "daisy": 3}, 4.4],
	[Vector2(4.6, 8.2), 3.0, {"daisy": 8, "poppy": 1, "clover": 2}, 4.2], [Vector2(9.8, 8.0), 2.4, {"harebell": 7, "daisy": 2, "hay": 2}, 3.6],
	[Vector2(9.0, -8.0), 2.6, {"fireweed": 5, "hay": 3}, 2.8], [Vector2(5.6, -2.8), 2.0, {"clover": 5, "buttercup": 3, "daisy": 3}, 3.8],
	[Vector2(-6.2, -9.0), 2.2, {"lupin": 4, "daisy": 4}, 3.2],
]

var world
var picking: Picking

var _rng := RandomNumberGenerator.new()
var _plants: Planting
var _peeker: Node3D
var _peeks := -1.0
var _hollow := Transform3D.IDENTITY
var _hat: Node3D


func _ready() -> void:
	_rng.seed = 638
	_plants = Planting.new()
	world.add_part(_plants, "MeadowPlants")
	_build_oak()
	_build_things()
	_build_flowers()
	_plants.finish()
	for known: Array in [["oak", OAK], ["haystack", HAY]]:
		preload("res://scripts/town_park.gd").landmark(world, known[0], at(known[1]))
	world.herds.append(["rabbit", 3, [0, 2, 1], at(Vector2(-3.6, 6.0)), 3.0])
	world.herds.append(["butterfly", 9, [0, 1, 2, 3], at(Vector2.ZERO), 9.0])
	world.herds.append(["bird", 3, [1, 0, 2], at(Vector2(6.0, 6.8)), 2.0])


func at(place: Vector2) -> Vector3:
	return world.around(world.MEADOW_AT, place)


# ------------------------------------------------------------ the oak

func _build_oak() -> void:
	var dir := at(OAK)
	Nature.put(_plants, "oak", dir, _rng, {"size": OAK_SIZE, "turn": 0.0})
	world.note_thing(dir, 2.2)
	var oak := Transform3D(world.planet.upright_basis(dir, world.planet.plaza_dir) * Basis.from_scale(Vector3.ONE * OAK_SIZE), world.planet.ground_point(dir))
	# One can sit on its low arm, and a swing hangs from the bough on the other side.
	var arm := Node3D.new()
	arm.name = "MeadowArm"
	arm.transform = Transform3D(oak.basis.orthonormalized(), oak * Nature.mark("oak", "seat"))
	Props.rest(arm, "sit", [[Vector3.ZERO, 180.0]])
	world.add_child(arm)
	var under: Vector3 = (oak * Vector3(2.6, 0.0, 0.85)).normalized()
	var out := oak.basis.orthonormalized() * Vector3(0.976, 0.0, 0.217)
	out = (out - under * out.dot(under)).normalized()
	var swing := TreeSwing.new()
	swing.transform = Transform3D(Basis(out, under, out.cross(under)), world.planet.ground_point(under))
	for tie: Vector3 in [Vector3(2.34, 3.23, 0.79), Vector3(2.86, 3.72, 0.91)]:
		swing.ties[0 if tie.x < 2.6 else 1] = swing.transform.affine_inverse() * (oak * tie)
	world.add_part(swing, "MeadowSwing")
	world.mown.append([under, 1.9])
	world.note_thing(under, 1.4)
	var things := Props.start(world)
	things.put("ladder", at(OAK + Vector2(-1.55, 0.55)), at(OAK + Vector2(-1.75, -1.5)), {"tilt": Vector3(-17.0, 0.0, 0.0), "size": 0.8, "solid": false})
	things.put("birdhouse:post", at(OAK + Vector2(5.6, 2.9)), at(Vector2.ZERO))
	things.put("bench:log", at(OAK + Vector2(-1.2, 3.6)), at(Vector2(-1.0, 8.0)))
	things.finish()
	# A nest on the low arm, and somebody lives in the hollow.
	var nest := Props.make("nest")
	nest.transform = Transform3D(oak.basis.orthonormalized(), oak * Vector3(-3.06, 1.30, -0.24))
	world.add_child(nest)
	_hollow = Transform3D(oak.basis.orthonormalized(), oak * Vector3(0.03, 0.93, -0.50))
	var look := Spot.new()
	look.reach = 0.75
	look.words = func() -> String: return "" if _peeks >= 0.0 or world.player.riding else "Kurkista koloon"
	look.does = _peek
	world.add_child(look)
	look.global_position = oak * Vector3(0.05, 0.4, -1.1)


## Somebody looks out of the hollow, is as surprised as she is, and goes in again. The first time each day there is a
## coin in it as well.
func _peek() -> void:
	_peeks = 0.0
	world.player.face_toward(_hollow.origin.normalized())
	_peeker = Guest.new("squirrel" if Guest.Guests.is_here("squirrel") else "sparrow")
	world.add_child(_peeker)
	_peeker.set_process(false)
	_peeker.global_transform = _hollow.scaled_local(Vector3.ONE * 0.01)
	_peeker.body.watching = true
	Sfx.play("creak", -16.0, 1.7)
	var today := Time.get_date_string_from_system()
	if Game.extra.get("hollow", "") != today:
		Game.extra["hollow"] = today
		get_tree().create_timer(1.0).timeout.connect(func() -> void:
			Game.coins += 3
			Sfx.play("coin", -8.0)
			Puffs.stars(self, _hollow.origin, _hollow.origin.normalized()))


func _process(delta: float) -> void:
	if _peeks < 0.0:
		return
	_peeks += delta
	if not is_instance_valid(_peeker):
		_peeks = -1.0
		return
	if _peeks - delta < 0.45 and _peeks >= 0.45:
		Sfx.play("chirp", -8.0, 1.15)
	var out := smoothstep(0.3, 0.55, _peeks) + 0.12 * sin(clampf((_peeks - 0.4) / 0.3, 0.0, 1.0) * PI)
	out *= 1.0 - smoothstep(2.9, 3.2, _peeks)
	_peeker.global_transform = _hollow.translated_local(Vector3(0.0, 0.05 * out, lerpf(0.30, -0.16, out))).scaled_local(Vector3.ONE * maxf(0.75 * minf(out * 1.5, 1.0), 0.01))
	_peeker.body.watch_point = world.player.global_position + world.player.global_position.normalized() * 0.7
	if _peeks > 3.3:
		_peeker.queue_free()
		_peeks = -1.0


# ------------------------------------------------------------ hay, a kite, a hat

func _build_things() -> void:
	var things := Props.start(world)
	# The haystack: she bounces on it, and hay flies.
	var stack := Springy.new()
	stack.world = world
	stack.size = Vector3(1.75, 1.45, 1.75)
	stack.bounce = 0.9
	stack.bits = [Pal.HAY]
	stack.moving.add_child(Props.make("haystack", {}, {"rests": false, "solid": false}))
	world.stand(stack, at(HAY), at(HAY + Vector2(4.0, -0.5)))
	world.note_thing(at(HAY), 1.7)
	world.horizon.watch(stack, at(HAY), 1.5, 2.0)
	things.put("hay_pole", at(HAY + Vector2(-2.3, 1.5)), at(Vector2.ZERO))
	things.put("hay_pole", at(HAY + Vector2(-2.6, -1.0)), at(Vector2.ZERO), {"turn": 40})
	things.put("hay_fork", at(HAY + Vector2(1.5, 0.9)), at(HAY), {"solid": false})
	# The kite, and the one it belongs to.
	var flight := preload("res://scripts/meadow/kite_flight.gd").new()
	flight.name = "KiteFlight"
	flight.world = world
	flight.pegged = things.put("kite", at(Vector2(-5.4, 9.8)), at(Vector2(-3.0, 14.0)))
	world.add_child(flight)
	flight.global_position = world.planet.ground_point(at(Vector2(-5.4, 9.8))) + at(Vector2(-5.4, 9.8)) * 0.3
	BusyCat.place(world, at(Vector2(-4.5, 9.2)), at(Vector2(-5.6, 12.5)), {"name": "Leija", "coat": {"build": "kitten", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.GINGER, Pal.GINGER, Pal.DARK], "tail_tip": Pal.GINGER, "gear": "scarf_red"},
			"work": "lounge", "also": ["wave", "sit"], "lines": ["Minun leijani näkee kylän ja kuun yhtä aikaa.", "Kun tuulee, se laulaa.", "Makaa tässä ja katso pilviä."]})
	# Somebody's hat on an old post.
	things.put("hat_post", at(POST), at(Vector2.ZERO))
	things.finish()
	if not Game.has("hat_straw"):
		_hat = Props.make("straw_hat")
		_hat.transform = Transform3D(world.planet.upright_basis(at(POST), at(Vector2.ZERO)) * Basis(Vector3(0.6, 0.0, 0.8), 0.18), world.planet.ground_point(at(POST)) + at(POST) * 0.91)
		world.add_child(_hat)
		var take := Spot.new()
		take.words = func() -> String: return "Ota hattu" if is_instance_valid(_hat) and _hat.visible else ""
		take.does = func() -> void:
			_hat.visible = false
			Game.add("hat_straw")
			Game.toast.emit("Olkihattu sinulle!")
			Sfx.play("sparkle", -8.0)
			Puffs.stars(self, _hat.global_position, _hat.global_position.normalized())
		world.add_child(take)
		take.global_position = _hat.global_position - at(POST) * 0.45
	# Flowers can be given to any cat with △. Mummo Ruusu has a word of her own.
	var bouquet := preload("res://scripts/meadow/bouquet.gd").new()
	bouquet.name = "Bouquet"
	bouquet.world = world
	bouquet.ruusu = _give_flowers
	world.add_child(bouquet)
	# Flowers for Mummo Ruusu, when one has some.
	var give := Spot.new()
	give.reach = 2.0
	give.words = func() -> String: return "Anna kukat" if Game.count("bouquet") > 0 and Game.has("picnic_basket") and not world.player.riding else ""
	give.does = _give_flowers
	world.add_child(give)
	var picnic: Script = load("res://scripts/picnic.gd")
	give.global_position = world.planet.ground_point(at(picnic.RUUSU + Vector2(0.2, -0.5))) + at(picnic.RUUSU) * 0.3


## She thanks, puts them into a vase beside her, and the first time she has something in return.
func _give_flowers() -> void:
	var picnic := get_tree().get_first_node_in_group("picnic")
	Game.add("bouquet", -1)
	picnic.ruusu.say("Voi miten kauniita! Kiitos, kultaseni.")
	picnic.ruusu.greet()
	Sfx.play("meow", -8.0, 0.9)
	Puffs.stars(self, picnic.ruusu.global_position + picnic.ruusu.global_position.normalized() * 0.7, picnic.ruusu.global_position.normalized())
	if world.get_node_or_null("RuusuVase") == null:
		var vase := Props.make("flower_bucket", {}, {"solid": false})
		vase.name = "RuusuVase"
		vase.scale = Vector3.ONE * 0.8
		var here := at(picnic.RUUSU + Vector2(0.75, 0.35))
		world.add_child(vase)
		vase.global_transform = Transform3D(world.planet.upright_basis(here, at(Vector2.ZERO)) * Basis.from_scale(Vector3.ONE * 0.8), world.planet.ground_point(here))
	var given := int(Game.extra.get("flowers_given", 0))
	Game.extra["flowers_given"] = given + 1
	var gift: String = picnic.garment() if given == 0 else ""
	await get_tree().create_timer(1.3).timeout
	if gift != "":
		Game.add(gift)
		Game.toast.emit("%s sinulle!" % Items.ITEMS[gift]["name"])
		Sfx.play("sparkle", -6.0)
	else:
		Game.coins += 5
		Sfx.play("coin", -6.0)


# ------------------------------------------------------------ flowers

func _build_flowers() -> void:
	for sweep: Array in SWEEPS:
		Nature.drift(world, _plants, at(sweep[0]), sweep[1], sweep[2], _rng, sweep[3])
	# Round the meadow the grass stands high.
	for k in 15:
		var place := Vector2.from_angle(TAU * k / 15.0 + 0.2) * _rng.randf_range(11.4, 12.8)
		if not GAME.grow(1.5).has_point(place):
			Nature.drift(world, _plants, at(place), 1.7, {"hay": 4, "grass_tall": 3, "daisy": 1, "cornflower": 1}, _rng, 2.4)
	for bush: Vector2 in [Vector2(12.0, -9.6), Vector2(-12.6, 0.6), Vector2(11.6, 10.4)]:
		if Nature.is_open(world, at(bush), 1.0):
			Nature.put(_plants, "rose_bush", at(bush), _rng)
	# Those that can be picked, all along the path.
	picking = Picking.new()
	picking.world = world
	for one: Array in [["poppy", Vector2(-7.0, -3.0)], ["poppy", Vector2(-7.6, -1.2)], ["cornflower", Vector2(-8.0, 6.4)], ["cornflower", Vector2(-7.4, 7.6)], ["lupin", Vector2(-1.8, 8.0)], ["lupin", Vector2(0.2, 7.7)],
			["buttercup", Vector2(-1.6, 3.2)], ["daisy", Vector2(-3.0, 1.7)], ["daisy", Vector2(2.6, 6.8)], ["daisy", Vector2(4.4, 5.9)], ["harebell", Vector2(8.6, 6.4)], ["fireweed", Vector2(7.4, -6.4)],
			["clover", Vector2(4.2, -2.2)], ["poppy", Vector2(5.8, 6.8)], ["lupin", Vector2(-4.9, -7.7)], ["harebell", Vector2(-6.4, 4.4)]]:
		picking.places.append([one[0], at(one[1])])
	world.add_part(picking, "Picking")
