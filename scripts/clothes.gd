extends RefCounted
## Everything she can wear. items.gd adds these to the rest of the things
## there are, so elsewhere they are found in Items.ITEMS. Clothes appear in the
## clothes shop by themselves, unless they are gifts. Besides name, desc,
## bought and price (see items.gd) each piece has:
##
##   wear    which part of the body it goes on: one of the racks in WARDROBE, or "pack"
##   style   which shape outfit.gd builds for it
##   color, trim, third   names of colour pairs in pal.gd (pair_named())
##   for     "girl" or "boy", if it is not for both
##   pattern, motif, size, print, print2   what is drawn on the cloth
##   gift    true = not sold in the clothes shop: it comes from some planet
##   photo   [turn, tip] for its picture in the shop
##   dye     {"paint of the model": "COLOUR"}, for paints that are otherwise always the same
##
## This file has the first clothes there were; clothes_girl.gd, clothes_boy.gd and clothes_both.gd have the rest, and all()
## gives everything together. The costumes whose parts belong together, what comes
## to the shop later than the rest, and which presents are for which place are in clothes_sets.gd.
##
## All the styles, patterns and rules: "HOW TO ADD A GARMENT" at the top of outfit.gd.

## The racks of the clothes shop: [heading, part of the body it goes on, perhaps another part].
const WARDROBE := [["Takit", "jacket"], ["Paidat", "shirt"], ["Housut ja hameet", "legs"], ["Mekot ja haalarit", "dress"], ["Hatut", "head"], ["Lasit", "glasses"], ["Huivit ja käsineet", "neck", "hands"], ["Korut", "necklace"], ["Kengät ja sukat", "feet", "socks"], ["Selkään", "back", "pack"]]

const Girls := preload("res://scripts/clothes_girl.gd")
const Boys := preload("res://scripts/clothes_boy.gd")
const Both := preload("res://scripts/clothes_both.gd")

## From where the picture of a garment is taken, and what is said when it is bought, if its entry does not tell.
const PHOTOS := {"dress": [20, -8], "shirt": [20, -8], "legs": [20, -6], "jacket": [20, -8], "head": [22, -12], "glasses": [8, -12], "neck": [12, -8], "necklace": [8, -4],
	"hands": [14, -10], "feet": [42, -16], "socks": [34, -10], "pack": [205, -10]}
const BOUGHT := {"head": "Hieno päähine!", "glasses": "Katsopa peiliin!", "neck": "Se sopii sinulle!", "necklace": "Miten kaunis koru!", "hands": "Lämpimät kädet!",
	"feet": "Hienot kengät!", "socks": "Hauskat sukat!", "pack": "Miten hieno selässä!"}


## Everything there is to wear: what is below, and the clothes of the three other files.
static func all() -> Dictionary:
	var every := CLOTHES.duplicate()
	for more: Dictionary in [Girls.CLOTHES, Boys.CLOTHES, Both.CLOTHES]:
		for id: String in more:
			var item: Dictionary = more[id].duplicate()
			item.merge({"stack": false, "photo": PHOTOS.get(item["wear"], [20, -8]), "bought": BOUGHT.get(item["wear"], "Se sopii sinulle!")})
			every[id] = item
	return every


const CLOTHES := {
	# ---- Jackets ----
	"jacket_rain": {
		"name": "Keltainen sadetakki", "bought": "Ostit keltaisen sadetakin!", "price": 18,
		"stack": false, "wear": "jacket", "style": "rain", "color": "YELLOW", "trim": "CREAM", "photo": [20, -8],
	},
	"jacket_denim": {
		"name": "Farkkutakki", "bought": "Ostit farkkutakin!", "price": 20,
		"stack": false, "wear": "jacket", "style": "collar", "color": "DENIM", "trim": "CREAM", "photo": [20, -8],
	},
	"jacket_puffer_green": {
		"name": "Vihreä toppatakki", "bought": "Ostit vihreän toppatakin!", "price": 24,
		"stack": false, "wear": "jacket", "style": "puffer", "color": "LEAF", "trim": "CREAM", "photo": [20, -8],
	},
	"jacket_puffer_pink": {
		"name": "Pinkki toppatakki", "bought": "Ostit pinkin toppatakin!", "price": 24,
		"stack": false, "wear": "jacket", "style": "puffer", "color": "ROSE", "trim": "WHITE", "photo": [20, -8],
	},
	"jacket_leather": {
		"name": "Ruskea nahkatakki", "bought": "Ostit ruskean nahkatakin!", "price": 26,
		"stack": false, "wear": "jacket", "style": "collar", "color": "WOOD", "trim": "DARK", "photo": [20, -8],
	},
	"jacket_cardigan": {
		"name": "Vaalea villatakki", "bought": "Ostit vaalean villatakin!", "price": 16,
		"stack": false, "wear": "jacket", "style": "buttons", "color": "CREAM", "trim": "RED", "photo": [20, -8],
	},
	"jacket_hoodie": {
		"name": "Violetti huppari", "bought": "Ostit violetin hupparin!", "price": 18,
		"stack": false, "wear": "jacket", "style": "hood", "color": "PLUM", "trim": "CREAM", "photo": [20, -8],
	},
	"jacket_winter": {
		"name": "Punainen talvitakki", "bought": "Ostit punaisen talvitakin!", "price": 28,
		"stack": false, "wear": "jacket", "style": "fur", "color": "RED", "trim": "WHITE", "photo": [20, -8],
	},
	"jacket_wind": {
		"name": "Sinivihreä tuulitakki", "bought": "Ostit sinivihreän tuulitakin!", "price": 16,
		"stack": false, "wear": "jacket", "style": "stripe", "color": "WATER", "trim": "CREAM", "photo": [20, -8],
	},

	# ---- Hats and things for the hair ----
	"bow": {
		"name": "Punainen rusetti", "bought": "Ostit rusetin!", "price": 15,
		"stack": false, "wear": "head", "style": "bow", "color": "RED", "trim": "RED", "photo": [195, -8],
	},
	"hat_beanie": {
		"name": "Punainen pipo", "bought": "Ostit punaisen pipon!", "price": 10,
		"stack": false, "wear": "head", "style": "beanie", "color": "RED", "trim": "CREAM", "photo": [22, -14],
	},
	"hat_straw": {
		"name": "Olkihattu", "bought": "Ostit olkihatun!", "price": 12,
		"stack": false, "wear": "head", "style": "straw", "color": "SAND", "trim": "RED", "photo": [200, -16],
	},
	"hat_cap": {
		"name": "Vihreä lippis", "bought": "Ostit vihreän lippiksen!", "price": 9,
		"stack": false, "wear": "head", "style": "cap", "color": "LEAF", "trim": "CREAM", "photo": [32, -10],
	},
	"hat_flowers": {
		"name": "Kukkaseppele", "bought": "Ostit kukkaseppeleen!", "price": 14,
		"stack": false, "wear": "head", "style": "flowers", "color": "LEAF", "trim": "ROSE", "photo": [18, -34],
	},

	# From the deer of the sakura planet (fawn_quest.gd).
	"antlers": {
		"name": "Hohtavat sarvet", "desc": "Lahja sakurametsän peuroilta.",
		"stack": false, "wear": "head", "style": "antlers", "color": "PINK", "trim": "CREAM", "gift": true,
	},

	# From Santtu and Jenni, for hanging the clothes of Piilo (piilo_quest.gd).
	"hat_piilo": {
		"name": "Piilon korvat", "desc": "Lahja Santtulta ja Jenniltä.",
		"stack": false, "wear": "head", "style": "mouse_ears", "color": "NAVY", "trim": "ROSE", "gift": true, "photo": [20, -8],
	},
	# ... and for all the boxes she has packed and carried for them.
	"sweater_piilo": {
		"name": "Piilon paita", "desc": "Lahja Santtulta ja Jenniltä.",
		"stack": false, "wear": "shirt", "style": "sweater", "color": "NAVY", "trim": "ROSE", "pattern": "picture", "motif": "mouse", "print": "WHITE", "print2": "ROSE", "size": 0.115, "gift": true, "photo": [22, -12],
	},

	# From the kiosk on Mars.
	"feelers": {
		"name": "Marsin tuntosarvet", "desc": "Näytät ihan Marsin kissalta!", "bought": "Ostit tuntosarvet! Miau-piip!", "price": 12,
		"stack": false, "wear": "head", "style": "feelers", "color": "GRASS", "trim": "YELLOW", "gift": true,
	},

	# From Tiuku the elf, when the lights of the winter planet are on again (winter_quest.gd).
	"hat_santa": {
		"name": "Tonttulakki", "desc": "Lahja Tiuku-tontulta.",
		"stack": false, "wear": "head", "style": "santa", "color": "RED", "trim": "WHITE", "gift": true, "photo": [22, -14],
	},

	# From Palikka, when his house is ready (cube_quest.gd).
	"ninja_band": {
		"name": "Ninjan otsanauha", "desc": "Mestari Tassun oppilaalle!",
		"stack": false, "wear": "head", "style": "band", "color": "RED", "trim": "YELLOW", "gift": true, "photo": [32, -10],
	},
	"builder_helmet": {
		"name": "Rakentajan kypärä", "desc": "Taitavalle talonrakentajalle!",
		"stack": false, "wear": "head", "style": "builder", "color": "YELLOW", "trim": "WHITE", "gift": true, "photo": [32, -10],
	},

	# ---- Presents ----
	# The prize of the race against the monkeys, and the little one that likes
	# her so much that it rides along on her back (jungle_quest.gd).
	"bike_helmet": {
		"name": "Kisakypärä", "desc": "Crossikisan voittajalle. Siinä on kissankorvat!",
		"stack": false, "wear": "head", "style": "helmet", "color": "ROSE", "trim": "WHITE", "gift": true, "photo": [32, -10],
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
		"stack": false, "wear": "neck", "style": "scarf", "color": "RED", "trim": "RED", "photo": [12, -8],
	},
	"scarf_green": {
		"name": "Vihreä huivi", "bought": "Ostit vihreän huivin!", "price": 8,
		"stack": false, "wear": "neck", "style": "scarf", "color": "GRASS", "trim": "GRASS", "photo": [12, -8],
	},
	"scarf_stripe": {
		"name": "Raidallinen huivi", "bought": "Ostit raidallisen huivin!", "price": 10,
		"stack": false, "wear": "neck", "style": "scarf", "color": "PLUM", "trim": "CREAM", "photo": [12, -8],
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
		"stack": false, "wear": "dress", "style": "dress", "for": "girl", "color": "LEAF", "trim": "CREAM", "photo": [20, -8],
	},
	"dress_yellow": {
		"name": "Keltainen mekko", "bought": "Ostit keltaisen mekon!", "price": 14,
		"stack": false, "wear": "dress", "style": "dress", "for": "girl", "color": "YELLOW", "trim": "CREAM", "photo": [20, -8],
	},
	"dress_plum": {
		"name": "Violetti mekko", "bought": "Ostit violetin mekon!", "price": 14,
		"stack": false, "wear": "dress", "style": "dress", "for": "girl", "color": "PLUM", "trim": "CREAM", "photo": [20, -8],
	},
	"dress_cream": {
		"name": "Vaalea mekko", "bought": "Ostit vaalean mekon!", "price": 14,
		"stack": false, "wear": "dress", "style": "dress", "for": "girl", "color": "WHITE", "trim": "ROSE", "photo": [20, -8],
	},

	"dress_ninja": {
		"name": "Ninjan asu", "desc": "Hiljainen kuin kissan askel.",
		"stack": false, "wear": "dress", "style": "ninja", "color": "NIGHT", "trim": "RED", "gift": true, "photo": [20, -8],
	},

	# ---- Boots (without these she wears her brown shoes) ----
	"boots_yellow": {
		"name": "Keltaiset kumisaappaat", "bought": "Ostit keltaiset kumisaappaat!", "price": 10,
		"stack": false, "wear": "feet", "style": "boots", "color": "YELLOW", "trim": "YELLOW", "photo": [42, -12],
	},
	"boots_red": {
		"name": "Punaiset saappaat", "bought": "Ostit punaiset saappaat!", "price": 10,
		"stack": false, "wear": "feet", "style": "boots", "color": "RED", "trim": "RED", "photo": [42, -12],
	},

	# ================ area sankari: one or two of every shape there is ================
	# ---- Shirts ----
	"shirt_stripes": {
		"name": "Raitapaita", "bought": "Ostit raitapaidan!", "price": 10,
		"stack": false, "wear": "shirt", "style": "tee", "color": "WHITE", "trim": "RED", "pattern": "stripes", "print": "RED", "photo": [20, -8],
	},
	"shirt_rocket": {
		"name": "Rakettipaita", "bought": "Ostit rakettipaidan!", "price": 12,
		"stack": false, "wear": "shirt", "style": "tee", "color": "SKY", "trim": "NAVY", "pattern": "picture", "motif": "rocket", "print": "WHITE", "print2": "RED", "photo": [10, -6],
	},
	"shirt_cat": {
		"name": "Kissapaita", "bought": "Ostit kissapaidan!", "price": 12,
		"stack": false, "wear": "shirt", "style": "long", "color": "MUSTARD", "trim": "WOOD", "pattern": "picture", "motif": "cat", "print": "CREAM", "print2": "DARK", "photo": [10, -6],
	},
	"shirt_polo": {
		"name": "Vihreä pikeepaita", "bought": "Ostit pikeepaidan!", "price": 12,
		"stack": false, "wear": "shirt", "style": "polo", "color": "MINT", "trim": "WHITE", "photo": [20, -8],
	},
	"shirt_flannel": {
		"name": "Ruutupaita", "bought": "Ostit ruutupaidan!", "price": 14,
		"stack": false, "wear": "shirt", "style": "buttoned", "color": "RED", "trim": "RED", "third": "CREAM", "pattern": "checks", "print": "NAVY", "photo": [20, -8],
	},
	"shirt_hoodie_star": {
		"name": "Tähtihuppari", "bought": "Ostit tähtihupparin!", "price": 18,
		"stack": false, "wear": "shirt", "style": "hoodie", "color": "NAVY", "trim": "SKY", "pattern": "picture", "motif": "star", "print": "YELLOW", "photo": [10, -6],
	},
	"shirt_blouse": {
		"name": "Kukkapusero", "bought": "Ostit kukkapuseron!", "price": 14,
		"stack": false, "wear": "shirt", "style": "blouse", "for": "girl", "color": "WHITE", "trim": "BLUSH", "pattern": "motifs", "motif": "flower", "print": "ROSE", "print2": "YELLOW", "photo": [20, -8],
	},
	"shirt_sweater": {
		"name": "Neulepaita", "bought": "Ostit neulepaidan!", "price": 16,
		"stack": false, "wear": "shirt", "style": "sweater", "color": "BRICK", "trim": "CREAM", "photo": [20, -8],
	},
	"shirt_tank": {
		"name": "Aurinkotoppi", "bought": "Ostit aurinkotopin!", "price": 8,
		"stack": false, "wear": "shirt", "style": "tank", "color": "TURQUOISE", "trim": "WHITE", "pattern": "picture", "motif": "sun", "print": "YELLOW", "photo": [10, -6],
	},
	"shirt_tunic": {
		"name": "Mansikkatunika", "bought": "Ostit mansikkatunikan!", "price": 16,
		"stack": false, "wear": "shirt", "style": "tunic", "for": "girl", "color": "LEMON", "trim": "WHITE", "pattern": "motifs", "motif": "strawberry", "print": "RED", "print2": "LEAF", "photo": [20, -8],
	},

	# ---- Trousers and skirts ----
	"legs_jeans": {
		"name": "Siniset farkut", "bought": "Ostit farkut!", "price": 16,
		"stack": false, "wear": "legs", "style": "rolled", "color": "DENIM", "trim": "SKY", "photo": [20, -6],
	},
	"legs_shorts": {
		"name": "Keltaiset shortsit", "bought": "Ostit shortsit!", "price": 10,
		"stack": false, "wear": "legs", "style": "shorts", "color": "MUSTARD", "trim": "WHITE", "photo": [20, -6],
	},
	"legs_braces": {
		"name": "Henkselishortsit", "bought": "Ostit henkselishortsit!", "price": 16,
		"stack": false, "wear": "legs", "style": "braces", "for": "boy", "color": "COCOA", "trim": "RED", "third": "YELLOW", "photo": [20, -6],
	},
	"legs_cosy": {
		"name": "Vihreät housut", "bought": "Ostit vihreät housut!", "price": 14,
		"stack": false, "wear": "legs", "style": "trousers", "color": "OLIVE", "trim": "CREAM", "photo": [20, -6],
	},
	"legs_leggings": {
		"name": "Tähtilegginsit", "bought": "Ostit tähtilegginsit!", "price": 12,
		"stack": false, "wear": "legs", "style": "leggings", "for": "girl", "color": "PLUM", "trim": "PLUM", "pattern": "motifs", "motif": "star", "print": "YELLOW", "photo": [20, -6],
	},
	"legs_skirt": {
		"name": "Kellohame", "bought": "Ostit kellohameen!", "price": 14,
		"stack": false, "wear": "legs", "style": "skirt", "for": "girl", "color": "BERRY", "trim": "BLUSH", "pattern": "motifs", "motif": "dot", "print": "BLUSH", "photo": [20, -6],
	},
	"legs_tutu": {
		"name": "Tyllihame", "bought": "Ostit tyllihameen!", "price": 20,
		"stack": false, "wear": "legs", "style": "tutu", "for": "girl", "color": "BLUSH", "trim": "ROSE", "photo": [20, -6],
	},

	# ---- One-pieces ----
	"dress_dungarees": {
		"name": "Farkkuhaalarit", "bought": "Ostit farkkuhaalarit!", "price": 22,
		"stack": false, "wear": "dress", "style": "dungarees", "color": "DENIM", "trim": "DENIM", "third": "YELLOW",
		"under": {"style": "long", "color": "WHITE", "trim": "RED", "pattern": "stripes", "print": "RED"}, "photo": [20, -8],
	},
	"dress_dungaree_shorts": {
		"name": "Lyhyet haalarit", "bought": "Ostit lyhyet haalarit!", "price": 20,
		"stack": false, "wear": "dress", "style": "dungaree_shorts", "color": "LEAF", "trim": "LEAF", "third": "CREAM",
		"under": {"style": "tee", "color": "YELLOW", "trim": "WHITE"}, "photo": [20, -8],
	},
	"dress_pinafore": {
		"name": "Liivimekko", "bought": "Ostit liivimekon!", "price": 20,
		"stack": false, "wear": "dress", "style": "pinafore", "for": "girl", "color": "NAVY", "trim": "NAVY", "third": "YELLOW",
		"under": {"style": "long", "color": "CREAM", "trim": "RED", "pattern": "stripes", "print": "RED"}, "photo": [20, -8],
	},
	"dress_sun": {
		"name": "Hellemekko", "bought": "Ostit hellemekon!", "price": 16,
		"stack": false, "wear": "dress", "style": "sundress", "for": "girl", "color": "TURQUOISE", "trim": "WHITE", "pattern": "motifs", "motif": "sun", "print": "YELLOW", "photo": [20, -8],
	},
	"dress_gown": {
		"name": "Juhlapuku", "bought": "Ostit juhlapuvun!", "price": 40,
		"stack": false, "wear": "dress", "style": "gown", "for": "girl", "color": "LILAC", "trim": "WHITE", "third": "YELLOW", "photo": [20, -8],
	},

	# ---- Hats ----
	"hat_bucket": {
		"name": "Kalastajan hattu", "bought": "Ostit kalastajan hatun!", "price": 10,
		"stack": false, "wear": "head", "style": "bucket", "color": "OLIVE", "trim": "CREAM", "photo": [22, -14],
	},
	"hat_beret": {
		"name": "Baskeri", "bought": "Ostit baskerin!", "price": 12,
		"stack": false, "wear": "head", "style": "beret", "color": "BERRY", "trim": "BERRY", "photo": [22, -14],
	},
	"hat_flaps": {
		"name": "Karvalakki", "bought": "Ostit karvalakin!", "price": 18,
		"stack": false, "wear": "head", "style": "flaps", "color": "BRICK", "trim": "CREAM", "photo": [22, -14],
	},
	"hat_crown": {
		"name": "Pikkuinen kruunu", "bought": "Ostit kruunun!", "price": 40,
		"stack": false, "wear": "head", "style": "crown", "color": "YELLOW", "trim": "CREAM", "third": "RED", "photo": [12, -16],
	},

	# ---- Glasses ----
	"glasses_round": {
		"name": "Pyöreät lasit", "bought": "Ostit pyöreät lasit!", "price": 10,
		"stack": false, "wear": "glasses", "style": "round", "color": "RED", "trim": "RED", "photo": [8, -12],
	},
	"glasses_sun": {
		"name": "Aurinkolasit", "bought": "Ostit aurinkolasit!", "price": 12,
		"stack": false, "wear": "glasses", "style": "sun", "color": "YELLOW", "trim": "DARK", "photo": [8, -12],
	},
	"glasses_star": {
		"name": "Tähtilasit", "bought": "Ostit tähtilasit!", "price": 15,
		"stack": false, "wear": "glasses", "style": "star", "color": "ROSE", "trim": "BLUSH", "photo": [8, -12],
	},

	# ---- Hands ----
	"mittens_red": {
		"name": "Punaiset lapaset", "bought": "Ostit lapaset!", "price": 8,
		"stack": false, "wear": "hands", "style": "mittens", "color": "RED", "trim": "WHITE", "photo": [14, -10],
	},
	"gloves_yellow": {
		"name": "Keltaiset sormikkaat", "bought": "Ostit sormikkaat!", "price": 8,
		"stack": false, "wear": "hands", "style": "gloves", "color": "YELLOW", "trim": "WOOD", "photo": [14, -10],
	},

	# ---- Shoes and socks ----
	"shoes_sneakers": {
		"name": "Siniset tennarit", "bought": "Ostit tennarit!", "price": 14,
		"stack": false, "wear": "feet", "style": "sneakers", "color": "DENIM", "trim": "WHITE", "photo": [42, -18],
	},
	"shoes_strap": {
		"name": "Punaiset remmikengät", "bought": "Ostit remmikengät!", "price": 12,
		"stack": false, "wear": "feet", "style": "strap", "color": "RED", "trim": "CREAM", "photo": [42, -18],
	},
	"shoes_sandals": {
		"name": "Sandaalit", "bought": "Ostit sandaalit!", "price": 10,
		"stack": false, "wear": "feet", "style": "sandals", "color": "WOOD", "trim": "SAND", "photo": [42, -18],
	},
	"shoes_ballet": {
		"name": "Balettitossut", "bought": "Ostit balettitossut!", "price": 14,
		"stack": false, "wear": "feet", "style": "ballet", "for": "girl", "color": "BLUSH", "trim": "ROSE", "photo": [42, -18],
	},
	"boots_winter": {
		"name": "Talvisaappaat", "bought": "Ostit talvisaappaat!", "price": 16,
		"stack": false, "wear": "feet", "style": "winter_boots", "color": "WOOD", "trim": "CREAM", "photo": [42, -12],
	},
	"socks_stripes": {
		"name": "Raitasukat", "bought": "Ostit raitasukat!", "price": 6,
		"stack": false, "wear": "socks", "style": "knee", "color": "WHITE", "trim": "RED", "pattern": "stripes", "print": "RED", "size": 0.030, "photo": [34, -10],
	},
	"socks_green": {
		"name": "Vihreät sukat", "bought": "Ostit vihreät sukat!", "price": 5,
		"stack": false, "wear": "socks", "style": "socks", "color": "LEAF", "trim": "YELLOW", "photo": [34, -10],
	},
	"socks_tights": {
		"name": "Siniset sukkahousut", "bought": "Ostit sukkahousut!", "price": 10,
		"stack": false, "wear": "socks", "style": "tights", "for": "girl", "color": "NAVY", "trim": "NAVY", "photo": [20, -6],
	},

	# ---- On the back ----
	"backpack_school": {
		"name": "Retkireppu", "desc": "Sinne mahtuvat eväät ja aarteet.", "bought": "Ostit retkirepun!", "price": 25,
		"stack": false, "wear": "pack", "style": "backpack", "color": "RED", "trim": "CREAM", "photo": [205, -10],
	},
	# ================ end of area sankari ================
}
