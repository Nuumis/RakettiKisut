extends "res://scripts/pair_planet.gd"
## The lake planet (Lampiplaneetta): soft meadows, birches and willows, and water everywhere: ponds, two big lakes and
## a stream between them. A good place to fish. The forest planet hangs right above its clearing (pair_planet.gd).

const Stars := preload("res://scripts/sky_quest.gd")

## Where there is water: [where, radius, depth, kind], in metres from the landing place (or from the far side: "night").
const BIG_LAKE := Vector2(25.0, 5.0)
const SOUTH_LAKE := Vector2(5.0, 41.0)
const NEAR_POND := Vector2(-19.0, 9.0)
const FAR_LAKE := Vector2(14.0, -10.0)
const DAY_WATERS := [[BIG_LAKE, 11.0, 2.1, "lake"], [NEAR_POND, 5.6, 1.5, "pond"], [Vector2(-28.0, -20.0), 6.5, 1.6, "pond"],
		[Vector2(24.0, -29.0), 6.0, 1.5, "pond"], [SOUTH_LAKE, 10.0, 2.0, "lake"], [Vector2(-36.0, 27.0), 6.5, 1.6, "pond"], [Vector2(52.0, -16.0), 7.0, 1.7, "pond"]]
const NIGHT_WATERS := [[FAR_LAKE, 9.0, 2.0, "lake"], [Vector2(-22.0, 13.0), 7.0, 1.7, "pond"], [Vector2(-8.0, -36.0), 6.0, 1.5, "pond"]]
## Small woods of birch: [where, how wide].
const DAY_WOODS := [[Vector2(-31.0, 5.0), 7.5], [Vector2(-15.0, 25.0), 8.0], [Vector2(24.0, 25.0), 7.5], [Vector2(-22.0, -38.0), 7.0], [Vector2(43.0, 7.0), 7.0],
		[Vector2(34.0, -44.0), 7.5], [Vector2(-52.0, -6.0), 8.0], [Vector2(28.0, 55.0), 8.0], [Vector2(-22.0, 52.0), 8.0]]
const NIGHT_WOODS := [[Vector2(-4.0, 8.0), 7.5], [Vector2(-26.0, -10.0), 7.0], [Vector2(30.0, 8.0), 7.5], [Vector2(10.0, 30.0), 7.5], [Vector2(12.0, -34.0), 7.0]]

const FLOWERS := {"daisy": 4, "harebell": 3, "clover": 2}


func _init() -> void:
	super()
	title = "Lampiplaneetta"


func _ready() -> void:
	_build_ground()
	await rest()
	_build_house()
	await rest()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1212
	_plants = add_part(Planting.new(), "Plants")
	_rest = [[village(Stars.TOWER_AT), 4.0], [village(Vector2(13.0, 7.0)), 4.5], [night(FAR_LAKE + Vector2(-10.5, 0.0)), 5.0]]
	_build_clearing(FLOWERS)
	await rest()
	await _build_nature(rng)
	await rest()
	await _add_life()
	await rest()
	quest = add_part(SkyQuest.new(), "SkyQuest")
	await rest()
	await preload("res://scripts/far/far_places.gd").build(self, preload("res://scripts/far/pond_places.gd").new())
	add_part(preload("res://scripts/far/far_digs.gd").new(), "Digs")
	await rest()
	built = true


func hello() -> String:
	return "Tervetuloa takaisin lampien luo!"


func _build_ground() -> void:
	_new_planet()
	planet.hill_seed = 121
	planet.hill_height = 2.6
	planet.flat_spots = [[planet.plaza_dir, 8.0], [village(house_at), House.SIZE + 1.0], [clearing(), CLEARING + 3.0], [village(Stars.TOWER_AT), 4.0]]
	for pool: Array in DAY_WATERS:
		planet.extra_pools.append([village(pool[0]), pool[1], pool[2], pool[3]])
	for pool: Array in NIGHT_WATERS:
		planet.extra_pools.append([night(pool[0]), pool[1], pool[2], pool[3]])
	planet.river_half_width = 1.9
	planet.river_depth = 0.9
	planet.more_rivers = [[[village(BIG_LAKE), village(Vector2(37.0, -4.0)), village(Vector2(44.0, -9.0)), village(Vector2(52.0, -16.0))], "river"],
			[[village(SOUTH_LAKE), village(Vector2(-8.0, 38.0)), village(Vector2(-22.0, 33.0)), village(Vector2(-36.0, 27.0))], "river"]]
	add_child(planet)
	var hub := village(Vector2.ZERO)
	planet.set_paths([[hub, village(Vector2(1.6, -10.0))], [village(Vector2(1.6, -10.0)), village(CLEARING_AT + Vector2(0.0, 8.0))], [hub, village(house_at * 0.62)],
			[hub, village(Vector2(13.0, 5.0))], [village(Vector2(1.6, -10.0)), village(Stars.TOWER_AT * 0.86)]], [[hub, 3.4]])
	var ground: ShaderMaterial = planet.ground_material
	for paint in [["grass", Color("a9d6a0"), Color("72a98a")], ["clover", Color("c3e2a4"), Color("88b98c")], ["path", Color("f3e4bd"), Color("cdb68b")], ["sand", Color("f7ecc9"), Color("d5c39a")]]:
		ground.set_shader_parameter(paint[0] + "_lit", paint[1])
		ground.set_shader_parameter(paint[0] + "_shade", paint[2])
	var water: ShaderMaterial = planet.water_material
	water.set_shader_parameter("water_lit", Color("5fb4c9"))
	water.set_shader_parameter("water_shade", Color("3f8dab"))
	water.set_shader_parameter("deep_lit", Color("3f93b5"))
	water.set_shader_parameter("deep_shade", Color("2d7096"))
	water.set_shader_parameter("patch_color", Color("8fd3dc"))
	water.set_shader_parameter("sparkle_color", Color("fffbe2"))


func _build_nature(rng: RandomNumberGenerator) -> void:
	var may := is_open_for_trees
	var wood := {"birch": 9, "rowan": 1, "sapling": 3, "bush": 2, "fern": 8, "anemone": 20, "grass": 18, "grass_tall": 8, "stone": 0.8, "stump": 0.3}
	for spot: Array in DAY_WOODS:
		_trees.append_array(Nature.grove(self, _plants, village(spot[0]), spot[1], wood, 3.5, rng, 1.6, may))
		await rest()
	wood.merge({"lily_of_the_valley": 12, "glow_caps": 3}, true)
	for spot: Array in NIGHT_WOODS:
		_trees.append_array(Nature.grove(self, _plants, night(spot[0]), spot[1], wood, 3.5, rng, 1.6, may))
		await rest()
	# A willow or two leans over each water.
	for k in planet.extra_pools.size():
		var pool: Array = planet.extra_pools[k]
		for turn: float in [0.7, 3.6]:
			var frame: Basis = planet.upright_basis(pool[0], planet.plaza_dir)
			var a := turn + k * 1.3
			var dir: Vector3 = (pool[0] + (frame.x * cos(a) + frame.z * sin(a)) * (float(pool[1]) + 2.6) / planet.ground_radius).normalized()
			if may.call(dir) and planet.path_distance(dir) > 2.0 and planet.bank_distance(dir) > 0.5 and not is_taken(dir):
				Nature.put(_plants, "willow", dir, rng)
				_trees.append(dir)
	await rest()
	await _plant_shores(planet.extra_pools, rng)
	# Meadows.
	for at: Array in [[Vector2(-9.0, 13.0), 4.5], [Vector2(8.0, 18.0), 5.0], [Vector2(12.0, -13.0), 3.5], [Vector2(-9.0, -19.0), 4.0], [Vector2(-40.0, 10.0), 5.0], [Vector2(41.0, -28.0), 5.0]]:
		Nature.drift(self, _plants, village(at[0]), at[1], {"daisy": 4, "harebell": 3, "cornflower": 3, "grass_tall": 3}, rng, 3.0)
	await rest()
	for at: Array in [[Vector2(0.0, -20.0), 5.0], [Vector2(26.0, -20.0), 5.0], [Vector2(-10.0, 24.0), 5.0]]:
		Nature.drift(self, _plants, night(at[0]), at[1], {"harebell": 4, "lupin": 3, "grass_tall": 3}, rng, 2.6)
	Nature.carpet(_plants, 1.2, func(dir: Vector3, chance: RandomNumberGenerator) -> String:
		var r := chance.randf()
		if r < 0.14:
			return "daisy" if Nature.patch(dir, 9.0, 1) > 0.55 else "clover" if r < 0.07 else "buttercup"
		return "grass" if r < 0.55 else "grass_low")
	_plants.finish()


func _add_life() -> void:
	var life := Wildlife.new()
	life.add_herd("duck", 3, [0, 1], village(BIG_LAKE), 6.0)
	life.add_herd("duck", 3, [1, 0], village(SOUTH_LAKE), 6.0)
	life.add_herd("duck", 2, [0, 1], village(NEAR_POND), 3.0)
	life.add_herd("frog", 3, [0, 1], village(NEAR_POND + Vector2(3.0, 6.6)), 2.0)
	life.add_herd("frog", 3, [1, 0], night(FAR_LAKE + Vector2(0.0, 10.4)), 2.2)
	life.add_herd("capybara", 3, [0], village(BIG_LAKE + Vector2(-2.0, 13.4)), 3.0)
	life.add_herd("turtle", 2, [0], village(SOUTH_LAKE + Vector2(3.0, -12.0)), 2.5)
	life.add_herd("crane", 2, [0], village(Vector2(-28.0, -11.5)), 2.5)
	life.add_herd("rabbit", 3, [0, 1], village(Vector2(-6.0, 16.0)), 5.0)
	life.add_herd("bird", 5, [0, 1, 2], village(Vector2(4.0, 6.0)), 8.0)
	life.add_herd("butterfly", 10, [0, 1, 2, 3])
	life.add_herd("ladybug", 4, [0, 1])
	wildlife = add_part(life, "Wildlife")
	await rest()

	var hidden := Secrets.new()
	hidden.number = 12
	hidden.hide_thing("bottle", village(SOUTH_LAKE + Vector2(-11.6, 4.0)))
	hidden.hide_thing("frog_king", village(Vector2(-28.0, -28.2)))
	hidden.hide_thing("watering_can")
	hidden.hide_thing("paper_crane")
	hidden.hide_thing("wind_chime", night(Vector2(3.0, 18.0)))
	secrets = add_part(hidden, "Secrets")
