extends "res://scripts/world.gd"
## The mushroom planet (Sieniplaneetta), where the rocket can fly. Huge glowing
## mushrooms grow all over it, some as tall as houses. The low ones are bouncy,
## so she can hop from cap to cap. There are small glowing mushrooms, round
## bushes, dark stones and ponds to fish in. It is never full day here: the
## sunny side has an everlasting pink and gold evening, and the far side is
## deep blue, where the mushrooms shine brightest.
##
## It is made with the same tools as the home planet (world.gd); only what is
## different is written here.

const SHROOM_SHADER := preload("res://shaders/shroom.gdshader")
const HALO_SHADER := preload("res://shaders/halo.gdshader")
const MushroomQuest := preload("res://scripts/mushroom_quest.gd")
const ShopHouse := preload("res://scripts/shop_house.gd")
const PiiloQuest := preload("res://scripts/piilo_quest.gd")

## This planet's five colours, from the designer.
const PINK := Color("ef476f")   # Bubblegum Pink
const GOLD := Color("ffd166")   # Royal Gold
const EMERALD := Color("06d6a0")
const OCEAN := Color("118ab2")  # Ocean Blue
const TEAL := Color("073b4c")   # Dark Teal

## How much of everything there is.
const HUGE := 46
const MIDDLE := 70
const BOUNCY := 80
const BUSHES := 60
const STONES := 50
const SMALL := 420
const TUFTS := 2600

## Where the rocket is put if nobody knows where it landed.
const LANDING_AT := Vector2(0.0, 0.0)
## The stall that sells the jetpack.
const STALL_AT := Vector2(8.5, -7.5)
## Piilo, the second-hand shop: across from the landing place, where no big mushroom ever grew.
const PIILO_AT := Vector2(-1.0, -17.0)
const PIILO_ROOM := 9.2

## Where the top of each huge mushroom is, from the middle of the planet.
var tops: Array[Vector3] = []

var _caps := {}  # colour name -> its glowing material


func _init() -> void:
	title = "Sieniplaneetta"
	house_at = Vector2(-13.0, -8.0)
	sky = {
		# It never gets brighter than an evening, so "day" is hardly ever seen.
		"day_horizon": GOLD, "day_zenith": PINK,
		"dusk_horizon": GOLD.lerp(Color.WHITE, 0.15), "dusk_zenith": PINK.lerp(Color.WHITE, 0.12),
		"night_horizon": OCEAN, "night_zenith": TEAL,
		"cloud_day": GOLD.lerp(Color.WHITE, 0.4), "cloud_day_under": GOLD,
		"cloud_dusk": PINK.lerp(GOLD, 0.35).lerp(Color.WHITE, 0.45), "cloud_night": OCEAN.lerp(TEAL, 0.45),
		"sun_color": Color("fff3cf"), "star_color": GOLD.lerp(Color.WHITE, 0.4),
		"space_edge": PINK.lerp(TEAL, 0.25),
	}
	dusk_tint = Vector3(1.0, 1.0, 1.0)
	night_tint = Vector3(0.5, 0.68, 0.82)
	most_day = 0.5
	mote_color = GOLD


func _ready() -> void:
	_build_mushroom_planet()
	await rest()
	_build_house()
	await rest()
	var stall := Shop.new()
	stall.kind = "shroom"
	stand(stall, village(STALL_AT), planet.plaza_dir)
	await rest()
	stall.keeper.look_target = player
	shops["shroom"] = stall
	var piilo := ShopHouse.make("piilo")
	piilo.settle(self, village(PIILO_AT), planet.plaza_dir)
	shops["piilo"] = piilo
	while not piilo.done:
		await rest()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	await _build_mushrooms(rng)
	await rest()
	await _build_plants(rng)
	await rest()
	for child in get_children():
		if child.has_meta("top"):
			tops.append((child as Node3D).transform * Vector3(0.0, child.get_meta("top"), 0.0))
	await _add_life()
	await rest()
	quest = add_part(MushroomQuest.new(), "MushroomQuest")
	await rest()
	var job := PiiloQuest.new()
	job.shop = piilo
	side_quest = add_part(job, "PiiloQuest")
	await rest()
	await preload("res://scripts/far/far_places.gd").build(self, preload("res://scripts/far/mushroom_places.gd").new())
	add_part(preload("res://scripts/far/far_digs.gd").new(), "Digs")  # (there are things in the ground here too)
	await rest()
	built = true


func _add_life() -> void:
	var life := Wildlife.new()
	life.add_herd("ladybug", 10, [0, 1, 2])
	life.add_herd("snail", 9, [0, 1, 2])
	life.add_herd("jelly", 10, [0, 1, 2])
	life.add_herd("butterfly", 14, [4, 0, 1])
	life.add_herd("hedgehog", 4, [0])
	life.add_herd("frog", 3, [1, 0], village(Vector2(13.0, 2.6)), 2.0)
	life.add_herd("frog", 3, [0, 2], village(Vector2(-25.5, 15.0)), 2.0)
	life.add_herd("capybara", 3, [0], village(Vector2(6.5, 13.0)), 2.5)
	life.add_herd("capybara", 2, [0], night(Vector2(0.5, 8.5)), 2.0)
	life.add_herd("duck", 3, [1, 0], village(Vector2(-34.0, 16.0)), 4.5)
	preload("res://scripts/critters/more_life.gd").add(life, self, "mushroom")  # (area elaimet2)
	wildlife = add_part(life, "Wildlife")
	await rest()
	var hidden := Secrets.new()
	hidden.number = 2
	for id in ["shroom_house", "snail_post", "crystal", "frog_king", "star_jar"]:
		hidden.hide_thing(id)
	secrets = add_part(hidden, "Secrets")
	await rest()


## Animals keep clear of the thick stems of the huge ones too.
func may_walk(dir: Vector3) -> bool:
	if planet.arc(dir, village(STALL_AT)) < 3.2:
		return false
	for top in tops:
		if planet.arc(dir, top.normalized()) < 2.1:
			return false
	return super(dir)


func rocket_home() -> Vector3:
	return village(LANDING_AT)


func hello() -> String:
	return "Tervetuloa takaisin Sieniplaneetalle!"


func _build_mushroom_planet() -> void:
	planet = Planet.new()
	planet.name = "Planet"
	planet.hill_seed = 42
	planet.hill_height = 3.4
	planet.flat_spots = [[planet.plaza_dir, 8.0], [village(house_at), House.SIZE + 1.0], [village(STALL_AT), 4.0], [village(PIILO_AT), PIILO_ROOM]]
	planet.pond_dir = village(Vector2(13.0, 9.0))
	planet.pond_radius = 5.0
	planet.extra_pools = [
		[village(Vector2(-34.0, 16.0)), 7.5, 1.9, "lake"],
		[village(Vector2(20.0, -44.0)), 4.5, 1.5, "pond"],
		[night(Vector2(8.0, 6.0)), 6.0, 1.7, "night"],
		[night(Vector2(-26.0, -14.0)), 4.5, 1.5, "night"],
	]
	add_child(planet)
	planet.set_paths([], [])
	var ground: ShaderMaterial = planet.ground_material
	ground.set_shader_parameter("grass_lit", EMERALD)
	ground.set_shader_parameter("grass_shade", EMERALD.lerp(OCEAN, 0.45))
	ground.set_shader_parameter("clover_lit", EMERALD.lerp(GOLD, 0.28))
	ground.set_shader_parameter("clover_shade", EMERALD.lerp(OCEAN, 0.3))
	ground.set_shader_parameter("sand_lit", GOLD)
	ground.set_shader_parameter("sand_shade", GOLD.lerp(PINK, 0.35))
	var water: ShaderMaterial = planet.water_material
	water.set_shader_parameter("water_lit", OCEAN)
	water.set_shader_parameter("water_shade", OCEAN.lerp(TEAL, 0.4))
	water.set_shader_parameter("patch_color", OCEAN.lerp(Color.WHITE, 0.22))
	water.set_shader_parameter("sparkle_color", GOLD.lerp(Color.WHITE, 0.4))


# ------------------------------------------------------------ mushrooms

func _build_mushrooms(rng: RandomNumberGenerator) -> void:
	# The huge ones first, far apart; then smaller ones in the gaps between them.
	# None may be taller than 12 metres: the rocket flies over them (rocket.gd, HOVER).
	await _sprinkle(HUGE, rng, func() -> Node3D:
		return _mushroom(rng, rng.randf_range(5.5, 7.0), rng.randf_range(2.8, 4.2), _any_color(rng), true, 0.0),
		9.0, 11.0, true)
	await rest()
	await _sprinkle(MIDDLE, rng, func() -> Node3D:
		return _mushroom(rng, rng.randf_range(2.2, 3.6), rng.randf_range(1.2, 1.9), _any_color(rng), false, 0.75),
		8.0, 5.5, true)
	await rest()
	await _sprinkle(BOUNCY, rng, func() -> Node3D:
		return _mushroom(rng, rng.randf_range(0.45, 0.6), rng.randf_range(0.9, 1.25), _any_color(rng), false, 0.95),
		7.0, 4.0, true)
	await rest()
	# Small glowing ones everywhere, each colour drawn in one batch.
	var stem := CylinderMesh.new()
	stem.top_radius = 0.035
	stem.bottom_radius = 0.05
	stem.height = 0.2
	stem.radial_segments = 5
	stem.rings = 1
	var cap := SphereMesh.new()
	cap.radius = 0.15
	cap.height = 0.17
	cap.radial_segments = 8
	cap.rings = 4
	for which in ["pink", "gold", "blue"]:
		var spots := _off_the_floor(_spots(SMALL, rng, 0.0, 0.0))
		_carpet(stem, Mat.cel(Color("fff0cc"), Color("d9c9a0")), spots, 0.1)
		await rest()
		_carpet(cap, _cap_material(which), spots, 0.22)
		await rest()


func _any_color(rng: RandomNumberGenerator) -> String:
	return ["pink", "pink", "gold", "blue"][rng.randi() % 4]


## The glowing material of a pink, gold or blue cap.
func _cap_material(which: String) -> ShaderMaterial:
	if _caps.has(which):
		return _caps[which]
	var color: Color = {"pink": PINK, "gold": GOLD, "blue": OCEAN.lerp(EMERALD, 0.3)}[which]
	var m := ShaderMaterial.new()
	m.shader = SHROOM_SHADER
	m.set_shader_parameter("top_color", color.lerp(Color.WHITE, 0.42))
	m.set_shader_parameter("side_color", color)
	m.set_shader_parameter("rim_color", color.lerp(TEAL, 0.22) if which != "gold" else color.lerp(PINK, 0.35))
	_caps[which] = m
	return m


## The light round a pink, gold or blue cap.
func _halo_material(which: String) -> ShaderMaterial:
	var key := "halo " + which
	if not _caps.has(key):
		var m := ShaderMaterial.new()
		m.shader = HALO_SHADER
		m.set_shader_parameter("glow_color", {"pink": PINK, "gold": GOLD, "blue": OCEAN.lerp(EMERALD, 0.5)}[which])
		_caps[key] = m
	return _caps[key]


## One mushroom `height` metres tall up to the rim of its cap, which is
## `wide` metres from its middle to its edge. `shines` gives it a light of its
## own. `bounce` above 0 makes the cap bouncy, like the trampoline in the park.
func _mushroom(rng: RandomNumberGenerator, height: float, wide: float, which: String, shines: bool, bounce: float) -> Node3D:
	var m := Node3D.new()
	var color: Color = {"pink": PINK, "gold": GOLD, "blue": OCEAN.lerp(EMERALD, 0.3)}[which]
	var stem_mat := Mat.cel(Color("fff0cc"), Color("d8c39a"))
	var foot := clampf(wide * 0.24, 0.12, 0.95)
	# The low ones are flat enough to hop up onto.
	var tall := wide * 0.42
	if height > 1.0:
		tall = wide * (rng.randf_range(0.5, 0.62) if height > 5.0 else rng.randf_range(0.6, 0.85))
	# The stem, a little wider at the foot and sunk into the ground, with a frill round it.
	Build.cylinder(m, foot * 0.72, foot * 1.25, height + 0.6, stem_mat, Vector3(0.0, (height - 0.6) * 0.5, 0.0), Vector3.ZERO, 12)
	if height > 2.0:
		Build.cylinder(m, foot * 0.75, foot * 1.75, foot * 0.8, stem_mat, Vector3(0.0, height * 0.72, 0.0), Vector3.ZERO, 12)
	# The cap: a dome, with a shining funnel of gills underneath.
	var dome := SphereMesh.new()
	dome.radius = wide
	dome.height = tall
	dome.is_hemisphere = true
	dome.radial_segments = 24 if wide > 2.0 else 16
	dome.rings = 8
	Build.add(m, dome, _cap_material(which), Vector3(0.0, height, 0.0))
	rng.randf()  # (not used any more, but it keeps every mushroom where it has always been)
	var gills := Mat.glow((GOLD if which != "gold" else PINK).lerp(Color.WHITE, 0.35))
	Build.cylinder(m, wide * 0.97, foot * 0.8, wide * 0.22, gills, Vector3(0.0, height - wide * 0.11 + 0.01, 0.0),
			Vector3.ZERO, 24 if wide > 2.0 else 16)
	# Pale spots on the dome.
	var spot_mat := Mat.glow(Color("fff6d8"))
	var spots := 9 if wide > 2.0 else 5
	for i in spots:
		var bearing := i * 2.4 + rng.randf_range(-0.3, 0.3)
		var up := rng.randf_range(0.35, 0.95)
		var out := sqrt(1.0 - up * up)
		var at := Vector3(cos(bearing) * out * wide, height + up * tall, sin(bearing) * out * wide)
		var normal := Vector3(cos(bearing) * out / wide, up / tall, sin(bearing) * out / wide).normalized()
		var spot := Build.sphere(m, wide * rng.randf_range(0.09, 0.16), spot_mat, at, Vector3.ONE, 8)
		spot.basis = Basis(Quaternion(Vector3.UP, normal)) * Basis.from_scale(Vector3(1.0, 0.22, 1.0))
	if height > 1.0:
		var square := QuadMesh.new()
		square.size = Vector2.ONE * wide * 4.4
		var halo := Build.add(m, square, _halo_material(which), Vector3(0.0, height + tall * 0.35, 0.0))
		rng.randf()
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.extra_cull_margin = wide * 2.0
	if shines:
		var light := OmniLight3D.new()
		light.position = Vector3(0.0, height * 0.55, 0.0)
		light.light_color = color.lerp(Color.WHITE, 0.45)
		light.light_energy = 1.6
		light.omni_range = height * 1.5
		light.omni_attenuation = 0.4
		light.shadow_enabled = false
		m.add_child(light)

	if height > 5.0:
		m.set_meta("top", height + tall)  # the berries grow there (mushroom_quest.gd)

	# Solid: the stem, and the dome as a many-sided shape with the same curve.
	Decor.solid_cylinder(m, foot, height)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	var points := PackedVector3Array([Vector3(0.0, height + tall, 0.0)])
	for ring in 4:
		var lean := ring * PI / 8.0 + PI / 8.0
		for k in 12:
			var a := k * TAU / 12.0
			points.append(Vector3(cos(a) * sin(lean) * wide, height + cos(lean) * tall, sin(a) * sin(lean) * wide))
	hull.points = points
	shape.shape = hull
	body.add_child(shape)
	if bounce > 0.0:
		body.add_to_group("trampoline")
		body.set_meta("bounce", bounce)
	m.add_child(body)
	return m


# ------------------------------------------------------------ everything else

func _build_plants(rng: RandomNumberGenerator) -> void:
	await _sprinkle(BUSHES, rng, func() -> Node3D: return _bush(rng), 6.0, 2.5, false)
	await rest()
	await _sprinkle(STONES, rng, func() -> Node3D: return _stone(rng), 5.0, 2.5, false)
	await rest()
	var tuft_spots := _off_the_floor(_spots(TUFTS, rng, 0.0, 0.0))
	await rest()
	_tufts_in(tuft_spots, Mat.cel(EMERALD.lerp(GOLD, 0.45), EMERALD.lerp(OCEAN, 0.55)))
	await rest()


## A round bush with berries: pink with gold ones, or gold with pink ones.
func _bush(rng: RandomNumberGenerator) -> Node3D:
	var b := Node3D.new()
	var pink := rng.randf() < 0.5
	var leaf := Mat.cel(PINK, PINK.lerp(TEAL, 0.35)) if pink else Mat.cel(OCEAN, OCEAN.lerp(TEAL, 0.45))
	var berry := Mat.glow(GOLD)
	var r := rng.randf_range(0.4, 0.7)
	Build.sphere(b, r, leaf, Vector3(0.0, r * 0.55, 0.0), Vector3(1.15, 0.85, 1.0), 10)
	Build.sphere(b, r * 0.7, leaf, Vector3(r * 0.75, r * 0.4, r * 0.1), Vector3(1.0, 0.8, 1.0), 8)
	for i in 5:
		var a := rng.randf() * TAU
		Build.sphere(b, 0.06, berry, Vector3(cos(a) * r * 0.85, r * rng.randf_range(0.4, 0.95), sin(a) * r * 0.75), Vector3.ONE, 6)
	return b


func _stone(rng: RandomNumberGenerator) -> Node3D:
	var k := Node3D.new()
	var r := rng.randf_range(0.3, 0.75)
	Build.sphere(k, r, Mat.cel(TEAL.lerp(OCEAN, 0.35), TEAL), Vector3(0.0, r * 0.3, 0.0),
			Vector3(rng.randf_range(1.0, 1.4), rng.randf_range(0.6, 0.9), 1.0), 7)
	return k


## Without those that would grow through the floor of Piilo. (They are taken away afterwards: everything else stays where it
## has always been, because the same numbers are drawn.)
func _off_the_floor(spots: Array) -> Array:
	return spots.filter(func(spot: Array) -> bool: return not _in_piilo(spot[0], -0.2))


## True if this place is where Piilo stands, or so many metres from it.
func _in_piilo(dir: Vector3, more: float) -> bool:
	var shop: Node3D = shops["piilo"]
	var at := shop.transform.affine_inverse() * planet.ground_point(dir)
	return shop.plot.grow(more).has_point(Vector2(at.x, at.z)) and at.y > -4.0


## A bush or a big mushroom that would stand in the walls of Piilo, or on the way to its door, is not put there.
func scatter(node: Node3D, dir: Vector3, turn: float, size := 1.0) -> void:
	var at: Vector3 = shops["piilo"].transform.affine_inverse() * planet.ground_point(dir)
	if _in_piilo(dir, 0.9) or absf(at.x) < 4.0 and at.z < 0.0 and at.z > -10.5 and at.y > -4.0:
		node.free()
	else:
		super(node, dir, turn, size)


## True if a big thing may stand at `dir`: not where the rocket may stand, and not by the water.
func is_free(dir: Vector3, from_day_plaza: float, _from_path: float) -> bool:
	if planet.arc(dir, village(house_at)) < House.SIZE + 3.5 or planet.arc(dir, village(STALL_AT)) < 6.5:
		return false
	return planet.arc(dir, planet.plaza_dir) > from_day_plaza and planet.bank_distance(dir) > 1.4


func is_plantable(dir: Vector3, _from_path: float) -> bool:
	return planet.bank_distance(dir) > 0.4 and planet.arc(dir, village(house_at)) > 5.2 and planet.arc(dir, village(STALL_AT)) > 2.6
