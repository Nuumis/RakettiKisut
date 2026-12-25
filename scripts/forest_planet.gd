extends "res://scripts/pair_planet.gd"
## The forest planet (Metsäplaneetta): a big wood in the colours of autumn, golden birches and dark spruces, with quiet
## forest ponds in it. The lake planet hangs right above its clearing (pair_planet.gd).

const LAKE := Vector2(-26.0, 8.0)
const POND := Vector2(19.0, 13.0)
const FAR_LAKE := Vector2(3.0, 5.0)
const DAY_WATERS := [[LAKE, 9.5, 2.0, "forest"], [POND, 5.8, 1.5, "forest"], [Vector2(29.0, -27.0), 6.0, 1.5, "forest"], [Vector2(-8.0, 46.0), 7.0, 1.7, "lake"]]
const NIGHT_WATERS := [[FAR_LAKE, 10.0, 2.1, "lake"], [Vector2(-30.0, -14.0), 6.0, 1.5, "forest"]]
## The woods: [where, how wide, what kind].
const DAY_WOODS := [[Vector2(-12.0, 22.0), 8.5, "gold"], [Vector2(8.0, 25.0), 8.0, "dark"], [Vector2(33.0, 5.0), 9.0, "dark"], [Vector2(17.0, -9.0), 6.0, "gold"], [Vector2(-29.0, -14.0), 9.0, "dark"],
		[Vector2(-20.0, -32.0), 8.0, "gold"], [Vector2(18.0, -42.0), 8.5, "dark"], [Vector2(46.0, -14.0), 8.5, "gold"], [Vector2(28.0, 32.0), 9.0, "gold"], [Vector2(-32.0, 32.0), 9.0, "dark"],
		[Vector2(12.0, 47.0), 8.5, "red"], [Vector2(-48.0, 6.0), 9.0, "gold"], [Vector2(-46.0, -26.0), 9.0, "red"], [Vector2(45.0, 22.0), 8.5, "red"]]
const NIGHT_WOODS := [[Vector2(-22.0, 6.0), 8.5, "dark"], [Vector2(24.0, 10.0), 9.0, "gold"], [Vector2(20.0, -20.0), 9.0, "dark"], [Vector2(-10.0, -24.0), 9.0, "gold"], [Vector2(0.0, 32.0), 9.0, "dark"],
		[Vector2(36.0, -5.0), 8.0, "red"], [Vector2(-34.0, 26.0), 8.0, "gold"]]

const GOLD_LEAF := {"leaf": [Color("f0b63f"), Color("c98a3a")], "light": [Color("fad768"), Color("dba547")], "deep": [Color("dc9a35"), Color("ab7033")]}
const RED_LEAF := {"leaf": [Color("de6b3f"), Color("a84a3c")], "light": [Color("f29655"), Color("c56a45")], "deep": [Color("c1513a"), Color("8c3b39")]}
const RUST := {"leaf": [Color("cf9b55"), Color("98693f")], "light": [Color("e7bd6c"), Color("b98b4e")], "deep": [Color("b27c44"), Color("7f573a")], "green": [Color("d9a457"), Color("a57442")], "tip": [Color("efc67a"), Color("c0904f")]}
const FLOWERS := {"heather": 4, "harebell": 2, "grass_tall": 1}


func _init() -> void:
	super()
	title = "Metsäplaneetta"


func _ready() -> void:
	_build_ground()
	await rest()
	_build_house()
	await rest()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1313
	_plants = add_part(Planting.new(), "Plants")
	_rest = [[village(Vector2(12.0, 3.0)), 5.0], [village(Vector2(-15.0, 13.0)), 4.5], [night(FAR_LAKE + Vector2(0.0, 13.4)), 5.0]]
	_build_clearing(FLOWERS)
	await rest()
	await _build_nature(rng)
	await rest()
	await _add_life()
	await rest()
	quest = add_part(SkyQuest.new(), "SkyQuest")
	await rest()
	await preload("res://scripts/far/far_places.gd").build(self, preload("res://scripts/far/forest_places.gd").new())
	add_part(preload("res://scripts/far/far_digs.gd").new(), "Digs")
	await rest()
	built = true


func hello() -> String:
	return "Tervetuloa takaisin metsään!"


func _build_ground() -> void:
	_new_planet()
	planet.hill_seed = 88
	planet.hill_height = 3.4
	planet.flat_spots = [[planet.plaza_dir, 8.0], [village(house_at), House.SIZE + 1.0], [clearing(), CLEARING + 3.0]]
	for pool: Array in DAY_WATERS:
		planet.extra_pools.append([village(pool[0]), pool[1], pool[2], pool[3]])
	for pool: Array in NIGHT_WATERS:
		planet.extra_pools.append([night(pool[0]), pool[1], pool[2], pool[3]])
	add_child(planet)
	var hub := village(Vector2.ZERO)
	planet.set_paths([[hub, village(Vector2(-1.8, -11.0))], [village(Vector2(-1.8, -11.0)), village(CLEARING_AT + Vector2(0.0, 8.0))], [hub, village(house_at * 0.62)],
			[hub, village(Vector2(11.0, 3.0))], [hub, village(Vector2(-14.0, 10.5))]], [[hub, 3.4]])
	var ground: ShaderMaterial = planet.ground_material
	for paint in [["grass", Color("d9c072"), Color("a88a55")], ["clover", Color("c2b767"), Color("91855a")], ["path", Color("d8b68c"), Color("a98463")], ["sand", Color("efdcae"), Color("c5aa7c")]]:
		ground.set_shader_parameter(paint[0] + "_lit", paint[1])
		ground.set_shader_parameter(paint[0] + "_shade", paint[2])
	var water: ShaderMaterial = planet.water_material
	water.set_shader_parameter("water_lit", Color("4f9aa3"))
	water.set_shader_parameter("water_shade", Color("38747f"))
	water.set_shader_parameter("deep_lit", Color("35717f"))
	water.set_shader_parameter("deep_shade", Color("285462"))
	water.set_shader_parameter("patch_color", Color("84bfb8"))
	water.set_shader_parameter("sparkle_color", Color("ffeec4"))


func _build_nature(rng: RandomNumberGenerator) -> void:
	var may := is_open_for_trees
	var floor_of_it := {"fern": [9, {"colors": RUST}], "blueberry": 9, "lingonberry": 9, "toadstool": 2, "cep": 1.5, "chanterelle": 1.5, "moss": 6, "stump": 0.4, "stone": 0.7, "log": 0.25}
	var kinds := {
		"gold": {"birch": [9, {"colors": GOLD_LEAF}], "spruce": 1.5, "sapling": [2, {"colors": GOLD_LEAF}], "bush": [1, {"colors": RED_LEAF}]},
		"dark": {"tall_spruce": 5, "spruce": 6, "young_spruce": 4, "birch": [1.5, {"colors": GOLD_LEAF}], "boulder": 0.4},
		"red": {"rowan": [7, {"colors": RED_LEAF}], "young_oak": [3, {"colors": GOLD_LEAF}], "spruce": 1.5, "bush": [2, {"colors": RUST}]},
	}
	var number := 0
	for spots: Array in [DAY_WOODS, NIGHT_WOODS]:
		for spot: Array in spots:
			var mix: Dictionary = kinds[spot[2]].duplicate()
			mix.merge(floor_of_it)
			number += 1
			if number % 7 == 0:
				mix["hollow_log"] = 0.4
			_trees.append_array(Nature.grove(self, _plants, village(spot[0]) if spots == DAY_WOODS else night(spot[0]), spot[1], mix, 3.5, rng, 1.6, may))
			await rest()
	await _plant_shores(planet.extra_pools, rng)
	for at: Array in [[Vector2(6.0, 12.0), 4.0], [Vector2(-6.0, -19.5), 3.4], [Vector2(9.0, -19.0), 3.4], [Vector2(-12.0, 34.0), 4.0]]:
		Nature.drift(self, _plants, village(at[0]), at[1], {"heather": 5, "grass_tall": 3, "harebell": 1}, rng, 3.0)
	Nature.carpet(_plants, 1.2, func(dir: Vector3, chance: RandomNumberGenerator) -> String:
		var r := chance.randf()
		if r < 0.12:
			return "heather" if Nature.patch(dir, 9.0, 1) > 0.55 else "moss" if r < 0.08 else "chanterelle" if r < 0.085 else "grass"
		return "grass" if r < 0.55 else "grass_low")
	_plants.finish()


func _add_life() -> void:
	var life := Wildlife.new()
	life.add_herd("bear", 1, [0], village(Vector2(-14.0, 40.0)), 5.0)
	life.add_herd("deer", 1, [0], village(Vector2(20.0, 23.0)), 5.0)
	life.add_herd("doe", 2, [0], village(Vector2(20.0, 23.0)), 5.0)
	life.add_herd("fawn", 1, [0], village(Vector2(20.0, 23.0)), 5.0)
	life.add_herd("fox", 2, [0], village(Vector2(-20.0, -22.0)), 5.0)
	life.add_herd("squirrel", 2, [0], village(Vector2(-12.0, 22.0)), 5.0)
	life.add_herd("squirrel", 2, [0], village(Vector2(17.0, -9.0)), 5.0)
	life.add_herd("squirrel", 2, [0], village(Vector2(28.0, 32.0)), 5.0)
	life.add_herd("hedgehog", 3, [0], village(Vector2(-7.0, 12.0)), 5.0)
	life.add_herd("badger", 1, [0], night(Vector2(12.0, -16.0)), 5.0)
	life.add_herd("mouse", 3, [0], village(Vector2(8.0, 14.0)), 4.0)
	life.add_herd("duck", 2, [0, 1], village(LAKE), 5.0)
	life.add_herd("duck", 2, [1, 0], night(FAR_LAKE), 5.0)
	life.add_herd("frog", 3, [0, 1], village(POND + Vector2(-3.0, -6.4)), 2.0)
	life.add_herd("bird", 5, [0, 1, 2], village(Vector2(3.0, 5.0)), 8.0)
	life.add_herd("butterfly", 6, [0, 1, 2, 3])
	wildlife = add_part(life, "Wildlife")
	await rest()

	var hidden := Secrets.new()
	hidden.number = 13
	hidden.hide_thing("gnome")
	hidden.hide_thing("shroom_house", village(Vector2(-22.0, -22.0)))
	hidden.hide_thing("mitten")
	hidden.hide_thing("bee_house", village(Vector2(29.0, -18.6)))
	hidden.hide_thing("telescope", night(Vector2(17.0, 0.0)))
	secrets = add_part(hidden, "Secrets")
