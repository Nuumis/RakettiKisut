extends RefCounted
## What can be bought, sold, eaten and worn, and which shop does what.
## To add a new thing: add it to THINGS or to one of the lists named below, then
## list it under a shop in SHOPS (clothes appear in the clothes shop by themselves).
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
## Things in the action bar also have:
##   tool    true = kept in the action bar for good, and used with △
##   gadget  true = a tool that does not shoot
##   calls   what a gadget calls to her: the group whose call_here() is asked
##   verb    what △ does with a gadget, in a word (default "kutsu")
##
## Most things are in lists of their own, and are added to ITEMS from there:
##   clothes.gd    what she can wear
##   fishes.gd     all the fish, and where each lives
##   foods.gd      what can be eaten and drunk and does something to her
##   treats.gd     good things to eat, and what they are made of
##   furniture.gd  things for her home
##   gear.gd       lures, floats and what a fisher wins (kalastus)
##   far/far_finds.gd  what she digs up on the other planets

const Clothes := preload("res://scripts/clothes.gd")
const Fishes := preload("res://scripts/fishes.gd")
const Foods := preload("res://scripts/foods.gd")
const Furniture := preload("res://scripts/furniture.gd")
const Treats := preload("res://scripts/treats.gd")
const Gear := preload("res://scripts/gear.gd")
const FarFinds := preload("res://scripts/far/far_finds.gd")

## Everything that can go in the action bar, in order. The bar shows the ones
## she is carrying; L1 and R1 (or Q and R) move along it, triangle (or F) uses
## the chosen one, and the number keys use slot 1, 2, 3 ... straight away.
## (After these comes one more place for all the things in treats.gd: Game.treat_now().)
const BAR := ["blaster", "snow_cannon", "star_cannon", "grapple", "rover_remote", "bike_remote", "jetpack", "butterfly_wings", "builder_hammer", "magic_yarn", "spade", "map_case", "picnic_basket", "bouquet", "candy", "cooked_fish", "chanterelle", "cooked_chanterelle", "false_chanterelle",
		"cooked_false_chanterelle", "magic_mushroom", "soda", "lollipop", "banana"]

const WARDROBE := Clothes.WARDROBE
## The same as in fishes.gd: every fish and its habits.
const FISH := Fishes.FISHES
const WATER_NAMES := Fishes.WATER_NAMES

## Everything there is, by its id.
static var ITEMS: Dictionary = _everything()

const THINGS := {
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
	# From Tuike on the lake planet (sky_quest.gd): shoots big stars, further and wider than the others.
	"star_cannon": {
		"name": "Tähtitykki",
		"desc": "Ampuu isoja tähtiä. Osuu kauas!",
		"stack": false,
		"tool": true,
		"photo": [-90, -10],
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
	# (aarteet) From Kapteeni Kajuutta with the first treasure map: △ digs where she stands (treasure.gd).
	"spade": {
		"name": "Kapteenin lapio",
		"desc": "Kaiva aarteita – ja muutakin.",
		"stack": false,
		"tool": true,
		"gadget": true,
		"calls": "treasure_spade",
		"verb": "kaiva",
		"photo": [150.0, 8.0, "res://scripts/treasure/tools.gd:spade"],
	},
	"map_case": {
		"name": "Aarrekartat",
		"desc": "Kaikki karttasi samassa rullassa.",
		"stack": false,
		"tool": true,
		"gadget": true,
		"calls": "treasure_maps",
		"verb": "katso",
		"photo": [165.0, 18.0, "res://scripts/treasure/tools.gd:map_roll"],
	},
	# (puisto) From Mummo Ruusu on the meadow (picnic.gd): △ spreads the blanket where she stands.
	"picnic_basket": {
		"name": "Eväskori",
		"desc": "Viltti, eväät ja ehkä vieraita!",
		"stack": false,
		"tool": true,
		"gadget": true,
		"calls": "picnic",
		"verb": "levitä viltti",
		"photo": [28, -12, "res://scripts/picnic/food.gd:basket"],
	},
	# From the seal on the water planet (bubble_quest.gd). □ while swimming gets it out.
	"surfboard": {"name": "Surffilauta", "desc": "Aalloille!", "stack": false, "story": true},
	# Story things: kept until they are put where they belong.
	"rocket_engine": {"name": "Raketin moottori", "desc": "Raketin osa.", "stack": false, "story": true},
	"rocket_window": {"name": "Raketin ikkuna", "desc": "Raketin osa.", "stack": false, "story": true},
	"magic_stone": {"name": "Taikakivi", "desc": "Hohtava kivi meteorista.", "stack": false, "story": true},
	"rod": {
		"name": "Onki",
		"desc": "Tällä saa kalaa lammesta.",
		"bought": "Ostit ongen! Mene lammelle kalaan.",
		"gifted": "Sait ongen lahjaksi! Mene lammelle kalaan.",
		"price": 10,
		"stack": false,
		"gift_if_stuck": true,
		"rod": {"reel": 1.0, "hold": 1.4, "rare": 1.0, "reach": 0.0},
	},
	"rod_good": {
		"name": "Kelavapa",
		"desc": "Heittää kauemmas ja kelaa nopeammin.",
		"bought": "Ostit kelavavan!",
		"price": 40,
		"stack": false,
		"rod": {"reel": 1.4, "hold": 2.0, "rare": 1.2, "reach": 1.2},
	},
	"rod_best": {
		"name": "Kultavapa",
		"desc": "Pisin heitto. Harvinaiset kalat tarttuvat.",
		"bought": "Ostit kultavavan!",
		"price": 90,
		"stack": false,
		"rod": {"reel": 1.9, "hold": 2.8, "rare": 1.6, "reach": 2.4},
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
}

## What the kiosks buy besides fish: what she has cooked and picked.
const FOUND := ["cooked_fish", "chanterelle", "cooked_chanterelle", "false_chanterelle", "cooked_false_chanterelle", "magic_mushroom"]
## In a shop's "buys": every fish there is, FOUND, and what she has dug up on the other planets.
const CATCH := ["catch"]

## The shops. `title` is on the sign, `greeting` is what the keeper says, `sells`
## and `buys` list ids. See shop() for the lists as they are.
const SHOPS := {
	"kiosk": {
		"title": "Kioski",
		"greeting": "Hei! Ostan kalasi ja myyn herkkuja.",
		"sells": ["candy", "soda", "lollipop", "banana"],
		"buys": CATCH,
	},
	"night": {
		"title": "Yökioski",
		"greeting": "Hyvää iltaa! Täältä saa limsaa ja tikkareita.",
		"sells": ["soda", "lollipop", "candy", "banana"],
		"buys": CATCH,
	},
	"goods": {
		"title": "Tavarakauppa",
		"greeting": "Tervetuloa! Täältä saat kalastustarvikkeet.",
		"sells": ["rod", "rod_good", "rod_best", "lure_spoon", "lure_fly", "lure_glow",
				"furn_rug", "furn_lamp", "furn_plant", "furn_chair"],
		"buys": [],
	},
	"fishing": {
		"title": "Kalakauppa",
		"greeting": "Terve, kalakaveri! Mitä vapaan laitetaan?",
		"sells": ["rod", "rod_good", "rod_best", "lure_worm", "lure_fly", "lure_spoon", "lure_cheese", "lure_glow", "lure_shrimp", "lure_moon", "lure_magnet",
				"float_heart", "float_berry", "float_mushroom", "float_boat", "float_lamp"],
		"buys": CATCH,
	},
	"furniture": {
		"title": "Huonekalukauppa",
		"greeting": "Tervetuloa! Tehdään kodistasi ihana.",
		"sells": ["furn_rug", "furn_lamp", "furn_plant", "furn_chair", "furn_dollhouse", "furn_train",
				"furn_piano", "furn_gramophone", "furn_disco", "furn_rocking", "furn_cuckoo", "furn_palm", "furn_sunflower", "furn_icecream", "furn_robot", "furn_rug_rag", "furn_roses", "furn_fairy",
				"furn_teddy", "furn_starlamp", "furn_bookcase", "furn_snowglobe", "furn_moonlamp", "furn_basket", "furn_cloudrug",
				"furn_portrait", "furn_throne", "furn_perfume", "furn_ducks", "furn_bubbles", "furn_fishmobile", "furn_snapper", "furn_goldfish", "furn_swing",
				"furn_tea", "furn_hopscotch", "furn_mushroom", "furn_lanterns", "furn_lava", "furn_cactus", "furn_nest", "furn_knight", "furn_seabench"],
		"buys": [],
	},
	# On the mushroom planet.
	"shroom": {
		"title": "Sienikioski",
		"greeting": "Hei! Katso, mitä hienoa minulla on.",
		"sells": ["jetpack", "soda", "candy"],
		"buys": CATCH,
	},
	# On Mars.
	"mars": {
		"title": "Mars-kioski",
		"greeting": "Miau-piip! Katso, mitä minulla on!",
		"sells": ["feelers", "soda", "candy", "lollipop"],
		"buys": CATCH,
	},
	# On the jungle planet.
	"jungle": {
		"title": "Banaanibaari",
		"greeting": "Tervetuloa viidakkoon! Banaania vai limsaa?",
		"sells": ["banana", "lure_banana", "soda", "lollipop", "candy"],
		"buys": CATCH,
	},
	# (Piilo) Second-hand clothes on the mushroom planet: what is there and what it buys is in second_hand.gd.
	"piilo": {
		"title": "Piilo",
		"greeting": "Tervetuloa Piiloon! Täällä vaatteet löytävät uuden kodin.",
		"sells": [],
		"buys": ["clothes"],
		"second_hand": true,
	},
	# The clothes shop and the coat rack list every item that has "wear",
	# sorted onto the racks in WARDROBE. The rack shows only what she owns.
	"clothes": {
		"title": "Vaatekauppa",
		"greeting": "Moikka! Katso, mitä kaunista minulla on.",
		"clothes": true,
	},
	"wardrobe": {
		"title": "Vaatteet",
		"greeting": "Täällä voit vaihtaa vaatteita.",
		"clothes": true,
		"owned_only": true,
	},
}


static func _everything() -> Dictionary:
	var all := {}
	for list: Dictionary in [Foods.FOODS, Treats.TREATS, THINGS, Furniture.FURNITURE, Fishes.FISHES, Fishes.KEEPSAKES, Clothes.all(), Gear.all(), FarFinds.ITEMS]:
		all.merge(list)
	return all


## The shop `kind`, with all that it buys written out.
static func shop(kind: String) -> Dictionary:
	var it: Dictionary = SHOPS[kind].duplicate()
	if it.get("buys", []) == CATCH:
		it["buys"] = FISH.keys() + FOUND + FarFinds.ITEMS.keys()
	return it


## The ids of all clothes that go on one part of her, in the order listed above.
static func clothes_for(part: String) -> Array:
	var ids := []
	for id in ITEMS:
		if ITEMS[id].get("wear", "") == part:
			ids.append(id)
	return ids


## (area sankari) Everything for rack `index` of WARDROBE that suits a "girl" or a "boy" (Game.look()["kind"]): a rack
## may have things for two parts. What one flies with has its own button and is not on any rack.
static func on_rack(index: int, kind: String) -> Array:
	var ids := []
	for part: String in WARDROBE[index].slice(1):
		ids.append_array(clothes_for(part).filter(func(id: String) -> bool:
			return not ITEMS[id].get("gadget", false) and ITEMS[id].get("for", kind) == kind))
	return ids


## (area sankari) Which rack of WARDROBE has the things for this part of the body (0 if none has).
static func rack_of(part: String) -> int:
	for i in WARDROBE.size():
		if part in WARDROBE[i].slice(1):
			return i
	return 0
