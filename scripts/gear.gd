extends RefCounted
## (kalastus) Fishing gear besides the three rods: lures, floats, better lines, and what a
## good fisher wins. items.gd adds these to the rest of the things there are.
##
##   lure    {fish id: how much more often it bites}, and besides fish ids also
##             "waters": {kind of water: how much more}     "small", "big": by the size of the fish
##             "rare": the uncommon and rare ones           "golden": golden ones
##             "finds": what lies at the bottom             "wait": how long she waits (0.8: a bit shorter)
##           (A fish can also say in fishes.gd that it "likes" a lure.)
##   float   which shape hangs on her line (fishing_floats.gd): only for looks
##   reach   metres added to how far she throws, as long as she has it
##   hold    how much longer a fish that pulls can be held, and `reel` how much faster it comes
##
## The models of all of them, also for the pictures, come from fishing_things.gd.


const GEAR := {
	# ---- lures: the first two of the old ones are in items.gd ----
	"lure_worm": {
		"name": "Onkimato", "desc": "Pienet kalat rakastavat tätä.", "bought": "Ostit onkimadon!", "price": 8, "stack": false,
		"lure": {"small": 2.2, "wait": 0.75}, "photo": [30.0, 12.0, "res://scripts/fishing_things.gd:worm"],
	},
	"lure_cheese": {
		"name": "Juustopala", "desc": "Lahnat, suutarit ja karpit tykkäävät.", "bought": "Ostit juustopalan!", "price": 16, "stack": false,
		"lure": {"bream": 2.6, "tench": 3.0, "carp": 3.0, "crucian": 2.6, "ide": 2.4, "chub": 2.4, "roach": 1.4}, "photo": [35.0, 18.0, "res://scripts/fishing_things.gd:cheese"],
	},
	"lure_shrimp": {
		"name": "Katkarapu", "desc": "Meren kalat tykkäävät.", "bought": "Ostit katkaravun!", "price": 24, "stack": false,
		"lure": {"cod": 3.0, "flounder": 2.6, "ray": 3.0, "octopus": 2.6, "puffer": 2.4, "clownfish": 2.0, "tuna": 2.2, "burbot": 2.4, "conefish": 2.0, "zander": 1.8, "waters": {"sea": 1.0}, "rare": 1.4, "wait": 0.8},
		"photo": [70.0, 10.0, "res://scripts/fishing_things.gd:shrimp"],
	},
	"lure_moon": {
		"name": "Kuu-uistin", "desc": "Yön ja taikavesien kalat tykkäävät.", "bought": "Ostit kuu-uistimen!", "price": 36, "stack": false,
		"lure": {"moonfish": 3.0, "dreamfish": 3.0, "star_perch": 3.0, "lanternfish": 2.4, "cloudfish": 2.6, "unicornfish": 2.6, "fairy_pike": 3.0, "rainbow_trout": 2.4, "glowfish": 1.6, "goldfish": 1.6, "rare": 1.5, "wait": 0.8},
		"photo": [20.0, 8.0, "res://scripts/fishing_things.gd:moon"],
	},
	"lure_magnet": {
		"name": "Magneetti", "desc": "Löytää pohjasta aarteita. Marsin kalat tykkäävät!", "bought": "Ostit magneetin!", "price": 45, "stack": false,
		"lure": {"copperfish": 3.0, "craterfish": 2.2, "ufofish": 3.0, "tri_eye": 2.0, "marsfish": 1.4, "finds": 2.2}, "photo": [30.0, 14.0, "res://scripts/fishing_things.gd:magnet"],
	},
	# From the fisher's ranks (fisher.gd), never sold.
	"lure_feather": {
		"name": "Höyhenperho", "desc": "Kalat tulevat uteliaiksi heti.", "bought": "Sait höyhenperhon!", "stack": false, "gift": true,
		"lure": {"wait": 0.6, "trout": 1.5, "grayling": 2.0, "brook_trout": 2.0, "bleak": 1.5}, "photo": [70.0, 14.0, "res://scripts/fishing_things.gd:feather"],
	},
	"lure_gold": {
		"name": "Kultauistin", "desc": "Suuret ja kultaiset kalat tykkäävät.", "bought": "Sait kultauistimen!", "stack": false, "gift": true,
		"lure": {"big": 1.8, "rare": 2.0, "golden": 2.0, "wait": 0.85}, "photo": [30.0, 10.0, "res://scripts/fishing_things.gd:gold"],
	},

	# ---- floats ----
	# (Every rod has this one: it is never bought.)
	"float_plain": {"name": "Tuttu koho", "desc": "Punainen ja valkoinen.", "bought": "Sait kohon!", "stack": false, "gift": true, "float": "", "photo": [25.0, 12.0, "res://scripts/fishing_floats.gd:plain"]},
	"float_heart": {"name": "Sydänkoho", "desc": "Punainen kuin rusetti.", "bought": "Ostit sydänkohon!", "price": 12, "stack": false, "float": "heart", "photo": [25.0, 12.0, "res://scripts/fishing_floats.gd:heart"]},
	"float_berry": {"name": "Mansikkakoho", "desc": "Kalat eivät saa syödä tätä!", "bought": "Ostit mansikkakohon!", "price": 15, "stack": false, "float": "berry", "photo": [25.0, 12.0, "res://scripts/fishing_floats.gd:berry"]},
	"float_mushroom": {"name": "Sienikoho", "desc": "Pieni kärpässieni aalloilla.", "bought": "Ostit sienikohon!", "price": 18, "stack": false, "float": "mushroom", "photo": [25.0, 12.0, "res://scripts/fishing_floats.gd:mushroom"]},
	"float_boat": {"name": "Laivakoho", "desc": "Purjeet ylös!", "bought": "Ostit laivakohon!", "price": 28, "stack": false, "float": "boat", "photo": [50.0, 14.0, "res://scripts/fishing_floats.gd:boat"]},
	"float_lamp": {"name": "Lyhtykoho", "desc": "Hohtaa pimeässäkin.", "bought": "Ostit lyhtykohon!", "price": 36, "stack": false, "float": "lamp", "photo": [25.0, 10.0, "res://scripts/fishing_floats.gd:lamp"]},
	"float_duck": {"name": "Ankkakoho", "desc": "Kylpyankka, joka lähti seikkailemaan.", "bought": "Sait ankkakohon!", "stack": false, "gift": true, "float": "duck", "photo": [40.0, 12.0, "res://scripts/fishing_floats.gd:duck"]},
	"float_paw": {"name": "Tassukoho", "desc": "Kohonvahdin oma koho.", "bought": "Sait tassukohon!", "stack": false, "gift": true, "float": "paw", "photo": [0.0, 8.0, "res://scripts/fishing_floats.gd:paw"]},
	"float_star": {"name": "Tähtikoho", "desc": "Kelamestarin oma koho.", "bought": "Sait tähtikohon!", "stack": false, "gift": true, "float": "star", "photo": [0.0, 8.0, "res://scripts/fishing_floats.gd:star"]},
	"float_crown": {"name": "Kruunukoho", "desc": "Kalavelhon oma koho.", "bought": "Sait kruunukohon!", "stack": false, "gift": true, "float": "crown", "photo": [20.0, 14.0, "res://scripts/fishing_floats.gd:crown"]},

	# ---- lines: used by themselves once she has them ----
	"line_long": {"name": "Pitkä siima", "desc": "Heitto lentää pidemmälle.", "bought": "Sait pitkän siiman!", "stack": false, "gift": true, "reach": 1.4,
			"photo": [35.0, 20.0, "res://scripts/fishing_things.gd:spool"]},
	"line_strong": {"name": "Vahva siima", "desc": "Isokaan kala ei pääse karkuun.", "bought": "Sait vahvan siiman!", "stack": false, "gift": true, "hold": 1.8, "reel": 1.15,
			"photo": [35.0, 20.0, "res://scripts/fishing_things.gd:spool_red"]},

	# ---- for home ----
	"trophy_fish": {"name": "Kalavelhon palkinto", "desc": "Kultainen kala. Kotiin!", "bought": "Sait kalavelhon palkinnon!", "stack": false, "gift": true, "home": true, "trophy": true,
			"photo": [35.0, 10.0, "res://scripts/fishing_things.gd:trophy"]},
	"cup_fishing": {"name": "Kalakisan pokaali", "desc": "Kalastuskisan voittajalle. Kotiin!", "bought": "Voitit pokaalin!", "stack": false, "gift": true, "home": true, "trophy": true,
			"photo": [25.0, 10.0, "res://scripts/fishing_things.gd:cup"]},
}

## What a fisher wears: both are prizes. Their shapes are the styles "fisher" in outfit.gd (area sankari).
const WEAR := {
	"hat_fisher": {"name": "Koukkumestarin hattu", "desc": "Aurinko ei häikäise vedellä.", "bought": "Sait koukkumestarin hatun!", "stack": false, "gift": true,
			"wear": "head", "style": "fisher", "color": "WATER", "trim": "SAND", "photo": [28, -10]},
	"vest_fisher": {"name": "Kalastajan takki", "desc": "Taskut täynnä koukkuja ja eväitä.", "bought": "Sait kalastajan takin!", "stack": false, "gift": true,
			"wear": "jacket", "style": "fisher", "color": "LEAF", "trim": "SAND", "photo": [18, -6]},
}

## What can hang on her hook instead of a fish. `line`: the words on its card; `coins`: from-to;
## `gives`: things she gets the first time instead of coins (those that exist and that she has not);
## `often`: how likely, in each kind of water ("any" for all others); `turn`: how far aside its
## front is while she holds it up, in degrees; `luck`: stars round her float.
const FINDS := {
	"find_boot": {"name": "Vanha saapas", "line": "Sammakko asui siinä!", "coins": [4, 7], "often": {"any": 3.0, "mars": 0.0}, "turn": 55.0,
			"photo": [60.0, 10.0, "res://scripts/fishing_things.gd:boot"]},
	"find_duck": {"name": "Kylpyankka", "line": "Se pääsi karkuun ammeesta.", "gives": ["float_duck"], "coins": [8, 12], "often": {"any": 1.4, "mars": 0.5}, "turn": 40.0,
			"photo": [40.0, 10.0, "res://scripts/fishing_things.gd:duck"]},
	"find_shell": {"name": "Helmisimpukka", "line": "Sisällä kiiltää helmi!", "coins": [12, 18], "often": {"any": 1.6, "sea": 4.0, "jungle": 2.5, "mars": 0.4}, "turn": 0.0,
			"photo": [20.0, 24.0, "res://scripts/fishing_things.gd:shell"]},
	"find_bottle": {"name": "Pullopostia", "line": "Joku on lähettänyt viestin!", "coins": [10, 14], "often": {"any": 2.4, "sea": 3.5}, "turn": 0.0, "bottle": true,
			"photo": [40.0, 10.0, "res://scripts/fishing_things.gd:bottle"]},
	"find_box": {"name": "Rahalipas", "line": "Täynnä kolikoita!", "coins": [20, 32], "often": {"any": 1.5}, "turn": 16.0,
			"photo": [32.0, 20.0, "res://scripts/fishing_things.gd:chest"]},
	"find_crown": {"name": "Uponnut kruunu", "line": "Kenenköhän se on ollut?", "gives": ["hat_crown", "crown"], "coins": [28, 40], "often": {"any": 0.6}, "turn": 0.0,
			"photo": [20.0, 16.0, "res://scripts/fishing_things.gd:crown"]},
	"find_star": {"name": "Pudonnut tähti", "line": "Se tuo paljon kalaonnea.", "coins": [0, 0], "luck": 5.0, "often": {"any": 0.0, "night": 2.5, "magic": 2.5, "mars": 2.0}, "turn": 0.0,
			"photo": [0.0, 8.0, "res://scripts/fishing_things.gd:fallen_star"]},
}


## Everything here for Items.ITEMS (also what is found, so that it has a picture; those have no price and are in no shop).
static func all() -> Dictionary:
	var list := GEAR.duplicate()
	list.merge(WEAR)
	for id: String in FINDS:
		list[id] = {"name": FINDS[id]["name"], "desc": FINDS[id]["line"], "stack": true, "find": true, "photo": FINDS[id]["photo"]}
	return list
