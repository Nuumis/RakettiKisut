extends RefCounted
## The nature kit: trees, bushes, flowers, grasses, stones and dead wood, and ways to plant them so that they
## look as if nobody had. (The models: models/trees.py, bushes.py, flowers.py, stones.py.)
##
##     const Nature := preload("res://scripts/nature.gd")
##     const Planting := preload("res://scripts/planting.gd")
##
##     var plants: Planting = world.add_part(Planting.new(), "WoodsPlants")
##
##     # One plant. It knows how big it is, how it leans and what she bumps into; each one is a little different.
##     Nature.put(plants, "oak", world.around(world.PARK_AT, Vector2(3, -2)), rng)
##     Nature.put(plants, "lupin", dir, rng, {"size": 1.2, "colors": Nature.ROSE_LUPIN})
##
##     # A wood: what grows there, in parts. For every 8 spruces 2 birches, 40 ferns, 1 stump ... A floor that is green
##     # all over needs so many small ones: three to eight times the trees. 2.7 metres between trees is a deep wood, 4.5 airy.
##     Nature.grove(world, plants, middle, 14.0, {"spruce": 8, "birch": 2, "fern": 40, "blueberry": 45, "moss": 20, "stump": 1}, 3.4, rng)
##
##     # Flowers that grow thickly in the middle and thinly at the edges.
##     Nature.drift(world, plants, middle, 3.5, {"poppy": 3, "cornflower": 2, "grass_tall": 2}, rng)
##
##     # The shores within 14 metres of a place in the water: groups of reeds and irises, and open shore between them.
##     Nature.shore(world, plants, world.village(world.POND_AT), 9.0, rng)
##
##     # Along the edges of the roads near a place.
##     Nature.verge(world, plants, world.village(Vector2(12, -20)), 10.0, rng)
##
##     # By a gardener: one after another along a line, in rows on a bed, a hedge round a garden.
##     Nature.line(plants, "sunflower", [from, corner, to], 0.8, rng)
##     Nature.bed(plants, middle, toward_her, Vector2(3.0, 1.0), ["marigold", "tulip"], rng)
##     Nature.hedge(world, plants, [from, corner, to], rng)
##
##     # Something small everywhere, planted only when she comes near (the grass of the whole planet), in patches with
##     # open ground between them. Nature.patch() helps to choose what grows where.
##     Nature.carpet(plants, 1.2, func(dir: Vector3, rng: RandomNumberGenerator) -> String:
##         return "daisy" if Nature.patch(dir, 8.0, 1) > 0.7 and rng.randf() < 0.4 else "grass")
##
##     # A single thing that is not one of many (it can be moved, shaken, or have something hung on it). Its apples can
##     # fall: {"colors": Nature.PICKED} is the same tree without them, and marks() tells where each of them hung.
##     world.stand(Nature.model("apple", {"shape": "apple"}), dir, toward)
##     for at in Nature.marks("apple", "fruit"): ...
##
##     plants.finish()   # (happens by itself at the end of the frame, if one forgets)
##
## What there is, and how high it is in metres (each one a little different):
##   trees      oak 9 (the old one: she can sit on its low arm, Nature.mark("oak", "seat")), young_oak 6, birch 6-9,
##              rowan 5, apple 4, apple_blossom 4, willow 6, linden 7-8, spruce 3-11, tall_spruce 8-12, young_spruce 2-3,
##              pine 7-10, magic_tree 6-8, sapling 2
##   bushes     bush 1, currant 1.3, blueberry 0.4, lingonberry 0.3, juniper 2, lilac 3, rose_bush 1.2, raspberry 1.2, fern 0.6-1
##   stones     boulder (any of the next three), boulder_bear 1.5 (it sleeps), boulder_split 1.5, boulder_flat 0.5 (to sit
##              on), stone 0.6, pebbles, step_stone, cairn 1.1
##   dead wood  stump 0.7, log (3.5 long, to walk on), hollow_log 2 (to walk through), root_plate 2, driftwood, firewood 1.2
##   flowers    daisy, dandelion, harebell, poppy, cornflower, lupin 0.9, lily_of_the_valley, buttercup, clover, anemone,
##              fireweed 1.3, sunflower 1.9, tulip, marigold (the others 0.3-0.6)
##   low ones   grass, grass_low, grass_tall 0.8, hay 1, moss, toadstool, cep, chanterelle, heather 0.35
##   by night   lamp_mushroom 2 (it hangs its bright hat over a road like a street lamp, toward its +X), table_mushroom 1 (as wide
##              as a table; to jump on: spring_mushrooms.gd), glow_caps 0.4 (thin ones for the grass). They shine by themselves.
##   in water   reeds 2, bulrush 2, iris 0.9, lily_pads, water_lily, marsh_marigold (on the wet shore)
##
## All of them keep off roads, water, rails and whatever world.note_thing() has been told of, so tell it of houses and
## benches first, or plant last. (put(), line() and bed() do as they are told: line() leaves out roads and water only.)
## The camera goes through trees, bushes and hedges (not through the old oak and big willows): they open where they would hide her,
## so a wood may be dense. Flowers and reeds bow down there by themselves.
## In the browser (Controls.light) woods, drifts, verges and the carpet have about two thirds of their small plants; beds,
## lines and shores stay as they are.
## `mix` may have any name from KINDS, and [parts, how] instead of the parts alone:
## {"fern": [6, {"colors": Nature.MAGIC_GREEN}]}. `how` takes the words of planting.gd (colors, tint, solid, far, lift,
## lean, tilt, shadow ...) and these:
##   size     how big, instead of the usual (1 is the size of the model)
##   turn     which way it faces, in radians
##   shape    which of its models, when it has many ("birch_bent")
## Grass wears the colour of the ground it stands on, so it belongs to a yellow meadow and to a violet forest alike; to
## have it otherwise, give it `colors`. A plant is drawn by garden.gd: a thousand trees cost no more draws than ten.

const Pal := preload("res://scripts/pal.gd")
const Garden := preload("res://scripts/garden.gd")
const Planting := preload("res://scripts/planting.gd")

const ROSE_LUPIN := {"low": [Color("f29bbd"), Color("c06a94")], "mid": [Color("e2749f"), Color("a94f7c")], "bud": [Color("fbd0dd"), Color("cf9ab0")]}
const WHITE_LILAC := {"bloom": [Color("f6efe6"), Color("c9bccb")], "bud": [Color("fffbf2"), Color("ddd0d6")]}
const YELLOW_TULIP := {"petal": [Color("f6c93c"), Color("c8942d")], "edge": [Color("fbe07a"), Color("d6ae4c")]}
const ROSE_TULIP := {"petal": [Color("ef8fae"), Color("bb5f86")], "edge": [Color("fbc6d3"), Color("d391a8")]}
const WHITE_TULIP := {"petal": [Color("fdf6e6"), Color("d3c5bd")], "edge": [Color("fffdf4"), Color("e3d6c6")]}
const YELLOW_MARIGOLD := {"petal": [Color("fbcf45"), Color("cf982f")], "edge": [Color("fde06a"), Color("d8ab42")], "heart": [Color("f3b233"), Color("bf8128")]}
const WHITE_ROSE := {"rose": [Color("fbf3e6"), Color("cdbfbe")], "heart": [Color("fdeedd"), Color("dcc6b6")]}
## The same plant when its apples or berries have been taken. (An empty pair leaves that paint out.) Where they hung:
## Nature.marks("apple", "fruit").
const PICKED := {"apple": [], "berry": [], "ripe": []}
const LINGONBERRY := {"berry": [Color("dc3b3f"), Color("a02b3a")], "leaf": [Color("5a9a5c"), Color("38704f")], "light": [Color("8cbc6c"), Color("5c945c")],
		"deep": [Color("46824f"), Color("305f48")], "red": [Color("a7cc78"), Color("6fa262")]}
const RED_ROSE := {"rose": [Color("d9414a"), Color("9c2d41")], "heart": [Color("ee7470"), Color("b84a55")]}
## By night, and in the magic forest: grass and ferns of blue and violet, and flowers that shine.
const NIGHT_GREEN := {"green": [Color("5f9c97"), Color("3d6d78")], "tip": [Color("8cc7b4"), Color("5b9395")], "leaf": [Color("5a9a95"), Color("3a6b76")],
		"light": [Color("86c2b2"), Color("569092")], "deep": [Color("4b8488"), Color("33606f")]}
const MAGIC_GREEN := {"green": [Color("6f86c4"), Color("4b5c94")], "tip": [Color("a7a2e0"), Color("7a74b4")], "leaf": [Color("7587c6"), Color("505f98")],
		"light": [Color("aaa6e4"), Color("7c78b8")], "deep": [Color("5f6fae"), Color("434f86")]}

## What each kind is. For all: models (one of them at random; the same twice: twice as often), size (from, to), tint
## (how much one differs from another), lean (degrees at most). Trees and other big things: solid (the radius of the
## trunk), solids (other hard parts, see planting.gd), room (how much of its own ground it wants, 1 is a birch's).
## sun: it looks where the sun is, and at most so far (radians) beside it.
## Small plants: far (how far they are drawn, in metres; 50 for flowers, 42 in the browser, and 30 for the others, if not told). `in` tells what it is: "wood", "bush", "thing", "small" or "water".
const KINDS := {
	# trees
	"oak": {"in": "wood", "models": ["oak"], "size": [0.96, 1.06], "room": 3.0, "solid": 0.62, "tint": 0.03, "solids": [
			# (its low arm, on the side of -x: she can hop up and sit there, Nature.mark("oak", "seat"))
			["roll", Vector3(-0.7, 1.33, -0.18), Vector3(-1.65, 0.86, -0.34), 0.24], ["roll", Vector3(-1.65, 0.86, -0.34), Vector3(-2.45, 0.84, -0.36), 0.22],
			["roll", Vector3(-2.45, 0.84, -0.36), Vector3(-3.15, 1.24, -0.22), 0.17]]},
	"young_oak": {"in": "wood", "models": ["oak_young"], "size": [0.85, 1.25], "room": 1.35, "solid": 0.24, "lean": 3.0, "tint": 0.06},
	"birch": {"in": "wood", "models": ["birch", "birch_slim", "birch", "birch_slim", "birch_bent"], "size": [0.85, 1.22], "room": 0.95, "solid": 0.16, "lean": 3.0, "tint": 0.07},
	"rowan": {"in": "wood", "models": ["rowan", "rowan_wide"], "size": [0.85, 1.2], "room": 0.95, "solid": 0.17, "lean": 4.0, "tint": 0.06},
	"apple": {"in": "wood", "models": ["apple", "apple_old"], "size": [0.92, 1.12], "room": 1.25, "solid": 0.25, "tint": 0.05},
	"apple_blossom": {"in": "wood", "models": ["apple_blossom"], "size": [0.92, 1.15], "room": 1.25, "solid": 0.24, "tint": 0.03},
	"willow": {"in": "wood", "models": ["willow", "willow_leaning"], "size": [0.9, 1.15], "room": 1.9, "solid": 0.48, "tint": 0.04},
	"linden": {"in": "wood", "models": ["linden", "linden_tall"], "size": [0.88, 1.18], "room": 1.5, "solid": 0.31, "lean": 2.0, "tint": 0.05},
	"spruce": {"in": "wood", "models": ["spruce", "spruce", "spruce_old", "spruce_young"], "size": [0.85, 1.12], "room": 1.0, "solid": 0.24, "lean": 2.0, "tint": 0.07},
	"tall_spruce": {"in": "wood", "models": ["spruce_old", "spruce"], "size": [0.95, 1.12], "room": 1.2, "solid": 0.28, "lean": 2.0, "tint": 0.06},
	"young_spruce": {"in": "wood", "models": ["spruce_young"], "size": [0.45, 1.05], "room": 0.62, "solid": 0.10, "lean": 4.0, "tint": 0.09},
	"pine": {"in": "wood", "models": ["pine", "pine_crooked"], "size": [0.85, 1.18], "room": 1.1, "solid": 0.25, "lean": 4.0, "tint": 0.06},
	"magic_tree": {"in": "wood", "models": ["magic_spiral", "magic_umbrella", "magic_candle"], "size": [0.88, 1.2], "room": 1.35, "solid": 0.36, "lean": 2.0, "tint": 0.05},
	"sapling": {"in": "wood", "models": ["sapling_birch", "sapling_oak"], "size": [0.7, 1.3], "room": 0.42, "solid": 0.0, "lean": 6.0, "tint": 0.08},
	# bushes and ferns
	"bush": {"in": "bush", "models": ["bush", "bush", "bush_low"], "size": [0.8, 1.35], "room": 0.55, "solid": 0.40, "high": 0.9, "tint": 0.08},
	"currant": {"in": "bush", "models": ["currant"], "size": [0.85, 1.15], "room": 0.55, "solid": 0.32, "high": 1.0, "tint": 0.05},
	"blueberry": {"in": "small", "models": ["blueberry"], "size": [0.8, 1.35], "tint": 0.09, "far": 38.0, "sticky": 5},
	"lingonberry": {"in": "small", "models": ["blueberry"], "colors": [LINGONBERRY], "size": [0.6, 1.0], "tint": 0.07, "far": 32.0, "sticky": 5},
	"juniper": {"in": "bush", "models": ["juniper"], "size": [0.6, 1.25], "room": 0.5, "solid": 0.30, "high": 1.5, "lean": 4.0, "tint": 0.08},
	"lilac": {"in": "bush", "models": ["lilac"], "size": [0.85, 1.15], "room": 0.85, "solid": 0.42, "high": 1.6, "tint": 0.04},
	"rose_bush": {"in": "bush", "models": ["rose_bush"], "size": [0.85, 1.2], "room": 0.5, "solid": 0.35, "high": 0.9, "tint": 0.05},
	"raspberry": {"in": "bush", "models": ["raspberry"], "size": [0.85, 1.2], "room": 0.5, "solid": 0.30, "high": 0.9, "tint": 0.06},
	"fern": {"in": "small", "models": ["fern", "fern", "fern_big"], "size": [0.7, 1.25], "tint": 0.10, "far": 38.0, "sticky": 3},
	# stones
	"boulder": {"in": "thing", "models": ["boulder_flat", "boulder_split", "boulder_bear"], "size": [0.75, 1.15], "room": 0.9, "solids": [["hull"]], "tint": 0.05},
	"boulder_bear": {"in": "thing", "models": ["boulder_bear"], "size": [0.95, 1.1], "room": 1.0, "solids": [["hull"]], "tint": 0.03},
	"boulder_flat": {"in": "thing", "models": ["boulder_flat"], "size": [0.85, 1.15], "room": 0.9, "solids": [["hull"]], "tint": 0.05},
	"boulder_split": {"in": "thing", "models": ["boulder_split"], "size": [0.85, 1.15], "room": 0.9, "solids": [["slab", Vector3(-0.82, 0.6, 0.0), Vector3(1.05, 1.7, 1.75), Vector3(0.0, 0.0, 9.0)],
			["slab", Vector3(0.80, 0.42, 0.10), Vector3(0.95, 1.35, 1.55), Vector3(0.0, 0.0, -13.0)]], "tint": 0.05},
	"stone": {"in": "thing", "models": ["stone", "stone_pair", "stone_tall"], "size": [0.55, 1.3], "room": 0.35, "solid": 0.34, "high": 0.6, "tint": 0.07},
	"pebbles": {"in": "small", "models": ["pebbles"], "size": [0.7, 1.5], "tint": 0.07, "far": 26.0},
	"step_stone": {"in": "small", "models": ["step_stone", "step_stone_long"], "size": [0.9, 1.15], "tint": 0.05, "far": 45.0},
	"cairn": {"in": "thing", "models": ["cairn"], "size": [0.9, 1.2], "room": 0.4, "solid": 0.40, "high": 1.0, "tint": 0.04},
	# what shines by night
	"lamp_mushroom": {"in": "thing", "models": ["lamp_mushroom"], "size": [0.9, 1.15], "room": 0.5, "solid": 0.10, "high": 1.7, "tint": 0.0, "shadow": false, "through": true, "far": 200.0},
	"table_mushroom": {"in": "thing", "models": ["table_mushroom"], "size": [0.8, 1.1], "room": 0.8, "solids": [["post", 0.17, 0.75], ["slab", Vector3(0.0, 0.79, 0.0), Vector3(1.12, 0.30, 1.12)]], "tint": 0.0, "shadow": false},
	# dead wood
	"gnome_house": {"in": "thing", "models": ["gnome_house"], "size": [0.94, 1.04], "room": 0.8, "solids": [["post", 0.43, 0.95], ["slab", Vector3(0.0, 1.0, 0.0), Vector3(1.05, 0.36, 1.05)]], "tint": 0.0},
	"stump": {"in": "thing", "models": ["stump"], "size": [0.8, 1.2], "room": 0.45, "solid": 0.38, "high": 0.7, "tint": 0.06},
	"log": {"in": "thing", "models": ["log_mossy"], "size": [0.8, 1.1], "room": 0.8, "solids": [["roll", Vector3(0.0, 0.2, -1.5), Vector3(0.02, 0.17, 1.5), 0.26]], "tint": 0.05},
	"hollow_log": {"in": "thing", "models": ["log_hollow"], "size": [1.0, 1.08], "room": 1.3, "solids": [
			["slab", Vector3(0.90, 0.62, 0.0), Vector3(0.18, 1.0, 3.5)], ["slab", Vector3(-0.90, 0.62, 0.0), Vector3(0.18, 1.0, 3.5)],
			["slab", Vector3(0.62, 1.24, 0.0), Vector3(0.18, 0.62, 3.5), Vector3(0.0, 0.0, 45.0)], ["slab", Vector3(-0.62, 1.24, 0.0), Vector3(0.18, 0.62, 3.5), Vector3(0.0, 0.0, -45.0)],
			["slab", Vector3(0.0, 1.49, 0.0), Vector3(0.95, 0.16, 3.6)]], "tint": 0.03},
	"root_plate": {"in": "thing", "models": ["root_plate"], "size": [0.85, 1.1], "room": 1.2, "solids": [["slab", Vector3(0.0, 0.75, 0.12), Vector3(1.9, 1.7, 0.6)],
			["roll", Vector3(0.0, 0.55, 0.6), Vector3(0.03, 0.34, 3.1), 0.25]], "tint": 0.04},
	"driftwood": {"in": "thing", "models": ["driftwood"], "size": [0.7, 1.15], "room": 0.6, "solids": [["roll", Vector3(-0.7, 0.1, 0.0), Vector3(0.6, 0.16, 0.0), 0.13]], "tint": 0.05},
	"firewood": {"in": "thing", "models": ["firewood"], "size": [1.0, 1.0], "room": 0.6, "solids": [["slab", Vector3(0.0, 0.5, 0.0), Vector3(1.5, 1.0, 0.6)]], "tint": 0.03},
	# flowers
	"daisy": {"in": "small", "models": ["daisy"], "size": [0.9, 1.4], "tint": 0.03, "sticky": 4},
	"dandelion": {"in": "small", "models": ["dandelion", "dandelion", "dandelion_puff"], "size": [0.9, 1.35], "tint": 0.03, "sticky": 3},
	"harebell": {"in": "small", "models": ["harebell"], "size": [0.9, 1.4], "tint": 0.04, "sticky": 4},
	"poppy": {"in": "small", "models": ["poppy"], "size": [0.9, 1.35], "tint": 0.04, "sticky": 3},
	"cornflower": {"in": "small", "models": ["cornflower"], "size": [0.9, 1.35], "tint": 0.04, "sticky": 3},
	"lupin": {"in": "small", "models": ["lupin"], "colors": [{}, {}, ROSE_LUPIN], "size": [0.85, 1.25], "tint": 0.05, "sticky": 5},
	"lily_of_the_valley": {"in": "small", "models": ["lily_of_the_valley"], "size": [0.85, 1.2], "tint": 0.05, "sticky": 6},
	"buttercup": {"in": "small", "models": ["buttercup"], "size": [0.9, 1.4], "tint": 0.03, "sticky": 4},
	"clover": {"in": "small", "models": ["clover"], "size": [0.9, 1.4], "tint": 0.05, "sticky": 5},
	"anemone": {"in": "small", "models": ["anemone"], "size": [0.9, 1.4], "tint": 0.03, "sticky": 6},
	"fireweed": {"in": "small", "models": ["fireweed"], "size": [0.85, 1.2], "tint": 0.05, "sticky": 5},
	"sunflower": {"in": "small", "models": ["sunflower"], "size": [0.85, 1.12], "tint": 0.03, "sun": 0.55},
	"tulip": {"in": "small", "models": ["tulip"], "colors": [{}, YELLOW_TULIP, ROSE_TULIP, WHITE_TULIP], "size": [0.9, 1.2], "tint": 0.03, "sticky": 3},
	"marigold": {"in": "small", "models": ["marigold"], "colors": [{}, YELLOW_MARIGOLD], "size": [0.9, 1.25], "tint": 0.04, "sticky": 3},
	# grasses, moss and mushrooms
	"grass": {"in": "small", "models": ["grass", "grass", "grass_low"], "size": [0.75, 1.35], "tint": 0.07, "lean": 6.0},
	"grass_low": {"in": "small", "models": ["grass_low"], "size": [0.8, 1.4], "tint": 0.07},
	"grass_tall": {"in": "small", "models": ["grass_tall"], "size": [0.8, 1.25], "tint": 0.07, "lean": 5.0, "sticky": 3},
	"hay": {"in": "small", "models": ["hay"], "size": [0.8, 1.2], "tint": 0.06, "lean": 5.0, "sticky": 8},
	"heather": {"in": "small", "models": ["heather"], "size": [0.75, 1.3], "tint": 0.08, "sticky": 5},
	"glow_caps": {"in": "small", "models": ["glow_caps"], "size": [0.6, 1.25], "tint": 0.03, "lean": 4.0, "sticky": 3},
	"moss": {"in": "small", "models": ["moss"], "size": [0.8, 1.9], "tint": 0.08, "far": 28.0},
	"toadstool": {"in": "small", "models": ["toadstools"], "size": [0.8, 1.5], "tint": 0.03, "sticky": 2, "far": 30.0},
	"cep": {"in": "small", "models": ["ceps"], "size": [0.8, 1.4], "tint": 0.05, "sticky": 2, "far": 26.0},
	"chanterelle": {"in": "small", "models": ["chanterelles"], "size": [0.9, 1.4], "tint": 0.03, "sticky": 4, "far": 26.0},
	# by the water, and in it: these stand on the level of the water
	"reeds": {"in": "water", "models": ["reeds"], "size": [0.85, 1.15], "tint": 0.06},
	"bulrush": {"in": "water", "models": ["bulrush"], "size": [0.85, 1.2], "tint": 0.05},
	"iris": {"in": "water", "models": ["iris"], "size": [0.85, 1.2], "tint": 0.04},
	"lily_pads": {"in": "water", "models": ["lily_pads", "water_lily"], "size": [0.85, 1.35], "tint": 0.05},
	"water_lily": {"in": "water", "models": ["water_lily"], "size": [0.9, 1.3], "tint": 0.03},
	"marsh_marigold": {"in": "small", "models": ["marsh_marigold"], "size": [0.9, 1.3], "tint": 0.04, "sticky": 3},
}


# ------------------------------------------------------------ one plant

## Plants one. Gives back how big it became.
static func put(plants: Planting, kind: String, dir: Vector3, rng: RandomNumberGenerator, how := {}) -> float:
	var words := {}
	var chosen := _choose(kind, rng, how, words)
	var planet: Node3D = plants.world.planet
	if KINDS[kind]["in"] == "water" and not how.has("lift"):
		# It stands on the level of the water, or on the ground where that is higher.
		words["lift"] = maxf(planet.water_level - planet.height(dir), 0.0)
	if KINDS[kind].has("sun") and not how.has("turn"):
		var usual: Basis = planet.upright_basis(dir, planet.plaza_dir)
		var sunward: Basis = planet.upright_basis(dir, plants.world.sun_dir)
		chosen[2] = usual.z.signed_angle_to(sunward.z, dir) + rng.randf_range(-1.0, 1.0) * float(KINDS[kind]["sun"])
	plants.put(chosen[0], dir, chosen[1], chosen[2], words)
	return chosen[1]


## The same for one small plant, but quicker: for those that grow by the thousand when she comes near (carpet()).
static func sow(garden: Node3D, kind: String, dir: Vector3, rng: RandomNumberGenerator, colors := {}) -> void:
	if not _small.has(kind):
		var all: Dictionary = KINDS[kind]
		var reaches := (all["models"] as Array).map(func(name: String) -> float: return float(all.get("far", Garden.usual_reach(name))))
		_small[kind] = [all["models"], float(all["size"][0]), float(all["size"][1]), float(all.get("tint", 0.05)), deg_to_rad(float(all.get("lean", 0.0))), all.get("colors", [{}]), reaches]
	var what: Array = _small[kind]
	var which := rng.randi() % (what[0] as Array).size()
	var name: String = what[0][which]
	if colors.is_empty():
		colors = what[5][rng.randi() % (what[5] as Array).size()]
	var planet: Node3D = garden.world.planet
	var frame: Basis = planet.upright_basis(dir, planet.plaza_dir).rotated(dir, rng.randf() * TAU)
	var lean: float = what[4]
	if lean > 0.0:
		frame = frame.rotated(frame.x, -minf(absf(rng.randfn(0.0, 0.45)), 1.5) * lean)
	var tint: float = what[3]
	garden.add(name, colors, Transform3D(frame * rng.randf_range(what[1], what[2]), planet.ground_point(dir)), Vector2(rng.randf_range(-tint, tint), rng.randf_range(-tint, tint) * 0.6),
			what[6][which], false, garden.tone(name, dir) if colors.is_empty() else Color.WHITE)


static var _small := {}


## A single one as a node of its own, with what is hard in it. For the things that are not one of many.
static func model(kind: String, how := {}, rng: RandomNumberGenerator = null) -> Node3D:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.seed = hash(kind)
	var words := {}
	var chosen := _choose(kind, rng, how, words)
	var node := Node3D.new()
	node.name = kind.to_pascal_case()
	var size := Vector3.ONE * float(chosen[1])
	var through: bool = words["through"] and float(words.get("solid", 0.0)) * size.x < Planting.THICK
	var look := _show(node, chosen[0], words.get("colors", {}))
	look.scale = size
	if through:
		(look.get_child(0) as MeshInstance3D).material_override = Garden.paint("single")
	var hard: Array = words.get("solids", [])
	if float(words.get("solid", 0.0)) > 0.0:
		hard = hard + [["post", words["solid"], words.get("high", 3.0)]]
	if not hard.is_empty():
		var body := StaticBody3D.new()
		body.collision_mask = 0
		for one: Array in Planting.solids(hard, size, chosen[0]):
			var part := CollisionShape3D.new()
			part.shape = one[0]
			part.transform = one[1]
			body.add_child(part)
		node.add_child(body)
		if through:
			body.tree_entered.connect(Garden.let_through.bind(body))
	return node


## The bare look of a model by its own name ("birch_bent"), without its hard parts: a node with two shapes, for things
## that are built of others. `layer`: "near", or "far" for what is always far away.
static func shape(name: String, colors := {}, layer := "near") -> Node3D:
	var node := Node3D.new()
	_show(node, name, colors, layer)
	return node


## A named place on a model, in its own metres: Nature.mark("oak", "seat").
static func mark(name: String, what: String) -> Vector3:
	var at: Array = Garden.mesh(name).get_meta("marks").get(what, [0.0, 0.0, 0.0])
	return Vector3(at[0], at[1], at[2])


## All the places of that name: "fruit" is where each apple hangs, each bunch of a rowan, each berry of a blueberry.
static func marks(name: String, what: String) -> PackedVector3Array:
	var at: Array = Garden.mesh(name).get_meta("marks").get(what, [])
	var all := PackedVector3Array()
	for i in range(0, at.size() - 2, 3):
		all.append(Vector3(at[i], at[i + 1], at[i + 2]))
	return all


static func _show(node: Node3D, name: String, colors := {}, layer := "near") -> Node3D:
	var look := Node3D.new()
	node.add_child(look)
	var near := MeshInstance3D.new()
	near.mesh = Garden.mesh(name, colors, layer)
	near.material_override = Garden.paint(layer)
	look.add_child(near)
	if load("res://models/%s.res" % name).has_meta("shade"):
		near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var shade := MeshInstance3D.new()
		shade.mesh = Garden.mesh(name, {}, "shade")
		shade.material_override = Garden.paint("shade")
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		look.add_child(shade)
	return look


## [model, size, turn] for one of a kind, and in `words` what planting.gd needs to know.
static func _choose(kind: String, rng: RandomNumberGenerator, how: Dictionary, words: Dictionary) -> Array:
	var what: Dictionary = KINDS[kind]
	var models: Array = what["models"]
	var name: String = models[rng.randi() % models.size()]
	var size := rng.randf_range(what["size"][0], what["size"][1])
	var turn := rng.randf() * TAU
	var tint: float = what.get("tint", 0.05)
	words["tint"] = Vector2(rng.randf_range(-tint, tint), rng.randf_range(-tint, tint) * 0.6)
	var lean := absf(rng.randfn(0.0, 0.45)) * float(what.get("lean", 0.0))
	if lean > 0.0:
		words["tilt"] = minf(lean, float(what["lean"]) * 1.5)
	if what.has("colors"):
		words["colors"] = what["colors"][rng.randi() % what["colors"].size()]
	for word: String in ["solid", "solids", "high", "shadow"]:
		if what.has(word):
			words[word] = what[word]
	words["room"] = float(what.get("room", 0.5)) * 1.3
	words["through"] = what["in"] == "wood" or what["in"] == "bush" or what.has("through")
	if what["in"] == "small" or what["in"] == "water":
		words["far"] = what.get("far", Garden.usual_reach(name))
		words["shadow"] = false
	elif what.has("far"):
		words["far"] = what["far"]
	var own: Dictionary = words.get("colors", {})
	words.merge(how, true)
	if words.get("colors", {}).values().has([]):
		words["colors"] = own.merged(words["colors"], true)  # (PICKED: as it is, but without its berries)
	return [how.get("shape", name), float(how.get("size", size)), float(how.get("turn", turn))]


# ------------------------------------------------------------ many of them

## A wood: round `middle`, `radius` metres wide on each side. `mix` tells what grows there, kind -> parts. The big trees
## come first and take their room, about `gap` metres from each other, closer in some places and with clearings in
## others; the edge has young ones. Kinds keep together in groups. Then bushes, stones and stumps find a place between
## them, and what is small grows in the shade at their feet. Nothing stands within `from_road` metres of a road.
## Gives back where the trees are. `may(dir)`, if there is one, tells whether something may stand there.
static func grove(world: Node3D, plants: Planting, middle: Vector3, radius: float, mix: Dictionary, gap: float, rng: RandomNumberGenerator,
		from_road := 1.5, may := Callable()) -> Array[Vector3]:
	var here := Frame.new(world, middle, rng)
	var trees := {}
	var middles := {}
	var small := {}
	for kind: String in mix:
		var where: String = KINDS[kind]["in"]
		(trees if where == "wood" else small if where == "small" or where == "water" else middles)[kind] = _parts(mix, kind)
	var taken := Spots.new(maxf(gap, 1.5))
	var planted: Array[Vector3] = []
	var feet: Array[Vector2] = []

	# The trees: those that want the most room first.
	var order := trees.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return KINDS[a]["room"] > KINDS[b]["room"])
	var all := 0.0
	for kind: String in trees:
		all += trees[kind] * pow(maxf(KINDS[kind]["room"], 0.3), 2.0)
	var space := PI * radius * radius * 0.62 / (gap * gap)
	for kind: String in order:
		var own: float = maxf(KINDS[kind]["room"], 0.3)
		var wanted := maxi(roundi(space * trees[kind] / maxf(all, 0.01)), 1)
		var done := 0
		var full := 16 + wanted * 2  # so many places in a row are tried in vain: there is no room left for this kind
		var missed := 0
		for attempt in wanted * 14:
			missed += 1
			if done >= wanted or missed > full:
				break
			var at := here.somewhere(radius)
			var edge := at.length() / radius
			if edge > here.rim(at):
				continue
			var thick := here.much(at, 0)
			if thick < 0.24 or here.much(at, 1 + order.find(kind)) < 0.34 + 0.2 * rng.randf():
				continue  # a clearing, or a place of another kind
			var young := smoothstep(0.55, 1.0, edge)
			var room := gap * own * (1.22 - 0.5 * thick) * (1.0 - 0.25 * young)
			if taken.near(at, room * 0.5):
				continue
			var dir := here.dir(at)
			if may.is_valid() and not may.call(dir) or not here.is_open(at, dir, from_road + float(KINDS[kind].get("solid", 0.0))):
				continue
			var sizes: Array = KINDS[kind]["size"]
			var how := {"size": lerpf(sizes[0], sizes[1], clampf(rng.randf() * 0.75 + 0.25 - 0.45 * young, 0.0, 1.0))}
			how.merge(_how(mix, kind), true)
			put(plants, kind, dir, rng, how)
			taken.add(at, room * 0.5)
			planted.append(dir)
			feet.append(at)
			done += 1
			missed = 0

	# One part of the others is as many as one part of the trees. (Without trees: as many as there is room for.)
	var parts := 0.0
	for kind: String in trees:
		parts += trees[kind]
	if trees.is_empty():
		for kind: String in middles:
			parts += middles[kind]
	var one := (planted.size() if not planted.is_empty() else roundi(space)) / maxf(parts, 0.01)
	for kind: String in middles:
		var own: float = KINDS[kind]["room"]
		var wanted := _share(middles[kind] * one, rng)
		var done := 0
		for attempt in wanted * 20:
			if done >= wanted:
				break
			# Bushes stand at the edge or beside a tree, stones and stumps anywhere.
			var at := here.somewhere(radius * 1.04)
			if not feet.is_empty() and rng.randf() < (0.6 if KINDS[kind]["in"] == "bush" else 0.3):
				at = feet[rng.randi() % feet.size()] + Vector2.from_angle(rng.randf() * TAU) * (1.0 + own + rng.randf() * gap * 0.4)
			if at.length() > radius * 1.08 or taken.near(at, own * 1.5 + 0.35):
				continue
			var dir := here.dir(at)
			if may.is_valid() and not may.call(dir) or not here.is_open(at, dir, from_road + own):
				continue
			put(plants, kind, dir, rng, _how(mix, kind))
			taken.add(at, own * 1.5 + 0.35)
			done += 1

	# What is small grows in groups, most of it near the trees.
	for kind: String in small:
		_strew(world, plants, here, kind, _share(small[kind] * one * _some(), rng), radius, feet, rng, from_road * 0.4, _how(mix, kind))
	return planted


static func _strew(world: Node3D, plants: Planting, here: Frame, kind: String, wanted: int, radius: float, feet: Array[Vector2], rng: RandomNumberGenerator, from_road: float,
		how: Dictionary) -> void:
	var together: int = KINDS[kind].get("sticky", 2)
	var done := 0
	for attempt in wanted * 8:
		if done >= wanted:
			break
		var heart := here.somewhere(radius)
		if not feet.is_empty() and rng.randf() < 0.75:
			heart = feet[rng.randi() % feet.size()] + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.5, 1.9)
		if heart.length() / radius > here.rim(heart) + 0.06:
			continue
		for k in mini(rng.randi_range(maxi(together / 2, 1), together + 1), wanted - done):
			var at := heart + Vector2.from_angle(rng.randf() * TAU) * sqrt(float(k)) * rng.randf_range(0.28, 0.42)
			var dir := here.dir(at)
			if not here.is_plantable(at, dir, from_road):
				continue
			put(plants, kind, dir, rng, how)
			done += 1


## Flowers (and grass) that grow together: thickly in the middle, `thick` in a square metre, and thinly at the edges.
## The first kind of `mix` has the middle, the others weave into it in patches of their own.
static func drift(world: Node3D, plants: Planting, middle: Vector3, radius: float, mix: Dictionary, rng: RandomNumberGenerator, thick := 3.0, from_road := 0.25) -> void:
	var here := Frame.new(world, middle, rng)
	var kinds := mix.keys()
	var most := 0.0
	for kind: String in kinds:
		most = maxf(most, _parts(mix, kind))
	# It is longer one way than the other, and bent.
	var long := Vector2.from_angle(rng.randf() * TAU)
	var ratio := rng.randf_range(1.0, 1.55)
	var bow := rng.randf_range(-0.28, 0.28)
	var step := 1.0 / sqrt(maxf(thick * _some(), 0.01))
	var many := ceili(radius * 1.3 / step)
	for i in range(-many, many + 1):
		for j in range(-many, many + 1):
			var at := Vector2(i + rng.randf_range(-0.46, 0.46), j + rng.randf_range(-0.46, 0.46)) * step
			var a := at.dot(long)
			var b := at.dot(long.orthogonal())
			b += bow * a * a / radius
			var out := Vector2(a / ratio, b * ratio).length() / radius + (here.much(at, 0) - 0.5) * 0.45
			if rng.randf() > 1.0 - smoothstep(0.42, 1.0, out):
				continue
			var kind: String = kinds[0]
			var best := -1.0
			for k in kinds.size():
				var here_much := here.much(at * 1.7, 1 + k) * (0.55 + 0.45 * _parts(mix, kinds[k]) / most) + (0.10 * (1.0 - out) if k == 0 else 0.0) + rng.randf() * 0.13
				if here_much > best:
					best = here_much
					kind = kinds[k]
			var dir := here.dir(at)
			if not here.is_plantable(at, dir, from_road):
				continue
			put(plants, kind, dir, rng, _how(mix, kind))


## The shores within `radius` metres of `middle`: here a group of reeds, there irises, marsh marigolds or stones, leaves of
## water lilies further out, and most of the shore left open between them. `most`: how much of it may be grown over.
static func shore(world: Node3D, plants: Planting, middle: Vector3, radius: float, rng: RandomNumberGenerator,
		mix := {"reeds": 3, "bulrush": 2, "iris": 3, "marsh_marigold": 2, "stone": 2, "water_lily": 2}, most := 0.36, from_road := 1.6) -> void:
	var here := Frame.new(world, middle, rng)
	var planet: Node3D = world.planet
	# Where the water begins: places about half a metre from each other.
	var edge: Array[Vector2] = []
	var near_edge := Spots.new(0.5)
	var step := 0.45
	var many := ceili(radius / step)
	for i in range(-many, many + 1):
		for j in range(-many, many + 1):
			var at := Vector2(i, j) * step
			if at.length() > radius:
				continue
			var bank := here.near(at)
			if bank.y > 0.7 or bank.w < -1.8:
				continue  # dry land, or out on the water
			var depth: float = planet.water_depth(here.dir(at))
			if depth > 0.02 and depth < 0.30 and not near_edge.near(at, 0.24):
				near_edge.add(at, 0.24)
				edge.append(at)
	if edge.is_empty():
		return
	var length := edge.size() * 0.55
	var free := length * most
	var groups := Spots.new(2.0)
	for attempt in edge.size() * 3:
		if free <= 0.5:
			break
		var at := edge[rng.randi() % edge.size()]
		var wide := minf(rng.randf_range(0.7, 1.7), free * 0.5)
		if groups.near(at, wide + 1.3):
			continue
		var dir := here.dir(at)
		if planet.path_distance(dir) < from_road or world.is_taken(dir) or not _bridge_far(world, dir, 4.6):
			continue
		groups.add(at, wide + 1.3)
		free -= wide * 2.0
		_shore_group(world, plants, here, at, wide, _pick(mix, rng), mix, rng)


static func _shore_group(world: Node3D, plants: Planting, here: Frame, middle: Vector2, wide: float, main: String, mix: Dictionary, rng: RandomNumberGenerator) -> void:
	var planet: Node3D = world.planet
	var thick: float = {"reeds": 3.4, "bulrush": 3.2, "iris": 3.6, "marsh_marigold": 3.0, "stone": 0.7, "water_lily": 1.1, "lily_pads": 1.1}.get(main, 2.6)
	var taken := Spots.new(1.0)
	for attempt in ceili(PI * wide * wide * thick * 2.4):
		var off := Vector2.from_angle(rng.randf() * TAU) * wide * sqrt(rng.randf())
		if rng.randf() < smoothstep(0.55, 1.05, off.length() / wide):
			continue
		var at := middle + off
		var kind := main
		if rng.randf() < 0.18:
			kind = "iris" if main == "reeds" or main == "bulrush" else "pebbles" if main == "stone" else "grass_tall"
			if kind == "iris" and not mix.has("iris"):
				continue
		var dir := here.dir(at)
		if world.is_taken(dir) or planet.path_distance(dir) < 1.0:
			continue
		var depth: float = planet.water_depth(dir)
		var fits: bool
		var room := 0.26
		match kind:
			"reeds", "bulrush":
				fits = depth > 0.04 and depth < 0.55
			"iris":
				fits = depth < 0.22 and planet.bank_distance(dir) < 0.0
			"water_lily", "lily_pads":
				room = 0.62
				# Further out than the others.
				var away := planet.offset_dir(dir, here.east, here.south, Vector2.ZERO) as Vector3
				for push in 5:
					if planet.water_depth(away) > 0.5:
						break
					away = (away + (here.deeper(away) - away) * 1.0).normalized()
				dir = away
				at = here.flat(away)
				fits = planet.water_depth(dir) > 0.35
			"stone":
				room = 0.55
				fits = depth < 0.25 and planet.bank_distance(dir) < 0.6
			_:
				fits = depth <= 0.0 and planet.bank_distance(dir) < 0.9
		if not fits or taken.near(at, room):
			continue
		taken.add(at, room)
		put(plants, kind, dir, rng, _how(mix, kind))


## Grass and flowers along the edges of the roads within `radius` metres of `middle`: in tufts and patches, not in a row.
static func verge(world: Node3D, plants: Planting, middle: Vector3, radius: float, rng: RandomNumberGenerator,
		mix := {"grass": 8, "grass_tall": 2, "daisy": 2, "buttercup": 1, "clover": 1, "dandelion": 2}, thick := 3.0) -> void:
	var here := Frame.new(world, middle, rng)
	# Square by square, for a road touches only a few of them.
	var wide := 4.0
	var row := maxi(roundi(wide * sqrt(thick * _some())), 1)
	var step := wide / row
	var many := ceili(radius / wide)
	var reach: float = 1.5 + world.planet.PATH_HALF_WIDTH + wide * 0.74
	for i in range(-many, many):
		for j in range(-many, many):
			var corner := Vector2(i, j) * wide
			var heart := corner + Vector2(wide, wide) * 0.5
			if heart.length() > radius + wide * 0.71 or world.planet.path_distance(here.dir(heart)) > reach:
				continue
			for k in row * row:
				var at := corner + Vector2(k % row + rng.randf_range(0.04, 0.96), k / row + rng.randf_range(0.04, 0.96)) * step
				if at.length() > radius:
					continue
				var dir := here.dir(at)
				var kind := beside_road(world, dir, here, at, mix, rng)
				if kind != "":
					put(plants, kind, dir, rng, _how(mix, kind))


## What grows beside a road at `dir`, or "" (it is not beside one, or there is a gap in the grass).
static func beside_road(world: Node3D, dir: Vector3, here: Frame, at: Vector2, mix: Dictionary, rng: RandomNumberGenerator) -> String:
	var chance := rng.randf()
	var much := smoothstep(0.30, 0.62, here.much(at * 1.4, 0)) * 1.15
	if chance > much:
		return ""
	var off: float = world.planet.path_distance(dir) - world.planet.PATH_HALF_WIDTH
	if off < 0.06 or off > 1.5 or chance > much * (1.0 - smoothstep(0.35, 1.5, off)):
		return ""
	if not world.is_plantable(dir, 0.0) or world.is_taken(dir) or not _bridge_far(world, dir, 4.4):
		return ""
	var best := ""
	var most := 0.0
	var k := 1
	for kind: String in mix:
		var score := (here.much(at * 1.9, k) + rng.randf() * 0.5) * pow(_parts(mix, kind), 0.4)
		if score > most:
			most = score
			best = kind
		k += 1
	return best


## Small plants everywhere, about `thick` in each square metre. `choose(dir, rng)` is asked for each place, when she comes
## near it for the first time, what grows there: a name from KINDS or "". It has to be quick: a thousand places are
## asked in a second when she runs. The places keep off roads and water by themselves; `from_road`: how far from them.
## They grow in patches with open ground between them (`patches` 0: evenly everywhere).
static func carpet(plants: Planting, thick: float, choose: Callable, from_road := 0.95, how := {}, patches := 0.85) -> void:
	var world: Node3D = plants.world
	var garden: Node3D = Garden.of(world)
	var most := thick * _some() * (1.0 + 1.5 * patches)
	var step := 1.0 / sqrt(most)
	plants.grow_later(func(middle: Vector3, wide: float, rng: RandomNumberGenerator) -> Callable:
		var here := Frame.new(world, middle, rng)
		var mine: int = garden.piece_of(middle)
		var many := ceili(wide / step)
		var row := [-many]
		# One row each time, so that no frame has too much to do.
		return func() -> bool:
			for j in range(-many, many + 1):
				var at := Vector2(row[0] + rng.randf_range(-0.48, 0.48), j + rng.randf_range(-0.48, 0.48)) * step
				var dir := here.dir(at)
				if patches > 0.0 and rng.randf() > 1.0 - patches * (1.0 - smoothstep(0.50, 0.66, patch(dir))):
					continue
				if garden.piece_of(dir) != mine:
					continue
				var kind: String = choose.call(dir, rng)
				if kind != "" and here.is_plantable(at, dir, from_road):
					if how.is_empty() and KINDS[kind]["in"] == "small":
						sow(garden, kind, dir, rng)
					else:
						put(plants, kind, dir, rng, how)
			row[0] += 1
			return row[0] <= many)


static var _patches: FastNoiseLite

## Patches about `wide` metres across that cover the planet like the spots of a cow: between 0 and 1, most often near the
## middle. The same place always gives the same number, and another `which` gives other patches: for choosing what grows
## where, as in Nature.patch(dir, 8.0, 1) > 0.6.
static func patch(dir: Vector3, wide := 4.5, which := 0) -> float:
	if _patches == null:
		_patches = FastNoiseLite.new()
		_patches.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_patches.fractal_type = FastNoiseLite.FRACTAL_NONE
		_patches.frequency = 1.0
	return 0.5 + 0.5 * _patches.get_noise_3dv(dir * (60.0 * 0.62 / wide) + Vector3(17.0, 5.0, 11.0) * which)


## One of a kind at every step along a line of places: sunflowers by a fence, tulips round a fountain, an avenue of
## lindens. `gap` metres from one to the next. `kind` may be a list: they take turns. Nothing grows on a road or in water.
static func line(plants: Planting, kind: Variant, places: Array, gap: float, rng: RandomNumberGenerator, how := {}, wobble := 0.12) -> void:
	var world: Node3D = plants.world
	var planet: Node3D = world.planet
	var kinds: Array = kind if kind is Array else [kind]
	var left := gap * 0.5
	var many := 0
	for i in range(1, places.size()):
		var a: Vector3 = places[i - 1]
		var b: Vector3 = places[i]
		var long: float = planet.arc(a, b)
		if long < 0.01:
			continue
		var aside: Vector3 = a.cross(b).normalized() / planet.ground_radius
		while left < long:
			var dir: Vector3 = (a.slerp(b, left / long) + aside * rng.randf_range(-1.0, 1.0) * wobble * gap).normalized()
			var name: String = kinds[many % kinds.size()]
			if planet.path_distance(dir) > 0.1 and planet.bank_distance(dir) > 0.1:
				put(plants, name, dir, rng, how)
			many += 1
			left += gap * rng.randf_range(1.0 - wobble, 1.0 + wobble)
		left -= long


## A flower bed: rows of flowers on a rectangle of `size` metres (x along the side that faces `toward`), each row of one
## kind, the lowest in front if `kinds` begins with it. `gap` metres between them. (The earth and its edge are yours.)
static func bed(plants: Planting, middle: Vector3, toward: Vector3, size: Vector2, kinds: Array, rng: RandomNumberGenerator, gap := 0.34, how := {}) -> void:
	var planet: Node3D = plants.world.planet
	var frame: Basis = planet.upright_basis(middle, toward)
	var rows := maxi(roundi(size.y / gap), 1)
	var many := maxi(roundi(size.x / gap), 1)
	for j in rows:
		var kind: String = kinds[clampi(j * kinds.size() / rows, 0, kinds.size() - 1)]
		for i in many:
			var x := (i + 0.5 + (0.25 if j % 2 == 0 else -0.25)) / many - 0.5
			var y := 0.5 - (j + 0.5) / rows
			var at := Vector2(x * size.x + rng.randf_range(-0.12, 0.12) * gap, -y * size.y + rng.randf_range(-0.12, 0.12) * gap)
			put(plants, kind, planet.offset_dir(middle, frame.x, frame.z, at), rng, how)


## A hedge along a line of places (corners are allowed). It has a gap where a road goes through.
static func hedge(world: Node3D, plants: Planting, places: Array, rng: RandomNumberGenerator, high := 1.0, gap := 0.9) -> void:
	var planet: Node3D = world.planet
	for i in range(1, places.size()):
		var a: Vector3 = places[i - 1]
		var b: Vector3 = places[i]
		var long: float = planet.arc(a, b)
		var many := maxi(roundi(long / 1.12), 1)
		for k in many:
			var dir := a.slerp(b, (k + 0.5) / many)
			if planet.path_distance(dir) < planet.PATH_HALF_WIDTH + gap:
				continue
			# Its length lies along the line.
			var ahead: Basis = planet.upright_basis(dir, b)
			var usual: Basis = planet.upright_basis(dir, planet.plaza_dir)
			var turn := usual.x.signed_angle_to(ahead.z, dir) + (PI if rng.randf() < 0.5 else 0.0)
			plants.put("hedge", dir, Vector3(long / many / 1.2 * 1.04, high * rng.randf_range(0.97, 1.03), rng.randf_range(0.95, 1.06)), turn,
					{"solids": [["slab", Vector3(0.0, 0.45, 0.0), Vector3(1.2, 0.95, 0.62)]], "room": 0.6, "through": true, "tint": Vector2(rng.randf_range(-0.03, 0.03), 0.0)})


# ------------------------------------------------------------ helpers

## True if something big may stand at `dir`: not on a road, in water, on the rails or at a station.
static func is_open(world: Node3D, dir: Vector3, from_road: float) -> bool:
	return world.is_open(dir, from_road) if world.has_method("is_open") else world.is_free(dir, 0.0, from_road)


## How much of what is small and grows by itself is planted: less in the browser and on slow machines.
static func _some() -> float:
	return 0.62 if Controls.light else 1.0


static func _bridge_far(world: Node3D, dir: Vector3, metres: float) -> bool:
	var bridges: Variant = world.get("bridges")
	if bridges != null:
		for bridge: Vector3 in bridges:
			if world.planet.arc(dir, bridge) < metres:
				return false
	return true


static func _parts(mix: Dictionary, kind: String) -> float:
	return float(mix[kind][0]) if mix[kind] is Array else float(mix[kind])


static func _how(mix: Dictionary, kind: String) -> Dictionary:
	return mix[kind][1] if mix.get(kind) is Array else {}


## A whole number near `much`, by chance the one above or below it.
static func _share(much: float, rng: RandomNumberGenerator) -> int:
	return floori(much) + (1 if rng.randf() < much - floorf(much) else 0)


## One of the kinds of a mix, by its parts.
static func _pick(mix: Dictionary, rng: RandomNumberGenerator) -> String:
	var all := 0.0
	for kind: String in mix:
		all += _parts(mix, kind)
	var left := rng.randf() * all
	for kind: String in mix:
		left -= _parts(mix, kind)
		if left <= 0.0:
			return kind
	return mix.keys()[-1]


## The ground round a place as a flat map in metres, with a pattern of its own of denser and thinner places.
class Frame:
	var middle: Vector3
	var east: Vector3
	var south: Vector3
	var _world: Node3D
	var _planet: Node3D
	var _rng: RandomNumberGenerator
	var _noise := FastNoiseLite.new()
	var _squares := {}  # how far it is to the nearest road and water from the middle of each square of 2 metres
	var _blocks := {}   # and of 8 metres: most of the ground is far from both
	var _floors: Array = []  # the houses near here that she can walk into: nothing grows through their floors

	func _init(world: Node3D, at: Vector3, rng: RandomNumberGenerator) -> void:
		_world = world
		_planet = world.planet
		_rng = rng
		middle = at
		var frame: Basis = _planet.upright_basis(at, _planet.plaza_dir)
		east = frame.x
		south = frame.z
		_noise.seed = rng.randi() % 100000
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_noise.fractal_type = FastNoiseLite.FRACTAL_NONE
		_noise.frequency = 0.085
		if world.get("floors") != null:
			_floors = world.floors.filter(func(house: Array) -> bool: return at.angle_to(house[0]) < 0.6)

	func dir(at: Vector2) -> Vector3:
		return _planet.offset_dir(middle, east, south, at)

	func flat(place: Vector3) -> Vector2:
		var ground: float = _planet.ground_radius
		var away := acos(clampf(place.dot(middle), -1.0, 1.0)) * ground
		var off := Vector2(place.dot(east), place.dot(south))
		return off.normalized() * away if off.length() > 0.00001 else Vector2.ZERO

	## At least so far is it from here to the nearest road (x) and to the nearest water (y), and at most so far (z, w).
	func near(at: Vector2) -> Vector4:
		var block := Vector2i((at * 0.125).floor())
		var centre := (Vector2(block) + Vector2(0.5, 0.5)) * 8.0
		if not _blocks.has(block):
			var there := dir(centre)
			_blocks[block] = minf(minf(_planet.path_distance(there), _planet.bank_distance(there)), _planet.NEAR)
		var clear: float = _blocks[block] - at.distance_to(centre) * 1.04
		if clear > 4.0:
			return Vector4(clear, clear, 1000.0, 1000.0)
		var square := Vector2i((at * 0.5).floor())
		var heart := (Vector2(square) + Vector2(0.5, 0.5)) * 2.0
		if not _squares.has(square):
			var place := dir(heart)
			_squares[square] = Vector2(_planet.path_distance(place), _planet.bank_distance(place))
		var known: Vector2 = _squares[square]
		var off := at.distance_to(heart) * 1.04 + 0.02
		return Vector4(known.x - off, known.y - off, known.x + off, known.y + off)

	func road_from(at: Vector2) -> float:
		return near(at).x

	## world.is_plantable() and not world.is_taken(), but quick: what is far from all roads and waters is known for
	## whole squares. `place` is dir(at).
	func is_plantable(at: Vector2, place: Vector3, from_road: float) -> bool:
		if _planet.cube_edge <= 0.0:
			var far := near(at)
			if far.z < from_road or far.w < 0.4:
				return false
			if far.x > from_road and far.y > 0.4:
				return _planet.track_distance(place) > 1.5 and not _world.is_taken(place) and not on_floor(place)
		return _world.is_plantable(place, from_road) and not _world.is_taken(place)

	## True in a house she can walk into.
	func on_floor(place: Vector3) -> bool:
		for house: Array in _floors:
			if place.dot(house[0]) > house[1]:
				var at: Vector3 = _planet.ground_point(place) * (house[2] as Node3D).transform
				if house[2].covers(Vector2(at.x, at.z)):
					return true
		return false

	## The same for something big.
	func is_open(at: Vector2, place: Vector3, from_road: float) -> bool:
		var far := Vector4.ZERO
		if _planet.cube_edge <= 0.0:
			far = near(at)
			if far.z < from_road or far.w < 1.2:
				return false
		if _world.is_taken(place):
			return false
		if far.x > from_road and far.y > 1.2 and _world.has_method("is_shut"):
			return not _world.is_shut(place)
		return _world.is_open(place, from_road) if _world.has_method("is_open") else _world.is_free(place, 0.0, from_road)

	func somewhere(radius: float) -> Vector2:
		return Vector2.from_angle(_rng.randf() * TAU) * radius * sqrt(_rng.randf())

	## 0 to 1: how much of the thing number `which` there is here.
	func much(at: Vector2, which: int) -> float:
		return clampf(_noise.get_noise_2d(at.x + which * 137.0, at.y - which * 71.0) * 0.75 + 0.5, 0.0, 1.0)

	## Where a wood ends, as a part of its radius: its edge is not a circle.
	func rim(at: Vector2) -> float:
		var way := at.normalized() * 9.0
		return 0.86 + 0.22 * _noise.get_noise_2d(way.x + 911.0, way.y)

	## A step of half a metre from `place` to where the water is deeper.
	func deeper(place: Vector3) -> Vector3:
		var best := place
		var most := -1.0
		for k in 8:
			var way := Vector2.from_angle(k * TAU / 8.0) * 0.5
			var next: Vector3 = _planet.offset_dir(place, (east - place * east.dot(place)).normalized(), (south - place * south.dot(place)).normalized(), way)
			var depth: float = _planet.water_depth(next)
			if depth > most:
				most = depth
				best = next
		return best


## Places on such a map, each with room around it, sorted so that asking for the nearest is quick.
class Spots:
	var _cell: float
	var _cells := {}
	var _widest := 0.0

	func _init(cell: float) -> void:
		_cell = cell

	func add(at: Vector2, room: float) -> void:
		var key := Vector2i((at / _cell).floor())
		if not _cells.has(key):
			_cells[key] = PackedVector3Array()
		_cells[key].append(Vector3(at.x, at.y, room))
		_widest = maxf(_widest, room)

	## True if something else is so near that the two would not have their room.
	func near(at: Vector2, room: float) -> bool:
		var reach := Vector2.ONE * (room + _widest)
		var from := Vector2i(((at - reach) / _cell).floor())
		var to := Vector2i(((at + reach) / _cell).floor())
		for x in range(from.x, to.x + 1):
			for y in range(from.y, to.y + 1):
				var key := Vector2i(x, y)
				if _cells.has(key):
					for one: Vector3 in _cells[key]:
						if Vector2(one.x, one.y).distance_to(at) < room + one.z:
							return true
		return false


# ------------------------------------------------------------ for the studio

## Several side by side: --make=res://scripts/nature.gd:row --with=oak,birch:far --row
static func row(a := "", b := "", c := "", d := "", e := "", f := "", g := "", h := "", i := "", j := "", k := "", l := "") -> Dictionary:
	var all := {}
	for kind: String in [a, b, c, d, e, f, g, h, i, j, k, l]:
		if kind != "":
			var words := kind.split(":")
			var name := words[0] if ResourceLoader.exists("res://models/%s.res" % words[0]) else String(KINDS[words[0]].models[0])
			all[kind] = shape(name, {}, words[1] if words.size() > 1 else "near")
	return all
