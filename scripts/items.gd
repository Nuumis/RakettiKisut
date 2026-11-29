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
##   wear    which part of her it goes on: "jacket", "head", "neck", "dress" or "feet"
##   style   which shape outfit.gd builds for it
##   color, trim   names of colour pairs in pal.gd

## Everything that can go in the action bar, in order. The bar shows the ones
## she is carrying; L1 and R1 (or Q and R) move along it, triangle (or F) uses
## the chosen one, and the number keys use slot 1, 2, 3 ... straight away.
const BAR := ["candy", "cooked_fish", "chanterelle", "cooked_chanterelle", "false_chanterelle",
		"cooked_false_chanterelle", "magic_mushroom", "soda", "lollipop", "banana"]

## The racks of the clothes shop: [heading, part of her it goes on].
const WARDROBE := [["Takit", "jacket"], ["Hatut", "head"], ["Huivit", "neck"], ["Mekot", "dress"], ["Kengät", "feet"]]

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
	},
	"fish": {
		"name": "Ahven",
		"desc": "Lammesta ongittu ahven.",
		"sell": 5,
		"stack": true,
		"cooks_into": "cooked_fish",
	},
	"cooked_fish": {
		"name": "Paistettu ahven",
		"desc": "Nuotiolla paistettu. Nam!",
		"used": "Nam! Paistettu ahven oli hyvää!",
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

const SHOPS := {
	"kiosk": {
		"title": "Kioski",
		"greeting": "Hei! Ostan kalasi ja myyn herkkuja.",
		"sells": ["candy", "soda", "lollipop", "banana"],
		"buys": ["fish", "cooked_fish", "chanterelle", "cooked_chanterelle", "false_chanterelle", "magic_mushroom"],
	},
	"night": {
		"title": "Yökioski",
		"greeting": "Hyvää iltaa! Täältä saa limsaa ja tikkareita.",
		"sells": ["soda", "lollipop", "candy", "banana"],
		"buys": ["fish", "cooked_fish", "chanterelle", "cooked_chanterelle", "false_chanterelle", "magic_mushroom"],
	},
	"goods": {
		"title": "Tavarakauppa",
		"greeting": "Tervetuloa! Täältä saat ongen.",
		"sells": ["rod"],
		"buys": [],
	},
	# The clothes shop and the coat rack list every item that has "wear",
	# sorted onto the racks in WARDROBE. The rack shows only what she owns.
	"clothes": {
		"title": "Vaatekauppa",
		"greeting": "Moi! Katso, mitä kaunista minulla on.",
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
