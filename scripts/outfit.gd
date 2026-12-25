extends RefCounted
## Dresses the hero: puts everything a girl or a boy is wearing on the body made by girl.gd.
##
## HOW TO ADD A GARMENT (nothing in this file has to change for it): give it an entry in clothes.gd with
##
##   wear     the part of the body: dress (one piece), shirt, legs, jacket, head, glasses, neck, necklace,
##            hands, socks, feet, back, pack
##   style    which shape: one of the names in STYLES below for that part (or in _headwear(), _necklace() and so on)
##   for      "girl" or "boy", if it is not for both
##   color, trim, third     names of colour pairs (pal.gd: CLOTH and pair_named()): the cloth, its edges, small things
##   pattern  what is drawn on the cloth, one of PATTERNS:
##              "stripes" across, "pinstripes" up and down, "checks", "zigzag", "band" (one broad one),
##              "motifs" (small pictures all over), "picture" (one on the chest, or on the front of a hat),
##              "knit", "straw", "norse" (a knitted border with stars and hearts), "scales" (or mail), "spots", "diamonds"
##   motif    for "motifs" and "picture": one of MOTIFS ("star", "heart", "cat", "rocket" ...)
##   size     metres: a stripe and its gap, the distance of the small pictures, or how big the one picture is
##   print, print2          names of the colours it is drawn in (print2: spots and eyes in the motifs)
##   dye      other colours for the paints of the model that are always the same: {"apron": "YELLOW"}
##   under, over            other clothes for the shirt under it or the trousers below it, as an entry of their own
##            ({"style": "long", "color": "MINT", "pattern": "stripes", "print": "WHITE"}), if the shape has one
##   photo    [turn, tip] for its picture in the shop: 0 is from the front, tip below 0 from above, e.g. [20, -8];
##            shoes [42, -18], what is seen from behind [200, -8]
##
##   "shirt_fish": {"name": "Kalapaita", "bought": "Ostit kalapaidan!", "price": 12, "stack": false, "wear": "shirt",
##       "style": "tee", "color": "SKY", "trim": "WHITE", "pattern": "motifs", "motif": "fish", "print": "WHITE", "photo": [20, -8]},
##
## A garment like that is on its rack in the shop, on the coat rack and in all pictures of the hero at once. A good one has
## one colour that carries it, one for its edges and a small third one; not two loud patterns in one outfit. Its "bought"
## sentence is read aloud: write it into voices/new/sankari.txt too. Its picture on the shelf is made by ui/make_ui.py
## (until then it is empty); how it will look: python ui/make_ui.py GODOT --only=shirt_fish --sheet=some.png
##
## HOW TO LOOK AT IT (scripts/tests/sankari.gd has more; pictures of the living child, in seconds):
##   --make=res://scripts/tests/sankari.gd:many --with=girl,shirt_fish+legs_jeans,shirt_fish+legs_skirt --row --turn=165 --near
##   :kid --with=boy,wear:shirt_fish     :one --with=shirt,tee (one shape from four sides)     :worn --with=shirt,boy (all of them)
##   and doing --with=boy,wear:shirt_fish: walking, running, sitting, swimming, on a slide, on a bike, hanging.
## The self-test --test=sankari makes every garment there is and finds wrong names.
##
## HOW TO ADD A SHAPE: sculpt it in models/hero_wear.py (its beginning tells how) on the hero's own frame, so that it bends
## as the body does and fits girls and boys alike, and give it a row in STYLES:
##
##   model    models/<model>.res
##   paints   what each of its paints is: "color", "trim", "third" (from the garment), "inside" (the dark inside of
##            a sleeve), or the name of a colour pair in capitals, which is then always the same
##   arms, legs, feet   how far down the arms and the legs, or up from the soles, it hides the skin and
##            what is worn under it (metres); a sleeve or a leg that ends in the air counts from a little higher.
##            Without them the skin stays whole, and may come through a tight sleeve
##   trunk    a jacket: everything under it is hidden above this height (its own hem, and a little)
##   skirt    {"long": from the waist to the hem, "rest": how far out it hangs by itself (radians), "light": how it flies,
##            "falls": only for one longer than 0.30: how far from the waist it falls down again when it is lifted (0.29:
##            just beyond her toes when she sits)}. :skirts --with=sit shows all skirts; the self-test tells if a leg comes through
##   hem      for patterns on a skirt: how wide it is at a height of 0.27 m
##   tucked   trousers and skirts: a shirt goes inside them; without it the shirt hangs outside
##   thick    a shirt so thick that braces go under it (they end at the height `under_thick` of the braces)
##   bare     open shoes: worn without socks if nobody has asked for some
##   under, over   another garment that belongs under it (the shirt of a pair of dungarees) or below it; an entry may give its own
##   pattern, motif, size, print      what the shape has if the garment says nothing (the paw of the cap)
##   print_at      Vector2(across, up): the middle of the one picture, if it is not on the chest (0, 0.525)
##   fixed, hang   small models of their own on the body: [model, part, place, turn] and [..., side, how loosely,
##            {its paint: word}]. A side of -1 is the mirror image; what is 0.05 behind the back is left out under a bag
##   hat      a one-piece that has a hood: what is on the head if nobody has asked for anything there (as `under`)
##   tail     true: a costume with a tail of its own, so the child's is not seen
##   wide     how much further out the arms hang because of it (radians), for round costumes
##   cape     true: what hangs from it leans out behind, over the skirt she has on
##   bulge    a round costume: how far out a cape hangs behind it (radians)
##   girl, boy     what is different in this row for her or for him (ninja: a dress for her, a jacket and trousers for him)
##
## A hat or glasses (models made with Hat: they do not bend) also have
##
##   on       "head": the joint they sit on
##   tilt     how far back the hat is pushed (degrees). The eyes must be open under it from the height of the camera: 12-16
##   cover    [height, slope]: above this plane the hair is pressed onto a ball, so that every hair style fits under every
##            hat. The height is that of the lowest edge and 0.03 more; the slope is tan(tilt)
##   band     [from, to]: a tight band. The hair is pressed only between these heights
##   round    true: bows, wreaths and crowns, which grow with big hair instead of pressing it
##   ears     false: a helmet hides the ears
##
## What is worn over what is settled here (LAYERS): a shirt or a dress grows thin under a jacket, trouser legs go into high
## boots, socks end where the shoe begins. A dress takes off shirt and trousers and the other way round (game.gd, CLASH).
##
## Sizes are in metres and places are measured on the body in girl.gd: the feet are at height 0, the waist is
## at 0.46, the shoulders at 0.575 and the middle of the head 0.8 up. Loose ends are handed to sway() in
## girl.gd, so that they flutter when she runs.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Clay := preload("res://scripts/clay.gd")
const Look := preload("res://scripts/look.gd")
const HeroBody := preload("res://scripts/hero_body.gd")
const Monkey := preload("res://scripts/monkey.gd")
const Items := preload("res://scripts/items.gd")
const Critter := preload("res://scripts/critter.gd")
const Shapes := preload("res://scripts/outfit/shapes.gd")

## The numbers of hero_worn.gdshader and hero_motifs.gdshaderinc (a new motif is a few lines there and a number here).
const PATTERNS := {"stripes": 1, "pinstripes": 2, "motifs": 3, "checks": 4, "picture": 5, "band": 6, "zigzag": 7, "knit": 8, "straw": 9,
	"norse": 10, "scales": 11, "spots": 12, "diamonds": 13}  # (area vaatteet: from 10 on)
const MOTIFS := {"dot": 1, "heart": 2, "star": 3, "flower": 4, "paw": 5, "fish": 6, "moon": 7, "cat": 8, "rocket": 9, "strawberry": 10,
	"cloud": 11, "leaf": 12, "bolt": 13, "snow": 14, "mushroom": 15, "sun": 16, "carrot": 17, "ball": 18,
	"cherry": 19, "anchor": 20, "bee": 21, "dino": 22, "butterfly": 23, "planet": 24, "pirate": 25, "seven": 26, "seed": 27, "crown": 28, "mouse": 29}  # (area vaatteet)
## How big each pattern is if the garment does not say.
const PATTERN_SIZE := {"stripes": 0.040, "pinstripes": 0.030, "motifs": 0.052, "checks": 0.040, "picture": 0.095, "band": 0.040, "zigzag": 0.050, "knit": 0.013, "straw": 0.015, "norse": 0.0095, "scales": 0.030, "spots": 0.075, "diamonds": 0.075}

## All shapes there are, part by part: those below, and the ones in outfit/shapes.gd.
static var STYLES := _all_styles()

## The shapes of what follows the body, part by part.
const FIRST_STYLES := {
	"dress": {
		"dress": {"model": "wear_dress", "paints": {"cloth": "color", "trim": "trim", "inside": "inside", "petticoat": "WHITE"},
			"skirt": {"long": 0.225, "rest": 0.60, "light": 1.0}, "hem": 0.205,
			"fixed": [["wear_bow", "body", Vector3(0.0, 0.478, 0.100), Vector3.ZERO]],
			"hang": [["wear_ribbon", "body", Vector3(0.010, 0.470, 0.106), Vector3(-25.0, 0.0, 0.0), -1, 0.7], ["wear_ribbon", "body", Vector3(0.010, 0.470, 0.106), Vector3(-25.0, 0.0, 0.0), 1, 0.7]]},
		"sundress": {"model": "wear_sundress", "paints": {"cloth": "color", "trim": "trim", "inside": "inside", "button": "third"},
			"skirt": {"long": 0.205, "rest": 0.60, "light": 1.1}, "hem": 0.206},
		"pinafore": {"model": "wear_pinafore", "paints": {"cloth": "color", "trim": "trim", "inside": "inside", "button": "third"}, "tucked": true,
			"under": {"style": "long", "color": "WHITE", "trim": "WHITE"}, "skirt": {"long": 0.200, "rest": 0.56, "light": 1.0}, "hem": 0.198},
		"dungarees": {"model": "wear_dungarees", "paints": {"cloth": "color", "trim": "trim", "inside": "inside", "button": "third"}, "tucked": true, "legs": 0.186,
			"under": {"style": "tee", "color": "WHITE", "trim": "WHITE"}},
		"dungaree_shorts": {"model": "wear_dungaree_shorts", "paints": {"cloth": "color", "trim": "trim", "inside": "inside", "button": "third"}, "tucked": true, "legs": 0.098,
			"under": {"style": "tee", "color": "WHITE", "trim": "WHITE"}},
		# (Light inside, like a petticoat: when she sits, one looks in under the lifted cloth.)
		"gown": {"model": "wear_gown", "paints": {"cloth": "color", "trim": "trim", "inside": "trim", "gem": "third"}, "arms": 0.040,
			"skirt": {"long": 0.400, "rest": 0.405, "light": 0.75, "falls": 0.29}, "hem": 0.180},
		"ninja": {"paints": {"cloth": "color", "trim": "trim", "inside": "inside", "third": "GREY"},
			"hang": [["wear_sash_end", "body", Vector3(-0.066, 0.456, -0.090), Vector3(0.0, 32.0, -5.0), 0, 0.5], ["wear_sash_end", "body", Vector3(-0.074, 0.454, -0.080), Vector3(0.0, 52.0, 13.0), 0, 0.6]],
			"girl": {"model": "wear_ninja_dress", "arms": 0.070, "skirt": {"long": 0.165, "rest": 0.40, "light": 1.0}, "hem": 0.180, "over": {"style": "leggings"}},
			"boy": {"model": "wear_ninja_top", "arms": 0.205, "over": {"style": "ninja_trousers"}}},
	},
	"shirt": {
		"tee": {"model": "wear_tee", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "arms": 0.066},
		"long": {"model": "wear_long", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "arms": 0.205},
		"polo": {"model": "wear_polo", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "arms": 0.066},
		"buttoned": {"model": "wear_buttoned", "paints": {"cloth": "color", "trim": "trim", "inside": "inside", "button": "third"}, "arms": 0.205},
		"hoodie": {"model": "wear_hoodie", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "arms": 0.200, "thick": true,
			"hang": [["wear_string", "body", Vector3(0.026, 0.586, -0.098), Vector3.ZERO, -1, 0.35], ["wear_string", "body", Vector3(0.026, 0.586, -0.098), Vector3.ZERO, 1, 0.35]]},
		"blouse": {"model": "wear_blouse", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "arms": 0.045},
		"sweater": {"model": "wear_sweater", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "arms": 0.200, "pattern": "knit", "thick": true},
		"tank": {"model": "wear_tank", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}},
		"tunic": {"model": "wear_tunic", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "arms": 0.070,
			"skirt": {"long": 0.185, "rest": 0.32, "light": 0.9}, "hem": 0.172},
	},
	"legs": {
		"shorts": {"model": "wear_shorts", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "legs": 0.104},
		"braces": {"model": "wear_braces", "paints": {"cloth": "color", "trim": "trim", "inside": "inside", "button": "third"}, "legs": 0.104, "tucked": true, "under_thick": 0.478},
		"trousers": {"model": "wear_trousers", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "legs": 0.232},
		"rolled": {"model": "wear_rolled", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "legs": 0.186},
		"leggings": {"model": "wear_leggings", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "legs": 0.240},
		"ninja_trousers": {"model": "wear_ninja_trousers", "paints": {"cloth": "color", "trim": "trim", "inside": "inside", "third": "GREY"}, "legs": 0.228},
		"skirt": {"model": "wear_skirt", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "tucked": true,
			"skirt": {"long": 0.190, "rest": 0.56, "light": 1.0}, "hem": 0.194},
		"tutu": {"model": "wear_tutu", "paints": {"cloth": "color", "second": "trim", "trim": "color", "inside": "inside"}, "tucked": true,
			"skirt": {"long": 0.150, "rest": 1.05, "light": 0.7}},
	},
	"jacket": {
		"rain": {"model": "wear_raincoat", "paints": {"cloth": "color", "trim": "trim", "inside": "inside", "snap": "trim"}, "arms": 0.200, "trunk": 0.36,
			"skirt": {"long": 0.200, "rest": 0.65, "light": 0.6}, "hem": 0.212},
		"fur": {"model": "wear_fur_coat", "paints": {"cloth": "color", "trim": "trim", "inside": "inside", "button": "third"}, "arms": 0.200, "trunk": 0.36,
			"skirt": {"long": 0.200, "rest": 0.65, "light": 0.5}, "hem": 0.212},
		"collar": {"model": "wear_jean_jacket", "paints": {"cloth": "color", "trim": "trim", "inside": "inside", "metal": "YELLOW"}, "arms": 0.200, "trunk": 0.392},
		"fisher": {"model": "wear_fisher_vest", "paints": {"cloth": "color", "trim": "trim", "inside": "inside", "metal": "YELLOW", "red": "RED", "white": "WHITE", "feather": "YELLOW"}, "trunk": 0.392},
		"puffer": {"model": "wear_puffer", "paints": {"cloth": "color", "trim": "trim", "inside": "inside", "third": "third"}, "arms": 0.196, "trunk": 0.392},
		"buttons": {"model": "wear_cardigan", "paints": {"cloth": "color", "trim": "color", "inside": "inside", "button": "trim"}, "arms": 0.200, "trunk": 0.392, "pattern": "knit"},
		"hood": {"model": "wear_hood_jacket", "paints": {"cloth": "color", "trim": "trim", "inside": "inside", "third": "third"}, "arms": 0.200, "trunk": 0.392,
			"hang": [["wear_string", "body", Vector3(0.026, 0.590, -0.112), Vector3.ZERO, -1, 0.35], ["wear_string", "body", Vector3(0.026, 0.590, -0.112), Vector3.ZERO, 1, 0.35]]},
		"stripe": {"model": "wear_wind_jacket", "paints": {"cloth": "color", "trim": "trim", "inside": "inside", "third": "third"}, "arms": 0.200, "trunk": 0.392},
	},
	"socks": {
		"socks": {"model": "wear_socks", "paints": {"cloth": "color", "trim": "trim"}, "feet": 0.115},
		"knee": {"model": "wear_knee_socks", "paints": {"cloth": "color", "trim": "trim"}, "feet": 0.160},
		"tights": {"model": "wear_tights", "paints": {"cloth": "color", "trim": "trim"}, "legs": 0.300},
	},
	"feet": {
		"strap": {"model": "wear_strap_shoes", "paints": {"cloth": "color", "sole": "trim", "button": "YELLOW"}, "feet": 0.035},
		"sneakers": {"model": "wear_sneakers", "paints": {"cloth": "color", "trim": "trim", "sole": "WHITE"}, "feet": 0.058},
		"sandals": {"model": "wear_sandals", "paints": {"cloth": "color", "trim": "trim", "sole": "SAND", "button": "YELLOW"}, "bare": true},
		"ballet": {"model": "wear_ballet", "paints": {"cloth": "color", "trim": "trim"}, "feet": 0.018, "bare": true},
		"boots": {"model": "wear_boots", "paints": {"cloth": "color", "trim": "trim", "sole": "third", "inside": "inside"}, "feet": 0.150},
		"winter_boots": {"model": "wear_winter_boots", "paints": {"cloth": "color", "trim": "trim", "sole": "third", "inside": "inside"}, "feet": 0.140},
	},
	"head": {
		"beanie": {"on": "head", "model": "wear_beanie", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "pattern": "knit", "tilt": 13.0, "cover": [0.045, 0.23],
			"hang": [["wear_bobble", "head", Vector3(0.0, 0.228, 0.035), Vector3.ZERO, 0, 0.3]]},
		"cap": {"on": "head", "model": "wear_cap", "paints": {"cloth": "color", "trim": "third", "inside": "inside"}, "tilt": 16.0, "cover": [0.050, 0.28],
			"pattern": "picture", "motif": "paw", "size": 0.082, "print": "trim"},
		"straw": {"on": "head", "model": "wear_straw_hat", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "pattern": "straw", "cover": [0.112, 0.10],
			"hang": [["wear_hat_ribbon", "head", Vector3(0.010, 0.156, 0.232), Vector3(-30.0, 0.0, 0.0), -1, 0.6], ["wear_hat_ribbon", "head", Vector3(0.010, 0.156, 0.232), Vector3(-30.0, 0.0, 0.0), 1, 0.6]]},
		"bucket": {"on": "head", "model": "wear_bucket_hat", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "tilt": 12.0, "cover": [0.075, 0.21]},
		# (The hat and the waistcoat of the fishing ranks: gear.gd takes them into use.)
		"fisher": {"on": "head", "model": "wear_fisher_hat", "paints": {"cloth": "color", "trim": "trim", "inside": "inside", "red": "RED", "white": "WHITE", "feather": "YELLOW"}, "tilt": 9.0, "cover": [0.085, 0.21]},
		"beret": {"on": "head", "model": "wear_beret", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "tilt": 5.0, "cover": [0.082, 0.09]},
		"flaps": {"on": "head", "model": "wear_ear_flap_hat", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "tilt": 12.0, "cover": [0.045, 0.21]},
		"santa": {"on": "head", "model": "wear_santa_hat", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "tilt": 14.0, "cover": [0.045, 0.25],
			"hang": [["wear_santa_tip", "head", Vector3(0.010, 0.335, 0.082), Vector3.ZERO, 1, 0.5]]},
		"band": {"on": "head", "model": "wear_ninja_band", "paints": {"cloth": "color", "trim": "WOOD", "plate": "trim"}, "band": [0.034, 0.092],
			"hang": [["wear_band_end", "head", Vector3(0.012, 0.046, 0.270), Vector3.ZERO, -1, 1.0], ["wear_band_end", "head", Vector3(0.012, 0.046, 0.270), Vector3.ZERO, 1, 1.0]]},
		"headband": {"on": "head", "model": "wear_headband", "paints": {"cloth": "color", "trim": "trim"}, "band": [0.034, 0.092]},
		"bow": {"on": "head", "model": "wear_hair_bow", "paints": {"cloth": "color", "trim": "trim"}, "round": true,
			"hang": [["wear_hat_ribbon", "head", Vector3(0.012, 0.030, 0.278), Vector3.ZERO, -1, 0.6, {"trim": "color"}], ["wear_hat_ribbon", "head", Vector3(0.012, 0.030, 0.278), Vector3.ZERO, 1, 0.6, {"trim": "color"}]]},
		"flowers": {"on": "head", "model": "wear_flower_wreath", "paints": {"cloth": "color", "trim": "trim", "second": "YELLOW", "third": "WHITE"}, "round": true},
		"crown": {"on": "head", "model": "wear_crown", "paints": {"cloth": "color", "trim": "trim", "gem": "third"}, "round": true},
		"builder": {"on": "head", "model": "wear_builder_helmet", "paints": {"cloth": "color", "trim": "trim", "inside": "inside", "lamp": "WHITE"}, "tilt": 6.0, "cover": [0.078, 0.10]},
		"helmet": {"on": "head", "model": "wear_crash_helmet", "paints": {"cloth": "color", "trim": "trim", "inside": "DARK"}, "cover": [-0.30, 0.0], "ears": false},
	},
	"glasses": {
		"round": {"on": "head", "model": "wear_round_glasses", "paints": {"cloth": "color"}},
		"sun": {"on": "head", "model": "wear_sunglasses", "paints": {"cloth": "color"}},
		"star": {"on": "head", "model": "wear_star_glasses", "paints": {"cloth": "color", "lens": "trim"}},
	},
	"neck": {
		"scarf": {"model": "wear_scarf", "paints": {"cloth": "color", "trim": "trim"}, "pattern": "knit",
			"hang": [["wear_scarf_end", "body", Vector3(0.066, 0.604, -0.112), Vector3(9.0, 0.0, 4.0), -1, 0.4], ["wear_scarf_long", "body", Vector3(0.080, 0.616, 0.098), Vector3(-10.0, 0.0, 0.0), 1, 1.25]]},
	},
	# What hangs from a chain. (Beads, candies, the crystal of Mars and the string of lights are made in _necklace().)
	"necklace": {
		"heart": {"model": "wear_charm_heart", "paints": {"cloth": "color"}},
		"star": {"model": "wear_charm_star", "paints": {"cloth": "color", "trim": "trim"}},
		"moon": {"model": "wear_charm_moon", "paints": {"cloth": "color", "trim": "trim"}},
		"flower": {"model": "wear_charm_flower", "paints": {"cloth": "color", "trim": "trim", "middle": "YELLOW"}},
		"paw": {"model": "wear_charm_paw", "paints": {"cloth": "color", "trim": "trim"}},
	},
	"pack": {
		"backpack": {"model": "wear_backpack", "paints": {"cloth": "color", "trim": "trim", "buckle": "YELLOW"}},
	},
	"hands": {
		"mittens": {"model": "wear_mittens", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}, "pattern": "knit"},
		"gloves": {"model": "wear_gloves", "paints": {"cloth": "color", "trim": "trim", "inside": "inside"}},
	},
}
## What is on the feet and on the shins when nothing else has been said.
const BARE := {"feet": {"style": "strap", "color": "DARK", "trim": "CREAM"}, "socks": {"style": "socks", "color": "WHITE", "trim": "RED"}}
## The parts that follow the body, from the skin outward.
const LAYERS := ["socks", "legs", "shirt", "dress", "feet", "hands", "jacket", "neck", "pack"]


static func _all_styles() -> Dictionary:
	var all := FIRST_STYLES.duplicate(true)
	for part: String in Shapes.STYLES:
		if all.has(part):
			(all[part] as Dictionary).merge(Shapes.STYLES[part])
		else:
			all[part] = Shapes.STYLES[part]
	return all


## Takes off everything put on last time, then puts on exactly what `wearing` says (part of the body -> item id),
## and where there is nothing the clothes of the look underneath. `girl` is the node made by girl.gd.
static func dress(girl: Node3D, wearing: Dictionary) -> void:
	for piece in girl.outfit_pieces:
		if is_instance_valid(piece):
			piece.get_parent().remove_child(piece)
			piece.queue_free()
	girl.outfit_pieces.clear()
	girl.outfit_sways.clear()
	var parts: Dictionary = girl.parts
	parts["wings"] = []
	parts["dress"] = []
	var on := what_shows(girl.look, wearing)
	var boy: bool = girl.look["kind"] == "boy"

	# ---- What follows the body. First how much of what is under it each hides.
	var styles := {}
	for part: String in LAYERS:
		if on.has(part):
			var style := style_of(part, on[part], boy)
			if not style.is_empty():
				styles[part] = style
	var one_piece: Dictionary = styles.get("dress", {})
	for with: Array in [["under", "shirt"], ["over", "legs"]]:
		if one_piece.has(with[0]):
			on[with[1]] = _belongs(on["dress"], one_piece, with[0])
			styles[with[1]] = style_of(with[1], on[with[1]], boy)
	if one_piece.has("hat") and not on.has("head"):
		on["head"] = _belongs(on["dress"], one_piece, "hat")
	girl.show_tail(not one_piece.get("tail", false))
	var coat: Dictionary = styles.get("jacket", {})
	var bottom: Dictionary = one_piece if not one_piece.is_empty() else styles.get("legs", {})
	var shoe: Dictionary = styles.get("feet", {})
	# What hangs round the waist: a skirt, or a tunic over trousers, or a coat over them all.
	var hangs: Dictionary = bottom
	if not bottom.has("skirt") and not bottom.get("tucked", false):
		hangs = styles.get("shirt", {})
	girl.skirt = hangs.get("skirt", {})
	if coat.has("skirt") and not girl.skirt.is_empty() and float(coat["skirt"]["long"]) > float(girl.skirt["long"]):
		# (area vaatteet) A coat longer than the skirt under it: her legs must stay out of its hem as well.
		girl.skirt = girl.skirt.duplicate()
		girl.skirt["long"] = coat["skirt"]["long"]
	if coat.has("skirt") and girl.skirt.is_empty():
		# Over trousers a coat hangs straighter than over a skirt.
		girl.skirt = coat["skirt"].duplicate()
		girl.skirt["close"] = coat.get("close", -0.2)
	# (area vaatteet) A cape hangs outside whatever skirt there is.
	var broad := maxf(float(hangs.get("hem", 0.0)), float(coat.get("hem", 0.0)))
	var tutu: bool = girl.skirt.get("rest", 0.0) > 1.0
	parts["behind"] = -0.78 if tutu else -clampf((broad * 0.94 - 0.112) / 0.37, 0.0, 0.5)
	parts["behind"] = minf(parts["behind"], -maxf(one_piece.get("bulge", 0.0), 0.0 if coat.is_empty() else 0.17))
	for part: String in LAYERS:
		if not styles.has(part):
			continue
		var over := Vector4(0.0, 0.0, 0.0, 9.0)
		var more := {}
		if part in ["shirt", "dress"] and not coat.is_empty():
			over = Vector4(coat.get("arms", 0.0), 0.0, 0.0, coat.get("trunk", 0.42))
			more["tuck"] = 0.021
		elif part == "shirt" and one_piece.has("trunk"):
			over = Vector4(0.0, 0.0, 0.0, one_piece["trunk"])
		if part in ["legs", "dress"] and styles[part].has("legs") and shoe.get("feet", 0.0) > 0.08:
			# Trouser legs go into the boots, and are thin already where these begin.
			over.z = shoe["feet"] + 0.026
			more["tuck"] = 0.024
		elif part == "socks":
			over = Vector4(0.0, maxf(bottom.get("legs", 0.0), styles.get("legs", {}).get("legs", 0.0)), shoe.get("feet", 0.0), 9.0)
		if part == "shirt" and bottom.get("tucked", false):
			more["stuffed"] = 0.462
		elif part == "legs" and styles[part].has("under_thick") and (styles.get("shirt", {}).get("thick", false) or not coat.is_empty()):
			# Braces go under a thick jumper, or a jacket.
			over.w = styles[part]["under_thick"]
			more["tuck"] = 0.020
		if over != Vector4(0.0, 0.0, 0.0, 9.0):
			more["covered"] = over
		var shape: MeshInstance3D = girl.wear_on_body(styles[part]["model"], cloth(styles[part], on[part], more))
		if part in ["legs", "shirt", "dress", "jacket"]:
			(parts["dress"] as Array).append(shape)
		if coat.is_empty() or part in ["jacket", "neck", "pack"]:
			_add_small(girl, styles[part], on[part], wearing)
	(parts["dress"] as Array).reverse()
	var arms := 0.0
	var legs := 0.0
	var feet := 0.0
	for part: String in styles:
		arms = maxf(arms, styles[part].get("arms", 0.0))
		legs = maxf(legs, styles[part].get("legs", 0.0))
		feet = maxf(feet, styles[part].get("feet", 0.0))
	girl.cover_skin(arms, legs, feet)
	parts["wide"] = 0.2 if not coat.is_empty() else 0.0  # (her arms hang further out, see girl.gd)
	for part: String in styles:
		parts["wide"] = maxf(parts["wide"], styles[part].get("wide", 0.0))

	# ---- What hangs on her head, round her neck and on her back.
	girl.cover_hair(9.0)
	for part: String in on:
		if part in LAYERS and styles.has(part):
			continue
		var garment: Dictionary = on[part]
		var shape := style_of(part, garment, boy)
		if shape.has("on"):
			_put_on_head(girl, shape, garment, wearing)
			continue
		var main := Mat.pair(Pal.pair_named(garment.get("color", "RED")))
		var trim := Mat.pair(Pal.pair_named(garment.get("trim", "CREAM")))
		var style: String = garment.get("style", "")
		match part:
			"head":
				_headwear(girl, style, main, trim)
			"necklace":
				var lace := Build.pivot(parts["body"])
				_keep(girl, lace)
				var models: Array[String] = ["hero_body"]
				for worn: Dictionary in styles.values():
					models.append(worn["model"])
				var charm := _necklace(lace, garment, main, trim, _round_her_neck(models), _lean(models), not girl.skirt.is_empty(), on.has("jacket"))
				if charm != null:
					girl.sway(charm, 0.0, 0.3)
			"back":
				_baby_monkey(girl, on.has("pack"))
			"pack" when style == "wings":
				_wings(girl, main, trim)
			"pack":
				_jetpack(girl, main, trim, not coat.is_empty())


## The middle of the ball that hair is pressed onto under a hat, from the middle of the head (its radius is 0.21).
const UNDER_HAT := Vector3(0.0, 0.025, 0.035)


## A hat, glasses: they sit on a joint (`on`) and do not bend.
static func _put_on_head(girl: Node3D, style: Dictionary, garment: Dictionary, wearing: Dictionary) -> void:
	var seat := Build.pivot(girl.parts[style["on"]])
	_keep(girl, seat)
	var shape := MeshInstance3D.new()
	shape.mesh = Clay.mesh(style["model"])
	shape.material_override = cloth(style, garment, {"plump": 0.0035} if girl is Form and garment.get("wear", "") == "glasses" else {})
	seat.add_child(shape)
	# (It is tilted about the middle of the hair under it, so the hair never comes through.)
	seat.rotation_degrees.x = style.get("tilt", 0.0)
	seat.position = UNDER_HAT - seat.basis * UNDER_HAT
	var more: float = Look.HAIR[girl.look["hair"]].get("wide", 0.0)
	if style.has("cover"):
		girl.cover_hair(style["cover"][0], style["cover"][1], style.get("ears", true))
	elif style.has("band"):
		# A tight band: the hair is pressed only where it runs, and big hair comes halfway to meet it.
		girl.squeeze_hair(style["band"][0], style["band"][1], more * 0.5)
		seat.scale = Vector3.ONE * (1.0 + more * 0.5 / 0.21)
	elif style.get("round", false):
		# Bows and wreaths go round all the hair there is.
		seat.scale = Vector3.ONE * (1.0 + more / 0.22)
	for small: Array in style.get("hang", []):
		_small(girl, seat, small, style, garment)


## Which garment is on each part of the body: those she has put on, and the clothes of her look where there is nothing.
static func what_shows(look: Dictionary, wearing: Dictionary) -> Dictionary:
	var on := {}
	for part: String in wearing:
		if Items.ITEMS.has(wearing[part]):
			on[part] = Items.ITEMS[wearing[part]]
	var own: Dictionary = Look.OWN[look["own"]]
	var base: Dictionary = own["wear"]
	if not on.has("dress"):
		if base.has("dress") and not on.has("shirt") and not on.has("legs"):
			on["dress"] = base["dress"]
		else:
			var halves: Dictionary = own.get("halves", base)
			for part: String in ["shirt", "legs"]:
				if not on.has(part) and halves.has(part):
					on[part] = halves[part]
	for table: Dictionary in [base, BARE]:
		for part: String in ["feet", "socks"] + table.keys():
			if part in ["dress", "shirt", "legs"] or on.has(part) or not table.has(part):
				continue
			if part == "socks" and STYLES["feet"].get(on.get("feet", {}).get("style", ""), {}).get("bare", false) and (table == BARE or not base.has("feet") or on["feet"] != base["feet"]):
				continue  # (bare feet in the sandals)
			on[part] = table[part]
	return on


## What belongs under or over a one-piece garment, in the colours of that garment where nothing else is said.
static func _belongs(garment: Dictionary, style: Dictionary, what: String) -> Dictionary:
	var other: Dictionary = garment.get(what, style[what]).duplicate()
	for color: String in ["color", "trim", "third"]:
		if garment.has(color) and not other.has(color):
			other[color] = garment[color]
	return other


## The row of STYLES for a garment, as it is for a girl or for a boy. Empty if there is no such shape.
static func style_of(part: String, garment: Dictionary, boy: bool) -> Dictionary:
	var style: Dictionary = STYLES.get(part, {}).get(garment.get("style", ""), {})
	var his: Dictionary = style.get("boy" if boy else "girl", {})
	if not his.is_empty():
		style = style.duplicate()
		style.merge(his, true)
	return style if ResourceLoader.exists("res://models/%s.res" % style.get("model", "-")) else {}


## The colours of a garment's paints, by the names its model has for them.
static func _colors(style: Dictionary, garment: Dictionary) -> Dictionary:
	var colors := {}
	var main := Pal.pair_named(garment.get("color", "RED"))
	for paint: String in style.get("paints", {}):
		var what: String = style["paints"][paint]
		match what:
			"color":
				colors[paint] = main
			"trim":
				colors[paint] = Pal.pair_named(garment.get("trim", "CREAM"))
			"third":
				colors[paint] = Pal.pair_named(garment.get("third", garment.get("trim", "CREAM")))
			"inside":
				colors[paint] = [(main[1] as Color).darkened(0.25), (main[1] as Color).darkened(0.42)]
			_:
				colors[paint] = Pal.pair_named(what)
	var dye: Dictionary = garment.get("dye", {})
	for paint: String in dye:
		if colors.has(paint):
			colors[paint] = Pal.pair_named(dye[paint])
	return colors


## The material of a garment that follows the body, with its pattern.
static func cloth(style: Dictionary, garment: Dictionary, more := {}) -> ShaderMaterial:
	var wish := more.duplicate()
	var pattern: String = garment.get("pattern", style.get("pattern", ""))
	if PATTERNS.has(pattern):
		wish["pattern"] = PATTERNS[pattern]
		wish["pattern_size"] = float(garment.get("size", style.get("size", PATTERN_SIZE[pattern])))
		wish["motif"] = MOTIFS.get(garment.get("motif", style.get("motif", "star")), 3)
		var first := Pal.pair_named(garment.get("print", garment.get("trim", "CREAM")))
		var second := Pal.pair_named(garment.get("print2", garment.get("color", "CREAM")))
		wish["print_lit"] = first[0]
		wish["print_shade"] = first[1]
		wish["more_lit"] = second[0]
		wish["more_shade"] = second[1]
	if style.has("hem"):
		wish["hem_wide"] = float(style["hem"])
	if style.get("skirt", {}).has("falls"):
		wish["falls"] = float(style["skirt"]["falls"])
	if style.has("print_at"):
		wish["print_at"] = style["print_at"]
	elif style.get("on", "") == "head":
		wish["print_at"] = Vector2(0.0, 0.118)
	return HeroBody.worn(style["model"], _colors(style, garment), wish)


## The small models of their own that belong to a garment: a bow on the back, the strings of a hood.
static func _add_small(girl: Node3D, style: Dictionary, garment: Dictionary, wearing: Dictionary) -> void:
	for small: Array in style.get("fixed", []) + style.get("hang", []):
		var behind: bool = small[2].z > 0.05 and small[2].y > 0.42 and small[1] == "body" and not garment.get("wear", "") in ["neck", "pack"]
		if behind and (wearing.has("back") or wearing.has("pack")):
			continue
		if style.get("cape", false):
			small = small.duplicate()
			small[3] = Vector3(rad_to_deg(girl.parts["behind"]), 0.0, 0.0)
		_keep(girl, _small(girl, girl.parts[small[1]], small, style, garment))


static func _small(girl: Node3D, parent: Node3D, small: Array, style: Dictionary, garment: Dictionary) -> Node3D:
	var side: float = small[4] if small.size() > 4 else 0.0
	var mirror := Vector3(-1.0 if side < 0.0 else 1.0, 1.0, 1.0)
	var root := Build.pivot(parent, small[2] * mirror, small[3] * Vector3(1.0, mirror.x, mirror.x))
	var shape := MeshInstance3D.new()
	shape.mesh = Clay.mesh(small[0])
	var colors := _colors(style, garment)
	if small.size() > 6:
		# This one has colours of its own: the name of its paint -> the word for it.
		colors.merge(_colors({"paints": small[6]}, garment), true)
	shape.material_override = HeroBody.paint(HeroBody.HAIR, small[0], colors, {"gleam": 0.0})
	shape.scale.x = mirror.x
	root.add_child(shape)
	if small.size() > 5:
		girl.sway(root, side, small[5])
	return root


## One piece of clothing by itself, as it hangs on the coat rack (rack.gd) or stands in the shop: the very
## same shapes she wears, but it does not bend. What is worn on the body hangs down from this node's
## position; a hat, shoes or socks stand on it. It faces -Z.
static func piece(id: String) -> Node3D:
	return piece_of(Items.ITEMS[id])


## The same for a garment that is not in clothes.gd, such as the own clothes in look.gd. `part` is what
## it is worn on, if its entry does not say.
static func piece_of(garment: Dictionary, part := "", boy := false) -> Node3D:
	if part == "":
		part = garment["wear"]
	boy = boy or garment.get("for", "") == "boy"
	var main := Mat.pair(Pal.pair_named(garment.get("color", "RED")))
	var trim := Mat.pair(Pal.pair_named(garment.get("trim", "CREAM")))
	var style: String = garment.get("style", "")
	# A stand-in for the girl, with only the parts this garment needs.
	var form := Form.new()
	match part:
		"dress", "shirt", "legs", "jacket", "socks", "feet", "hands", "neck", "pack" when not style_of(part, garment, boy).is_empty():
			# How high up on the body its top is, and what stands on the ground instead.
			var top: float = {"legs": 0.462, "feet": 0.0, "socks": 0.0, "hands": 0.42, "pack": 0.37}.get(part, 0.645)
			var body := Build.pivot(form, Vector3(0.0, -top, 0.0))
			var shape := style_of(part, garment, boy)
			if not shape.is_empty():
				if shape.has("under"):
					var under := _belongs(garment, shape, "under")
					var below := style_of("shirt", under, boy)
					body.add_child(HeroBody.lying(below["model"], cloth(below, under, {"stuffed": 0.462 if shape.get("tucked", false) else 0.0})))
				if shape.has("over"):
					var over := _belongs(garment, shape, "over")
					var low := style_of("legs", over, boy)
					body.add_child(HeroBody.lying(low["model"], cloth(low, over)))
				# (A pair of mittens lies side by side.)
				body.add_child(HeroBody.lying(shape["model"], cloth(shape, garment), -18.0 if part == "hands" else 24.0))
				for small: Array in shape.get("fixed", []) + shape.get("hang", []):
					_small(form, body, small, shape, garment)
				if shape.has("hat"):
					# Its hood hangs with it.
					var hood := _belongs(garment, shape, "hat")
					form.parts = {"head": Build.pivot(body, Vector3(0.0, 0.800, 0.0))}
					_put_on_head(form, style_of("head", hood, boy), hood, {})
		"head", "glasses" when not style_of(part, garment, boy).is_empty():
			var shape := style_of(part, garment, boy)
			form.parts = {"head": Build.pivot(form)}
			_put_on_head(form, shape, garment, {})
			# Its lowest edge rests on the shelf. (Ribbons hang down over the edge.)
			var low := _lowest(form.parts["head"].get_child(0))
			form.parts["head"].position.y = -low
			if part == "glasses":
				form.parts["head"].position.z = 0.15
		"necklace":
			# Hanging on a hook: a long narrow loop.
			var loop: Array[Vector3] = []
			for i in 21:
				var a := i / 20.0 * TAU
				loop.append(Vector3(sin(a) * 0.06 * sin(a * 0.5), -0.075 + cos(a) * 0.075, 0.0))
			_necklace(form, garment, main, trim, loop)
		"head":
			# (Those that are still made here: they shine.)
			form.parts = {"head": Build.pivot(form, Vector3(0.0, -0.09, 0.0))}
			_headwear(form, style, main, trim)
		"back":
			form.parts = {"body": Build.pivot(form, Vector3(0.0, -0.3, -0.16))}
			_baby_monkey(form, false)
		"pack":
			form.parts = {"body": Build.pivot(form, Vector3(0.0, -0.3, -0.16))}
			if style == "wings":
				_wings(form, main, trim)
			else:
				_jetpack(form, main, trim, false)
	Build.no_shadows(form)
	return form


## How low the lowest point of a hat is as it stands: the hat itself is the first child of its seat.
static func _lowest(seat: Node3D) -> float:
	var shape: MeshInstance3D = seat.get_child(0)
	var turned := seat.transform * shape.transform
	var low := INF
	for point: Vector3 in shape.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		low = minf(low, (turned * point).y)
	return low


## Remembers a piece so it can be taken off again later.
static func _keep(girl: Node3D, piece: Node) -> void:
	girl.outfit_pieces.append(piece)


## How wide a jacket is at a given height, a little outside her dress.
static func _coat_radius(height: float) -> float:
	const WIDE := [[0.31, 0.228], [0.36, 0.204], [0.4, 0.178], [0.46, 0.146], [0.52, 0.133], [0.575, 0.129], [0.61, 0.108], [0.635, 0.076]]
	for k in WIDE.size() - 1:
		if height <= float(WIDE[k + 1][0]):
			return lerpf(WIDE[k][1], WIDE[k + 1][1], clampf(inverse_lerp(WIDE[k][0], WIDE[k + 1][0], height), 0.0, 1.0))
	return 0.076


static func _headwear(girl: Node3D, style: String, main: Material, trim: Material) -> void:
	var parts: Dictionary = girl.parts
	var hat := Build.pivot(parts["head"])
	_keep(girl, hat)
	match style:
		"antlers":
			# The deer's gift: a thin band with a pair of small glowing antlers,
			# just outside her own ears.
			Build.torus(hat, 0.19, 0.212, main, Vector3(0.0, 0.1, 0.03), Vector3(-14.0, 0.0, 0.0))
			for side: float in [-1.0, 1.0]:
				Build.sphere(hat, 0.034, Mat.pair(Pal.WHITE), Vector3(0.175 * side, 0.12, -0.01), Vector3.ONE, 7)
				Build.sphere(hat, 0.024, main, Vector3(0.155 * side, 0.145, -0.05), Vector3.ONE, 6)
			var horns := Build.pivot(hat, Vector3(0.0, 0.16, 0.03))
			Critter.antlers(horns, Mat.glow(Critter.ANTLER_LIGHT[0]), 0.42)
			Critter.halo(horns, Critter.ANTLER_LIGHT[0], Vector3(0.0, 0.2, 0.0), 1.0)
		"mouse_ears":
			# The round ears of the mouse of Piilo on a band, in front of her own.
			Build.torus(hat, 0.19, 0.212, main, Vector3(0.0, 0.1, 0.03), Vector3(-14.0, 0.0, 0.0))
			for side: float in [-1.0, 1.0]:
				var ear := Build.pivot(hat, Vector3(0.155 * side, 0.255, -0.01), Vector3(-10.0, 0.0, -30.0 * side))
				Build.sphere(ear, 0.105, main, Vector3.ZERO, Vector3(1.0, 1.0, 0.32), 16)
				Build.sphere(ear, 0.082, Mat.pair(Pal.WHITE), Vector3(0.0, 0.0, -0.016), Vector3(1.0, 1.0, 0.30), 14)
				Build.sphere(ear, 0.046, trim, Vector3(0.0, -0.006, -0.036), Vector3(1.0, 1.0, 0.24), 12)
		"feelers":
			# A thin band with two feelers like those of a martian kitty.
			Build.torus(hat, 0.19, 0.212, main, Vector3(0.0, 0.1, 0.03), Vector3(-14.0, 0.0, 0.0))
			Critter.feelers(hat, Vector3(0.0, 0.17, 0.0), 0.5, main, Color("ffe98a"))


## Where a necklace lies: along the front of all that is worn, from one side of her neck to the other, and hidden
## behind it. Every garment tells how far out it is ("chain" in its marks, see hero_rig.py).
static func _round_her_neck(models: Array[String]) -> Array[Vector3]:
	var half: Array[Vector3] = []
	for model in models:
		var told: Array = Clay.mesh(model).get_meta("marks").get("chain", [])
		for i in told.size() / 3:
			if half.size() <= i:
				half.append(Vector3(told[i * 3], told[i * 3 + 1], told[i * 3 + 2]))
			half[i].z = minf(half[i].z, told[i * 3 + 2])
	# It goes straight from one high place to the next.
	for again in 3:
		for i in range(1, half.size() - 1):
			half[i].z = minf(half[i].z, (half[i - 1].z + half[i + 1].z) * 0.5)
	half[0].z = minf(half[0].z, half[1].z)
	var way: Array[Vector3] = [Vector3(0.0, 0.624, 0.046), Vector3(-0.036, 0.623, 0.030), Vector3(-0.058, 0.619, 0.000)]
	for i in range(half.size() - 1, -1, -1):
		way.append(half[i] * Vector3(-1.0, 1.0, 1.0) + Vector3(0.0, 0.0, -0.005))
	for i in range(way.size() - 2, -1, -1):
		way.append(way[i] * Vector3(-1.0, 1.0, 1.0))
	return way


## How far out from upright (degrees) something must hang from the middle of the chest to lie on the belly.
static func _lean(models: Array[String]) -> float:
	var top := _round_her_neck(models)
	@warning_ignore("integer_division")
	var from := top[top.size() / 2]
	var most := 2.0
	for model in models:
		var told: Array = Clay.mesh(model).get_meta("marks").get("front", [])
		for i in told.size() / 2:
			most = maxf(most, rad_to_deg(atan2(from.z - float(told[i * 2 + 1]), from.y - float(told[i * 2]))))
	return minf(most, 26.0)


## A necklace along the points in `way`. What hangs on it hangs from the middle one, and is given back.
## `lean`: how far out what hangs on it must hang (degrees).
static func _necklace(parent: Node3D, garment: Dictionary, main: Material, trim: Material, way: Array[Vector3], lean := 0.0, over_skirt := false, over_jacket := false) -> Node3D:
	var style: String = garment.get("style", "")
	@warning_ignore("integer_division")
	var front := way[way.size() / 2]
	var worn := front.z < -0.05
	if style == "beads" or style == "candy":
		# Round beads side by side, the middle one the biggest.
		var sweets := [main, trim, Mat.pair(Pal.GRASS), Mat.pair(Pal.WHITE), Mat.pair(Pal.DENIM)]
		var big := 0.0215
		var reach := 0.0
		for i in 20:
			for side: float in ([1.0] if i == 0 else [-1.0, 1.0]):
				var at := _along(way, reach, side)
				Build.sphere(parent, big, sweets[(i + (2 if side < 0.0 else 0)) % sweets.size()] if style == "candy" else main, at + Vector3(0.0, 0.0, -big * 0.6 if worn else 0.0), Vector3.ONE, 8)
			var next := maxf(0.0115, big - 0.0021)
			reach += (big + next) * 0.95
			big = next
			if _along(way, reach + big * 0.5, 1.0).is_equal_approx(way[0]):
				break
		Build.bake(parent)
		return null
	if style == "lights":
		_light_string(parent, main, way, front, over_skirt, over_jacket)
		return null
	var gold := Mat.cel(Color("f0c75e"), Color("c4953a"))
	for i in way.size() - 1:
		Critter.stick(parent, way[i], way[i + 1], 0.0058, 0.0058, gold if style != "crystal" else main)
	# Bigger than a real one would be, so that it shows from where the camera is.
	var charm: Node3D
	match style:
		"crystal":
			# The glowing Mars stone.
			charm = Build.pivot(parent, front, Vector3(lean, 0.0, 0.0))
			charm.scale = Vector3.ONE * 1.5
			var glow := Mat.glow(Color("7ff0d8"))
			var stone := Vector3(0.0, -0.040, -0.016 if worn else -0.006)
			Build.cylinder(charm, 0.023, 0.018, 0.04, glow, stone, Vector3.ZERO, 6)
			Build.cylinder(charm, 0.0, 0.023, 0.022, glow, stone + Vector3(0.0, 0.031, 0.0), Vector3.ZERO, 6)
			Build.cylinder(charm, 0.018, 0.0, 0.032, Mat.glow(Color("d6fff4")), stone + Vector3(0.0, -0.036, 0.0), Vector3.ZERO, 6)
			for side: float in [-1.0, 1.0]:
				Build.sphere(parent, 0.012, trim, _along(way, 0.026, side) + Vector3(0.0, 0.0, -0.004), Vector3.ONE, 7)
			Critter.halo(charm, Color("7ff0d8"), stone + Vector3(0.0, 0.0, -0.03), 0.34)
	Build.bake(parent)
	var row := style_of("necklace", garment, false)
	if row.is_empty():
		return null
	charm = Build.pivot(parent, front + Vector3(0.0, 0.0, -0.013 if worn else -0.004), Vector3(lean, 0.0, 0.0))
	var shape := MeshInstance3D.new()
	shape.mesh = Clay.mesh(row["model"])
	shape.material_override = HeroBody.paint(HeroBody.HAIR, row["model"], _colors(row, garment), {"gleam": 0.0})
	charm.add_child(shape)
	return charm


## The place `far` metres along a necklace from its middle, on her right (side 1) or on her left.
static func _along(way: Array[Vector3], far: float, side: float) -> Vector3:
	@warning_ignore("integer_division")
	var i := way.size() / 2
	var step := 1 if way[mini(i + 1, way.size() - 1)].x * side > 0.0 else -1
	while i + step >= 0 and i + step < way.size():
		var long := way[i].distance_to(way[i + step])
		if far <= long:
			return way[i].lerp(way[i + step], far / long)
		far -= long
		i += step
	return way[i]


## A string of Christmas lights: round her neck and down round her dress to the hem.
static func _light_string(parent: Node3D, cord: Material, way: Array[Vector3], front: Vector3, over_skirt: bool, over_jacket: bool) -> void:
	const ROUND := [[0.30, 0.150, 0.222], [0.36, 0.147, 0.186], [0.42, 0.139, 0.152], [0.47, 0.128, 0.126], [0.575, 0.128, 0.128], [0.62, 0.108, 0.108]]
	var line: Array[Vector3] = []
	if front.z > -0.05:
		line = way  # on its hook
	else:
		for i in 84:
			var part := i / 83.0
			var high := lerpf(0.615, 0.315, part)
			var wide := _coat_radius(high) + 0.022
			for k in ROUND.size() - 1:
				if not over_jacket and high >= float(ROUND[k][0]):
					var column := 2 if over_skirt else 1
					wide = lerpf(ROUND[k][column], ROUND[k + 1][column], clampf(inverse_lerp(ROUND[k][0], ROUND[k + 1][0], high), 0.0, 1.0))
			line.append(Vector3(sin(part * TAU * 3.5) * wide, high, -cos(part * TAU * 3.5) * wide))
	var colors := [Color("ff5a4e"), Color("ffd84a"), Color("6fe07a"), Color("6fb8ff"), Color("ff8fd0")]
	for i in line.size() - 1:
		Critter.stick(parent, line[i], line[i + 1], 0.005, 0.005, cord)
	for i in range(1, line.size(), 4 if line.size() > 40 else 3):
		Build.sphere(parent, 0.0175, Mat.glow(colors[(i / 4) % 5]), line[i] - Vector3(0.0, 0.012, 0.0), Vector3(1.0, 1.25, 1.0), 7)
	Build.bake(parent)
	if front.z <= -0.05:
		Critter.halo(parent, Color("ffcf7a"), Vector3(0.0, 0.45, 0.0), 1.1)


## Two rocket tanks with fins on her back, a dial between them, and straps over
## her shoulders. The flames are made by jetpack.gd.
static func _jetpack(girl: Node3D, main: Material, trim: Material, over_jacket: bool) -> void:
	var pack := Build.pivot(girl.parts["body"], Vector3(0.0, 0.46, 0.18))
	_keep(girl, pack)
	var dark := Mat.pair(Pal.DARK)
	var red := Mat.pair(Pal.RED)
	var gold := Mat.pair(Pal.YELLOW)
	var out := 0.026 if over_jacket else 0.0
	for side: float in [-1.0, 1.0]:
		var tank := Build.pivot(pack, Vector3(0.08 * side, 0.0, 0.0))
		Build.lathe(tank, [Vector3(0.066, 0.118, 0.0), Vector3(0.071, 0.1, 0.0), Vector3(0.072, 0.0, 0.0), Vector3(0.07, -0.1, 0.0), Vector3(0.05, -0.125, 0.0)], main, Vector3.ZERO, Vector3.ZERO, 16)
		Build.lathe(tank, [Vector3(0.0, 0.222, 0.0), Vector3(0.014, 0.215, 0.0), Vector3(0.042, 0.172, 0.0), Vector3(0.064, 0.124, 0.0), Vector3(0.067, 0.114, 0.0)], red, Vector3.ZERO, Vector3.ZERO, 16)
		for height: float in [0.07, -0.06]:
			Build.lathe(tank, [Vector3(0.07, height + 0.016, 0.0), Vector3(0.0765, height + 0.012, 0.0), Vector3(0.0765, height - 0.012, 0.0), Vector3(0.07, height - 0.016, 0.0)], trim, Vector3.ZERO, Vector3.ZERO, 16)
		Build.lathe(tank, [Vector3(0.03, -0.12, 0.0), Vector3(0.034, -0.14, 0.0), Vector3(0.056, -0.185, 0.0), Vector3(0.05, -0.185, 0.0), Vector3(0.02, -0.145, 0.0)], dark, Vector3.ZERO, Vector3.ZERO, 14)
		# A fin on the outside.
		Build.rope(tank, [Vector3(0.066 * side, 0.02, 0.01), Vector3(0.108 * side, -0.05, 0.014), Vector3(0.128 * side, -0.135, 0.018), Vector3(0.07 * side, -0.1, 0.01)], [0.008, 0.016, 0.012, 0.01], red, 7, 3, 0.45)
		# The strap: over her shoulder, down her chest and back under her arm.
		Build.rope(pack, [Vector3(0.066 * side, 0.13, -0.07), Vector3(0.07 * side, 0.172 + out * 0.6, -0.17), Vector3(0.076 * side, 0.13, -0.284 - out), Vector3(0.094 * side, 0.03, -0.287 - out),
				Vector3((0.142 + out) * side, -0.025, -0.18), Vector3(0.1 * side, -0.03, -0.06)], [0.013, 0.015, 0.015, 0.015, 0.013, 0.012], dark, 8, 4, 0.7)
		Build.box(pack, Vector3(0.036, 0.026, 0.016), gold, Vector3(0.088 * side, 0.07, -0.303 - out), Vector3(-5.0, 0.0, 0.0))
	# The middle: a dial, and pipes from tank to tank.
	Build.box(pack, Vector3(0.07, 0.16, 0.06), dark, Vector3(0.0, 0.01, -0.02))
	Build.cylinder(pack, 0.03, 0.03, 0.02, gold, Vector3(0.0, 0.05, 0.02), Vector3(90.0, 0.0, 0.0), 14)
	Build.cylinder(pack, 0.023, 0.023, 0.024, Mat.glow(Color("fff3c4")), Vector3(0.0, 0.05, 0.021), Vector3(90.0, 0.0, 0.0), 14)
	Build.box(pack, Vector3(0.005, 0.02, 0.004), red, Vector3(0.005, 0.056, 0.035), Vector3(0.0, 0.0, -32.0))
	for height: float in [-0.02, -0.05]:
		Build.rope(pack, [Vector3(-0.05, height, 0.03), Vector3(0.0, height - 0.006, 0.042), Vector3(0.05, height, 0.03)], [0.008, 0.008, 0.008], gold, 6)
	Build.bake(pack)


## Butterfly wings: two on each side, dark round the edge, with pale spots.
## wings.gd moves them.
static func _wings(girl: Node3D, main: Material, trim: Material) -> void:
	var root := Build.pivot(girl.parts["body"], Vector3(0.0, 0.46, 0.15))
	_keep(girl, root)
	var dark := Mat.pair(Pal.PLUM)
	var pale := Mat.pair(Pal.WHITE)
	var both := []
	for side: float in [-1.0, 1.0]:
		var wing := Build.pivot(root, Vector3(0.012 * side, 0.0, 0.0))
		wing.set_meta("side", side)
		wing.rotation.y = -side * 0.4
		both.append(wing)
		var upper: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.1, 0.17), Vector2(0.27, 0.36), Vector2(0.45, 0.4), Vector2(0.5, 0.27), Vector2(0.42, 0.1), Vector2(0.24, -0.01)]
		var lower: Array[Vector2] = [Vector2(0.0, 0.02), Vector2(0.2, 0.01), Vector2(0.35, -0.08), Vector2(0.36, -0.24), Vector2(0.26, -0.33), Vector2(0.18, -0.26), Vector2(0.08, -0.12)]
		for half: Array in [[upper, Vector2(0.26, 0.2)], [lower, Vector2(0.22, -0.13)]]:
			var heart: Vector2 = half[1]
			_petal(wing, half[0], heart, 1.0, side, 0.004, dark)
			_petal(wing, half[0], heart, 0.8, side, 0.009, main)
			_petal(wing, half[0], heart, 0.42, side, 0.013, trim)
		for spot: Vector2 in [Vector2(0.42, 0.355), Vector2(0.46, 0.27), Vector2(0.41, 0.15), Vector2(0.33, -0.22), Vector2(0.27, -0.29)]:
			Build.sphere(wing, 0.017, pale, Vector3(spot.x * side, spot.y, 0.0), Vector3(1.0, 1.0, 0.7), 8)
		Build.bake(wing)
	girl.parts["wings"] = both


## A flat leaf shape with this outline, seen from both sides, made `size` times
## as big round `heart`. `thick` is how far it stands out on either side.
static func _petal(parent: Node3D, outline: Array[Vector2], heart: Vector2, size: float, side: float, thick: float, mat: Material) -> void:
	var line := PackedVector2Array()
	var many := outline.size()
	for i in many:
		for k in 4:
			var at := outline[i].cubic_interpolate(outline[(i + 1) % many], outline[posmod(i - 1, many)], outline[(i + 2) % many], k / 4.0)
			line.append(heart + (at - heart) * size)
	var corners := Geometry2D.triangulate_polygon(line)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	for face: float in [-1.0, 1.0]:
		for t in range(0, corners.size(), 3):
			var tri: Array[Vector3] = []
			for k in 3:
				tri.append(Vector3(line[corners[t + k]].x * side, line[corners[t + k]].y, thick * face))
			if (tri[2] - tri[0]).cross(tri[1] - tri[0]).z * face < 0.0:
				tri = [tri[0], tri[2], tri[1]]
			for corner in tri:
				points.append(corner)
				normals.append(Vector3(0.0, 0.35, face).normalized())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	Build.add(parent, mesh, mat)


## The baby monkey from the jungle planet, holding on to her shoulders. It is
## alive: it looks about and turns its head (monkey.gd).
static func _baby_monkey(girl: Node3D, over_pack: bool) -> void:
	var baby := Monkey.new()
	baby.coat = 4
	baby.pose = "hug"
	baby.scale = Vector3.ONE * 0.62
	baby.position = Vector3(0.0, 0.4, 0.37) if over_pack else Vector3(0.0, 0.33, 0.235)
	girl.parts["body"].add_child(baby)
	_keep(girl, baby)


## Holds a garment that nobody is wearing (see piece()).
class Form extends Node3D:
	var parts := {}
	var outfit_pieces: Array = []
	var look := Look.of()

	func cover_hair(_from: float, _slope := 0.0, _ears := true) -> void:
		pass

	func squeeze_hair(_from: float, _to: float, _more := 0.0) -> void:
		pass

	## Nothing flutters on a hanger.
	func sway(_node: Node3D, _side: float, _loose: float) -> void:
		pass
