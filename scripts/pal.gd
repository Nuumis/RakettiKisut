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
	return CREAM
const WATER := [Color("3fa08a"), Color("2b8270")]
const WATER_PATCH := Color("66bd9f")
const GOLD := Color("f0c75e")
