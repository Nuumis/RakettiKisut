extends RefCounted
## Who is who: what each cat with a name or a job looks like, and the looks that
## the others share. Every word is a variable of walking_cat.gd.

const Pal := preload("res://scripts/pal.gd")

const TABBY := [Color("c06a3a"), Color("98502c")]        # on ginger
const TABBY_GREY := [Color("857f74"), Color("625d55")]   # on grey
const TABBY_BROWN := [Color("6b432d"), Color("4c2e20")]  # on brown
const BROWN := [Color("b08a62"), Color("866545")]
const SMOKE := [Color("8f96a6"), Color("666c80")]
const SOOT := [Color("57505f"), Color("3b3546")]
const COCOA := [Color("7a5340"), Color("573a2d")]
const MINT := [Color("9fdc8c"), Color("69ab66")]
const MINT_BELLY := [Color("e4f6c6"), Color("b9d59a")]

## By name. What is said here comes on top of the coat that a story gives.
const NAMED := {
	# The first planet.
	"Mirri": {"build": "cat", "fur": Pal.GINGER, "belly": Pal.CREAM, "socks": Pal.WHITE, "stripes": TABBY, "tail_tip": Pal.WHITE, "tip_length": 0.2,
			"sock_height": 0.2, "gear": "collar_red"},
	"Nöpö": {"build": "round", "fur": Pal.GREY, "belly": Pal.WHITE, "socks": Pal.WHITE, "ears": SMOKE, "sock_height": 0.5, "bib": 1.0, "blaze": 1.0,
			"gear": "bowtie_denim"},
	"Unikki": {"build": "fluffy", "fur": SOOT, "belly": SMOKE, "eyes_shine": true, "sleepy": 0.85, "rest": "loaf"},
	# The others.
	"Kippari": {"build": "fluffy", "fur": Pal.DENIM, "belly": Pal.WHITE, "socks": Pal.WHITE, "bib": 0.6, "gear": "sailor"},
	"Lumi": {"build": "fluffy", "fur": Pal.WHITE, "belly": Pal.WHITE, "ears": Pal.ROSE, "gear": "scarf_red"},
	"Kipa": {"build": "slim", "fur": Pal.GINGER, "belly": Pal.WHITE, "socks": Pal.WHITE, "sock_height": 0.5, "bib": 0.8, "blaze": 0.8},
	"Raapa": {"build": "cat", "fur": Pal.GREY, "belly": Pal.WHITE, "stripes": TABBY_GREY, "gear": "collar_yellow"},
	"Uninen": {"build": "round", "fur": Pal.CREAM, "belly": Pal.WHITE, "sleepy": 1.0, "rest": "loaf"},
	"Bipsu": {"build": "cat", "gear": "goggles_yellow"},
	"Verso": {"build": "round", "gear": "leaf"},
	# The games (scripts/games/): the goalkeeper, the one who sleeps in the other goal, two who
	# play along, those who watch, and the master of mölkky.
	"Koppari": {"build": "slim", "fur": SOOT, "belly": Pal.WHITE, "socks": Pal.WHITE, "tail_tip": Pal.WHITE, "tip_length": 0.25, "bib": 0.9, "blaze": 0.9, "sock_height": 0.75,
			"gear": "cap_red"},
	"Torkku": {"build": "round", "fur": Pal.CREAM, "belly": Pal.WHITE, "stripes": Pal.GINGER, "tail_tip": Pal.GINGER, "bib": 0.6, "gear": "nightcap_denim", "rest": "sleep"},
	"Papu": {"build": "kitten", "fur": Pal.GINGER, "belly": Pal.WHITE, "socks": Pal.WHITE, "stripes": TABBY, "bib": 0.8, "blaze": 0.6, "sock_height": 0.5, "gear": "scarf_red"},
	"Harppu": {"build": "cat", "fur": Pal.GREY, "belly": Pal.WHITE, "stripes": TABBY_GREY, "socks": Pal.WHITE, "sock_height": 0.4, "gear": "scarf_denim"},
	"Keila": {"build": "fluffy", "fur": BROWN, "belly": Pal.CREAM, "stripes": TABBY_BROWN, "socks": Pal.CREAM, "sock_height": 0.4, "bib": 0.7, "blaze": 0.4, "gear": "bowtie_leaf"},
	"Lätty": {"build": "round", "fur": Pal.CREAM, "belly": Pal.WHITE, "patches": [Pal.GINGER, SMOKE, Pal.GINGER], "tail_tip": SMOKE, "tip_length": 0.5, "gear": "bow_denim"},
	"Hippu": {"build": "kitten", "fur": Pal.GINGER, "belly": Pal.CREAM, "stripes": TABBY, "tail_tip": Pal.WHITE, "bib": 0.7, "gear": "scarf_red"},
	"Tahvo": {"build": "kitten", "fur": SMOKE, "belly": Pal.WHITE, "bib": 1.0, "socks": Pal.WHITE, "sock_height": 0.4, "gear": "bow_denim"},
	"Pilke": {"build": "kitten", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.GINGER, SMOKE, SMOKE], "tail_tip": SMOKE, "tip_length": 0.6, "gear": "scarf_yellow"},
	"Nipsu": {"build": "kitten", "fur": Pal.CREAM, "belly": Pal.WHITE, "ears": SMOKE, "socks": SMOKE, "sock_height": 0.5, "tail_tip": SMOKE, "tip_length": 0.8, "gear": "scarf_red"},
	"Vekkuli": {"build": "kitten", "fur": Pal.GINGER, "belly": Pal.WHITE, "blaze": 1.0, "bib": 1.0, "tail_tip": Pal.WHITE, "tip_length": 0.8, "gear": "scarf_yellow"},
	"Kupla": {"build": "kitten", "fur": Pal.CREAM, "belly": Pal.WHITE, "stripes": Pal.GINGER, "gear": "bow_denim"},
	"Hilla": {"build": "kitten", "fur": Pal.GREY, "belly": Pal.WHITE, "patches": [SMOKE, Pal.GINGER, SMOKE], "bib": 0.9, "gear": "scarf_red"},
	"Vilkas": {"build": "slim", "fur": Pal.GREY, "belly": Pal.WHITE, "stripes": SMOKE, "socks": Pal.WHITE, "sock_height": 0.5, "gear": "scarf_yellow"},
	"Pomppu": {"build": "kitten", "fur": SMOKE, "belly": Pal.WHITE, "socks": Pal.WHITE, "sock_height": 0.6, "bib": 0.9, "blaze": 0.8, "tail_tip": Pal.WHITE, "gear": "scarf_yellow"},
	# (kalastus) At the lake: the two who fish against her, and the one who whistles (fishing_contest.gd).
	"Sintti": {"build": "kitten", "fur": Pal.GINGER, "belly": Pal.WHITE, "socks": Pal.WHITE, "sock_height": 0.5, "bib": 0.9, "blaze": 1.0, "tail_tip": Pal.WHITE, "gear": "scarf_leaf"},
	"Lippa": {"build": "round", "fur": SMOKE, "belly": Pal.WHITE, "stripes": [Color("666c80"), Color("4a4f62")], "gear": "cap_denim"},
	# (metsat) In the three woods: the tree house, the log music of the birches, the magic forest.
	"Sammal": {"build": "fluffy", "fur": [Color("9b8a62"), Color("6d5f47")], "belly": Pal.CREAM, "stripes": [Color("7b6b49"), Color("56493a")], "socks": Pal.CREAM, "sock_height": 0.3, "gear": "leaf"},
	"Kaarna": {"build": "slim", "fur": Pal.WHITE, "belly": Pal.WHITE, "stripes": [Color("6b5a50"), Color("4b3d38")], "ears": [Color("6b5a50"), Color("4b3d38")], "gear": "bowtie_denim"},
	"Kuiske": {"build": "slim", "fur": [Color("8f86b8"), Color("665d92")], "belly": [Color("d9d2ee"), Color("b0a7d0")], "eyes_shine": true, "gear": "scarf_leaf"},
	"Tuomari Tassula": {"build": "fluffy", "fur": Pal.CREAM, "belly": Pal.WHITE, "ears": COCOA, "mask": COCOA, "tail_tip": COCOA, "tip_length": 0.6, "gear": "cap_red"},
	# (aarteet) In the ship that lies in the grass (treasure/captain.gd).
	"Kapteeni Kajuutta": {"build": "fluffy", "fur": SMOKE, "belly": Pal.WHITE, "socks": Pal.WHITE, "sock_height": 0.4, "bib": 1.0, "blaze": 0.9, "sleepy": 0.2, "gear": "pirate,scarf_red"},
}

## The shopkeepers, by the kind of their shop (shop.gd), and the two engine drivers.
const KEEPERS := {
	"kiosk": {"build": "round", "fur": Pal.GINGER, "belly": Pal.CREAM, "stripes": TABBY, "gear": "candyhat"},
	"goods": {"build": "cat", "fur": COCOA, "belly": Pal.CREAM, "socks": Pal.CREAM, "gear": "glasses,bowtie_leaf"},
	"clothes": {"build": "fluffy", "fur": Pal.WHITE, "belly": [Color("ffdfd2"), Color("e6b8ac")], "gear": "bow_rose,tape"},
	"fishing": {"build": "fluffy", "fur": Pal.DENIM, "belly": Pal.WHITE, "socks": Pal.WHITE, "bib": 0.7, "gear": "sailor"},
	"furniture": {"build": "slim", "fur": Pal.CREAM, "belly": Pal.WHITE, "ears": COCOA, "mask": COCOA, "socks": COCOA, "tail_tip": COCOA, "tip_length": 0.85, "gear": "collar_red"},
	"night": {"build": "round", "fur": Pal.GREY, "belly": Pal.WHITE, "bib": 0.8, "eyes_shine": true, "sleepy": 0.5, "gear": "nightcap_plum"},
	"shroom": {"build": "cat", "fur": Pal.PLUM, "belly": Pal.PINK, "socks": Pal.PINK, "gear": "shroomhat"},
	"mars": {"build": "round", "fur": MINT, "belly": MINT_BELLY, "feelers": true, "gear": "bowtie_yellow"},
	"jungle": {"build": "slim", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.GINGER, COCOA], "gear": "flower_rose"},
	"train": {"build": "cat", "fur": Pal.GREY, "belly": Pal.WHITE, "stripes": TABBY_GREY, "gear": "cap_denim"},
	"bridge_train": {"build": "fluffy", "fur": Pal.WHITE, "belly": Pal.CREAM, "gear": "cap_red"},
	# (yopuoli) who sell the tickets at the stations
	"station": {"build": "round", "fur": Pal.CREAM, "belly": Pal.WHITE, "ears": Pal.GINGER, "patches": [Pal.GINGER, Pal.GINGER], "gear": "glasses,bowtie_leaf"},
	"station_night": {"build": "slim", "fur": SOOT, "belly": Pal.WHITE, "socks": Pal.WHITE, "bib": 0.9, "eyes_shine": true, "gear": "bowtie_yellow"},
}

## The wandering cats of the first planet: four by day, three by night. At night
## they have pale coats and shining eyes, so that they show in the dark.
const BY_DAY := [
	{"build": "round", "fur": Pal.GINGER, "belly": Pal.WHITE, "socks": Pal.WHITE, "tail_tip": Pal.WHITE, "stripes": TABBY, "bib": 0.8, "blaze": 1.0, "sock_height": 0.5},
	{"build": "slim", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.GINGER, SOOT, Pal.GINGER], "tail_tip": SOOT, "tip_length": 0.6},
	{"build": "cat", "fur": SOOT, "belly": Pal.WHITE, "socks": Pal.WHITE, "tail_tip": Pal.WHITE, "bib": 0.9, "blaze": 0.7, "eyes_shine": true},
	{"build": "fluffy", "fur": Pal.GREY, "belly": Pal.WHITE, "socks": Pal.WHITE, "stripes": TABBY_GREY},
]
const BY_NIGHT := [
	{"build": "slim", "fur": Pal.CREAM, "belly": Pal.WHITE, "ears": COCOA, "mask": COCOA, "socks": COCOA, "sock_height": 0.5, "tail_tip": COCOA, "tip_length": 0.85},
	{"build": "fluffy", "fur": Pal.WHITE, "belly": Pal.WHITE},
	{"build": "kitten", "fur": Pal.CREAM, "belly": Pal.WHITE, "stripes": Pal.GINGER, "tail_tip": Pal.GINGER},
]

## Those who fish in their boats and race on their sleds.
const CROWD := [
	{"build": "cat", "fur": Pal.GINGER, "belly": Pal.CREAM, "stripes": TABBY},
	{"build": "round", "fur": Pal.GREY, "belly": Pal.WHITE, "socks": Pal.WHITE, "bib": 0.7},
	{"build": "slim", "fur": COCOA, "belly": Pal.CREAM, "socks": Pal.CREAM},
	{"build": "cat", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.GINGER, Pal.DARK, Pal.GINGER]},
	{"build": "slim", "fur": Pal.CREAM, "belly": Pal.WHITE, "ears": COCOA, "mask": COCOA, "socks": COCOA, "tail_tip": COCOA, "tip_length": 0.85, "sock_height": 0.4},
	{"build": "fluffy", "fur": Pal.PLUM, "belly": Pal.CREAM},
	{"build": "round", "fur": Pal.GINGER, "belly": Pal.WHITE, "tail_tip": Pal.WHITE, "bib": 1.0, "blaze": 1.0, "socks": Pal.WHITE, "sock_height": 0.6},
	{"build": "fluffy", "fur": Pal.DENIM, "belly": Pal.WHITE},
]


## How a cat may rest: which way, for a cat that has time.
const RESTS := ["sit", "sit", "sit", "loaf", "loaf", "wash", "wash", "sleep"]
## Those who do nothing else when nobody is near.
const DOZERS := ["Unikki", "Uninen"]


static func named(cat_name: String) -> Dictionary:
	return NAMED.get(cat_name, {})


## Gives `cat` (walking_cat.gd, not yet in the world) this look.
static func dress(cat: Node3D, look: Dictionary) -> void:
	for part: String in look:
		cat.set(part, look[part])
