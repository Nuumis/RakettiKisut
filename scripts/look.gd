extends RefCounted
## What the hero looks like: a girl or a boy, the hair, the colours, the face, the cat's ears, a
## tail and the clothes underneath. Only tables and small functions; girl.gd builds the child.
##
## A look is a Dictionary, and every value in it is an id from the tables below:
##
##   {"kind": "girl", "hair": "bunches", "hair_color": "chestnut", "skin": "sunray", "eyes": "hazel",
##    "brows": "soft", "ears": "cat", "tail": "none", "extra": "none", "own": "red_dress"}
##
## Whoever is making one asks Look.of(): it fills in what is missing (today's girl, so that the saves from
## before there were looks show her as she always was) and puts right what does not fit together.
##
## Every choice has a "name" (short and warm, in Finnish) and, if it is only for one of the two, "for".
## Look.choices("hair", "boy") gives the ids that a boy may have, in the order they are shown.

const Items := preload("res://scripts/items.gd")

const KINDS := {
	"girl": {"name": "Tyttö"},
	"boy": {"name": "Poika"},
}

## The hair. `cap` is the model that sits on the head (models/hero_hair.py); `loose` are pieces that
## swing: [model, where it hangs from the middle of the head, which side (-1, 1: the model is made for her
## right side and mirrored; 0: in the middle), how loosely, how long it is, where it hangs under a hat
## (null: the hat hides it)]. `wide`: how much wider than plain hair (metres) it is where a headband or a
## wreath sits. `ears`: how much further out and up the cat's ears stand on it. `tied`: the colour of the
## bobbles or the band, by its name in pal.gd.
const HAIR := {
	"bunches": {"name": "Saparot", "for": "girl", "cap": "hair_bunches", "tied": "RED",
		"loose": [["hair_bunch", Vector3(0.205, -0.042, 0.092), -1, 1.0, 0.21, Vector3(0.205, -0.042, 0.092)], ["hair_bunch", Vector3(0.205, -0.042, 0.092), 1, 1.0, 0.21, Vector3(0.205, -0.042, 0.092)]]},
	"long": {"name": "Pitkät hiukset", "for": "girl", "cap": "hair_long",
		"loose": [["hair_long_back", Vector3(0.0, -0.060, 0.170), 0, 0.55, 0.42, Vector3(0.0, -0.060, 0.170)],
			["hair_long_side", Vector3(0.186, -0.075, 0.020), -1, 0.45, 0.24, Vector3(0.186, -0.075, 0.020)], ["hair_long_side", Vector3(0.186, -0.075, 0.020), 1, 0.45, 0.24, Vector3(0.186, -0.075, 0.020)]]},
	"braids": {"name": "Kaksi lettiä", "for": "girl", "cap": "hair_braided_cap", "tied": "YELLOW",
		"loose": [["hair_braid", Vector3(0.200, -0.085, 0.045), -1, 0.7, 0.30, Vector3(0.200, -0.085, 0.045)], ["hair_braid", Vector3(0.200, -0.085, 0.045), 1, 0.7, 0.30, Vector3(0.200, -0.085, 0.045)]]},
	"braid": {"name": "Paksu letti", "for": "girl", "cap": "hair_back_cap", "tied": "WATER",
		"loose": [["hair_thick_braid", Vector3(0.0, -0.075, 0.225), 0, 0.55, 0.38, Vector3(0.0, -0.075, 0.225)]]},
	"bob": {"name": "Polkkatukka", "for": "girl", "cap": "hair_bob", "wide": 0.012, "ears": Vector2(0.004, 0.004)},
	"buns": {"name": "Nutturat", "for": "girl", "cap": "hair_buns", "tied": "ROSE"},
	"ponytail": {"name": "Poninhäntä", "for": "girl", "cap": "hair_pony_cap", "tied": "WATER",
		"loose": [["hair_pony", Vector3(0.0, 0.200, 0.170), 0, 0.7, 0.32, Vector3(0.0, -0.050, 0.220)]]},
	"side_tail": {"name": "Sivuponnari", "for": "girl", "cap": "hair_side_cap", "tied": "PLUM",
		"loose": [["hair_side_pony", Vector3(0.186, 0.092, 0.120), 1, 0.8, 0.28, Vector3(0.196, -0.040, 0.100)]]},
	"waves": {"name": "Laineet ja panta", "for": "girl", "cap": "hair_waves", "tied": "RED", "wide": 0.008},
	"pixie": {"name": "Keijutukka", "for": "girl", "cap": "hair_pixie"},
	"puffs": {"name": "Pörröpallot", "for": "girl", "cap": "hair_puffs_cap", "tied": "YELLOW",
		"loose": [["hair_puff", Vector3(0.146, 0.118, 0.150), -1, 0.30, 0.14, null], ["hair_puff", Vector3(0.146, 0.118, 0.150), 1, 0.30, 0.14, null]]},
	"tousled": {"name": "Pörrötukka", "for": "boy", "cap": "hair_tousled"},
	"parted": {"name": "Sivujakaus", "for": "boy", "cap": "hair_parted"},
	"bowl": {"name": "Pottatukka", "for": "boy", "cap": "hair_bowl", "wide": 0.006},
	"spikes": {"name": "Piikkitukka", "for": "boy", "cap": "hair_spikes"},
	"cap_flat": {"name": "Lippatukka", "for": "boy", "cap": "hair_cap_flat"},
	"topknot": {"name": "Pikkunuttura", "for": "boy", "cap": "hair_topknot", "tied": "WATER"},
	"buzz": {"name": "Siili", "for": "boy", "cap": "hair_buzz"},
	"lion": {"name": "Leijonanharja", "for": "boy", "cap": "hair_lion", "wide": 0.030, "ears": Vector2(0.018, 0.034)},
	"afro_short": {"name": "Lampaanvilla", "for": "boy", "cap": "hair_afro_short", "wide": 0.024, "ears": Vector2(0.010, 0.022)},
	"curls": {"name": "Kiharat", "cap": "hair_curls", "wide": 0.030, "ears": Vector2(0.012, 0.024)},
	"afro": {"name": "Afro", "cap": "hair_afro", "wide": 0.070, "ears": Vector2(0.030, 0.070)},
	"half_long": {"name": "Puolipitkä", "cap": "hair_half_long"},
}

## Hair that the shader draws small curls on: how far apart, and the ball they lie on (its middle and how wide).
const CURLS := {
	"hair_afro": [0.036, Vector4(0.0, 0.055, 0.040, 0.29)],
	"hair_curls": [0.044, Vector4(0.0, 0.025, 0.035, 0.25)],
	"hair_afro_short": [0.030, Vector4(0.0, 0.030, 0.034, 0.24)],
	"hair_puff": [0.030, Vector4(0.052, 0.036, 0.036, 0.105)],
}

const HAIR_COLORS := {
	"black": {"name": "Lakritsi", "color": [Color("40384a"), Color("29232f")], "gleam": [Color("716a88"), Color("4f4863")]},
	"brown": {"name": "Kaakao", "color": [Color("4c2f25"), Color("352018")], "gleam": [Color("7d5645"), Color("583a2f")]},
	"chestnut": {"name": "Kastanja", "color": [Color("5a3a2c"), Color("43291f")], "gleam": [Color("8a5f49"), Color("6a4434")]},
	"nut": {"name": "Pähkinä", "color": [Color("91643f"), Color("6c462b")], "gleam": [Color("bd8f62"), Color("946844")]},
	"honey": {"name": "Hunaja", "color": [Color("dba756"), Color("b47e3b")], "gleam": [Color("f3d08b"), Color("cda05c")]},
	"vanilla": {"name": "Vanilja", "color": [Color("f2e0ae"), Color("d2b880")], "gleam": [Color("fff8de"), Color("e8d6a6")]},
	"carrot": {"name": "Porkkana", "color": [Color("e2843c"), Color("b55c2b")], "gleam": [Color("f8b06f"), Color("cf7f45")]},
	"maple": {"name": "Vaahtera", "color": [Color("a64730"), Color("7c3125")], "gleam": [Color("d07553"), Color("9f4f3b")]},
	"rose": {"name": "Vadelma", "color": [Color("ef92a8"), Color("cb6881")], "gleam": [Color("fdc0cc"), Color("df90a3")]},
	"sea": {"name": "Meri", "color": [Color("4f91a9"), Color("356b83")], "gleam": [Color("8ac3d3"), Color("5c96aa")]},
}

## From very light to very dark; each with a blush, lips and freckles that suit it.
const SKINS := {
	"dawn": {"name": "Aamurusko", "color": [Color("fce8d8"), Color("eac0ab")], "blush": [Color("f8b6b0"), Color("e08f90")], "lips": Color("b8444f"), "dots": Color("d9977b")},
	"sunray": {"name": "Päivänsäde", "color": [Color("f8dcb8"), Color("e3ae8d")], "blush": [Color("f4b0a4"), Color("d98982")], "lips": Color("b03a45"), "dots": Color("cf8a66")},
	"beach": {"name": "Hiekkaranta", "color": [Color("f0cb9f"), Color("d39d75")], "blush": [Color("ec9e88"), Color("cd7b6a")], "lips": Color("a8383f"), "dots": Color("bd7c50")},
	"amber": {"name": "Meripihka", "color": [Color("e0ae7e"), Color("bd825a")], "blush": [Color("dc8a70"), Color("b8664f")], "lips": Color("9f3538"), "dots": Color("a5683f")},
	"autumn": {"name": "Syysilta", "color": [Color("c88f60"), Color("a16a44")], "blush": [Color("c9735a"), Color("a15140")], "lips": Color("93302f"), "dots": Color("8c5533")},
	"copper": {"name": "Kupari", "color": [Color("a76f47"), Color("7f4f31")], "blush": [Color("b0604a"), Color("8a4537")], "lips": Color("83292b"), "dots": Color("70432a")},
	"oak": {"name": "Tammi", "color": [Color("845334"), Color("603921")], "blush": [Color("98523e"), Color("733829")], "lips": Color("742629"), "dots": Color("55311d")},
	"night": {"name": "Tähtiyö", "color": [Color("5f3d2b"), Color("442a1d")], "blush": [Color("83493a"), Color("5f3128")], "lips": Color("96433f"), "dots": Color("3c2418")},
}

## The iris, and the light at its foot.
const EYES := {
	"hazel": {"name": "Pähkinä", "color": [Color("a5633a"), Color("dc9959")]},
	"cocoa": {"name": "Kaakao", "color": [Color("6b402b"), Color("a06a45")]},
	"gold": {"name": "Kulta", "color": [Color("c88a22"), Color("f7d368")]},
	"forest": {"name": "Metsä", "color": [Color("41845a"), Color("97cd7b")]},
	"lake": {"name": "Järvi", "color": [Color("3a7ba9"), Color("8dcfe6")]},
	"violet": {"name": "Orvokki", "color": [Color("7858a8"), Color("bb9edb")]},
}

## [how thick, how much they arch, how much the outer ends drop], in metres on the face.
const BROWS := {
	"soft": {"name": "Pehmeät", "shape": Vector3(0.0050, 0.0085, -0.0035)},
	"thick": {"name": "Tuuheat", "shape": Vector3(0.0074, 0.0085, 0.0015)},
	"round": {"name": "Pyöreät", "shape": Vector3(0.0046, 0.0165, -0.0010)},
	"dots": {"name": "Pisteet", "shape": Vector3(0.0085, 0.0030, 0.0)},
}

## The cat's ears. `inner`: the colour inside, if it is not pink. `wide`: how much further out they stand.
const EARS := {
	"cat": {"name": "Kissankorvat", "model": "ear_cat"},
	"tipped": {"name": "Tummat kärjet", "model": "ear_tipped"},
	"folded": {"name": "Luppakorvat", "model": "ear_folded"},
	"lynx": {"name": "Ilveksen tupsut", "model": "ear_lynx"},
	"bear": {"name": "Karhunkorvat", "model": "ear_bear"},
	"fennec": {"name": "Aavikkoketun korvat", "model": "ear_fennec"},
}

const TAILS := {
	"none": {"name": "Ei häntää"},
	"slim": {"name": "Kissanhäntä", "model": "tail_slim", "long": 0.5},
	"bushy": {"name": "Tuuhea häntä", "model": "tail_bushy", "long": 0.46},
	"striped": {"name": "Raitahäntä", "model": "tail_striped", "long": 0.5},
	"fox": {"name": "Ketunhäntä", "model": "tail_fox", "long": 0.48},
	"bobtail": {"name": "Töpöhäntä", "model": "tail_bobtail", "long": 0.12},
}

## What is painted on the face, or stuck to it: the numbers of hero_face.gdshader.
const EXTRAS := {
	"none": {"name": "Ei mitään", "number": 0},
	"freckles": {"name": "Pisamat", "number": 1},
	"rosy": {"name": "Punaposket", "number": 2},
	"plaster": {"name": "Laastari", "number": 3},
	"whiskers": {"name": "Viikset", "number": 4},
	"star": {"name": "Tähti", "number": 5, "color": Color("f2c94c")},
	"heart": {"name": "Sydän", "number": 6, "color": Color("da4a55")},
}

## The clothes underneath: what shows on a part of the body where nothing from the wardrobe is worn.
## `wear` is part -> a garment, with the same words as in clothes.gd (style, color, trim, pattern ...: see
## outfit.gd). If it is all in one piece (`dress`), `halves` says what is left of it when only a
## shirt or only trousers are put on over it.
const OWN := {
	"red_dress": {"name": "Punainen mekko", "for": "girl",
		"wear": {"dress": {"style": "dress", "color": "RED", "trim": "CREAM"}},
		"halves": {"shirt": {"style": "blouse", "color": "RED", "trim": "CREAM"}, "legs": {"style": "skirt", "color": "RED", "trim": "CREAM"}}},
	"pinafore": {"name": "Liivimekko", "for": "girl",
		"wear": {"dress": {"style": "pinafore", "color": "DENIM", "trim": "YELLOW", "under": {"style": "long", "color": "WHITE", "trim": "RED", "pattern": "stripes", "print": "RED"}},
			"socks": {"style": "socks", "color": "RED", "trim": "WHITE"}, "feet": {"style": "sneakers", "color": "YELLOW", "trim": "CREAM"}},
		"halves": {"shirt": {"style": "long", "color": "WHITE", "trim": "RED", "pattern": "stripes", "print": "RED"}, "legs": {"style": "skirt", "color": "DENIM", "trim": "DENIM"}}},
	"dungarees": {"name": "Haalarit", "for": "girl",
		"wear": {"dress": {"style": "dungarees", "color": "ROSE", "trim": "CREAM", "under": {"style": "tee", "color": "WHITE", "trim": "YELLOW", "pattern": "motifs", "motif": "dot", "print": "YELLOW"}},
			"feet": {"style": "sneakers", "color": "WHITE", "trim": "ROSE"}},
		"halves": {"shirt": {"style": "tee", "color": "WHITE", "trim": "YELLOW", "pattern": "motifs", "motif": "dot", "print": "YELLOW"}, "legs": {"style": "rolled", "color": "ROSE", "trim": "CREAM"}}},
	"tunic": {"name": "Tunika", "for": "girl",
		"wear": {"shirt": {"style": "tunic", "color": "WATER", "trim": "YELLOW", "pattern": "motifs", "motif": "flower", "print": "WHITE", "print2": "YELLOW"},
			"legs": {"style": "leggings", "color": "PLUM", "trim": "PLUM"}, "feet": {"style": "ballet", "color": "YELLOW", "trim": "YELLOW"}}},
	"cardigan": {"name": "Neule ja hame", "for": "girl",
		"wear": {"shirt": {"style": "sweater", "color": "CREAM", "trim": "GINGER", "pattern": "picture", "motif": "cat", "print": "GINGER", "print2": "DARK"},
			"legs": {"style": "skirt", "color": "PINE", "trim": "PINE", "pattern": "checks", "print": "GRASS"}, "socks": {"style": "tights", "color": "GINGER", "trim": "GINGER"}, "feet": {"style": "strap", "color": "WOOD", "trim": "CREAM"}}},
	"sun_dress": {"name": "Hellemekko", "for": "girl",
		"wear": {"dress": {"style": "sundress", "color": "YELLOW", "trim": "WHITE", "third": "RED", "pattern": "motifs", "motif": "strawberry", "print": "RED", "print2": "LEAF"},
			"feet": {"style": "sandals", "color": "WOOD", "trim": "SAND"}},
		"halves": {"shirt": {"style": "tank", "color": "YELLOW", "trim": "WHITE"},
			"legs": {"style": "skirt", "color": "YELLOW", "trim": "WHITE", "pattern": "motifs", "motif": "strawberry", "print": "RED", "print2": "LEAF"}}},
	"stripes_shorts": {"name": "Raitapaita", "for": "boy",
		"wear": {"shirt": {"style": "tee", "color": "WHITE", "trim": "RED", "pattern": "stripes", "print": "RED"}, "legs": {"style": "shorts", "color": "LEAF", "trim": "PINE"},
			"socks": {"style": "socks", "color": "WHITE", "trim": "LEAF"}, "feet": {"style": "sneakers", "color": "RED", "trim": "WHITE"}}},
	"boy_dungarees": {"name": "Haalarit", "for": "boy",
		"wear": {"dress": {"style": "dungarees", "color": "DENIM", "trim": "CREAM", "under": {"style": "tee", "color": "YELLOW", "trim": "GINGER"}},
			"feet": {"style": "sneakers", "color": "WHITE", "trim": "DENIM"}},
		"halves": {"shirt": {"style": "tee", "color": "YELLOW", "trim": "GINGER"}, "legs": {"style": "rolled", "color": "DENIM", "trim": "CREAM"}}},
	"hoodie": {"name": "Huppari", "for": "boy",
		"wear": {"shirt": {"style": "hoodie", "color": "GINGER", "trim": "CREAM"}, "legs": {"style": "trousers", "color": "DENIM", "trim": "DENIM"}, "feet": {"style": "sneakers", "color": "WATER", "trim": "WHITE"}}},
	"braces": {"name": "Kauluspaita ja henkselit", "for": "boy",
		"wear": {"shirt": {"style": "polo", "color": "WHITE", "trim": "WHITE", "pattern": "pinstripes", "print": "WATER"}, "legs": {"style": "braces", "color": "WOOD", "trim": "RED"},
			"socks": {"style": "knee", "color": "WATER", "trim": "WHITE"}, "feet": {"style": "strap", "color": "DARK", "trim": "CREAM"}}},
	"star_jumper": {"name": "Tähtineule", "for": "boy",
		"wear": {"shirt": {"style": "sweater", "color": "NIGHT", "trim": "YELLOW", "pattern": "picture", "motif": "star", "print": "YELLOW", "print2": "WHITE"}, "legs": {"style": "rolled", "color": "SAND", "trim": "CREAM"},
			"socks": {"style": "socks", "color": "YELLOW", "trim": "NIGHT"}, "feet": {"style": "sneakers", "color": "WHITE", "trim": "YELLOW"}}},
	"checked_shirt": {"name": "Ruutupaita", "for": "boy",
		"wear": {"shirt": {"style": "buttoned", "color": "LEAF", "trim": "LEAF", "third": "CREAM", "pattern": "checks", "print": "NIGHT"}, "legs": {"style": "rolled", "color": "DENIM", "trim": "SKY"},
			"feet": {"style": "boots", "color": "WOOD", "trim": "WOOD", "third": "DARK"}}},
}

## The one who was there before anybody could choose: the daughter's own character.
const TODAY := {
	"kind": "girl", "hair": "bunches", "hair_color": "chestnut", "skin": "sunray", "eyes": "hazel",
	"brows": "soft", "ears": "cat", "tail": "none", "extra": "none", "own": "red_dress",
}
## What a boy has where nothing has been said.
const HIM := {
	"kind": "boy", "hair": "tousled", "hair_color": "nut", "skin": "sunray", "eyes": "forest",
	"brows": "thick", "ears": "cat", "tail": "none", "extra": "none", "own": "stripes_shorts",
}

## Six children of each kind to begin from (starts()): the first is the one the game has always had.
const STARTS := {
	"girl": [
		{},
		{"hair": "braids", "hair_color": "carrot", "skin": "dawn", "eyes": "lake", "ears": "tipped", "tail": "fox", "extra": "freckles", "own": "pinafore"},
		{"hair": "puffs", "hair_color": "black", "skin": "oak", "eyes": "cocoa", "brows": "round", "ears": "bear", "extra": "star", "own": "dungarees"},
		{"hair": "long", "hair_color": "black", "skin": "beach", "eyes": "violet", "tail": "slim", "own": "cardigan"},
		{"hair": "bob", "hair_color": "rose", "skin": "sunray", "eyes": "gold", "brows": "round", "ears": "folded", "tail": "bobtail", "extra": "heart", "own": "tunic"},
		{"hair": "curls", "hair_color": "brown", "skin": "copper", "eyes": "forest", "ears": "lynx", "tail": "striped", "extra": "rosy", "own": "sun_dress"},
	],
	"boy": [
		{},
		{"hair": "afro_short", "hair_color": "black", "skin": "night", "eyes": "gold", "brows": "round", "tail": "slim", "own": "hoodie"},
		{"hair": "spikes", "hair_color": "honey", "skin": "dawn", "eyes": "lake", "brows": "soft", "ears": "lynx", "extra": "freckles", "own": "boy_dungarees"},
		{"hair": "bowl", "hair_color": "black", "skin": "beach", "eyes": "cocoa", "brows": "soft", "ears": "tipped", "tail": "striped", "own": "star_jumper"},
		{"hair": "lion", "hair_color": "carrot", "skin": "amber", "eyes": "hazel", "tail": "fox", "extra": "rosy", "own": "braces"},
		{"hair": "half_long", "hair_color": "brown", "skin": "copper", "eyes": "forest", "ears": "folded", "tail": "bobtail", "extra": "plaster", "own": "checked_shirt"},
	],
}

const TABLES := {"kind": KINDS, "hair": HAIR, "hair_color": HAIR_COLORS, "skin": SKINS, "eyes": EYES, "brows": BROWS, "ears": EARS,
	"tail": TAILS, "extra": EXTRAS, "own": OWN}


## A whole look from what was saved. What is missing or not known any more is as it was before there
## were looks: today's girl (or, for a boy, a boy).
static func of(data: Variant = {}) -> Dictionary:
	var given: Dictionary = data if data is Dictionary else {}
	var kind := "boy" if str(given.get("kind", "")) == "boy" else "girl"
	var look: Dictionary = (HIM if kind == "boy" else TODAY).duplicate()
	for part: String in look:
		var id := str(given.get(part, ""))
		if part != "kind" and TABLES[part].has(id) and fits(part, id, kind):
			look[part] = id
	return look


## Whether this choice is one for a girl, or for a boy.
static func fits(part: String, id: String, kind: String) -> bool:
	return TABLES[part][id].get("for", kind) == kind


## The ids that a girl or a boy can choose from, in the order they are shown.
static func choices(part: String, kind: String) -> Array[String]:
	var list: Array[String] = []
	for id: String in TABLES[part]:
		if fits(part, id, kind):
			list.append(id)
	return list


## Whether a garment (an id in clothes.gd) is one for this child: its "for" says "girl" or "boy", or nothing.
static func suits(item_id: String, look: Dictionary) -> bool:
	var kind: String = look.get("kind", "girl")
	return Items.ITEMS.get(item_id, {}).get("for", kind) == kind


## Six ready children to begin from, all different: whole looks.
static func starts(kind: String) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for start: Dictionary in STARTS["boy" if kind == "boy" else "girl"]:
		list.append(of(start.merged({"kind": kind})))
	return list


## A look as a few words with commas between them, for messages to the other player's game, and back.
static func pack(look: Dictionary) -> String:
	return ",".join(TODAY.keys().map(func(part: String) -> String: return look[part]))


static func unpack(words: String) -> Dictionary:
	var look := {}
	var parts := TODAY.keys()
	var ids := words.split(",")
	for i in mini(ids.size(), parts.size()):
		look[parts[i]] = ids[i]
	return of(look)


## How well each colour of hair goes with each skin, for the dice (0: never by chance; whoever makes the child
## may put any two together). In the order of HAIR_COLORS.
const GOES_WITH := {
	"dawn": [2, 2, 3, 3, 4, 4, 5, 4, 3, 2], "sunray": [3, 3, 4, 4, 4, 3, 3, 3, 2, 2], "beach": [5, 4, 4, 3, 2, 0, 2, 3, 2, 1], "amber": [5, 5, 4, 2, 1, 0, 1, 3, 1, 1],
	"autumn": [6, 5, 3, 1, 0, 0, 1, 2, 1, 1], "copper": [6, 5, 2, 0, 0, 0, 1, 2, 1, 1], "oak": [7, 3, 1, 0, 0, 0, 0, 2, 1, 1], "night": [8, 2, 0, 0, 0, 0, 0, 2, 1, 1],
}
## The same for the eyes, in the order of EYES: on light skin, and on dark skin.
const EYES_LIGHT := [3, 2, 2, 4, 4, 2]
const EYES_DARK := [4, 4, 4, 2, 0, 1]


## Any child, all by chance: a girl, a boy, or either; colours that look well together. Whoever throws the dice
## again gets another head of hair, other clothes and another skin than in `before`.
static func random(kind := "", before := {}) -> Dictionary:
	if not KINDS.has(kind):
		kind = "girl" if randf() < 0.5 else "boy"
	var look := {"kind": kind}
	for part: String in TODAY:
		if part == "kind":
			continue
		var ids := choices(part, kind)
		if part in ["hair", "own", "skin"]:
			ids.erase(before.get(part, ""))
		look[part] = ids.pick_random()
	look["hair_color"] = _by_weight(HAIR_COLORS.keys(), GOES_WITH[look["skin"]])
	look["eyes"] = _by_weight(EYES.keys(), EYES_DARK if SKINS.keys().find(look["skin"]) >= 4 else EYES_LIGHT)
	# Most have nothing on their face, and many have no tail.
	if randf() < 0.45:
		look["extra"] = "none"
	if randf() < 0.25:
		look["tail"] = "none"
	return look


static func _by_weight(ids: Array, weights: Array) -> String:
	var left := randf() * float(weights.reduce(func(sum: int, one: int) -> int: return sum + one, 0))
	for i in ids.size():
		left -= weights[i]
		if left < 0.0:
			return ids[i]
	return ids[0]
