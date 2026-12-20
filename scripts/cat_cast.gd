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
}

## The shopkeepers, by the kind of their shop (shop.gd), and the two engine drivers.
const KEEPERS := {
	"kiosk": {"build": "round", "fur": Pal.GINGER, "belly": Pal.CREAM, "stripes": TABBY, "gear": "candyhat"},
	"goods": {"build": "cat", "fur": COCOA, "belly": Pal.CREAM, "socks": Pal.CREAM, "gear": "glasses,bowtie_leaf"},
	"clothes": {"build": "fluffy", "fur": Pal.WHITE, "belly": [Color("ffdfd2"), Color("e6b8ac")], "gear": "bow_rose,tape"},
	"night": {"build": "round", "fur": Pal.GREY, "belly": Pal.WHITE, "bib": 0.8, "eyes_shine": true, "sleepy": 0.5, "gear": "nightcap_plum"},
	"shroom": {"build": "cat", "fur": Pal.PLUM, "belly": Pal.PINK, "socks": Pal.PINK, "gear": "shroomhat"},
	"mars": {"build": "round", "fur": MINT, "belly": MINT_BELLY, "feelers": true, "gear": "bowtie_yellow"},
	"jungle": {"build": "slim", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.GINGER, COCOA], "gear": "flower_rose"},
	"train": {"build": "cat", "fur": Pal.GREY, "belly": Pal.WHITE, "stripes": TABBY_GREY, "gear": "cap_denim"},
	"bridge_train": {"build": "fluffy", "fur": Pal.WHITE, "belly": Pal.CREAM, "gear": "cap_red"},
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
