extends RefCounted
## What can be bought, sold, eaten and worn, and which shop does what.
## To add a new thing: add it to ITEMS, then list it under a shop in SHOPS
## (clothes appear in the clothes shop by themselves).
##
##   name    what it is called
##   desc    a short line shown under the name in a shop
##   bought  the message shown after buying it
##   gifted  the message shown when it was given for free instead
##   price   what it costs in a shop
##   sell    what a kiosk pays for it
##   stack   true = you can have many (fish, candy); false = you have one (a rod)
##   gift_if_stuck  true = free when she has none, cannot afford it and has
##           nothing to sell. The rod has this, because without a rod there is
##           no way to earn coins and the game would be stuck.
##   use     what happens when she eats or drinks it: "treat" (just nice),
##           "jump" (jumps higher), "glow" (glows gold), "glow_purple" (glows
##           purple), "dizzy" (a tummy ache: she wobbles about) or "clones"
##           (copies of her run about). All but "treat" last `seconds`.
##   seconds how long its effect lasts (default 120)
##   used    the message shown when she eats or drinks it
##   cooks_into  what it turns into on the campfire
##
## Clothes also have:
##   tool    true = kept in the action bar for good, and used with △
##   gadget  true = a tool that does not shoot
##   calls   what a gadget calls to her: the group whose call_here() is asked
##   verb    what △ does with a gadget, in a word (default "kutsu")
##   wear    which part of her it goes on: "jacket", "head", "neck", "necklace", "dress", "feet", "back" or "pack"
##   gift    true = not sold in the clothes shop: she gets it on some planet
##   style   which shape outfit.gd builds for it
##   color, trim   names of colour pairs in pal.gd

## Everything that can go in the action bar, in order. The bar shows the ones
## she is carrying; L1 and R1 (or Q and R) move along it, triangle (or F) uses
## the chosen one, and the number keys use slot 1, 2, 3 ... straight away.
const BAR := ["blaster", "snow_cannon", "grapple", "rover_remote", "bike_remote", "jetpack", "butterfly_wings", "builder_hammer", "magic_yarn", "candy", "cooked_fish", "chanterelle", "cooked_chanterelle", "false_chanterelle",
		"cooked_false_chanterelle", "magic_mushroom", "soda", "lollipop", "banana"]

## The racks of the clothes shop: [heading, part of her it goes on].
const WARDROBE := [["Takit", "jacket"], ["Hatut", "head"], ["Huivit", "neck"], ["Korut", "necklace"], ["Mekot", "dress"], ["Kengät", "feet"], ["Selkään", "back"]]

const ITEMS := {
	"candy": {
		"name": "Karkki",
		"desc": "Makea herkku.",
		"bought": "Ostit karkin!",
		"used": "Nam! Karkki oli hyvää!",
		"price": 3,
		"stack": true,
		"use": "treat",
	},
	"soda": {
		"name": "Limsa",
		"desc": "Hyppäät korkealle kaksi minuuttia.",
		"bought": "Ostit limsan!",
		"used": "Limsa kuplii! Nyt hyppäät korkealle.",
		"price": 6,
		"stack": true,
		"use": "jump",
	},
	"lollipop": {
		"name": "Tikkari",
		"desc": "Hohdat kaksi minuuttia.",
		"bought": "Ostit tikkarin!",
		"used": "Tikkari! Nyt sinä hohdat.",
		"price": 6,
		"stack": true,
		"use": "glow",
	},
	"banana": {
		"name": "Taikabanaani",
		"desc": "Tekee sinusta monta! Tai anna kissalle.",
		"bought": "Ostit taikabanaanin!",
		"used": "Taikabanaani! Nyt teitä on monta!",
		"price": 8,
		"stack": true,
		"use": "clones",
		"seconds": 30.0,
	},
	# The toy blaster, from Unikki in the night town (quests.gd): chosen in the action bar, △ (or R2, or a mouse click) shoots.
	"blaster": {
		"name": "Lelupyssy",
		"desc": "Ampuu pehmeitä nuolia.",
		"stack": false,
		"tool": true,
	},
	# The prize of the sled race (race_quest.gd): it is used just like the toy blaster.
	"snow_cannon": {
		"name": "Lumitykki",
		"desc": "Ampuu lumipalloja.",
		"stack": false,
		"tool": true,
	},
	# From Mestari Tassu on the climbing planet (climb_quest.gd): △ shoots it, and she flies after it (hook.gd).
	"grapple": {
		"name": "Tarttumakoukku",
		"desc": "Tähtää, ammu ja lennä perään!",
		"stack": false,
		"tool": true,
		"fires": "hook",
		"verb": "ammu",
	},
	# From Bipsu on Mars (mars_quest.gd): △ calls the rover (rover.gd) on any planet.
	"rover_remote": {
		"name": "Mönkijän kaukosäädin",
		"desc": "Kutsuu mönkijän luoksesi.",
		"stack": false,
		"tool": true,
		"gadget": true,
		"calls": "rover",
	},
	# From Kiki on the jungle planet (space.gd give_bike): △ calls her own dirt bike (my_bike.gd).
	"bike_remote": {
		"name": "Crossipyörän kaukosäädin",
		"desc": "Kutsuu crossipyörän luoksesi.",
		"stack": false,
		"tool": true,
		"gadget": true,
		"calls": "my_bike",
	},
	# From Palikka on the cube planet (cube_quest.gd): △ begins and ends building (build_mode.gd).
	"builder_hammer": {
		"name": "Taikavasara",
		"desc": "Rakenna taloja Kuutioplaneetalla!",
		"stack": false,
		"tool": true,
		"gadget": true,
		"calls": "builder_hammer",
		"verb": "rakenna",
	},
	# From Siiri on the maze planet (maze_quest.gd): △ lets it roll ahead and show the way (yarn.gd).
	"magic_yarn": {
		"name": "Taikakerä",
		"desc": "Näyttää tien sokkelossa.",
		"stack": false,
		"tool": true,
		"gadget": true,
		"calls": "magic_yarn",
		"verb": "vieritä",
	},
	# From the seal on the water planet (bubble_quest.gd). □ while swimming gets it out.
	"surfboard": {"name": "Surffilauta", "desc": "Aalloille!", "stack": false, "story": true},
	# Story things: kept until they are put where they belong.
	"rocket_engine": {"name": "Raketin moottori", "desc": "Raketin osa.", "stack": false, "story": true},
	"rocket_window": {"name": "Raketin ikkuna", "desc": "Raketin osa.", "stack": false, "story": true},
	"magic_stone": {"name": "Taikakivi", "desc": "Hohtava kivi meteorista.", "stack": false, "story": true},
	# Furniture for her home: once bought, each appears in its own place there.
	"furn_rug": {"name": "Pyöreä matto", "desc": "Kotiin, lattialle.", "bought": "Ostit maton! Se on nyt kotonasi.",
			"price": 15, "stack": false, "home": true},
	"furn_lamp": {"name": "Lattiavalaisin", "desc": "Kotiin, lämmin valo.", "bought": "Ostit valaisimen! Se on nyt kotonasi.",
			"price": 20, "stack": false, "home": true},
	"furn_plant": {"name": "Ruukkukasvi", "desc": "Kotiin, ikkunan viereen.", "bought": "Ostit kasvin! Se on nyt kotonasi.",
			"price": 12, "stack": false, "home": true},
	"furn_chair": {"name": "Nojatuoli", "desc": "Kotiin, mukava istua.", "bought": "Ostit nojatuolin! Se on nyt kotonasi.",
			"price": 25, "stack": false, "home": true},
	"chanterelle": {
		"name": "Kantarelli",
		"desc": "Hyvä syötävä sieni.",
		"used": "Nam! Kantarelli oli hyvä.",
		"sell": 4,
		"stack": true,
		"use": "treat",
		"cooks_into": "cooked_chanterelle",
	},
	"cooked_chanterelle": {
		"name": "Paistettu kantarelli",
		"desc": "Nuotiolla paistettu. Nam!",
		"used": "Nam! Paistettu kantarelli oli herkullinen!",
		"sell": 7,
		"stack": true,
		"use": "treat",
	},
	# Looks almost the same as a chanterelle, but it gives her a tummy ache.
	"false_chanterelle": {
		"name": "Valevahvero",
		"desc": "Näyttää kantarellilta... vai näyttääkö?",
		"used": "Hyi! Se oli valevahvero. Masua kipristää!",
		"sell": 1,
		"stack": true,
		"use": "dizzy",
		"seconds": 15.0,
		"cooks_into": "cooked_false_chanterelle",
	},
	"cooked_false_chanterelle": {
		"name": "Paistettu valevahvero",
		"desc": "Paistettukaan se ei ole hyvää.",
		"used": "Hyi! Paistettu valevahvero. Masua kipristää!",
		"sell": 1,
		"stack": true,
		"use": "dizzy",
		"seconds": 15.0,
	},
	"magic_mushroom": {
		"name": "Taikasieni",
		"desc": "Hohdat violettina hetken.",
		"used": "Taikasieni! Nyt hohdat violettina.",
		"sell": 6,
		"stack": true,
		"use": "glow_purple",
		"seconds": 60.0,
	},
	"rod": {
		"name": "Onki",
		"desc": "Tällä saa kalaa lammesta.",
		"bought": "Ostit ongen! Mene lammelle kalaan.",
		"gifted": "Sait ongen lahjaksi! Mene lammelle kalaan.",
		"price": 10,
		"stack": false,
		"gift_if_stuck": true,
		"rod": {"reel": 1.0, "hold": 1.4, "rare": 1.0},
	},
	"rod_good": {
		"name": "Kelavapa",
		"desc": "Kelaa nopeammin.",
		"bought": "Ostit kelavavan!",
		"price": 30,
		"stack": false,
		"rod": {"reel": 1.4, "hold": 2.0, "rare": 1.2},
	},
	"rod_best": {
		"name": "Kultavapa",
		"desc": "Nopein vapa. Harvinaiset kalat tarttuvat.",
		"bought": "Ostit kultavavan!",
		"price": 70,
		"stack": false,
		"rod": {"reel": 1.9, "hold": 2.8, "rare": 1.6},
	},
	# Lures: she uses one at a time (picked in the goods shop). Each brings some
	# fish more often, and every lure makes fish bite a bit sooner.
	"lure_spoon": {
		"name": "Lusikkauistin",
		"desc": "Hauet, taimenet ja lahnat tykkäävät.",
		"bought": "Ostit lusikkauistimen!",
		"price": 12,
		"stack": false,
		"lure": {"pike": 3.0, "trout": 2.0, "bream": 2.0, "salmon": 3.0, "mackerel": 1.5},
	},
	"lure_fly": {
		"name": "Perho",
		"desc": "Taimenet ja särjet tykkäävät.",
		"bought": "Ostit perhon!",
		"price": 12,
		"stack": false,
		"lure": {"trout": 3.0, "roach": 2.0, "herring": 1.5},
	},
	"lure_glow": {
		"name": "Hohtouistin",
		"desc": "Hohtokalat ja kultakalat tykkäävät.",
		"bought": "Ostit hohtouistimen!",
		"price": 18,
		"stack": false,
		"lure": {"glowfish": 3.0, "goldfish": 4.0},
	},
	"lure_banana": {
		"name": "Banaaniuistin",
		"desc": "Viidakon kalat tykkäävät.",
		"bought": "Ostit banaaniuistimen!",
		"price": 15,
		"stack": false,
		"lure": {"piranha": 3.0, "neonfish": 3.0, "goldfish": 2.0},
	},
	# ---- Fish. Where each one lives and how hard it pulls is in FISH below. ----
	"fish": {"name": "Ahven", "desc": "Raidallinen lampikala.", "sell": 5, "stack": true, "cooks_into": "cooked_fish"},
	"roach": {"name": "Särki", "desc": "Hopeinen kala punaisin evin.", "sell": 4, "stack": true, "cooks_into": "cooked_fish"},
	"ruffe": {"name": "Kiiski", "desc": "Pieni piikikäs kala.", "sell": 4, "stack": true, "cooks_into": "cooked_fish"},
	"trout": {"name": "Taimen", "desc": "Täplikäs jokikala.", "sell": 10, "stack": true, "cooks_into": "cooked_fish"},
	"bream": {"name": "Lahna", "desc": "Leveä järvikala.", "sell": 9, "stack": true, "cooks_into": "cooked_fish"},
	"pike": {"name": "Hauki", "desc": "Iso ja vahva. Harvinainen!", "sell": 18, "stack": true, "cooks_into": "cooked_fish"},
	"marsfish": {"name": "Marskala", "desc": "Asuu vain Marsissa.", "sell": 12, "stack": true, "cooks_into": "cooked_fish"},
	"piranha": {"name": "Piraija", "desc": "Hammaskas, mutta kiltti viidakon kala.", "sell": 11, "stack": true, "cooks_into": "cooked_fish"},
	"neonfish": {"name": "Neonkala", "desc": "Pikkuinen ja kirkas kuin lamppu.", "sell": 8, "stack": true, "cooks_into": "cooked_fish"},
	"glowfish": {"name": "Hohtokala", "desc": "Hohtaa yön vesissä.", "sell": 14, "stack": true, "cooks_into": "cooked_fish"},
	"goldfish": {"name": "Kultakala", "desc": "Hyvin harvinainen!", "sell": 30, "stack": true, "cooks_into": "cooked_fish"},
	# Fish of the sea, round the island of the water planet.
	"herring": {"name": "Silakka", "desc": "Pieni hopeinen merikala.", "sell": 5, "stack": true, "cooks_into": "cooked_fish"},
	"mackerel": {"name": "Makrilli", "desc": "Nopea raidallinen merikala.", "sell": 9, "stack": true, "cooks_into": "cooked_fish"},
	"flounder": {"name": "Kampela", "desc": "Litteä pohjakala.", "sell": 11, "stack": true, "cooks_into": "cooked_fish"},
	"salmon": {"name": "Lohi", "desc": "Suuri ja vahva. Harvinainen!", "sell": 22, "stack": true, "cooks_into": "cooked_fish"},
	"cooked_fish": {
		"name": "Paistettu kala",
		"desc": "Nuotiolla paistettu. Nam!",
		"used": "Nam! Paistettu kala oli hyvää!",
		"sell": 9,
		"stack": true,
		"use": "treat",
	},

	# ---- Jackets ----
	"jacket_rain": {
		"name": "Keltainen sadetakki", "bought": "Ostit keltaisen sadetakin!", "price": 18,
		"stack": false, "wear": "jacket", "style": "rain", "color": "YELLOW", "trim": "CREAM",
	},
	"jacket_denim": {
		"name": "Farkkutakki", "bought": "Ostit farkkutakin!", "price": 20,
		"stack": false, "wear": "jacket", "style": "collar", "color": "DENIM", "trim": "CREAM",
	},
	"jacket_puffer_green": {
		"name": "Vihreä toppatakki", "bought": "Ostit vihreän toppatakin!", "price": 24,
		"stack": false, "wear": "jacket", "style": "puffer", "color": "LEAF", "trim": "CREAM",
	},
	"jacket_puffer_pink": {
		"name": "Pinkki toppatakki", "bought": "Ostit pinkin toppatakin!", "price": 24,
		"stack": false, "wear": "jacket", "style": "puffer", "color": "ROSE", "trim": "WHITE",
	},
	"jacket_leather": {
		"name": "Ruskea nahkatakki", "bought": "Ostit ruskean nahkatakin!", "price": 26,
		"stack": false, "wear": "jacket", "style": "collar", "color": "WOOD", "trim": "DARK",
	},
	"jacket_cardigan": {
		"name": "Vaalea villatakki", "bought": "Ostit vaalean villatakin!", "price": 16,
		"stack": false, "wear": "jacket", "style": "buttons", "color": "CREAM", "trim": "RED",
	},
	"jacket_hoodie": {
		"name": "Violetti huppari", "bought": "Ostit violetin hupparin!", "price": 18,
		"stack": false, "wear": "jacket", "style": "hood", "color": "PLUM", "trim": "CREAM",
	},
	"jacket_winter": {
		"name": "Punainen talvitakki", "bought": "Ostit punaisen talvitakin!", "price": 28,
		"stack": false, "wear": "jacket", "style": "fur", "color": "RED", "trim": "WHITE",
	},
	"jacket_wind": {
		"name": "Sinivihreä tuulitakki", "bought": "Ostit sinivihreän tuulitakin!", "price": 16,
		"stack": false, "wear": "jacket", "style": "stripe", "color": "WATER", "trim": "CREAM",
	},

	# ---- Hats and things for the hair ----
	"bow": {
		"name": "Punainen rusetti", "bought": "Ostit rusetin!", "price": 15,
		"stack": false, "wear": "head", "style": "bow", "color": "RED", "trim": "RED",
	},
	"hat_beanie": {
		"name": "Punainen pipo", "bought": "Ostit punaisen pipon!", "price": 10,
		"stack": false, "wear": "head", "style": "beanie", "color": "RED", "trim": "CREAM",
	},
	"hat_straw": {
		"name": "Olkihattu", "bought": "Ostit olkihatun!", "price": 12,
		"stack": false, "wear": "head", "style": "straw", "color": "SAND", "trim": "RED",
	},
	"hat_cap": {
		"name": "Vihreä lippis", "bought": "Ostit vihreän lippiksen!", "price": 9,
		"stack": false, "wear": "head", "style": "cap", "color": "LEAF", "trim": "CREAM",
	},
	"hat_flowers": {
		"name": "Kukkaseppele", "bought": "Ostit kukkaseppeleen!", "price": 14,
		"stack": false, "wear": "head", "style": "flowers", "color": "LEAF", "trim": "ROSE",
	},

	# From the deer of the sakura planet (fawn_quest.gd).
	"antlers": {
		"name": "Hohtavat sarvet", "desc": "Lahja sakurametsän peuroilta.",
		"stack": false, "wear": "head", "style": "antlers", "color": "PINK", "trim": "CREAM", "gift": true,
	},

	# From the kiosk on Mars.
	"feelers": {
		"name": "Marsin tuntosarvet", "desc": "Näytät ihan Marsin kissalta!", "bought": "Ostit tuntosarvet! Miau-piip!", "price": 12,
		"stack": false, "wear": "head", "style": "feelers", "color": "GRASS", "trim": "YELLOW", "gift": true,
	},

	# From Tiuku the elf, when the lights of the winter planet are on again (winter_quest.gd).
	"hat_santa": {
		"name": "Tonttulakki", "desc": "Lahja Tiuku-tontulta.",
		"stack": false, "wear": "head", "style": "santa", "color": "RED", "trim": "WHITE", "gift": true,
	},

	# From Palikka, when his house is ready (cube_quest.gd).
	"ninja_band": {
		"name": "Ninjan otsanauha", "desc": "Mestari Tassun oppilaalle!",
		"stack": false, "wear": "head", "style": "band", "color": "RED", "trim": "YELLOW", "gift": true,
	},
	"builder_helmet": {
		"name": "Rakentajan kypärä", "desc": "Taitavalle talonrakentajalle!",
		"stack": false, "wear": "head", "style": "builder", "color": "YELLOW", "trim": "WHITE", "gift": true,
	},

	# ---- Presents ----
	# The prize of the race against the monkeys, and the little one that likes
	# her so much that it rides along on her back (jungle_quest.gd).
	"bike_helmet": {
		"name": "Kisakypärä", "desc": "Crossikisan voittajalle. Siinä on kissankorvat!",
		"stack": false, "wear": "head", "style": "helmet", "color": "ROSE", "trim": "WHITE", "gift": true,
	},
	"monkey_pal": {
		"name": "Pikku-Uu", "desc": "Apinavauva, joka halaa sinua selästä.",
		"stack": false, "wear": "back", "style": "baby_monkey", "color": "GINGER", "trim": "CREAM", "gift": true,
	},
	# Sold on the mushroom planet. △ calls it onto her back and sends it away
	# again, and "jump" held down in the air makes her fly (jetpack.gd). It has a
	# place of its own ("pack"), so the baby monkey can come along too.
	"jetpack": {
		"name": "Rakettireppu", "desc": "Pidä hyppynappia pohjassa, niin lennät!",
		"bought": "Ostit rakettirepun! Hyppää ja pidä hyppynappi pohjassa.",
		"gifted": "Sait rakettirepun lahjaksi! Hyppää ja pidä hyppynappi pohjassa.",
		"price": 12, "stack": false, "gift_if_stuck": true,
		"tool": true, "gadget": true, "calls": "jetpack",
		"wear": "pack", "style": "jetpack", "color": "CREAM", "trim": "WATER", "gift": true,
	},

	# From the butterflies in the heart of the giant maze (maze_quest.gd, wings.gd).
	"butterfly_wings": {
		"name": "Perhossiivet", "desc": "Pidä hyppynappia pohjassa, niin leijut!",
		"stack": false, "tool": true, "gadget": true, "calls": "butterfly_wings",
		"wear": "pack", "style": "wings", "color": "ROSE", "trim": "YELLOW", "gift": true,
	},

	# ---- Scarves ----
	"scarf_red": {
		"name": "Punainen huivi", "bought": "Ostit punaisen huivin!", "price": 8,
		"stack": false, "wear": "neck", "style": "scarf", "color": "RED", "trim": "RED",
	},
	"scarf_green": {
		"name": "Vihreä huivi", "bought": "Ostit vihreän huivin!", "price": 8,
		"stack": false, "wear": "neck", "style": "scarf", "color": "GRASS", "trim": "GRASS",
	},
	"scarf_stripe": {
		"name": "Raidallinen huivi", "bought": "Ostit raidallisen huivin!", "price": 10,
		"stack": false, "wear": "neck", "style": "scarf", "color": "PLUM", "trim": "CREAM",
	},

	# ---- Necklaces (worn with or without a scarf) ----
	"necklace_candy": {
		"name": "Karkkihelmet", "bought": "Ostit karkkihelmet!", "price": 6,
		"stack": false, "wear": "necklace", "style": "candy", "color": "ROSE", "trim": "YELLOW",
	},
	"necklace_pearls": {
		"name": "Helminauha", "bought": "Ostit helminauhan!", "price": 12,
		"stack": false, "wear": "necklace", "style": "beads", "color": "WHITE", "trim": "WHITE",
	},
	"necklace_heart": {
		"name": "Sydänkoru", "bought": "Ostit sydänkorun!", "price": 10,
		"stack": false, "wear": "necklace", "style": "heart", "color": "ROSE", "trim": "YELLOW",
	},
	"necklace_star": {
		"name": "Tähtikoru", "bought": "Ostit tähtikorun!", "price": 10,
		"stack": false, "wear": "necklace", "style": "star", "color": "YELLOW", "trim": "DENIM",
	},
	"necklace_moon": {
		"name": "Kuukoru", "bought": "Ostit kuukorun!", "price": 10,
		"stack": false, "wear": "necklace", "style": "moon", "color": "CREAM", "trim": "PLUM",
	},
	"necklace_flower": {
		"name": "Kukkakoru", "bought": "Ostit kukkakorun!", "price": 10,
		"stack": false, "wear": "necklace", "style": "flower", "color": "PINK", "trim": "LEAF",
	},
	"necklace_paw": {
		"name": "Tassukoru", "bought": "Ostit tassukorun!", "price": 14,
		"stack": false, "wear": "necklace", "style": "paw", "color": "WHITE", "trim": "ROSE",
	},
	# From Verso, the gardener on Mars (mars_quest.gd).
	"necklace_mars": {
		"name": "Mars-koru", "desc": "Hohtava kivi Marsista.",
		"stack": false, "wear": "necklace", "style": "crystal", "color": "WATER", "trim": "YELLOW", "gift": true,
	},

	# Also from Tiuku: a string of Christmas lights, wound round and round her.
	"necklace_lights": {
		"name": "Valonauha", "desc": "Jouluvaloja päästä varpaisiin!",
		"stack": false, "wear": "necklace", "style": "lights", "color": "LEAF", "trim": "YELLOW", "gift": true,
	},

	# ---- Dresses (without one of these she wears her red dress) ----
	"dress_green": {
		"name": "Vihreä mekko", "bought": "Ostit vihreän mekon!", "price": 14,
		"stack": false, "wear": "dress", "style": "dress", "color": "LEAF", "trim": "CREAM",
	},
	"dress_yellow": {
		"name": "Keltainen mekko", "bought": "Ostit keltaisen mekon!", "price": 14,
		"stack": false, "wear": "dress", "style": "dress", "color": "YELLOW", "trim": "CREAM",
	},
	"dress_plum": {
		"name": "Violetti mekko", "bought": "Ostit violetin mekon!", "price": 14,
		"stack": false, "wear": "dress", "style": "dress", "color": "PLUM", "trim": "CREAM",
	},
	"dress_cream": {
		"name": "Vaalea mekko", "bought": "Ostit vaalean mekon!", "price": 14,
		"stack": false, "wear": "dress", "style": "dress", "color": "WHITE", "trim": "ROSE",
	},

	"dress_ninja": {
		"name": "Ninjan asu", "desc": "Hiljainen kuin kissan askel.",
		"stack": false, "wear": "dress", "style": "dress", "color": "NIGHT", "trim": "RED", "gift": true,
	},

	# ---- Boots (without these she wears her brown shoes) ----
	"boots_yellow": {
		"name": "Keltaiset kumisaappaat", "bought": "Ostit keltaiset kumisaappaat!", "price": 10,
		"stack": false, "wear": "feet", "style": "boots", "color": "YELLOW", "trim": "YELLOW",
	},
	"boots_red": {
		"name": "Punaiset saappaat", "bought": "Ostit punaiset saappaat!", "price": 10,
		"stack": false, "wear": "feet", "style": "boots", "color": "RED", "trim": "RED",
	},
}

## Every kind of fish: which kinds of water it lives in and how often it
## bites there (bigger is more often), how hard it pulls when hooked (1 to 3),
## and whether it can wiggle free (only the big rare ones can).
const FISH := {
	"fish": {"waters": {"pond": 6.0, "river": 3.0, "lake": 3.0, "night": 2.0}, "pull": 1.0, "escape": false},
	"roach": {"waters": {"pond": 5.0, "lake": 3.0}, "pull": 1.0, "escape": false},
	"ruffe": {"waters": {"pond": 3.0, "river": 2.0}, "pull": 1.0, "escape": false},
	"trout": {"waters": {"river": 6.0, "night": 2.0}, "pull": 1.6, "escape": false},
	"bream": {"waters": {"lake": 5.0}, "pull": 1.6, "escape": false},
	"pike": {"waters": {"lake": 1.5, "river": 0.5}, "pull": 2.6, "escape": true},
	"glowfish": {"waters": {"night": 6.0, "mars": 2.0, "jungle": 1.0}, "pull": 1.8, "escape": false},
	"goldfish": {"waters": {"pond": 0.3, "river": 0.3, "lake": 0.3, "night": 0.3, "sea": 0.3, "mars": 0.3, "jungle": 0.4}, "pull": 3.0, "escape": true},
	"herring": {"waters": {"sea": 6.0}, "pull": 1.0, "escape": false},
	"mackerel": {"waters": {"sea": 4.0}, "pull": 1.6, "escape": false},
	"flounder": {"waters": {"sea": 3.0}, "pull": 1.4, "escape": false},
	"salmon": {"waters": {"sea": 1.2}, "pull": 2.6, "escape": true},
	"marsfish": {"waters": {"mars": 6.0}, "pull": 1.5, "escape": false},
	"piranha": {"waters": {"jungle": 4.0}, "pull": 1.6, "escape": false},
	"neonfish": {"waters": {"jungle": 6.0}, "pull": 1.0, "escape": false},
}

## What the water kinds are called, for the fish book.
const WATER_NAMES := {"pond": "lampi", "river": "joki", "lake": "järvi", "night": "yön vedet", "sea": "meri", "mars": "Marsin lähde", "jungle": "viidakon laguuni"}

const SHOPS := {
	"kiosk": {
		"title": "Kioski",
		"greeting": "Hei! Ostan kalasi ja myyn herkkuja.",
		"sells": ["candy", "soda", "lollipop", "banana"],
		"buys": ["fish", "roach", "ruffe", "trout", "bream", "pike", "glowfish", "goldfish",
				"herring", "mackerel", "flounder", "salmon", "marsfish", "piranha", "neonfish", "cooked_fish",
				"chanterelle", "cooked_chanterelle", "false_chanterelle", "cooked_false_chanterelle",
				"magic_mushroom"],
	},
	"night": {
		"title": "Yökioski",
		"greeting": "Hyvää iltaa! Täältä saa limsaa ja tikkareita.",
		"sells": ["soda", "lollipop", "candy", "banana"],
		"buys": ["fish", "roach", "ruffe", "trout", "bream", "pike", "glowfish", "goldfish",
				"herring", "mackerel", "flounder", "salmon", "marsfish", "piranha", "neonfish", "cooked_fish",
				"chanterelle", "cooked_chanterelle", "false_chanterelle", "cooked_false_chanterelle",
				"magic_mushroom"],
	},
	"goods": {
		"title": "Tavarakauppa",
		"greeting": "Tervetuloa! Täältä saat kalastustarvikkeet.",
		"sells": ["rod", "rod_good", "rod_best", "lure_spoon", "lure_fly", "lure_glow",
				"furn_rug", "furn_lamp", "furn_plant", "furn_chair"],
		"buys": [],
	},
	# On the mushroom planet.
	"shroom": {
		"title": "Sienikioski",
		"greeting": "Hei! Katso, mitä hienoa minulla on.",
		"sells": ["jetpack", "soda", "candy"],
		"buys": ["fish", "roach", "ruffe", "trout", "bream", "pike", "glowfish", "goldfish",
				"herring", "mackerel", "flounder", "salmon", "marsfish", "piranha", "neonfish", "cooked_fish",
				"chanterelle", "cooked_chanterelle", "false_chanterelle", "cooked_false_chanterelle",
				"magic_mushroom"],
	},
	# On Mars.
	"mars": {
		"title": "Mars-kioski",
		"greeting": "Miau-piip! Katso, mitä minulla on!",
		"sells": ["feelers", "soda", "candy", "lollipop"],
		"buys": ["fish", "roach", "ruffe", "trout", "bream", "pike", "glowfish", "goldfish",
				"herring", "mackerel", "flounder", "salmon", "marsfish", "piranha", "neonfish", "cooked_fish",
				"chanterelle", "cooked_chanterelle", "false_chanterelle", "cooked_false_chanterelle",
				"magic_mushroom"],
	},
	# On the jungle planet.
	"jungle": {
		"title": "Banaanibaari",
		"greeting": "Tervetuloa viidakkoon! Banaania vai limsaa?",
		"sells": ["banana", "lure_banana", "soda", "lollipop", "candy"],
		"buys": ["fish", "roach", "ruffe", "trout", "bream", "pike", "glowfish", "goldfish",
				"herring", "mackerel", "flounder", "salmon", "marsfish", "piranha", "neonfish", "cooked_fish",
				"chanterelle", "cooked_chanterelle", "false_chanterelle", "cooked_false_chanterelle",
				"magic_mushroom"],
	},
	# The clothes shop and the coat rack list every item that has "wear",
	# sorted onto the racks in WARDROBE. The rack shows only what she owns.
	"clothes": {
		"title": "Vaatekauppa",
		"greeting": "Moikka! Katso, mitä kaunista minulla on.",
		"clothes": true,
	},
	"wardrobe": {
		"title": "Naulakko",
		"greeting": "Täällä voit vaihtaa vaatteita.",
		"clothes": true,
		"owned_only": true,
	},
}


## The ids of all clothes that go on one part of her, in the order listed above.
static func clothes_for(part: String) -> Array:
	var ids := []
	for id in ITEMS:
		if ITEMS[id].get("wear", "") == part:
			ids.append(id)
	return ids
