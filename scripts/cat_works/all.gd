extends RefCounted
## All the works a cat can do with its paws. Each group has a file of its own; work.gd is
## what they have in common, and tells how a new one is made. busy_cat.gd has the list with
## their tools and how much room they need.

const Greeting := preload("res://scripts/cat_works/greeting.gd")
const House := preload("res://scripts/cat_works/house.gd")
const Rest := preload("res://scripts/cat_works/rest.gd")
const Art := preload("res://scripts/cat_works/art.gd")
const Play := preload("res://scripts/cat_works/play.gd")
const Kitchen := preload("res://scripts/cat_works/kitchen.gd")
const Yard := preload("res://scripts/cat_works/yard.gd")
const Serve := preload("res://scripts/cat_works/serve.gd")
const Camp := preload("res://scripts/cat_works/camp.gd")
const Night := preload("res://scripts/cat_works/night.gd")
const Games := preload("res://scripts/cat_works/games.gd")
const Catty := preload("res://scripts/cat_works/catty.gd")
const More := preload("res://scripts/cat_works/more.gd")
const Dig := preload("res://scripts/playground/dig_work.gd")
const Guitar := preload("res://scripts/lake/guitar_work.gd")
const Band := preload("res://scripts/park/band_work.gd")

const GROUPS := {
	"hold": Greeting, "wave": Greeting, "peek": Greeting,
	"sweep": House, "stir": House,
	"knit": Rest, "read": Rest, "drink": Rest, "lounge": Rest,
	"paint": Art, "accordion": Art,
	"throw": Play,
	"knead": Kitchen, "bake": Kitchen, "sack": Kitchen,
	"water": Yard, "feed": Yard, "laundry": Yard,
	"tray": Serve, "sell": Serve,
	"fish": Camp, "roast": Camp, "sauna": Camp,
	"telescope": Night, "snooze": Night,
	"chess": Games, "kite": Games, "pram": Games, "cheer": Games, "dance": Games,
	"box": Catty, "push": Catty, "tail": Catty, "claw": Catty,
	"lantern": More, "bubbles": More, "pounce": More, "fiddle": More, "pass": More,
	"dig": Dig,  # leikkipuisto
	"guitar": Guitar,  # jarvi
	"park_drum": Band, "park_horn": Band,  # puisto
}
## Other names for the same.
const ALSO := {"lie back": "lounge", "lie_back": "lounge", "easel": "paint", "cocoa": "drink", "cook": "stir", "book": "read"}


## A new work of this name, or null if there is none.
static func make(what: String) -> RefCounted:
	what = ALSO.get(what, what)
	return GROUPS[what].make(what) if GROUPS.has(what) else null


static func has(what: String) -> bool:
	return GROUPS.has(ALSO.get(what, what))
