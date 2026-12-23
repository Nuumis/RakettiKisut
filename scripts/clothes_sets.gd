extends RefCounted
## (area vaatteet) Costumes: clothes that belong together. Whoever wears every piece of one is glad about it in a way of
## its own, with a few stars round her: the pirate salutes, the dancer turns round on her toes. Nothing is said, and
## nothing on the screen tells which clothes belong together.
##
##   whole(wearing)     which costume is on, with all its pieces ("" if none)
##   pose(...)          what girl.gd's delight() does with it; the numbers are those of girl.gd's pose_as()
##
## HOW TO ADD ONE: a row in SETS and, if it does something new, a branch in _pose().

const Items := preload("res://scripts/items.gd")

## Name of the costume -> its pieces, what is done in it, and for how many seconds.
const SETS := {
	"pirate": {"wear": ["hat_pirate", "shirt_pirate", "legs_pirate", "boots_pirate"], "does": "salute", "long": 2.2},
	"astronaut": {"wear": ["hat_space", "costume_space", "boots_moon"], "does": "float", "long": 3.0},
	"bee": {"wear": ["hat_feelers", "costume_bee", "wings_bee"], "does": "buzz", "long": 2.4},
	"ladybird": {"wear": ["hat_ladybird", "costume_ladybird", "wings_ladybird"], "does": "buzz", "long": 2.4},
	"dino": {"wear": ["costume_dino", "shoes_paws"], "does": "roar", "long": 2.2},
	"chef": {"wear": ["hat_chef", "costume_chef"], "does": "stir", "long": 2.6},
	"wizard": {"wear": ["hat_wizard", "costume_wizard", "shoes_elf"], "does": "spell", "long": 2.6},
	"ballerina": {"wear": ["bow_pink", "dress_ballet", "shoes_ballet"], "does": "twirl", "long": 2.8},
	"princess": {"wear": ["hat_tiara", "dress_princess", "gloves_silk"], "does": "curtsey", "long": 2.2},
	"unicorn": {"wear": ["hat_unicorn", "dress_unicorn", "boots_unicorn"], "does": "prance", "long": 2.4},
	"folk": {"wear": ["hat_flowers", "dress_folk", "shoes_strap"], "does": "dance", "long": 2.8},
	"strawberry": {"wear": ["hat_strawberry", "dress_strawberry", "boots_strawberry"], "does": "prance", "long": 2.4},
	"knight": {"wear": ["hat_knight", "dress_knight", "boots_knight", "gauntlets"], "does": "bow", "long": 2.4},
	"racer": {"wear": ["hat_racer", "dress_racer", "shoes_hightop"], "does": "steer", "long": 2.4},
	"footballer": {"wear": ["shirt_football_red", "legs_football", "socks_football", "shoes_football"], "does": "kick", "long": 1.8},
	"hero": {"wear": ["mask_hero", "dress_hero", "cape_hero"], "does": "hero", "long": 2.4},
	"cowboy": {"wear": ["hat_cowboy", "shirt_cowboy", "legs_cowboy", "boots_cowboy"], "does": "lasso", "long": 2.6},
}


## The costume that is on whole: `wearing` is part of the body -> item id.
static func whole(wearing: Dictionary) -> String:
	var on := wearing.values()
	for id: String in SETS:
		if SETS[id]["wear"].all(func(piece: String) -> bool: return piece in on):
			return id
	return ""


## For girl.pose_as(): `long` seconds, in at the beginning and out at the end.
static func pose(t: float, girl: Node3D, id: String) -> Dictionary:
	var long: float = SETS[id]["long"]
	if t > long - 0.2 or girl.speed > 0.4 or not girl.on_floor:
		girl.pose_as()
	var ends := smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(long - 0.4, long, t))
	return _pose(SETS[id]["does"], t, long, ends)


## The twelve angles are: thighs, knees, arms (forwards), arms (outwards), elbows - left and right - , how far apart the
## feet are, and how much she leans forwards (minus) or backwards.
static func _pose(what: String, t: float, long: float, ends: float) -> Dictionary:
	match what:
		"salute":
			# The hand to the edge of the hat, very straight; at the end a laugh.
			return {"pose": [0.0, 0.0, 0.0, 0.0, -0.1, 1.55, 0.12, 0.95, 0.1, 2.0, 0.0, 0.05], "up": 0.012 * ends,
				"head": Vector3(0.10, 0.0, 0.0) * ends, "gaze": Vector2(0.0, 0.3), "laugh": t > long * 0.55, "tail": 0.6}
		"float":
			# As if there were hardly any weight: up slowly, with arms and legs drifting.
			var high := sin(clampf(t / (long - 0.3), 0.0, 1.0) * PI)
			var a := sin(t * 2.6)
			return {"pose": [0.45 + 0.25 * a, 0.10 - 0.25 * a, 0.7, 0.4 + 0.2 * a, 0.5 - 0.3 * a, 0.5 + 0.3 * a, 1.25, 1.25, 0.5, 0.5, 0.14, 0.1], "up": 0.34 * high,
				"turn": Vector3(0.10 * a, 0.0, 0.16 * sin(t * 1.9)) * high, "head": Vector3(0.12, 0.0, 0.10 * a), "gaze": Vector2(0.0, 0.7), "laugh": high > 0.5, "tail": 0.5}
		"buzz":
			# Tiny quick hops from side to side with the elbows flapping.
			var flap := sin(t * 34.0) * 0.32
			return {"pose": [0.15, 0.15, 0.35, 0.35, 0.1, 0.1, 1.15 + flap, 1.15 + flap, 1.3, 1.3, 0.04, -0.12], "up": 0.05 * ends + 0.03 * absf(sin(t * 9.0)) * ends,
				"turn": Vector3(0.0, sin(t * 5.2) * 0.7, sin(t * 5.2) * 0.12) * ends, "head": Vector3(0.05, 0.0, sin(t * 10.4) * 0.08) * ends, "gaze": Vector2.ZERO, "laugh": true, "tail": 1.0}
		"roar":
			# Claws up, a step nearer, and a roar that turns to a laugh.
			var grr := smoothstep(0.35, 0.6, t) * (1.0 - smoothstep(long * 0.65, long * 0.8, t))
			return {"pose": [0.30 * ends, -0.15, 0.35, 0.1, 1.75 + 0.18 * sin(t * 16.0) * grr, 1.75 - 0.18 * sin(t * 16.0) * grr, 0.55, 0.55, 0.95, 0.95, 0.10, -0.16 * ends],
				"up": -0.012, "head": Vector3(0.16 * grr, sin(t * 9.0) * 0.10 * grr, 0.0), "gaze": Vector2.ZERO, "laugh": t > 0.35, "tail": 1.0}
		"stir":
			# One arm round a pot nobody sees, the other stirs; then a taste, and it is good.
			var taste := smoothstep(long * 0.55, long * 0.68, t)
			return {"pose": [null, null, 0.0, 0.0, 1.0, lerpf(1.15 + 0.14 * sin(t * 9.0), 1.75, taste), 0.05, lerpf(-0.12 + 0.22 * cos(t * 9.0), -0.30, taste), 1.1, lerpf(0.75, 1.95, taste), 0.02, -0.05],
				"head": Vector3(lerpf(-0.30, 0.12, taste), 0.0, 0.10 * taste) * ends, "gaze": Vector2(0.0, lerpf(-0.9, 0.3, taste)), "eyes": taste * ends, "laugh": taste > 0.5, "tail": 0.7}
		"spell":
			# Round and round with a finger, and then out it flies.
			var out := smoothstep(long * 0.5, long * 0.6, t)
			return {"pose": [0.0, 0.0, 0.05, 0.05, lerpf(0.5, 2.5, out), lerpf(1.9 + 0.35 * sin(t * 8.0), 2.5, out), lerpf(0.25, 0.75, out), lerpf(0.25 + 0.35 * cos(t * 8.0), 0.75, out), lerpf(0.9, 0.1, out), lerpf(0.4, 0.1, out), 0.04, 0.08 * out],
				"up": 0.03 * out * ends, "head": Vector3(0.14 * out, 0.0, 0.0) * ends, "gaze": Vector2(0.0, 0.6), "laugh": out > 0.5, "tail": 0.8}
		"twirl":
			# Up on one leg with the arms in a ring over the head, twice round, and a bow of the head.
			var turn := smoothstep(0.35, long - 0.75, t)
			var up := smoothstep(0.1, 0.4, t) * (1.0 - smoothstep(long - 0.75, long - 0.45, t))
			return {"pose": [0.0, 0.95 * up, 0.0, 1.95 * up, 2.65 * up, 2.65 * up, 0.45 + 0.3 * (1.0 - up), 0.45 + 0.3 * (1.0 - up), 0.75, 0.75, 0.04 + 0.16 * up, 0.0],
				"turn": Vector3(0.0, TAU * 2.0 * turn, 0.0), "up": 0.028 * up, "head": Vector3(0.10 * up - 0.22 * (1.0 - up) * ends, 0.0, 0.0), "gaze": Vector2.ZERO, "eyes": 0.6 * up, "laugh": up < 0.5, "tail": 0.5}
		"curtsey":
			# The hem held out at both sides, one foot behind, and down.
			var down := smoothstep(0.25, 0.75, t) * (1.0 - smoothstep(long - 0.75, long - 0.3, t))
			return {"pose": [0.50 * down, -0.12 * down, 0.75 * down, 0.75 * down, 0.05, 0.05, 0.75, 0.75, 0.15, 0.15, 0.0, -0.10 * down], "up": -0.045 * down,
				"head": Vector3(-0.28 * down, 0.0, 0.10 * down), "gaze": Vector2(0.0, -0.4 * down), "eyes": 0.75 * down, "laugh": down < 0.5, "tail": 0.6}
		"prance":
			# Knees high, on the spot, with a toss of the head.
			var step := sin(t * 11.0)
			return {"pose": [1.15 * maxf(0.0, step), 1.15 * maxf(0.0, -step), 1.5 * maxf(0.0, step), 1.5 * maxf(0.0, -step), 0.75 - 0.3 * step, 0.75 + 0.3 * step, 0.2, 0.2, 1.3, 1.3, 0.02, 0.05],
				"up": 0.05 * absf(cos(t * 11.0)) * ends, "turn": Vector3(0.0, sin(t * 2.7) * 0.45, 0.0) * ends, "head": Vector3(0.12 + 0.08 * step, 0.0, 0.0) * ends, "gaze": Vector2.ZERO, "laugh": true, "tail": 1.0}
		"dance":
			# Hands on the hips, a heel out to one side and to the other, and once round.
			var beat := sin(t * 7.0)
			var turn := smoothstep(long * 0.5, long - 0.45, t)
			return {"pose": [0.45 * maxf(0.0, beat), 0.45 * maxf(0.0, -beat), 0.0, 0.0, -0.35, -0.35, 0.85, 0.85, 1.35, 1.35, 0.06, 0.02], "up": 0.05 * absf(cos(t * 7.0)) * ends,
				"turn": Vector3(0.0, TAU * turn, 0.06 * beat), "head": Vector3(0.04, 0.0, 0.12 * beat) * ends, "gaze": Vector2.ZERO, "laugh": true, "tail": 1.0}
		"bow":
			# A knight's bow: a hand on the heart, and the head goes down.
			var down := smoothstep(0.35, 0.8, t) * (1.0 - smoothstep(long - 0.9, long - 0.45, t))
			return {"pose": [0.10 * down, -0.10 * down, 0.05, 0.12, -0.45 * down, 0.95, 0.35, -0.42, 0.25, 1.55, 0.03, -0.42 * down], "turn": Vector3.ZERO,
				"head": Vector3(-0.22 * down, 0.0, 0.0), "gaze": Vector2(0.0, -0.5 * down), "eyes": 0.8 * down, "laugh": t > long - 0.8, "tail": 0.5}
		"steer":
			# At the wheel: into a bend to the left, and one to the right.
			var bend := sin(t * 5.0)
			return {"pose": [0.45, 0.45, 0.8, 0.8, 1.25 + 0.25 * bend, 1.25 - 0.25 * bend, -0.05, -0.05, 0.25, 0.25, 0.08, 0.02], "up": -0.035 * ends,
				"turn": Vector3(0.0, 0.25 * bend, 0.16 * bend) * ends, "head": Vector3(0.0, 0.12 * bend, -0.10 * bend) * ends, "gaze": Vector2(0.4 * bend, 0.0), "laugh": true, "tail": 0.7}
		"kick":
			# A step back, and the ball is in the goal.
			var back := smoothstep(0.1, 0.45, t) * (1.0 - smoothstep(0.5, 0.62, t))
			var shot := smoothstep(0.5, 0.66, t) * (1.0 - smoothstep(0.95, 1.2, t))
			var won := smoothstep(1.0, 1.2, t) * (1.0 - smoothstep(long - 0.3, long, t))
			return {"pose": [0.0, -0.75 * back + 1.15 * shot, 0.12, 1.3 * back + 0.1 * shot, 0.7 * back - 0.6 * shot + 2.7 * won, -0.5 * back + 0.8 * shot + 2.7 * won, 0.6, 0.6, 0.2, 0.2, 0.06, -0.12 * back + 0.16 * shot],
				"up": 0.05 * absf(sin(t * 11.0)) * won, "head": Vector3(-0.15 * (1.0 - won), 0.0, 0.0) * ends, "gaze": Vector2(0.0, -0.5 * (1.0 - won)), "laugh": won > 0.3, "tail": 0.8}
		"hero":
			# Fists on the hips, and then one of them up to the sky.
			var up := smoothstep(long * 0.42, long * 0.55, t)
			return {"pose": [0.0, 0.0, 0.0, 0.0, -0.25, lerpf(-0.25, 2.95, up), 0.75, lerpf(0.75, 0.10, up), 1.45, lerpf(1.45, 0.05, up), 0.20, 0.06], "up": 0.02 * up * ends,
				"head": Vector3(0.10 + 0.12 * up, 0.0, 0.0) * ends, "gaze": Vector2(0.0, 0.8 * up), "laugh": up > 0.5, "tail": 0.6}
		"lasso":
			# The rope goes round above the hat.
			return {"pose": [0.0, 0.0, 0.05, 0.05, -0.3, 2.65 + 0.22 * sin(t * 12.0), 0.7, 0.30 + 0.26 * cos(t * 12.0), 1.4, 0.35, 0.12, 0.05], "up": 0.018 * absf(sin(t * 6.0)) * ends,
				"head": Vector3(0.08, 0.0, 0.05 * sin(t * 12.0)) * ends, "gaze": Vector2(0.0, 0.6), "laugh": true, "tail": 0.8}
	return {}


# ------------------------------------------------------------ what is in the shop, and when

## What the clothes shop does not have at first. After each story she has helped with, or every second day she comes to
## the shop, the next list arrives. The clothes of one costume come together.
const COMES := [
	# After the first story: the woods and the kitchen.
	["dress_strawberry", "boots_strawberry", "hat_strawberry", "costume_chef", "hat_chef", "legs_whirl", "dress_checks", "shirt_dino", "sweater_cat", "sweater_winter", "legs_cargo", "shirt_explorer", "boots_hiking", "hat_flat_cap",
		"boots_cats", "scarf_dots", "socks_wool", "hat_beanie_stripes", "jacket_quilted", "dress_cherry", "pack_frog", "shirt_tee_dino", "bow_stripes", "glasses_blue", "hat_bucket"],
	# After the second: far away and up in the air.
	["costume_space", "hat_space", "boots_moon", "bow_dots", "glasses_heart", "necklace_moon", "dress_sailor", "hat_sailor", "shirt_sailor", "shirt_planet", "sweater_rocket", "hat_cap_rocket", "backpack_rocket", "dress_mechanic", "dress_starnight", "wings_fairy", "dress_petal", "jacket_pilot", "hat_aviator",
		"boots_stars", "jacket_puffer_night", "shirt_moon", "bandana_paw", "legs_rainbow", "dress_rainbow", "shirt_football_blue", "hat_earmuffs", "tights_dots", "bow_white"],
	# After the third: the clothes of those who are fast.
	["dress_racer", "hat_racer", "shoes_hightop", "shirt_football_red", "legs_pleats", "dress_swimsuit", "jacket_wind", "shirt_tank", "legs_swim", "dress_wetsuit", "legs_football", "socks_football", "shoes_football", "jacket_college", "shoes_skates", "legs_skater_checks", "shoes_hightop_yellow", "dress_unicorn",
		"hat_unicorn", "boots_unicorn", "dress_folk", "shirt_folk", "legs_flared", "shirt_butterfly", "bow_velvet", "socks_rainbow", "hat_headphones", "boots_clouds", "jacket_rain_clouds", "mittens_norse"],
	# After the fourth: the forest and its animals.
	["costume_bear", "costume_rabbit", "hat_straw_white", "jacket_leather", "shirt_flannel", "costume_fox", "dress_dungaree_shorts", "costume_penguin", "gloves_paws", "shoes_paws", "shoes_bunny", "shirt_bee", "boots_cow", "hat_cap_cat", "socks_cats", "jacket_cardigan_leaf", "scarf_norse", "dress_snow", "dress_catpocket",
		"jacket_bolero", "dress_builder", "hat_cowboy", "shirt_cowboy", "legs_cowboy", "boots_cowboy", "bandana_cowboy", "shirt_cloud", "dress_snowsuit", "glasses_flower"],
	# After the fifth: feasts.
	["costume_wizard", "hat_wizard", "shoes_elf", "tights_white", "necklace_candy", "hat_flaps", "scarf_stripe", "boots_winter", "costume_ladybird", "hat_ladybird", "wings_ladybird", "dress_swan", "shoes_swan", "dress_velvet", "shirt_waistcoat", "legs_breeches", "bow_tie_red", "bow_tie_dots", "jacket_duffel",
		"legs_leopard", "shirt_flounce", "shirt_flamenco", "shoes_dance", "shoes_sandals_flower", "legs_explorer", "jacket_rain_frog", "shoes_hightop_black", "hat_beret_yellow"],
	# After the sixth: the rarest.
	["costume_lion", "costume_pumpkin", "hat_pumpkin", "dress_icequeen", "hat_cone", "dress_bluebell", "dress_blueberry", "dress_knight_red", "legs_circus", "legs_tutu_lilac", "shirt_football_green", "boots_stripes",
		"dress_dungarees_strawberry", "dress_cosy", "jacket_bathrobe"],
]

## Clothes that are never sold: other areas give them away. Everything here has "gift" in its entry too (the test looks).
const GIFTS := {
	# Found with the magnifying glass and the treasure map (aarteet).
	"treasure": ["necklace_key", "necklace_shell", "hat_crown_silver", "cape_star", "balloon_star"],
	# From the fishing book and its ranks (kalastus).
	"fishing": ["glasses_goggles", "shoes_flippers", "hat_swim", "boots_frog", "necklace_medal"],
	# From the picnics, the kitchen and the garden (piknik, puutarha).
	"picnic": ["necklace_bun", "pack_honey", "garland", "boots_leaves", "hat_mushroom", "dress_midsummer", "hat_bluebells"],
	# Prizes of the games and of the fair (pelit).
	"games": ["hat_party", "glasses_funny", "hat_stars", "wings_paper", "sweater_diamonds", "hat_beanie_norse", "shirt_dragon"],
}

## The last step of the story of each planet, by its name in Game.extra: this many steps, and she has helped.
const STORIES := {"seal": 2, "climb": 3, "cube": 5, "fawn": 3, "jungle": 4, "mars": 4, "maze": 3, "snail": 3, "race": 3, "winter": 3}


## Which of the lists in COMES this garment is in, counted from 1 (0: it is there from the beginning).
static func comes(id: String) -> int:
	for i in COMES.size():
		if id in COMES[i]:
			return i + 1
	return 0


## How many of the lists have come by now. `extra` is Game.extra.
static func arrived(extra: Dictionary) -> int:
	var many := 1 if extra.get("rocket_fixed", false) else 0
	for key: String in STORIES:
		var step = extra.get(key, 0)
		if typeof(step) in [TYPE_INT, TYPE_FLOAT] and step >= STORIES[key]:
			many += 1
	var days = extra.get("shop_days", {})
	if typeof(days) == TYPE_DICTIONARY:
		many = maxi(many, int(days.get("many", 0)) / 2)  # (every second day)
	return mini(many, COMES.size())


## She comes to the clothes shop on the day `today` ("2026-12-22"): days are counted here.
static func come_in(extra: Dictionary, today: String) -> void:
	var days = extra.get("shop_days")
	if typeof(days) != TYPE_DICTIONARY:
		days = {"day": today, "many": 0}
		extra["shop_days"] = days
	elif days.get("day") != today:
		days["day"] = today
		days["many"] = int(days.get("many", 0)) + 1


## A present for one who does not have everything yet: an id from GIFTS[from] that suits `kind` ("girl" or "boy") and is
## not among those `has` says yes to, or "" when all of them are hers. `has` is Game.has.
static func gift(from: String, kind: String, has: Callable) -> String:
	for id: String in GIFTS.get(from, []):
		if Items.ITEMS[id].get("for", kind) == kind and not has.call(id):
			return id
	return ""
