extends RefCounted
## The plan of her home: where each room is, and which doorways join them.
##
## In metres, seen from above, with the front of the house (its -Z) at the top: x to the right and
## z down. She comes in by the front door in the middle of the top, so what is on the right here is
## on her left. The heights are from the floor inside the front door.
##
##       x = -13.6      -6.6 -6             5 5.6           12.8
##                                              /‾‾‾‾‾‾‾\
##                                             |  TORNI- |          z = -7.2
##                                             |  HUONE  |
##       +-------------+ +-----[DOOR]-----+    | (stairs |
##       |  KOKOELMA-  | |                |     \ under)/           z = -4
##       |    HUONE    = =                |   +---==--(@)----+      z = -1.4   (@) the slide
##       +-------------+ |                |   |              |
##         +-----------+ |      TUPA      =   =  LEIKKI-     |
##         |  KYLPY-   | |                |   |    HUONE     |
##         |   HUONE   | |                |   |              |
##         +----==-----+ +-==------==-----+   |              |      z = 4
##          +---==---------==---+ /==‾‾‾‾\    +--------------+      z = 5.8
##          |    MAKUU-         = = VAATE- |
##          |      HUONE        | |  HUONE |
##          +-------------------+  \______/                         z = 12
##
## Every room is a script of its own in this folder, built on room.gd.

## The rooms by name: the script of each. (They are built in this order.)
const ROOMS := {
	"tupa": "res://scripts/home/tupa.gd",
	"vaatehuone": "res://scripts/home/vaatehuone.gd",
	"makuuhuone": "res://scripts/home/makuuhuone.gd",
	"kylpyhuone": "res://scripts/home/kylpyhuone.gd",
	"leikkihuone": "res://scripts/home/leikkihuone.gd",
	"portaat": "res://scripts/home/portaat.gd",
	"tornihuone": "res://scripts/home/tornihuone.gd",
	"kokoelmahuone": "res://scripts/home/kokoelmahuone.gd",
}

## The corners of each room on the plan (x, z). The walls are numbered in the same order: for the
## rooms with four corners 0 is the front wall, 1 the one at the right on this map, 2 the back and 3 the left.
const TUPA := [Vector2(-6.0, -4.0), Vector2(5.0, -4.0), Vector2(5.0, 4.0), Vector2(-6.0, 4.0)]
const MAKUUHUONE := [Vector2(-9.8, 4.6), Vector2(-3.4, 4.6), Vector2(-3.4, 10.8), Vector2(-9.8, 10.8)]
const KYLPYHUONE := [Vector2(-11.6, -0.2), Vector2(-6.6, -0.2), Vector2(-6.6, 4.0), Vector2(-11.6, 4.0)]
const KOKOELMAHUONE := [Vector2(-13.6, -4.2), Vector2(-6.6, -4.2), Vector2(-6.6, -0.8), Vector2(-13.6, -0.8)]
const LEIKKIHUONE := [Vector2(5.6, -1.4), Vector2(12.8, -1.4), Vector2(12.8, 5.8), Vector2(5.6, 5.8)]
## The middles of the rooms with eight walls, and how far those are from it. (Wall 0 faces the back,
## and they go round toward the left on this map: 2 is the left, 4 the front, 6 the right.)
const VAATEHUONE_AT := Vector2(1.0, 8.4)
const VAATEHUONE_SIZE := 3.8
const TOWER_AT := Vector2(8.2, -4.7)
const STAIRS_SIZE := 2.5
const TOWER_SIZE := 2.9

## How high the floor of each room is.
const FLOORS := {"tupa": 0.0, "vaatehuone": 0.15, "makuuhuone": 0.3, "kylpyhuone": 0.3, "leikkihuone": -0.3, "portaat": -0.3,
		"tornihuone": 3.7, "kokoelmahuone": 0.0}

## The doorways: from which room into which, where the middle of each is on the plan, which way one
## goes through it, how wide it is, how high its top is and how much of that is the round arch.
## `deep` is how thick the wall is there. The first room owns it: its inside and its steps belong to
## that room. `low`: it begins this high up; nobody walks through it (the slide comes out there).
const DOORS := [
	{"from": "tupa", "to": "vaatehuone", "at": Vector2(1.0, 4.3), "way": Vector2(0.0, 1.0), "wide": 2.3, "top": 2.62, "arch": 0.85, "deep": 0.6},
	{"from": "tupa", "to": "makuuhuone", "at": Vector2(-4.65, 4.3), "way": Vector2(0.0, 1.0), "wide": 1.7, "top": 2.42, "arch": 0.5, "deep": 0.6},
	{"from": "tupa", "to": "leikkihuone", "at": Vector2(5.3, 2.0), "way": Vector2(1.0, 0.0), "wide": 1.8, "top": 2.3, "arch": 0.7, "deep": 0.6},
	{"from": "tupa", "to": "kokoelmahuone", "at": Vector2(-6.3, -2.5), "way": Vector2(-1.0, 0.0), "wide": 1.8, "top": 2.35, "arch": 0.55, "deep": 0.6},
	{"from": "makuuhuone", "to": "kylpyhuone", "at": Vector2(-8.2, 4.3), "way": Vector2(0.0, -1.0), "wide": 1.6, "top": 2.55, "arch": 0.45, "deep": 0.6},
	{"from": "makuuhuone", "to": "vaatehuone", "at": Vector2(-3.1, 8.4), "way": Vector2(1.0, 0.0), "wide": 1.7, "top": 2.6, "arch": 0.6, "deep": 0.6},
	{"from": "leikkihuone", "to": "portaat", "at": Vector2(8.2, -1.8), "way": Vector2(0.0, -1.0), "wide": 1.6, "top": 1.95, "arch": 0.7, "deep": 0.8},
	{"from": "leikkihuone", "to": "tornihuone", "at": Vector2(8.75, -1.6), "way": Vector2(0.0, -1.0), "wide": 1.1, "top": 5.0, "arch": 0.55, "deep": 0.4, "low": 3.7},
]


## The corners of a room with eight equal sides round `at`, `size` metres from its middle to its walls.
static func eight(at: Vector2, size: float) -> Array:
	var out := []
	for k in 8:
		out.append(at + Vector2.from_angle(TAU * (k + 1.5) / 8.0) * size / cos(PI / 8.0))
	return out
