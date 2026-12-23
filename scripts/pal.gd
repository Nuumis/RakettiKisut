extends RefCounted
## Every colour in the game.
##
## The five named colours come straight from the design notes. Everything else
## is a lighter, darker or blended relative of them, so the whole world stays
## in one warm family.

const SCARLET := Color("da2c38")  # Scarlet Rush
const TURF := Color("226f54")     # Turf Green
const WILLOW := Color("87c38f")   # Willow Green
const LEMON := Color("f4f0bb")    # Lemon Chiffon
const COFFEE := Color("43291f")   # Dark Coffee

# [lit, shade] pairs for the two-tone materials. "Lit" is what you see in
# sunlight, "shade" is what you see in shadow.
const GRASS := [Color("87c38f"), Color("549971")]
const CLOVER := [Color("9bd09c"), Color("62a67b")]
const LEAF := [Color("3d8b68"), Color("226f54")]
const PINE := [Color("2e7d5c"), Color("1a5a44")]
const CREAM := [Color("f4f0bb"), Color("d9c88f")]
const SAND := [Color("efe3ae"), Color("cdb786")]
const RED := [Color("da2c38"), Color("a31f33")]
const ROSE := [Color("ee8a8a"), Color("c9606a")]
const WOOD := [Color("9a6845"), Color("6b432d")]
const DARK := [Color("5a3a2c"), Color("43291f")]
const SKIN := [Color("f8dcb8"), Color("e3ae8d")]
const PINK := [Color("f4b0a4"), Color("d98982")]
const GINGER := [Color("ea9550"), Color("c06a3a")]
const ROCK := [Color("d2cba6"), Color("a39c7d")]
const WHITE := [Color("fffbe2"), Color("e6dcb4")]
const GREY := [Color("bdb7a8"), Color("8e887a")]
const NIGHT := [Color("4c4670"), Color("302b4c")]
const PLUM := [Color("8f5f7e"), Color("623c58")]
# Extra colours for clothes, kept soft so they sit well with the rest.
const YELLOW := [Color("f2c94c"), Color("c99a2e")]
const COFFEE_PAIR := [Color("43291f"), Color("2e1c15")]
const DENIM := [Color("6f93b0"), Color("4a6c88")]
# (area sankari) More colours of cloth for the wardrobe, by name in pair_named().
const CLOTH := {
	"SKY": [Color("8fc6dc"), Color("649fbd")], "NAVY": [Color("3d4a78"), Color("2a3358")], "LILAC": [Color("b9a0d6"), Color("9179b2")], "MINT": [Color("a8dcc0"), Color("7cb79a")],
	"PEACH": [Color("f7b98f"), Color("db9069")], "BERRY": [Color("a8385f"), Color("7d2646")], "MUSTARD": [Color("dba53a"), Color("b07d27")], "OLIVE": [Color("8a8a45"), Color("656634")],
	"TURQUOISE": [Color("48b5b0"), Color("2f8d8c")], "LIME": [Color("b9cf55"), Color("8fa63c")], "BLACK": [Color("453f4c"), Color("2d2833")], "STONE": [Color("b9b2a4"), Color("8f887c")],
	"BRICK": [Color("c2573b"), Color("95402b")], "BLUSH": [Color("f6cfc9"), Color("d9a7a1")], "LEMON": [Color("f9e88c"), Color("e6bd5c")], "COCOA": [Color("7a5240"), Color("593a2c")],
}


## A [lit, shade] pair by its name, e.g. pair_named("RED"). Used by clothes,
## whose colours are written as names in items.gd.
static func pair_named(pair_name: String) -> Array:
	match pair_name:
		"GRASS": return GRASS
		"CLOVER": return CLOVER
		"LEAF": return LEAF
		"PINE": return PINE
		"CREAM": return CREAM
		"SAND": return SAND
		"RED": return RED
		"ROSE": return ROSE
		"WOOD": return WOOD
		"DARK": return DARK
		"SKIN": return SKIN
		"PINK": return PINK
		"GINGER": return GINGER
		"ROCK": return ROCK
		"WHITE": return WHITE
		"WATER": return WATER
		"GREY": return GREY
		"PLUM": return PLUM
		"NIGHT": return NIGHT
		"YELLOW": return YELLOW
		"DENIM": return DENIM
	return CLOTH.get(pair_name, CREAM)  # (area sankari)
const WATER := [Color("3fa08a"), Color("2b8270")]
const WATER_PATCH := Color("66bd9f")
const WATER_DEEP := [Color("2f8481"), Color("21686b")]
# The ground of the different places on the home planet (home_planet.gd).
const LAWN := [Color("93cf8f"), Color("5fa873")]
const LAWN_PATCH := [Color("a3d796"), Color("6cb17a")]
const HAY := [Color("b7d784"), Color("84ad68")]
const HAY_PATCH := [Color("dbdd8c"), Color("aeb268")]
const PASTURE := [Color("a5cd86"), Color("73a368")]
const MOSS := [Color("6fa765"), Color("487d50")]
const NEEDLES := [Color("b1935f"), Color("866a44")]
const WOOD_MOSS := [Color("67a05c"), Color("3f7449")]    # (metsat: under the spruces)
const WOOD_FLOOR := [Color("8c9a55"), Color("5f7040")]   # (needles with moss growing over them)
const GROVE := [Color("a5d08d"), Color("70a76f")]
const GROVE_PATCH := [Color("c6d98f"), Color("93b06e")]
const MAGIC_MOSS := [Color("5d9a92"), Color("3a6c70")]
const MAGIC_PATCH := [Color("8179ad"), Color("585187")]
const GOLD := Color("f0c75e")
