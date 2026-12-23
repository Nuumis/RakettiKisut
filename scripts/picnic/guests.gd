extends RefCounted
## Who comes to a picnic, and where. Twelve places, and three guests in each: two that are easy to
## please, and one that only comes when its own favourite is on the blanket.
##
##   Guests.place_at(world, dir)    the place she is in: a key of PLACES
##   Guests.of("farm")              its three guests, by id (keys of GUESTS)
##   Guests.wants(id)               what each of them likes best (ids of treats.gd, the best first)
##
## A guest is an animal (critter.gd) or a cat (walking_cat.gd). An animal whose body has not been made
## yet is left out, and the next one in the row takes its place, so the album is always whole.

const Critter := preload("res://scripts/critter.gd")
const Pal := preload("res://scripts/pal.gd")
const Cast := preload("res://scripts/cat_cast.gd")

## Always in the basket.
const ALWAYS := ["bread", "juice", "apple"]
const AT_A_PLACE := 3
## Those that do not go visiting: they need water, or their own light.
const STAY_AT_HOME := ["swan", "gull", "otter", "seal", "crane", "frog", "turtle", "deer", "snail"]

## Each place: what it is called, which of the areas of home_planet.gd belong to it, and who comes:
## two easy ones, one that is hard to please, and the rest step in for a missing one.
const PLACES := {
	"village": {"name": "Kylä", "areas": ["village", "field"], "who": ["viiru", "sparrow", "rouva", "toffee"]},
	"home": {"name": "Kotipiha", "areas": ["home"], "who": ["tit", "hedgehog", "naapuri"]},
	"playground": {"name": "Leikkipuisto", "areas": ["playground", "ship"], "who": ["nappi", "vilkku", "ladybug"]},
	"park": {"name": "Puisto", "areas": ["park"], "who": ["duck", "park_squirrel", "swan", "park_frog"]},
	"meadow": {"name": "Niitty", "areas": ["meadow"], "who": ["rabbit", "meadow_mouse", "fawn", "turtle"]},
	"spruces": {"name": "Kuusimetsä", "areas": ["spruces"], "who": ["squirrel", "fox", "bear", "robin"]},
	"birches": {"name": "Koivikko", "areas": ["birches"], "who": ["brown_rabbit", "doe", "badger", "snail"]},
	"magic": {"name": "Taikametsä", "areas": ["magic"], "who": ["glow_deer", "magic_snail", "owl", "magic_fox"]},
	"lake": {"name": "Järvi", "areas": ["lake", "camp", "pond"], "who": ["gull", "otter", "crane", "seal"]},
	"farm": {"name": "Maatila", "areas": ["farm"], "who": ["lamb", "hen", "piglet", "farm_duck", "farm_rabbit"]},
	"mill": {"name": "Myllymäki", "areas": ["mill"], "who": ["mouse", "jauho", "goat", "mill_bird"]},
	"night": {"name": "Yökylä", "areas": ["night"], "who": ["kuutti", "night_hedgehog", "night_owl", "night_fox"]},
}

## What they are: an animal of critter.gd with its coat, or a cat with its own. `likes`: what it comes for, the best
## first. `brings`: what it may have with it. `size`: against the usual one.
const GUESTS := {
	"viiru": {"name": "Viiru", "cat": {"build": "cat", "fur": Pal.GINGER, "belly": Pal.CREAM, "stripes": Cast.TABBY, "socks": Pal.WHITE, "gear": "scarf_red"}, "likes": ["sandwich", "bread", "milk"], "brings": "coins"},
	"rouva": {"name": "Rouva Samettinen", "cat": {"build": "fluffy", "fur": Pal.WHITE, "belly": Pal.WHITE, "ears": Pal.ROSE, "gear": "bow_rose,glasses"}, "likes": ["strawberry_cake", "blueberry_pie", "carrot_cake", "cinnamon_bun"], "brings": "bouquet"},
	"toffee": {"name": "Toffee", "cat": {"build": "round", "fur": Cast.COCOA, "belly": Pal.CREAM}, "likes": ["cookie", "bun", "bread"], "brings": "coins"},
	"naapuri": {"name": "Naapurin Nöpönen", "cat": {"build": "round", "fur": Pal.GREY, "belly": Pal.WHITE, "stripes": Cast.TABBY_GREY, "bib": 0.8, "gear": "nightcap_plum"}, "likes": ["bun", "cinnamon_bun", "cocoa"], "brings": "cookie"},
	"nappi": {"name": "Tupsu", "cat": {"build": "kitten", "fur": Pal.CREAM, "belly": Pal.WHITE, "patches": [Pal.GINGER, Cast.COCOA], "gear": "collar_yellow"}, "likes": ["juice", "ice_cream", "candy"], "brings": "bouquet"},
	"vilkku": {"name": "Vilkku", "cat": {"build": "kitten", "fur": Cast.SMOKE, "belly": Pal.WHITE, "socks": Pal.WHITE, "tail_tip": Pal.WHITE}, "likes": ["apple", "cookie", "marshmallow"], "brings": "coins"},
	"jauho": {"name": "Jauho", "cat": {"build": "round", "fur": Pal.WHITE, "belly": Pal.CREAM, "ears": Cast.BROWN, "gear": "scarf_red"}, "likes": ["bread", "bun", "pancake"], "brings": "flour"},
	"kuutti": {"name": "Kuutti", "cat": {"build": "slim", "fur": Cast.SOOT, "belly": Cast.SMOKE, "eyes_shine": true, "gear": "nightcap_plum"}, "likes": ["star_cookie", "bread", "cocoa"], "brings": "star_cookie"},

	"sparrow": {"name": "Varpunen", "species": "bird", "variant": 0, "size": 1.25, "likes": ["bread", "bun"], "brings": "coins"},
	"tit": {"name": "Tiainen", "species": "bird", "variant": 1, "size": 1.25, "likes": ["bread", "sunflower"], "brings": "lingonberry"},
	"robin": {"name": "Punarinta", "species": "bird", "variant": 2, "size": 1.25, "likes": ["bread", "blueberry"], "brings": "blueberry"},
	"mill_bird": {"name": "Peipponen", "species": "bird", "variant": 3, "size": 1.25, "likes": ["pancake", "bread"], "brings": "coins"},
	"hedgehog": {"name": "Siili", "species": "hedgehog", "variant": 0, "likes": ["apple", "milk"], "brings": "apple"},
	"night_hedgehog": {"name": "Yösiili", "species": "hedgehog", "variant": 1, "likes": ["apple", "blueberry"], "brings": "blueberry"},
	"ladybug": {"name": "Leppäkerttu", "species": "ladybug", "variant": 0, "likes": ["strawberry", "strawberry_cake", "ice_cream_strawberry"], "brings": "strawberry"},
	"duck": {"name": "Sorsa", "species": "duck", "variant": 0, "likes": ["bread", "pea"], "brings": "coins"},
	"farm_duck": {"name": "Ankka", "species": "duck", "variant": 1, "likes": ["bread", "pea"], "brings": "egg"},
	"swan": {"name": "Joutsen", "species": "swan", "variant": 0, "likes": ["carrot_cake", "sandwich", "bun"], "brings": "bottle"},
	"park_squirrel": {"name": "Puiston orava", "species": "squirrel", "variant": 1, "likes": ["apple", "cookie"], "brings": "apple"},
	"park_frog": {"name": "Sammakko", "species": "frog", "variant": 0, "likes": ["juice", "ice_cream", "blueberry"], "brings": "bottle"},
	"squirrel": {"name": "Orava", "species": "squirrel", "variant": 0, "likes": ["apple", "cookie"], "brings": "lingonberry"},
	"fox": {"name": "Kettu", "species": "fox", "variant": 0, "likes": ["juice", "sausage", "sandwich"], "brings": "lingonberry"},
	"magic_fox": {"name": "Taikakettu", "species": "fox", "variant": 1, "likes": ["blueberry_pie", "marshmallow", "cookie"], "brings": "raspberry"},
	"night_fox": {"name": "Yökettu", "species": "fox", "variant": 1, "likes": ["sausage", "marshmallow", "pizza"], "brings": "blueberry"},
	"bear": {"name": "Karhunpentu", "species": "bear", "variant": 0, "likes": ["honey", "raspberry", "blueberry_pie", "pancake"], "brings": "raspberry"},
	"badger": {"name": "Mäyrä", "species": "badger", "variant": 0, "likes": ["pancake", "carrot", "blueberry_pie"], "brings": "blueberry"},
	"rabbit": {"name": "Pupu", "species": "rabbit", "variant": 0, "likes": ["apple", "carrot", "carrot_cake"], "brings": "bouquet"},
	"brown_rabbit": {"name": "Metsäjänis", "species": "rabbit", "variant": 1, "likes": ["apple", "carrot"], "brings": "bouquet"},
	"farm_rabbit": {"name": "Maatilan pupu", "species": "rabbit", "variant": 2, "likes": ["carrot", "carrot_cake", "strawberry"], "brings": "carrot"},
	"meadow_mouse": {"name": "Niittyhiiri", "species": "mouse", "variant": 0, "size": 1.25, "likes": ["bread", "cookie"], "brings": "strawberry"},
	"mouse": {"name": "Myllyhiiri", "species": "mouse", "variant": 1, "size": 1.25, "likes": ["apple", "cookie", "bread"], "brings": "flour"},
	"fawn": {"name": "Vasa", "species": "fawn", "variant": 0, "likes": ["carrot", "strawberry", "carrot_cake"], "brings": "bouquet"},
	"doe": {"name": "Peura", "species": "doe", "variant": 1, "size": 0.86, "likes": ["bread", "carrot"], "brings": "bouquet"},
	"glow_deer": {"name": "Taikapeura", "species": "deer", "variant": 0, "size": 0.86, "likes": ["apple", "blueberry"], "brings": "blueberry"},
	"snail": {"name": "Etana", "species": "snail", "variant": 0, "likes": ["strawberry", "pea", "strawberry_cake"], "brings": "coins"},
	"magic_snail": {"name": "Taikaetana", "species": "snail", "variant": 1, "likes": ["juice", "strawberry"], "brings": "coins"},
	"owl": {"name": "Pöllö", "species": "owl", "variant": 0, "likes": ["blueberry_pie", "marshmallow", "star_cookie"], "brings": "bottle"},
	"night_owl": {"name": "Yöpöllö", "species": "owl", "variant": 1, "likes": ["pizza", "marshmallow", "cocoa"], "brings": "bottle"},
	"turtle": {"name": "Kilpikonna", "species": "turtle", "variant": 0, "likes": ["strawberry", "pea", "strawberry_cake"], "brings": "strawberry"},
	"gull": {"name": "Lokki", "species": "gull", "variant": 0, "likes": ["bread", "sandwich"], "brings": "bottle"},
	"otter": {"name": "Saukko", "species": "otter", "variant": 0, "likes": ["juice", "cooked_fish"], "brings": "bottle"},
	"crane": {"name": "Kurki", "species": "crane", "variant": 0, "size": 0.85, "likes": ["blueberry", "lingonberry", "blueberry_pie", "pea"], "brings": "bottle"},
	"seal": {"name": "Norppa", "species": "seal", "variant": 0, "likes": ["juice", "cooked_fish"], "brings": "bottle"},
	"lamb": {"name": "Karitsa", "species": "lamb", "variant": 0, "likes": ["apple", "carrot"], "brings": "wool"},
	"hen": {"name": "Kana", "species": "hen", "variant": 0, "likes": ["bread", "bun"], "brings": "egg"},
	"piglet": {"name": "Pikkupossu", "species": "piglet", "variant": 0, "likes": ["strawberry_cake", "carrot", "pancake"], "brings": "carrot"},
	"goat": {"name": "Vuohi", "species": "goat", "variant": 0, "likes": ["sandwich", "carrot", "pea"], "brings": "bouquet"},
}

## The body of a species may be in the script of its kin.
static var _bodies := {}
static var _rows := {}


## Does this animal have a body?
static func is_here(id: String) -> bool:
	var one: Dictionary = GUESTS[id]
	if one.has("cat"):
		return true
	var kind: String = one["species"]
	if not _bodies.has(kind):
		var kin: String = Critter.KIN.get(kind, kind)
		_bodies[kind] = ResourceLoader.exists("res://scripts/critters/%s.gd" % kin) or (kind in Critter.NAMES and not kind in ["swan", "owl"])
	return _bodies[kind]


static func of(place: String) -> Array:
	if not _rows.has(place):
		_rows[place] = (PLACES[place]["who"] as Array).filter(is_here).slice(0, AT_A_PLACE)
	return _rows[place]


static func wants(id: String) -> Array:
	return GUESTS[id]["likes"]


static func name_of(id: String) -> String:
	return GUESTS[id]["name"]


## Somebody she has eaten with elsewhere, and who can walk here: an id, or "".
static func friend_for(place: String, met: Dictionary, there: Array) -> String:
	var here: Array = PLACES[place]["who"]
	var can := met.keys().filter(func(id: Variant) -> bool: return id is String and GUESTS.has(id) and not id in here and not id in there \
			and not GUESTS[id].get("species", "") in STAY_AT_HOME and is_here(id))
	return can.pick_random() if not can.is_empty() else ""


## Which place this is: the nearest one, measured from the edge of its area.
static func place_at(world: Node3D, dir: Vector3) -> String:
	if world.planet.arc(dir, world.night(Vector2.ZERO)) < 40.0:
		return "night"
	var best := "village"
	var near := INF
	for place: String in PLACES:
		for area: String in PLACES[place]["areas"]:
			if not world.AREAS.has(area):
				continue
			var off: float = world.planet.arc(dir, world.village(world.AREAS[area][0])) - float(world.AREAS[area][1])
			if off < near:
				near = off
				best = place
	return best


## Who of `place` would come for this treat and is not there yet: an id, or "".
static func who_comes_for(place: String, treat: String, there: Array) -> String:
	var best := ""
	var rank := INF
	for id: String in of(place):
		var at := wants(id).find(treat)
		if at >= 0 and not id in there and at < rank:
			rank = at
			best = id
	return best
