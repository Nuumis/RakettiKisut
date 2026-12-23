extends Node3D
## The open country of the home planet: all that grows between the places with a name (home_planet.gd AREAS), by day and
## by night. home_planet.gd builds it last, so it knows what stands already.
##
## It is made in six steps, each from a table below:
##   WOODS      woods, copses, fields and clearings. Each has a floor of its own colour (planet.gd covers, laid before the
##              ground is made: lay_floors()), and the trees of its sort (SORTS).
##   SIGHTS     what one walks toward: a lone oak, a rock like a sleeping bear, an avenue ... Others may lead to them
##              (treasure maps, stories): world.get_node("Wild").sight("oak") is where it stands.
##   COMPANIES  three to seven things that keep together, a big one, middle ones, small ones, with calm ground between them.
##   rivers     reeds, irises and willows along the banks, more than half of them left open.
##   the night  what shines there: mushrooms like street lamps along the road (LAMPS), very old ones like landmarks (GIANTS), a
##              ring of mushrooms that sound when she hops on them (spring_mushrooms.gd), the ring where gnomes dance (GNOMES,
##              gnomes.gd), pools of painted light, and fireflies (FIREFLIES, fireflies.gd).
##   the carpet grass and flowers everywhere, which grow only when she comes near (garden.gd). What grows where: LANDS for the
##              open ground, FLOOR for the woods. More of it at the edges of roads and along the railway.
##
## What lives here is shy: gnomes and the tit in its house hide when she comes running, and come out when she stands still.
##
## Nothing of it stands on a road, in water, on rails, or within an area; only the grass goes on into the areas, short and thin,
## so that they have no hard edge. An area that wants none at all adds itself to world.mown: [where, metres].

const Pal := preload("res://scripts/pal.gd")
const Nature := preload("res://scripts/nature.gd")
const Planting := preload("res://scripts/planting.gd")
const Garden := preload("res://scripts/garden.gd")
const Props := preload("res://scripts/props.gd")
const BirdBox := preload("res://scripts/bird_box.gd")
const Mat := preload("res://scripts/mat.gd")
const Lit := preload("res://scripts/props/lit.gd")
const Fireflies := preload("res://scripts/fireflies.gd")
const SpringMushrooms := preload("res://scripts/spring_mushrooms.gd")
const Gnomes := preload("res://scripts/gnomes.gd")
const TreeSwing := preload("res://scripts/tree_swing.gd")
const Touchable := preload("res://scripts/touchable.gd")
const Cairn := preload("res://scripts/cairn.gd")

var world
var plants: Planting
var _garden: Node3D

# ------------------------------------------------------------ the floors

enum { FIELD, BIRCH, LEAFY, HEATH, STORM, SPRUCE, MAGIC, NIGHT }

## What the ground of each looks like: colours, colours of its patches, how much is patches, how ragged its edge is (metres).
const FLOORS := [
	[Pal.HAY, Pal.HAY_PATCH, 0.50, 2.4],
	[Pal.GROVE, Pal.GROVE_PATCH, 0.35, 3.0],
	[[Color("7dbb7c"), Color("4d9062")], [Color("9acb7e"), Color("66a468")], 0.35, 3.0],
	[[Color("a9c48c"), Color("7b9d6c")], [Color("cdb08f"), Color("a08567")], 0.32, 2.6],
	[[Color("b4cd86"), Color("83a568")], [Color("bfa06c"), Color("91764c")], 0.36, 3.0],
	[Pal.WOOD_MOSS, Pal.WOOD_FLOOR, 0.40, 3.0],
	[Pal.MAGIC_MOSS, Pal.MAGIC_PATCH, 0.40, 3.0],
	[[Color("5f9a7e"), Color("3c6c60")], [Color("6d86a8"), Color("475c80")], 0.36, 3.0],
]

## What stands in each sort of wood: its floor, how near its trees are to each other (metres), and what grows there, in parts.
const SORTS := {
	"field": [FIELD, 0.0, {}],
	"birch": [BIRCH, 2.8, {"birch": 11, "rowan": 1.5, "sapling": 3, "bush": 1.5, "stone": 1.2, "log": 0.3}],
	"leafy": [LEAFY, 3.4, {"linden": 2.5, "young_oak": 4, "birch": 2, "rowan": 2, "sapling": 2.5, "raspberry": 2.5, "bush": 3, "stone": 1, "stump": 0.5}],
	"pine": [HEATH, 3.8, {"pine": 9, "young_spruce": 1.2, "juniper": 4, "boulder": 1.2, "stone": 2}],
	"storm": [STORM, 4.0, {"sapling": 7, "young_spruce": 3, "root_plate": 1.8, "log": 2.2, "stump": 3, "raspberry": 4.5, "stone": 1}],
	"spruce": [SPRUCE, 2.6, {"tall_spruce": 7, "spruce": 9, "young_spruce": 5, "birch": 0.8, "boulder": 1.2, "stone": 1.6, "stump": 1, "root_plate": 0.4, "log": 0.5}],
	"orchard": [LEAFY, 4.2, {"apple": 5, "apple_blossom": 4, "bush": 1.5, "stone": 1}],
	"magic": [MAGIC, 4.3, {"magic_tree": 8, "sapling": [2, {"colors": Nature.MAGIC_GREEN}], "stone": 1.6, "stump": 0.6}],
	"night": [NIGHT, 2.8, {"tall_spruce": 7, "spruce": 9, "young_spruce": 5, "boulder": 1, "stone": 1.6, "stump": 0.6, "log": 0.5}],
	"silver": [NIGHT, 2.9, {"birch": 11, "young_spruce": 2, "bush": 1.2, "stone": 1.5}],
}

## The woods, fields and clearings: which sort, where its middle is and how far it reaches, in metres. By day measured
## from the middle of the village (x east, y south, as in home_planet.gd), by night from the middle of the night town.
const WOODS := [
	# north, on the way to the spruce forest and behind it
	["birch", Vector2(-9.5, -30.0), 4.6], ["spruce", Vector2(8.6, -36.2), 4.0], ["spruce", Vector2(-17.0, -37.0), 4.4],
	["spruce", Vector2(17.0, -52.0), 5.6], ["leafy", Vector2(27.0, -54.0), 6.0], ["spruce", Vector2(20.0, -70.0), 8.0],
	["spruce", Vector2(-4.0, -87.0), 9.5], ["spruce", Vector2(17.0, -89.0), 9.0], ["spruce", Vector2(-24.0, -81.0), 9.0],
	["birch", Vector2(-31.0, -66.0), 6.0],
	# north-east: where the storm went, and round the birch grove
	["storm", Vector2(34.0, -62.0), 8.0], ["birch", Vector2(46.0, -54.0), 7.0], ["leafy", Vector2(59.0, -50.0), 7.0], ["spruce", Vector2(43.0, -72.0), 8.0],
	["birch", Vector2(74.0, -34.0), 7.0], ["spruce", Vector2(66.0, -64.0), 8.0],
	# between the park, the birches and the mill: the field with the lone oak, and the poppy field across the river
	["field", Vector2(43.0, -12.0), 6.4], ["field", Vector2(28.6, -11.6), 4.4],
	# east of the mill
	["leafy", Vector2(76.0, -10.0), 7.0], ["pine", Vector2(82.0, -22.0), 7.0], ["spruce", Vector2(92.0, -4.0), 8.0], ["birch", Vector2(92.0, -36.0), 7.5],
	# south-east: the pine heath on the way to the camp, and on along the shore
	["pine", Vector2(48.0, 24.4), 5.6], ["leafy", Vector2(63.0, 25.0), 6.4], ["field", Vector2(72.0, 36.0), 7.0], ["pine", Vector2(64.0, 50.0), 6.6],
	["birch", Vector2(80.0, 21.0), 7.0], ["spruce", Vector2(82.0, 43.0), 6.5],
	# south, behind the lake and the river
	["pine", Vector2(31.0, 72.0), 6.0], ["pine", Vector2(48.0, 72.0), 7.0], ["spruce", Vector2(63.0, 76.0), 8.0], ["orchard", Vector2(2.0, 69.5), 6.6],
	["field", Vector2(11.0, 80.0), 7.0], ["leafy", Vector2(24.0, 86.0), 8.0], ["birch", Vector2(-6.0, 86.0), 7.5], ["leafy", Vector2(-17.0, 73.0), 6.4],
	["spruce", Vector2(-33.0, 81.0), 8.0], ["birch", Vector2(-50.0, 75.0), 7.0],
	# south-west: the hay field by the road to the farm, and the woods round the farm
	["field", Vector2(-37.0, 24.6), 7.0], ["leafy", Vector2(-61.0, 24.0), 7.4], ["field", Vector2(-57.0, 36.5), 6.4], ["birch", Vector2(-68.0, 40.0), 6.6],
	["spruce", Vector2(-77.0, 28.0), 8.0], ["leafy", Vector2(-63.0, 58.0), 7.0],
	# west, toward the sunset
	["birch", Vector2(-42.0, -19.0), 5.0], ["birch", Vector2(-47.0, 8.4), 3.8], ["magic", Vector2(-65.0, -32.0), 5.0], ["magic", Vector2(-89.0, -30.0), 7.5],
	["magic", Vector2(-46.0, -66.0), 6.0], ["spruce", Vector2(-86.0, -7.0), 7.5], ["spruce", Vector2(-82.0, 14.0), 6.5],
]
const NIGHT_WOODS := [
	["night", Vector2(1.0, -34.0), 8.0], ["night", Vector2(19.0, -36.0), 8.0], ["night", Vector2(35.0, -22.0), 8.0], ["silver", Vector2(33.0, -3.0), 6.4],
	["silver", Vector2(-28.0, 2.0), 5.6], ["night", Vector2(-42.0, 8.0), 8.0], ["night", Vector2(-30.0, 33.0), 7.6], ["silver", Vector2(-10.0, 36.0), 6.4],
	["night", Vector2(13.0, 38.0), 7.4], ["magic", Vector2(31.0, 34.0), 6.0], ["night", Vector2(52.0, -8.0), 8.0], ["night", Vector2(48.0, 32.0), 8.0],
	["night", Vector2(-37.2, -34.6), 8.0], ["night", Vector2(2.0, -58.0), 8.6], ["silver", Vector2(24.0, -56.0), 6.6], ["magic", Vector2(-52.0, -18.0), 6.6],
	["night", Vector2(-52.0, 30.0), 8.0], ["night", Vector2(0.0, 60.0), 8.6], ["night", Vector2(-28.0, 58.0), 8.0], ["silver", Vector2(28.0, 58.0), 6.8],
]

## Where one walks to, and what a map may show: by day in village metres, by night in those of the night town.
const SIGHTS := {
	"oak": Vector2(43.2, -13.2), "bear_rock": Vector2(-2.4, -30.4), "split_rock": Vector2(41.6, 25.6), "bird_birch": Vector2(42.9, -18.3), "hollow_log": Vector2(-24.0, -34.0),
	"bridge_willow": Vector2(33.4, 21.4), "wagon": Vector2(-34.6, 23.2), "lindens": Vector2(-34.0, 13.1), "ladder_apple": Vector2(-18.6, 33.6), "cairn": Vector2(53.6, 29.6),
	"gnome_house": Vector2(5.6, -30.2), "five_birches": Vector2(12.6, 29.2), "storm": Vector2(34.0, -62.0), "orchard": Vector2(2.0, 69.5), "stone_ring": Vector2(-83.0, -19.0),
}
const NIGHT_SIGHTS := {"moon_tree": Vector2(-26.5, 13.5), "shining_ring": Vector2(3.0, 30.0), "mushroom_ring": Vector2(22.0, 32.4)}  # (gnomes live round the first ring; the other one can be played)

## Mushrooms like street lamps along the road of the night side, in metres from the middle of the night town: where, and how big.
const LAMPS := [[Vector2(3.7, 24.8), 1.0], [Vector2(9.3, 23.3), 0.9], [Vector2(14.7, 27.3), 1.08], [Vector2(20.8, 25.6), 0.94], [Vector2(26.0, 29.4), 1.04], [Vector2(32.3, 27.4), 0.98]]
## And very old ones, higher than a house, three together in a clearing that is seen from the trains and from far away.
## Some of them shine like mint.
const GIANTS := [[Vector2(-47.0, 21.6), {}], [Vector2(-14.5, 54.0), {}], [Vector2(26.0, 13.0), {}], [Vector2(-68.0, 6.0), {}], [Vector2(-41.0, 56.6), MINT], [Vector2(-66.0, 52.0), MINT]]
const MINT := {"top": [Color("3fa9b0"), Color("3fa9b0"), Garden.GLOW], "cap": [Color("5fd0c0"), Color("5fd0c0"), Garden.GLOW], "rim": [Color("b4f7dc"), Color("b4f7dc"), Garden.GLOW],
	"gill": [Color("e4fff2"), Color("e4fff2"), Garden.GLOW], "dot": [Color("e4fff2"), Color("e4fff2"), Garden.GLOW]}
## Where fireflies are, besides those places: how many, and within how many metres. (n: by night, else by day: the west, where it is always dusk.)
const FIREFLIES := {
	"night": [[Vector2(33.0, -3.0), 9, 6.0], [Vector2(-28.0, 2.0), 9, 5.0], [Vector2(-10.0, 36.0), 9, 6.0], [Vector2(24.0, -56.0), 8, 6.0], [Vector2(28.0, 58.0), 8, 6.0], [Vector2(31.0, 34.0), 10, 5.5], [Vector2(-52.0, -18.0), 8, 6.0],
			[Vector2(6.0, 26.6), 5, 2.5], [Vector2(17.6, 24.0), 5, 2.5], [Vector2(29.0, 30.6), 5, 2.5]],
	"day": [[Vector2(-83.0, -19.0), 10, 4.0], [Vector2(-65.0, -32.0), 9, 5.0], [Vector2(-89.0, -30.0), 9, 6.0], [Vector2(-46.0, -66.0), 9, 5.5]],
}

# ------------------------------------------------------------ the open ground

## The lands of the open country: the nearest of these places tells what flowers grow and what stands about there. The
## flowers: kind, how wide its patches are, how much of the ground they take (0.5: half), how thick they are there (0 to 1), colours.
const LANDS := {
	"village": {"at": [Vector2(0, 0), Vector2(-14, 24), Vector2(15, -26)], "flowers": [["daisy", 9.0, 0.36, 0.75], ["clover", 7.0, 0.30, 0.7], ["dandelion", 8.0, 0.30, 0.4]],
			"stands": ["bushes", "rowans", "rocks", "birches"]},
	"poppies": {"at": [Vector2(34, -14), Vector2(48, -8), Vector2(66, -6)], "flowers": [["poppy", 9.0, 0.34, 0.6], ["cornflower", 8.0, 0.32, 0.6], ["daisy", 8.0, 0.30, 0.6]],
			"stands": ["oaks", "rocks", "bushes", "rowans"]},
	"shore": {"at": [Vector2(16, 28), Vector2(28, 25), Vector2(11, 46)], "flowers": [["hay", 6.0, 0.34, 0.6], ["daisy", 9.0, 0.32, 0.6], ["harebell", 7.0, 0.24, 0.5], ["fireweed", 8.0, 0.22, 0.4]],
			"stands": ["roses", "birches", "rocks", "roses"]},
	"heath": {"at": [Vector2(44, 28), Vector2(60, 34), Vector2(66, 46), Vector2(40, 70)], "flowers": [["heather", 8.0, 0.52, 0.8], ["lingonberry", 6.0, 0.34, 0.6], ["harebell", 7.0, 0.20, 0.45]],
			"stands": ["junipers", "pines", "rocks", "rocks"]},
	"farm": {"at": [Vector2(-22, 27), Vector2(-34, 28), Vector2(-56, 30), Vector2(-60, 48)], "flowers": [["buttercup", 9.0, 0.36, 0.65], ["cornflower", 8.0, 0.30, 0.55], ["clover", 7.0, 0.32, 0.7]],
			"stands": ["bushes", "rowans", "oaks", "lilacs"]},
	"south": {"at": [Vector2(-10, 66), Vector2(14, 70), Vector2(-40, 70), Vector2(10, 95), Vector2(40, 95)], "flowers": [["lupin", 8.0, 0.32, 0.5], ["buttercup", 9.0, 0.34, 0.6], ["daisy", 9.0, 0.30, 0.6]],
			"stands": ["oaks", "birches", "rocks", "rowans"]},
	"west": {"at": [Vector2(-42, -14), Vector2(-46, 10), Vector2(-60, 6), Vector2(-66, 20)], "flowers": [["harebell", 8.0, 0.36, 0.7], ["buttercup", 7.0, 0.26, 0.55], ["fireweed", 7.0, 0.26, 0.45]],
			"stands": ["birches", "rocks", "junipers", "stumps"]},
	"north": {"at": [Vector2(-6, -30), Vector2(12, -40), Vector2(-26, -34), Vector2(24, -60)], "flowers": [["anemone", 8.0, 0.40, 0.75], ["lily_of_the_valley", 6.0, 0.28, 0.7], ["harebell", 7.0, 0.26, 0.5]],
			"stands": ["rocks", "spruces", "stumps", "rowans"]},
	"far_east": {"at": [Vector2(52, -52), Vector2(74, -48), Vector2(84, -14), Vector2(90, 8), Vector2(80, 34)], "flowers": [["fireweed", 8.0, 0.32, 0.5], ["daisy", 9.0, 0.34, 0.65], ["clover", 7.0, 0.28, 0.7]],
			"stands": ["birches", "rocks", "rowans", "oaks"]},
	"dusk": {"at": [Vector2(-30, -72), Vector2(-66, -34), Vector2(-60, -60), Vector2(-86, -20), Vector2(-86, 10), Vector2(0, -90), Vector2(-80, 40), Vector2(-60, 90)],
			"flowers": [["harebell", 8.0, 0.38, 0.7], ["clover", 7.0, 0.30, 0.7], ["lily_of_the_valley", 7.0, 0.28, 0.6]], "stands": ["rocks", "spruces", "stumps", "junipers"]},
	"night": {"night": true, "at": [Vector2(0, 0), Vector2(30, 10), Vector2(-30, -10), Vector2(0, -40), Vector2(0, 44), Vector2(44, -30), Vector2(-46, 20), Vector2(44, 44), Vector2(-40, -44), Vector2(-40, 52), Vector2(60, 6)],
			"flowers": [["harebell", 7.0, 0.36, 0.6], ["lily_of_the_valley", 7.0, 0.32, 0.6], ["anemone", 8.0, 0.30, 0.5], ["glow_caps", 6.0, 0.24, 0.22]], "stands": ["rocks", "spruces", "stumps", "silver"]},
}

## What is green all over: how many in a square metre, and the grasses, each as often as it is named.
const GREEN := {"thick": 1.0, "of": ["grass", "grass_low", "grass_low", "grass", "grass_low"]}
## The same for the floors of the woods and fields, with their flowers as above.
const FLOOR := {
	FIELD: {"thick": 2.0, "of": ["hay", "hay", "grass_tall", "hay", "grass"], "flowers": [["poppy", 6.5, 0.36, 0.5], ["cornflower", 6.0, 0.36, 0.5]]},
	BIRCH: {"thick": 1.5, "of": ["grass", "grass_low", "fern", "grass", "grass_tall", "grass_low", "grass"], "flowers": [["anemone", 6.0, 0.42, 0.75], ["lily_of_the_valley", 5.0, 0.34, 0.7]]},
	LEAFY: {"thick": 1.6, "of": ["grass", "fern", "grass_low", "grass_tall"], "flowers": [["anemone", 6.0, 0.36, 0.7], ["buttercup", 6.0, 0.30, 0.5]]},
	HEATH: {"thick": 1.1, "of": ["lingonberry", "grass_low", "grass_low", "moss"], "flowers": [["heather", 6.0, 0.60, 0.8], ["harebell", 5.0, 0.18, 0.4]]},
	STORM: {"thick": 1.6, "of": ["grass", "grass_tall", "grass_low", "fern"], "flowers": [["fireweed", 7.0, 0.52, 0.55], ["daisy", 6.0, 0.26, 0.5]]},
	SPRUCE: {"thick": 1.8, "of": ["blueberry", "fern", "moss", "grass_low", "moss", "fern", "grass_low", "grass_low"], "flowers": [["toadstool", 4.0, 0.22, 0.22]]},
	MAGIC: {"thick": 1.6, "of": ["fern", "grass", "grass_low", "grass", "grass_low"], "flowers": [["harebell", 5.0, 0.42, 0.6], ["toadstool", 5.0, 0.30, 0.3], ["glow_caps", 5.0, 0.24, 0.22]]},
	NIGHT: {"thick": 1.8, "of": ["fern", "grass", "moss", "fern", "blueberry"], "flowers": [["lily_of_the_valley", 5.0, 0.36, 0.6], ["toadstool", 5.0, 0.26, 0.25], ["glow_caps", 5.0, 0.26, 0.25]]},
}
## How thick the grass is inside the places of the others (1 as outside).
const INSIDE := {"village": 0.45, "home": 0.4, "playground": 0.25, "park": 0.45, "spruces": 0.55, "birches": 0.65, "magic": 0.6, "meadow": 0.7, "farm": 0.4, "lake": 0.5, "camp": 0.4, "mill": 0.6,
		"field": 0.3, "ship": 0.7, "pond": 0.6}
## Beside the roads, and along the railway (from the rails' bed outward).
const VERGE := ["grass", "grass_tall", "grass", "grass_low"]
const TRACKSIDE := [["lupin", 9.0, 0.42, 0.6], ["fireweed", 8.0, 0.34, 0.5], ["daisy", 7.0, 0.30, 0.6]]

## Companies: what stands together, and how far each is from the middle.
const COMPANIES := {
	"rocks": [["boulder", 0.0], ["stone", 1.9], ["stone", 2.5], ["fern", 1.5], ["fern", 1.7], ["fern", 1.9]],
	"bushes": [["bush", 0.0], ["bush", 1.8], ["raspberry", 2.3], ["stone", 2.8]],
	"rowans": [["rowan", 0.0], ["rowan", 3.3], ["bush", 2.0], ["stone", 1.5]],
	"birches": [["birch", 0.7], ["birch", 2.7], ["birch", 3.6], ["sapling", 2.2], ["stone", 1.5]],
	"oaks": [["young_oak", 0.0], ["stone", 1.6], ["bush", 2.9]],
	"junipers": [["juniper", 0.0], ["juniper", 1.7], ["juniper", 2.7], ["stone", 1.6], ["stone", 2.3]],
	"pines": [["pine", 0.0], ["pine", 3.9], ["juniper", 2.2], ["stone", 1.7]],
	"spruces": [["spruce", 0.0], ["young_spruce", 2.4], ["young_spruce", 3.2], ["fern", 1.4], ["fern", 1.7]],
	"stumps": [["stump", 0.0], ["toadstool", 0.8], ["toadstool", 1.0], ["fern", 1.2], ["log", 2.9]],
	"lilacs": [["lilac", 0.0], ["lilac", 2.6], ["stone", 1.7]],
	"roses": [["rose_bush", 0.0], ["rose_bush", 1.4], ["rose_bush", 2.3], ["stone", 2.2], ["hay", 1.3], ["hay", 1.7]],
	"silver": [["birch", 0.5], ["birch", 2.8], ["stone", 1.6], ["fern", 1.2]],
}

## Flowers that shine in the dark, ferns and mushrooms of the night and of the magic wood.
const SHINING := {
	"harebell": {"bell": [Color("a4b4ff"), Color("7c8ff2"), Garden.GLOW], "green": [Color("5f9c97"), Color("3d6d78")]},
	"lily_of_the_valley": {"bell": [Color("fff3bd"), Color("ecd58a"), Garden.GLOW], "green": [Color("4f9088"), Color("336670")], "light": [Color("7fbfae"), Color("508c8c")], "stalk": [Color("86c2b2"), Color("569092")]},
	"anemone": {"petal": [Color("c4f1f2"), Color("8fd0e2"), Garden.GLOW], "green": [Color("5a9a95"), Color("3a6b76")]},
	"toadstool": {"cap": [Color("8298f6"), Color("5b6fd6"), Garden.GLOW], "dot": [Color("d6fff4"), Color("a5e8e4"), Garden.GLOW], "stalk": [Color("b9cdf0"), Color("8596c4")]},
	"fern": Nature.NIGHT_GREEN,
}


# ------------------------------------------------------------ the floors, before the ground is made

## Tells the planet what colour the ground of the open country has: home_planet.gd calls it before the planet is built.
static func lay_floors(to: Node3D) -> void:
	to.planet.cover_kinds = FLOORS
	for wood: Array in WOODS:
		to.planet.covers.append([to.village(wood[1]), float(wood[2]) + 0.6, SORTS[wood[0]][0]])
	for wood: Array in NIGHT_WOODS:
		to.planet.covers.append([to.night(wood[1]), float(wood[2]) + 0.6, SORTS[wood[0]][0]])


# ------------------------------------------------------------ building

var _areas: Array = []    # [middle, radius, how thick the grass is there]
var _rims := {}           # so many metres more -> [middle, the cosine of how far it reaches]
var _lands: Array = []    # [place, the land]
var _cells := {}          # three metres of ground -> [its land, how thick the grass is, is it night]
var _took := []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261222
	plants = world.add_part(Planting.new(), "WildPlants")
	_garden = Garden.of(world)
	world.mown.append([world.village(world.FIELD_AT), 7.4])  # (balls roll there, and one sees who runs)
	for area: String in world.AREAS:
		_areas.append([world.village(world.AREAS[area][0]), float(world.AREAS[area][1]), float(INSIDE.get(area, 0.5))])
	for name: String in LANDS:
		for at: Vector2 in LANDS[name]["at"]:
			_lands.append([world.night(at) if LANDS[name].has("night") else world.village(at), LANDS[name], LANDS[name].has("night")])
	_step("start")
	for list: Dictionary in SORTS.values().map(func(sort: Array) -> Dictionary: return sort[2]):
		for kind: String in list:
			for model: String in Nature.KINDS[kind]["models"]:
				Garden.mesh(model)
	_step("models")
	_sights(rng)
	_step("sights")
	_woods(rng)
	_middle_of_orchard()
	_step("woods")
	_companies(rng)
	_step("companies")
	_rivers(rng)
	_step("rivers")
	_night()
	_step("night")
	plants.finish()
	plants.grow_later(_carpet)
	if Controls.testing:
		print("Wild: %.0f ms (%s)" % [took, ", ".join(_took)])


var _began := Time.get_ticks_usec()
var took := 0.0  # milliseconds, all of it

func _step(what: String) -> void:
	var ms := (Time.get_ticks_usec() - _began) / 1000.0
	took += ms if what != "start" else 0.0
	_took.append("%s %.0f" % [what, ms])
	_began = Time.get_ticks_usec()


## Where one of SIGHTS or NIGHT_SIGHTS stands.
func sight(name: String) -> Vector3:
	return world.village(SIGHTS[name]) if SIGHTS.has(name) else world.night(NIGHT_SIGHTS[name])


## True outside all the places with a name.
func _outside(dir: Vector3, more := 0.0) -> bool:
	if not _rims.has(more):
		_rims[more] = _areas.map(func(area: Array) -> Array: return [area[0], cos((float(area[1]) + more) / world.planet.ground_radius)])
	for area: Array in _rims[more]:
		if dir.dot(area[0]) > area[1]:
			return false
	return true


func _woods(rng: RandomNumberGenerator) -> void:
	for list: Array in [WOODS, NIGHT_WOODS]:
		for wood: Array in list:
			var sort: Array = SORTS[wood[0]]
			if sort[2].is_empty():
				continue
			var middle: Vector3 = world.village(wood[1]) if list == WOODS else world.night(wood[1])
			# (world._trees: something may be hidden behind one of them, see secrets.gd.)
			world._trees.append_array(Nature.grove(world, plants, middle, wood[2], sort[2], sort[1], rng, 1.5, _outside))


## (metsat) Maps lead to the orchard: if chance has left its middle bare, an apple tree stands there after all.
func _middle_of_orchard() -> void:
	var middle: Vector3 = sight("orchard")
	for tree: Vector3 in world._trees:
		if world.planet.arc(tree, middle) < 3.0:
			return
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	Nature.put(plants, "apple", middle, luck)
	world._trees.append(middle)


## Three to seven things together, here and there, and calm ground between them.
func _companies(rng: RandomNumberGenerator) -> void:
	var planet: Node3D = world.planet
	const MANY := 330
	for i in MANY:
		# Places evenly over the whole ball, each moved a little.
		rng.seed = 9100 + i  # (each company its own luck: a new thing somewhere must not plant the rest of the planet anew)
		var y := 1.0 - 2.0 * (i + 0.5) / MANY
		var turn := i * 2.399963
		var dir := Vector3(cos(turn) * sqrt(1.0 - y * y), y, sin(turn) * sqrt(1.0 - y * y))
		dir = planet.offset_dir(dir, dir.cross(Vector3(0.36, 0.48, 0.8)).normalized(), Vector3(0.36, 0.48, 0.8), Vector2(rng.randf_range(-3.4, 3.4), rng.randf_range(-3.4, 3.4)))
		var bare := rng.randf() < 0.32
		var land: Array = _here(dir)
		var stands: Array = land[0]["stands"]
		var what: String = stands[rng.randi() % stands.size()]
		if bare or planet.cover(dir) >= 0 or not _outside(dir, 2.0) or world.is_taken(dir) or planet.path_distance(dir) < 3.0:
			continue
		company(what, dir, rng, land[2])


## One company of COMPANIES round `dir`.
func company(what: String, dir: Vector3, rng: RandomNumberGenerator, dark := false) -> void:
	var planet: Node3D = world.planet
	var frame: Basis = planet.upright_basis(dir, planet.plaza_dir)
	var turn := rng.randf() * TAU
	for one: Array in COMPANIES[what]:
		var kind: String = one[0]
		turn += 2.4 + rng.randf_range(-0.5, 0.5)
		var at: Vector3 = planet.offset_dir(dir, frame.x, frame.z, Vector2.from_angle(turn) * float(one[1]) * rng.randf_range(0.9, 1.15))
		var small: bool = Nature.KINDS[kind]["in"] == "small"
		if small and (not world.is_plantable(at, 1.0) or world.is_taken(at)) or not small and (not world.is_open(at, 1.9) or world.is_taken(at) or not _outside(at)):
			continue
		Nature.put(plants, kind, at, rng, {"colors": SHINING[kind]} if dark and SHINING.has(kind) else {})


# ------------------------------------------------------------ what one walks toward

func _v(x: float, y: float) -> Vector3:
	return world.village(Vector2(x, y))


func _put(kind: String, at: Vector2, rng: RandomNumberGenerator, how := {}) -> void:
	Nature.put(plants, kind, world.village(at), rng, how)


## The turn that makes the left side (-x) of something at `dir` face `toward`.
func _side_to(dir: Vector3, toward: Vector3) -> float:
	var usual: Basis = world.planet.upright_basis(dir, world.planet.plaza_dir)
	var wanted: Basis = world.planet.upright_basis(dir, toward)
	return (-usual.x).signed_angle_to(-wanted.z, dir)


## Where something stands: its frame, as big as it is, with zero on the ground.
func _standing(dir: Vector3, turn: float, size: float) -> Transform3D:
	return Transform3D(world.planet.upright_basis(dir, world.planet.plaza_dir).rotated(dir, turn) * size, world.planet.ground_point(dir))


## One can sit on the low arm of the oak, and a swing hangs from the bough on its other side.
func _oak_seats(oak: Transform3D) -> void:
	var arm := Node3D.new()
	arm.name = "OakArm"
	arm.transform = Transform3D(oak.basis.orthonormalized(), oak * Nature.mark("oak", "seat"))
	Props.rest(arm, "sit", [[Vector3.ZERO, 180.0]])
	world.add_child(arm)
	var under: Vector3 = (oak * Vector3(2.6, 0.0, 0.85)).normalized()
	var out := oak.basis * Vector3(0.976, 0.0, 0.217)
	out = (out - under * out.dot(under)).normalized()
	var swing := TreeSwing.new()
	swing.transform = Transform3D(Basis(out, under, out.cross(under)), world.planet.ground_point(under))
	for tie: Vector3 in [Vector3(2.34, 3.23, 0.79), Vector3(2.86, 3.72, 0.91)]:
		swing.ties[0 if tie.x < 2.6 else 1] = swing.transform.affine_inverse() * (oak * tie)
	world.add_part(swing, "TreeSwing")
	world.mown.append([under, 1.7])


## The houses round the shining ring: where, in metres from its middle, and how big (z).
const GNOMES := [Vector3(4.6, 0.2, 1.0), Vector3(-3.4, 3.2, 0.8), Vector3(-2.6, -4.2, 1.12), Vector3(3.0, 4.8, 0.72)]


func _sights(rng: RandomNumberGenerator) -> void:
	var things: Object = Props.start(world)

	# The lone oak in its field, seen from the village's edge and from the mill. Somebody has gone to read under it.
	var oak: Vector2 = SIGHTS.oak
	var toward := _side_to(_v(oak.x, oak.y), _v(44.0, 0.0))
	_put("oak", oak, rng, {"size": 1.04, "turn": toward, "tilt": 0.0})
	_oak_seats(_standing(_v(oak.x, oak.y), toward, 1.04))
	things.put("blanket:small", _v(45.9, -10.6), _v(44.0, 0.0), {"turn": 14})
	things.put("picnic_basket:open", _v(47.1, -10.9), _v(44.0, 0.0), {"turn": -30})
	things.put("bicycle", _v(41.3, -7.6), _v(37.0, -7.4))
	for k in 5:
		_put("step_stone", Vector2(42.6 + 0.42 * k + rng.randf_range(-0.1, 0.1), -6.1 - 0.78 * k), rng)
	Props.fence(world, "stone", [_v(25.4, -7.7), _v(27.6, -7.9), _v(29.4, -8.6)])

	# The bear sleeps by the road to the spruces, among birches and ferns. It breathes deep when somebody strokes its head.
	_put("boulder_bear", SIGHTS.bear_rock, rng, {"size": 1.12, "turn": 2.4, "tilt": 0.0})
	var bear := Touchable.new()
	bear.word = "Silitä"
	bear.near = 1.7
	bear.rest = 4.0
	bear.done = func() -> void: Sfx.paws("bear_snore", -5.0, 0.45)
	bear.position = _standing(sight("bear_rock"), 2.4, 1.12) * Vector3(0.2, 0.55, -1.25)
	world.add_child(bear)
	for at: Vector2 in [Vector2(-4.2, -29.2), Vector2(-4.5, -31.4), Vector2(-3.2, -32.4), Vector2(-0.6, -32.0), Vector2(-3.4, -28.6)]:
		_put("fern", at, rng, {"size": 1.15})
	_put("birch", Vector2(-5.6, -30.4), rng, {"shape": "birch_slim", "size": 1.1})
	_put("rowan", Vector2(-0.4, -34.0), rng)
	_put("stone", Vector2(0.2, -29.6), rng, {"size": 0.7})
	# Two old spruces make a gate where the wood begins.
	_put("tall_spruce", Vector2(4.9, -33.9), rng, {"size": 1.12, "shape": "spruce_old"})
	_put("tall_spruce", Vector2(-1.9, -36.0), rng, {"size": 1.05, "shape": "spruce_old"})
	# Somebody small lives beside the road.
	_put("gnome_house", SIGHTS.gnome_house, rng, {"size": 1.0, "turn": _side_to(sight("gnome_house"), _v(3.0, -28.0)) - PI * 0.5})
	_smoke(sight("gnome_house"), 1.5)
	_later.append(func() -> void: world.add_part(Gnomes.new(), "DayGnome").potter(_v(5.0, -29.72), [_v(4.6, -29.3), _v(4.1, -31.2)]))
	for at: Vector2 in [Vector2(5.0, -31.4), Vector2(6.8, -30.2), Vector2(6.4, -29.2), Vector2(4.4, -30.9)]:
		_put("toadstool", at, rng, {"size": rng.randf_range(1.0, 1.7)})
	for at: Vector2 in [Vector2(4.75, -29.6), Vector2(4.3, -29.15)]:
		_put("step_stone", at, rng, {"size": 0.55})
	_put("boulder_split", Vector2(11.2, -29.0), rng)
	_put("rowan", Vector2(13.0, -30.6), rng)

	# The crooked birch by the road to the birch grove, and lupins on the way to it.
	var birch: Vector3 = sight("bird_birch")
	var turn := _side_to(birch, _v(38.0, -14.0))
	_put("birch", SIGHTS.bird_birch, rng, {"shape": "birch_bent", "size": 1.16, "turn": turn, "tilt": 0.0})
	var trunk := _standing(birch, turn, 1.16)
	var nest := trunk * Transform3D(Basis(Vector3.BACK, 0.16) * Basis(Vector3.UP, PI * 0.5), Vector3(0.36, 1.62, 0.04))
	_garden.add("bird_house", {}, nest)
	var bird := BirdBox.new()
	bird.her = world.get("player")
	bird.transform = nest * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.215, -0.275))
	world.add_child(bird)
	Nature.drift(world, plants, _v(43.0, -25.6), 2.6, {"lupin": 4, "grass_tall": 1}, rng, 2.2)
	Nature.drift(world, plants, _v(32.6, -18.4), 2.0, {"lupin": 4, "daisy": 1}, rng, 2.2)
	_put("willow", Vector2(31.7, -15.4), rng, {"shape": "willow_leaning", "turn": _side_to(_v(31.7, -15.4), _v(36.5, -15.4))})

	# To the magic wood: a hollow log to run through beside the road, a birch that has bent down, the first strange tree.
	_put("hollow_log", SIGHTS.hollow_log, rng, {"size": 1.06, "turn": _side_to(_v(-24.0, -34.0), _v(-29.0, -31.0))})
	_put("birch", Vector2(-21.2, -34.4), rng, {"shape": "birch_bent"})
	_put("spruce", Vector2(-26.4, -38.2), rng)
	_put("magic_tree", Vector2(-32.4, -30.4), rng, {"shape": "magic_umbrella", "size": 0.86})
	for at: Vector2 in [Vector2(-31.0, -31.6), Vector2(-33.4, -31.8), Vector2(-31.4, -29.4), Vector2(-28.6, -36.2), Vector2(-27.6, -35.8)]:
		_put("fern", at, rng, {"colors": Nature.MAGIC_GREEN, "size": 1.1})
	for at: Vector2 in [Vector2(-30.7, -32.4), Vector2(-28.9, -35.4)]:
		_put("toadstool", at, rng, {"colors": SHINING.toadstool, "size": 1.4})

	# The road to the camp: an old willow at the bridge, then pines, a rock that has split in two, a cairn on the rise.
	_put("willow", SIGHTS.bridge_willow, rng, {"shape": "willow_leaning", "size": 1.12, "turn": _side_to(_v(33.4, 21.4), _v(28.0, 21.4))})
	_put("boulder_split", SIGHTS.split_rock, rng, {"size": 1.12})
	_put("pine", Vector2(38.4, 25.6), rng, {"shape": "pine_crooked", "size": 1.08})
	_put("pine", Vector2(43.6, 27.4), rng, {"shape": "pine"})
	_put("juniper", Vector2(36.9, 26.6), rng)
	_put("juniper", Vector2(40.0, 27.2), rng, {"size": 0.8})
	_put("cairn", SIGHTS.cairn, rng, {"size": 1.25, "tilt": 0.0})
	var cairn := Cairn.new()
	cairn.name = "Cairn"
	cairn.her = world.get("player")
	cairn.near = 1.7
	cairn.high = 1.36
	cairn.transform = _standing(sight("cairn"), 0.0, 1.0).translated_local(Vector3.UP * cairn.high)
	world.add_child(cairn)
	_put("boulder_flat", Vector2(51.4, 30.4), rng)
	_put("pine", Vector2(37.6, 33.4), rng, {"shape": "pine_crooked", "size": 0.95})
	things.put("bench:log", _v(41.2, 33.8), _v(34.0, 40.0))

	# The road from the station to the beach: roses of the shore, five birches where it forks.
	for at: Vector2 in [Vector2(6.0, 26.8), Vector2(7.3, 27.6), Vector2(6.3, 25.5), Vector2(6.6, 33.2), Vector2(8.0, 34.3), Vector2(13.0, 36.4), Vector2(14.3, 32.0), Vector2(11.8, 37.2)]:
		_put("rose_bush", at, rng)
	for at: Vector2 in [Vector2(12.6, 29.2), Vector2(14.6, 27.4), Vector2(11.0, 27.0), Vector2(15.4, 30.0), Vector2(12.8, 25.0)]:
		_put("birch", at, rng, {"shape": "birch_slim" if at.x < 13.0 else "birch"})
	Nature.drift(world, plants, _v(16.6, 25.6), 2.4, {"harebell": 3, "daisy": 2}, rng, 3.0)
	# The wind has taken a kite into one of them.
	var kite: Vector3 = _v(10.2, 26.5)
	_garden.add("kite", {}, Transform3D(world.planet.upright_basis(kite, _v(2.0, 24.0)) * Basis(Vector3.BACK, 0.42) * 1.15, world.planet.ground_point(kite) + kite * 3.4), Vector2.ZERO, 0.0, false)

	# The road to the farm: an avenue of birches, an apple tree with a ladder, a hay wagon in its field.
	for at: Vector2 in [Vector2(-10.6, 23.2), Vector2(-11.0, 28.3), Vector2(-15.0, 23.6), Vector2(-14.4, 28.8), Vector2(-19.2, 25.6), Vector2(-17.6, 30.4), Vector2(-23.2, 28.0)]:
		_put("birch", at, rng, {"shape": "birch", "size": rng.randf_range(0.98, 1.12), "tilt": 1.0})
	_put("apple", SIGHTS.ladder_apple, rng, {"shape": "apple_old", "size": 1.1})
	things.put("ladder", _v(-19.5, 33.2), _v(-18.6, 33.6), {"tilt": Vector3(-17, 0, 0)})
	things.put("basket:apples", _v(-19.9, 34.3), _v(-25.0, 34.0))
	things.put("wagon:hay", _v(-34.6, 23.2), _v(-30.0, 26.0), {"turn": 65, "size": 1.25})
	Props.fence(world, "stone", [_v(-30.6, 21.2), _v(-30.2, 23.6), _v(-29.6, 25.8), _v(-27.8, 29.2)])
	for at: Vector2 in [Vector2(-31.4, 12.9), Vector2(-36.8, 13.2)]:
		_put("linden", at, rng, {"size": 1.05})
	things.put("bench", _v(-34.0, 12.2), _v(-33.0, 2.0))
	_put("lilac", Vector2(-23.3, 25.0), rng)
	_put("raspberry", Vector2(-25.0, 21.8), rng)

	# In the far west, where the sun goes down: a ring of standing stones with shining bells in it.
	var ring: Vector3 = sight("stone_ring")
	var frame: Basis = world.planet.upright_basis(ring, world.planet.plaza_dir)
	for k in 9:
		var at: Vector3 = world.planet.offset_dir(ring, frame.x, frame.z, Vector2.from_angle(k * TAU / 9.0) * 3.5)
		Nature.put(plants, "stone", at, rng, {"shape": "stone_tall", "size": 2.7 if k == 4 else rng.randf_range(1.7, 2.4), "turn": -k * TAU / 9.0, "tilt": rng.randf_range(0.0, 9.0)})
	Nature.drift(world, plants, ring, 1.9, {"harebell": [1, {"colors": SHINING.harebell}]}, rng, 6.0)

	# By night: a strange tree alone in its clearing, and a ring of shining mushrooms.
	var moon: Vector3 = sight("moon_tree")
	Nature.put(plants, "magic_tree", moon, rng, {"shape": "magic_umbrella", "size": 1.25})
	Nature.drift(world, plants, moon, 3.0, {"harebell": [3, {"colors": SHINING.harebell}], "fern": [2, {"colors": Nature.NIGHT_GREEN}]}, rng, 2.4)
	# Four small houses stand round it, with lights in their windows.
	var shining: Vector3 = sight("shining_ring")
	frame = world.planet.upright_basis(shining, world.planet.plaza_dir)
	for k in 15:
		Nature.put(plants, "toadstool", world.planet.offset_dir(shining, frame.x, frame.z, Vector2.from_angle(k * TAU / 15.0) * rng.randf_range(2.1, 2.5)), rng,
				{"colors": SHINING.toadstool, "size": rng.randf_range(1.3, 2.9)})
	for place: Vector3 in GNOMES:
		var at: Vector3 = world.planet.offset_dir(shining, frame.x, frame.z, Vector2(place.x, place.y))
		Nature.put(plants, "gnome_house", at, rng, {"size": place.z, "turn": _side_to(at, shining) - PI * 0.5})
		for k in 3:
			var beside: Vector3 = world.planet.offset_dir(at, frame.x, frame.z, Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.9, 1.4) * place.z)
			Nature.put(plants, "fern" if k == 0 else "toadstool", beside, rng, {"colors": Nature.NIGHT_GREEN if k == 0 else SHINING.toadstool, "size": rng.randf_range(0.7, 1.5)})
	_smoke(world.planet.offset_dir(shining, frame.x, frame.z, Vector2(4.6, 0.2)), 1.5)
	things.finish()


# ------------------------------------------------------------ what shines by night

## (It has a chance of its own, so that nothing else moves when something here is changed.)
func _night() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var planet: Node3D = world.planet
	var flies := []  # [where, how many, how wide, how high]

	# Along the road, one on this side and one on that.
	var lights: Array[Vector3] = []
	for lamp: Array in LAMPS:
		var at: Vector3 = world.night(lamp[0])
		lights.append(_lamp(at, _to_road(at), lamp[1], rng))
	_shine(lights.slice(0, 3))
	_shine(lights.slice(3))

	# The mushrooms that sound: eight of them round a clearing beside the road, from the big low one to the small high one, and
	# two lamps that make a gate where one comes in.
	var ring: Vector3 = sight("mushroom_ring")
	var way: Vector3 = _to_road(ring)
	var frame: Basis = planet.upright_basis(ring, way)  # (its -z is toward the road)
	var there := func(degrees: float, metres: float) -> Vector3:
		return planet.offset_dir(ring, -frame.z, frame.x, Vector2.from_angle(deg_to_rad(degrees)) * metres)
	var organ: Node3D = world.add_part(SpringMushrooms.new(), "MushroomRing")
	for k in 8:
		organ.add(there.call(lerpf(34.0, 326.0, k / 7.0), 2.55), lerpf(1.12, 0.74, k / 7.0), k)
	organ.finish()
	var gate: Array[Vector3] = [_lamp(there.call(20.0, 3.7), there.call(0.0, 3.3), 0.92, rng), _lamp(there.call(-20.0, 3.7), there.call(0.0, 3.3), 0.86, rng)]
	_shine(gate)
	_shine([planet.ground_point(ring) + ring * 1.5], {"color": Color(1.0, 0.62, 0.62), "reach": 3.4, "halo": false})
	for k in 3:
		Nature.put(plants, "step_stone", there.call(rng.randf_range(-3.0, 3.0), 2.1 + 0.85 * k), rng, {"size": 0.8})
	for k in 7:
		Nature.put(plants, "glow_caps", there.call(k * 51.4, rng.randf_range(0.7, 1.3)), rng)
	flies.append([ring, 14, 3.4, 2.4])

	# The gnomes have lights before their doors, and dance in the ring when nobody disturbs them.
	var doors: Array[Vector3] = []
	var shining: Vector3 = sight("shining_ring")
	frame = planet.upright_basis(shining, planet.plaza_dir)
	lights = []
	for place: Vector3 in GNOMES + [GNOMES[2]]:
		var house: Vector3 = planet.offset_dir(shining, frame.x, frame.z, Vector2(place.x, place.y))
		var door: Vector3 = (planet.ground_point(shining) - planet.ground_point(house)).normalized()
		if lights.size() < GNOMES.size():
			lights.append(planet.ground_point(house) + house * 0.9 * place.z + door * 0.72 * place.z)
		doors.append((planet.ground_point(house) + door * 0.62 * place.z).normalized())
	_later.append(func() -> void:
		var folk: Node3D = world.add_part(Gnomes.new(), "NightGnomes")
		folk.dance(shining, 1.55)
		doors.map(folk.live))
	_shine(lights, {"reach": 2.3, "wide": 0.5})
	_shine([planet.ground_point(shining) + shining * 1.6], {"color": Color(0.62, 0.78, 1.0), "reach": 4.2, "halo": false})
	flies.append([shining, 12, 4.0, 2.2])

	# Under the strange tree it is as in the moonlight.
	var moon: Vector3 = sight("moon_tree")
	_shine([planet.ground_point(moon) + moon * 2.4], {"color": Color(0.50, 1.0, 0.86), "energy": 1.1, "reach": 4.8, "halo": false})
	Nature.drift(world, plants, moon, 3.4, {"glow_caps": 1}, rng, 1.0)
	flies.append([moon, 14, 4.4, 2.8])

	for group: Array in GIANTS:
		var middle: Vector3 = world.night(group[0])
		frame = planet.upright_basis(middle, planet.plaza_dir)
		lights = []
		for k in 3:
			var turn := k * TAU / 3.0 + rng.randf_range(-0.4, 0.4)
			var at: Vector3 = planet.offset_dir(middle, frame.x, frame.z, Vector2.from_angle(turn) * [1.5, 2.2, 2.0][k])
			lights.append(_lamp(at, planet.offset_dir(middle, frame.x, frame.z, Vector2.from_angle(turn + 0.5) * 8.0), [2.25, 1.6, 1.15][k], rng, group[1]))
		_shine(lights, {"reach": 5.0, "wide": 1.5} if group[1].is_empty() else {"reach": 5.0, "color": Color(0.50, 1.0, 0.86), "energy": 0.9, "halo": false})
		Nature.drift(world, plants, middle, 3.2, {"glow_caps": 2, "toadstool": [2, {"colors": SHINING.toadstool}], "fern": [3, {"colors": Nature.NIGHT_GREEN}]}, rng, 1.2)
		flies.append([middle, 7, 4.0, 3.0])

	for side: String in FIREFLIES:
		for one: Array in FIREFLIES[side]:
			flies.append([world.night(one[0]) if side == "night" else world.village(one[0]), one[1], one[2]])
	_later.append(func() -> void:
		var swarms: Node3D = world.add_part(Fireflies.new(), "Fireflies")
		for one: Array in flies:
			swarms.callv("swarm", one)
		swarms.finish())


## The place a metre away from `dir` on the shortest way to the road.
func _to_road(dir: Vector3) -> Vector3:
	var frame: Basis = world.planet.upright_basis(dir, world.planet.plaza_dir)
	var best := dir
	for k in 16:
		var at: Vector3 = world.planet.offset_dir(dir, frame.x, frame.z, Vector2.from_angle(k * TAU / 16.0))
		if world.planet.path_distance(at) < world.planet.path_distance(best):
			best = at
	return best


## A mushroom that bends over `toward`. Gives back where its light is.
func _lamp(dir: Vector3, toward: Vector3, size: float, rng: RandomNumberGenerator, colors := {}) -> Vector3:
	Nature.put(plants, "lamp_mushroom", dir, rng, {"size": size, "turn": _side_to(dir, toward) + PI, "colors": colors})
	return world.planet.ground_point(dir) + dir * 1.28 * size + (toward - dir * toward.dot(dir)).normalized() * 0.80 * size


## Pools of painted light on the ground under these places, and a glow in the air round them: two draws for all of them together.
## They are made when the game already runs (_later).
func _shine(places: Array, how := {}) -> void:
	_later.append(_make_light.bind(places, how))


## What is made when the game already runs, one thing in each frame: nobody sees that, and it starts sooner.
var _later: Array[Callable] = []


func _process(_delta: float) -> void:
	if _later.is_empty():
		set_process(false)
	else:
		(_later.pop_front() as Callable).call()


func _make_light(places: Array, how: Dictionary) -> void:
	var lit := Lit.new()
	lit.paints = true
	lit.when = "on"
	lit.color = how.get("color", lit.color)
	lit.energy = how.get("energy", lit.energy)
	lit.reach = how.get("reach", 3.4)
	lit.wide = how.get("wide", 0.95)
	lit.transform = Transform3D(world.planet.upright_basis((places[0] as Vector3).normalized(), world.planet.plaza_dir), places[0])
	for at: Vector3 in places:
		lit.lamps.append(lit.transform.affine_inverse() * at)
	if how.get("halo", true):
		for at: Vector3 in places:  # (round the hat itself, which is above its light)
			lit.halos.append(lit.transform.affine_inverse() * (at + at.normalized() * lit.wide * 0.27))
	world.add_child(lit)


## A little smoke from the chimney of a gnome: `high` metres above the ground.
func _smoke(at: Vector3, high: float) -> void:
	var puff := SphereMesh.new()
	puff.radius = 0.07
	puff.height = 0.14
	puff.radial_segments = 7
	puff.rings = 4
	var smoke := CPUParticles3D.new()
	smoke.mesh = puff
	smoke.material_override = Mat.pair(Pal.WHITE)
	smoke.amount = 5
	smoke.lifetime = 3.5
	smoke.local_coords = true
	smoke.direction = Vector3.UP
	smoke.spread = 9.0
	smoke.gravity = Vector3.ZERO
	smoke.initial_velocity_min = 0.28
	smoke.initial_velocity_max = 0.38
	var size := Curve.new()
	size.add_point(Vector2(0.0, 0.45))
	size.add_point(Vector2(0.4, 1.0))
	size.add_point(Vector2(1.0, 0.0))
	smoke.scale_amount_curve = size
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var frame: Basis = world.planet.upright_basis(at, world.planet.plaza_dir)
	smoke.transform = Transform3D(frame, world.planet.ground_point(at) + at * high)
	world.add_child(smoke)


# ------------------------------------------------------------ the rivers

## Along both banks: here reeds, there irises, marsh marigolds or stones, now and then a willow, and open shore between them.
func _rivers(rng: RandomNumberGenerator) -> void:
	var planet: Node3D = world.planet
	var half: float = planet.river_half_width
	for river: Array in planet.rivers():
		var from: Vector3 = river[0]
		var to: Vector3 = river[1]
		var across := from.cross(to).normalized()
		var long: float = planet.arc(from, to)
		for side: float in [-1.0, 1.0]:
			var along := rng.randf_range(0.5, 4.0)
			while along < long - 0.5:
				var wide := rng.randf_range(0.8, 1.9)
				var middle := from.slerp(to, along / long)
				var bank: Vector3 = (middle + across * side * half / planet.ground_radius).normalized()
				along += wide * 2.0 + rng.randf_range(2.6, 7.0)
				if not _outside(bank, -1.0) or planet.path_distance(bank) < 2.2 or not Nature._bridge_far(world, bank, 4.4) or planet.track_distance(bank) < 3.0:
					continue
				var dark: bool = _here(bank)[2]
				var main: String = ["reeds", "iris", "bulrush", "marsh_marigold", "iris", "stone"][rng.randi() % 6]
				if rng.randf() < 0.16:
					var dry: Vector3 = (middle + across * side * (half + 1.7) / planet.ground_radius).normalized()
					if world.is_open(dry, 2.6) and not world.is_taken(dry) and planet.high_distance(dry) > 5.0:
						Nature.put(plants, "willow", dry, rng, {"shape": "willow_leaning", "turn": _side_to(dry, middle), "size": rng.randf_range(0.8, 1.02)})
				for k in ceili(wide * (5.0 if main != "stone" else 1.6)):
					var kind := main if rng.randf() < 0.82 else "iris"
					# How far from the middle of the river: reeds in the water, irises at its edge, the others on the bank.
					var out: Vector2 = {"reeds": Vector2(1.05, 1.75), "bulrush": Vector2(1.05, 1.75), "iris": Vector2(1.55, 2.1), "marsh_marigold": Vector2(2.0, 3.1), "stone": Vector2(1.7, 3.0)}[kind]
					var at: Vector3 = (from.slerp(to, clampf((along - wide * 2.0 - 4.8 + rng.randf_range(-wide, wide)) / long, 0.0, 1.0)) \
							+ across * side * rng.randf_range(out.x, out.y) / planet.ground_radius).normalized()
					# (metsat: a river begins in the middle of the forest pond, where she comes flying down the zip line)
					if not world.is_taken(at) and planet.arc(at, world.village(Vector2(4.0, -69.0))) > 5.2:
						Nature.put(plants, kind, at, rng, {"size": rng.randf_range(0.5, 1.0)} if kind == "stone" else {})


# ------------------------------------------------------------ the carpet

## [the land, how thick the grass is, is it night] for a square of three metres.
func _here(dir: Vector3) -> Array:
	var cell := Vector3i((dir * 20.0).floor())
	if _cells.has(cell):
		return _cells[cell]
	var middle := ((Vector3(cell) + Vector3.ONE * 0.5) / 20.0).normalized()
	var best := -2.0
	var land: Array = _lands[0]
	for one: Array in _lands:
		var near := middle.dot(one[0])
		if near > best:
			best = near
			land = one
	var much := 1.0
	for area: Array in _areas:
		if world.planet.arc(middle, area[0]) < float(area[1]) - 0.5:
			much = area[2]
	_cells[cell] = [land[1], much, land[2]]
	return _cells[cell]


## Grass and flowers on one piece of ground, a row of squares at a time (garden.gd grow_later()). All that decides what grows
## changes slowly from place to place, so it is asked once for each square, which has room for four: thousands of plants
## grow while she walks. (The squares do not show, because each plant may stand a little outside its own.)
func _carpet(middle: Vector3, wide: float, rng: RandomNumberGenerator) -> Callable:
	const MOST := 3.0  # the most there can be in a square metre
	var here := Nature.Frame.new(world, middle, rng)
	var mine: int = _garden.piece_of(middle)
	var mown: Array = world.mown.filter(func(area: Array) -> bool: return world.planet.arc(middle, area[0]) < float(area[1]) + wide)
	var step := 1.0 / sqrt(MOST * Nature._some())
	var many := ceili(wide / step * 0.5)
	var row := [-many]
	return func() -> bool:
		for j in range(-many, many):
			var heart := Vector2(row[0] + 0.5, j + 0.5) * step * 2.0
			# (Half a square nearer to the middle: if that is another's ground, nothing of the square is mine.)
			if _garden.piece_of(here.dir(heart * maxf(1.0 - step * 1.42 / maxf(heart.length(), 0.01), 0.0))) != mine:
				continue
			var what := _square(here, heart, rng)
			for k in 4:
				var chance := rng.randf() * MOST
				if chance > what[0]:
					continue
				var at := heart + Vector2((k & 1) - 0.5 + rng.randf_range(-0.62, 0.62), (k >> 1) - 0.5 + rng.randf_range(-0.62, 0.62)) * step
				var dir := here.dir(at)
				if _garden.piece_of(dir) == mine and (mown.is_empty() or not mown.any(func(area: Array) -> bool: return world.planet.arc(dir, area[0]) < float(area[1]))):
					_sow(here, what, at, dir, chance, rng)
		row[0] += 1
		return row[0] < many


## What grows round a place: [how much at most, how thick the grass is, which grasses, how many flowers, is it dark, the ground's
## floor, how much of a full growth there is, the flowers: [kind, up to where chance finds it] ..., is it far from roads and water].
func _square(here: Nature.Frame, at: Vector2, rng: RandomNumberGenerator) -> Array:
	var planet: Node3D = world.planet
	var dir := here.dir(at)
	var land: Array = _here((dir + Vector3(rng.randf_range(-0.02, 0.02), rng.randf_range(-0.02, 0.02), rng.randf_range(-0.02, 0.02))).normalized())
	var much: float = land[1]
	var ground: int = _garden.ground_floor(dir)
	var rail: float = absf(dir.dot(planet.track_axis)) * planet.ground_radius
	var green: Dictionary = GREEN if ground < 0 else FLOOR[ground]
	var flowers: Array = land[0]["flowers"] if ground < 0 else green["flowers"]
	# (calm ground here, thick grass there)
	var thick: float = float(green["thick"]) * much * (0.25 + 1.15 * smoothstep(0.30, 0.62, Nature.patch(dir)))
	if rail < 3.6 and rail > 1.5 and ground < 0:
		flowers = TRACKSIDE
		thick += 0.8
	# Flowers in patches of one kind, where the country blooms at all: between such places it is calm and green.
	var bloom := 1.0 if ground >= 0 or rail < 3.6 else smoothstep(0.44, 0.56, Nature.patch(dir, 19.0, 7))
	var found := []
	var sum := 0.0
	if bloom > 0.0:
		for k in flowers.size():
			var flower: Array = flowers[k]
			var there := Nature.patch(dir, flower[1], 1 + k) * (0.75 + 0.25 * bloom)
			var from := 0.78 - 0.62 * float(flower[2])
			if there > from:
				sum += 3.0 * float(flower[3]) * minf(much * 1.3, 1.0) * smoothstep(from, from + 0.13, there)
				found.append([flower[0], sum])
				thick *= 0.7
	var near := here.near(at)
	return [thick + sum + (2.6 if near.x < 3.8 else 0.0) + (0.5 if near.y < 3.6 else 0.0), thick, green["of"], sum, land[2], ground, much, found, near.x > 3.8 and near.y > 3.6 and rail > 3.0]


## What grows at one place, if anything: `chance` is anything between nothing and the most there can be in a square metre.
func _sow(here: Nature.Frame, what: Array, at: Vector2, dir: Vector3, chance: float, rng: RandomNumberGenerator) -> void:
	var thick: float = what[1]
	var grasses: Array = what[2]
	var near := Vector4(9.0, 9.0, 9.0, 9.0) if what[8] else here.near(at)
	if near.z < 0.9 or near.w < 0.4:
		return  # (on a road or in the water)
	if near.x < 2.4:
		# Beside a road: tufts and flowers in patches at its edge.
		var off: float = world.planet.path_distance(dir) - 0.80
		if off < 0.12:
			return
		if off < 1.7:
			thick += 2.6 * minf(float(what[6]) * 1.5, 1.0) * (1.0 - smoothstep(0.35, 1.7, off)) * smoothstep(0.34, 0.60, Nature.patch(dir, 3.4, 9))
			if what[5] < 0:
				grasses = VERGE
	if near.y < 2.2 and near.y > 0.3:
		thick += 0.5
	if chance < what[3]:
		for flower: Array in what[7]:
			if chance < flower[1]:
				_plant(flower[0], here, what, at, dir, rng)
				return
	if chance - float(what[3]) < thick:
		_plant(grasses[rng.randi() % grasses.size()], here, what, at, dir, rng)


func _plant(kind: String, here: Nature.Frame, what: Array, at: Vector2, dir: Vector3, rng: RandomNumberGenerator) -> void:
	if world.is_taken(dir) or here.on_floor(dir) if what[8] else not here.is_plantable(at, dir, 0.92):
		return
	var colors := {}
	if (what[4] or what[5] == MAGIC) and SHINING.has(kind):
		colors = Nature.MAGIC_GREEN if kind == "fern" and not what[4] else SHINING[kind]
	Nature.sow(_garden, kind, dir, rng, colors)
