extends Node3D
## A cat that does something: it sweeps, knits, reads, paints, plays the accordion, stirs a pot,
## drinks cocoa, throws a ball, lies in a deck chair. One call puts it into a place:
##
##   const BusyCat := preload("res://scripts/busy_cat.gd")
##
##   BusyCat.place(world, dir, toward, {
##       "name": "Villa",                    its name in the talk box; without one it talks in a bubble
##       "coat": {"build": "round", ...},    as in cat_cast.gd (a name from there, "Mirri", works too);
##                                           without one it gets one of the common coats
##       "gear": "scarf_red,glasses",        what it wears besides what its coat says (cat_gear.gd)
##       "size": 1.0,                        0.8 for a small one; for a child use the build "kitten"
##       "work": "knit",                     what it does; see the list
##       "also": ["drink", "wave", "wash"],  what it does in between: works, or ways to rest ("sit",
##                                           "loaf", "sleep", "wash", "stretch")
##       "every": Vector2(25, 60),           for how many seconds it stays at one of them
##       "lines": ["...", "..."],            what it says, one line each time she presses the button
##       "seat": node,                       a Node3D on the seat of a bench, a chair, a boat: its origin
##                                           is where the cat sits, its -Z is ahead. The cat becomes its
##                                           child and goes where it goes
##       "on": node,                         the same, but it stands there as on the ground: a stool, a stage,
##                                           a deck, the floor of a room. All works can be done there
##       "moves": true,                      what it is on moves about (a boat, a train, a swing) or is inside
##                                           a house or a ship: then the horizon does not put it to sleep
##       "lies": 0.0,                        it lies on its back on that seat or on the ground: 0 flat
##                                           (grass, hay, a hammock) ... 1 as steep as in a deck chair
##       "tool": {"mug": Pal.DENIM},         other colours for its tool (see the list)
##       "thing": "stick",                   what it throws: "ball", "stick", "stone"
##       "pot": Vector3(0, 0.24, -0.28),     the middle of the soup, seen from the cat, when it stirs a pot
##                                           of yours, 0.15 to 0.30 high (for a higher one let it stand
##                                           "on" a stool); without this it brings its own pot and fire
##       "spot": Vector3(0, 0.30, -0.2),     the same for other works that have a thing of their own, which you may
##                                           have built already: then it leaves its own away. See the list
##       "pet": false, "greets": false,      she cannot stroke it (nor one on a seat that moves); it does
##                                           not say hello
##       "solid": false,                     she can walk through it (one on a seat never stops her)
##       "parent": node,                     whose child it becomes (default: the world)
##   }) -> the cat
##
## `dir` is where it is and `toward` what it has before it (both as everywhere: directions from the
## planet's middle). With "seat" or "on" they do not matter: BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {...}).
##
## THE WORKS. "ahead" is how far it reaches before the middle of the cat, "beside" to each side, in metres.
##
##   name        what it does, and with what                    ahead  beside  on a chair  its paints ("tool")
##   "wave"      sits up and says hello, slowly                  0.25   0.25    yes
##   "sweep"     on its hind legs with a broom of twigs;         0.45   0.45    no          wood twig twig2 band dust leaf leaf2 string
##               leaves come sailing down
##   "knit"      a striped scarf, the ball of yarn beside it     0.35   0.25    yes         yarn yarn2 strand needle knob
##   "read"      a thick old book, with spectacles; nods off     0.30   0.25    yes, lying  cover gold page mark blue
##   "paint"     a fish, at an easel to its RIGHT, half ahead;   0.50   0.55    no          wood canvas water red yellow leaf
##               the picture is seen from ahead and from its left
##   "drink"     cocoa from a mug between its paws               0.25   0.25    yes, lying  mug white cocoa gold
##   "accordion" a slow waltz, then a good long rest             0.30   0.30    yes         body brass fold fold2 note keys
##   "stir"      a big pot over a little fire, 0.29 before it    0.45   0.30    no          pot white soup flame log wood
##   "throw"     under-arm, straight ahead, 2 to 3 metres far    3.00   0.25    no          ball ball2 stick(wood pale mark) stone
##   "lounge"    lies on its back, paws behind its head, a stalk 0.35   0.30    lying       stalk wing wing2
##               of grass in its mouth; a butterfly comes
##   "knead"     dough on a low table; throws it up, and once 0.45   0.27    no          wood leg dough flour bun light bowl cloth
##               it lands on its head. "spot": the middle of the dough's under side, 0.2 to 0.3 high
##   "bake"      buns in and out of a clay oven with a peel;   0.65   0.30    no          clay stone dark ember wood bun light raw
##               the first one is hot. "spot": the middle of the floor in your oven, 0.44 ahead, 0.075 right
##   "sack"      heaves up a sack of flour, carries it on the  0.40   0.25    no          sack string mark flour seam
##               spot, puts it down in a white cloud, sneezes
##   "water"     three flowers with a green can; they lift     0.55   0.30    no          can brass water leaf red yellow rose white
##               their heads. "spot": the ground where your own flowers are (then it brings none)
##   "feed"      throws grain to hens out of a basket on its   1.10   0.45    no          straw straw2 grain cloth white
##               arm: let hens stand 0.6 to 1.1 ahead, a little to its left
##   "laundry"   socks, a towel, a shirt on a line; then comes 0.35   0.60    no          wood rope straw straw2 red white blue yellow
##               the wind. "spot": the middle of your own line, 0.576 high, 0.205 ahead, along its x
##   "tray"      a waiter: cocoa and cake high on one paw;     0.30   0.30    no          brass white red cocoa cake cream cloth
##               nearly drops them, licks at the cream
##   "sell"      calls, shows, rubs and weighs what it sells:  0.30   0.25    no          red leaf brass white fish crust cheese wood
##               "thing": "apple", "fish", "loaf", "cheese",
##               "star" (a biscuit), "lantern", "ice". "spot": the edge of the counter's top on its side
##               (0.28 to 0.36 high, 0.10 to 0.14 ahead): then it leans there on its elbows
##   "fish"      a rod over the water; a fish as small as a      0.95   0.30    yes         cane wrap white fish boot cork water dark
##               claw, or an old boot. "spot": the float on the water
##   "roast"     a sausage on a stick over a little fire; once  0.65   0.30    yes         stick meat black flame ember log light steam
##               it burns. "spot": the ground in the middle of your own fire, 0.46 ahead
##   "lantern"   lights a lantern on a post with a long stick,  0.40   0.55    no          iron wood glass lit flame red steam
##               blows its flame out, and the wind comes ("spot": where a lantern of yours hangs from)
##   "bubbles"   blows soap bubbles; one sits on its nose       0.40   0.30    yes         cup white wand film shine foam
##   "pounce"    on all fours: a butterfly, and it jumps at it  0.45   0.55    no          one two dot body
##   "fiddle"    plays the fiddle (alone, or in a "band")       0.35   0.35    yes         wood dark light hair gold note
##   "pass"      takes a basket from its left, gives it on to   0.44   0.40    no          weave weave2 red crust leaf blue white
##               its right (several of them: group "row")
##   "sauna"     sweats, throws water on the stones, beats its  0.75   0.35    yes         wood band leaf leaf2 water steam dark
##               back with a birch whisk. "spot": your stones (its own bucket stays, no stove is made)
##   "telescope" looks at the stars; has a black ring round     0.55   0.35    no          brass tube wood dark glass white
##               its eye afterwards. "spot": the head of your own tripod
##   "snooze"    sleeps on its back, a bubble at its nose and   0.35   0.30    lying       bubble shine z
##               runs in its dream (needs "lies": a roof, hay, grass)
##   "chess"     thinks, moves, is pleased, turns the board;    0.45   0.20    yes         wood leg light red white dark
##               two of them: group "chess". "spot": the middle of your own table's top, 0.205 high, 0.28 ahead
##   "kite"      with a cat's face on it, 2 m up and 1.4 ahead; 0.35   0.30    no          red yellow white wood blue dark
##               sometimes the kite lifts the cat. Only where nothing is above it
##   "pram"      rocks a little one; its rattle flies out, and  0.70   0.30    no          body hood brass dark cream fur pink red
##               out again
##   "cheer"     claps, both paws up, hops                      0.25   0.35    yes         -
##   "dance"     on its hind legs; group "party" for the beat   0.30   0.35    no          -
##   "box"       sits in a cardboard box that is too small      0.30   0.25    no          card in tape red
##   "push"      moves a mug to the edge of a stool, looking    0.45   0.35    no          mug white wood leg red
##               at you. "spot": the middle of your own top, 0.235 high and 0.13 wide at least, 0.31 ahead
##   "tail"      runs after its tail, gets it, is dizzy         0.40   0.40    no          -
##   "claw"      sharpens its claws on a post wound with rope   0.35   0.30    no          rope rope2 wood green red
##               "spot": the foot of your own post or tree (its side 0.17 ahead)
##   "dig" (sand), "guitar", "park_drum", "park_horn": see scripts/playground/dig_work.gd, scripts/lake/guitar_work.gd,
##               scripts/park/band_work.gd
##   "peek"      looks over an edge with a paw on either side;   0.03   0.16    over an edge
##               hides when she comes, and jumps up: there you are!
##
## "peek" needs a "seat" and does nothing else there: a node on the top of a wall, a box, a counter, the
## side of a boat, a barrel, a window sill, 0.03 from the side where the cat is. If one can see it from behind,
## that place should be 0.45 above its feet (0.33 for a kitten). It climbs over the edge to be stroked.
##
## The middle of the cat stands on the place itself. On its haunches it is 0.56 m tall, standing 0.70, a
## kitten 0.48. On a seat it needs 0.24 m of depth and 0.30 of width, and the seat may be 0.2 to 0.45 high.
## The front of a seat should be 0.11 before the marker and a back rest at least 0.13 behind it. A cat that
## lies needs 0.42 m behind the marker. Works with "no" on a chair are only done on the ground.
## See them all in kuvat/kissat/kaikki.png, or one: gd.sh studio kissat NAME --sheet=works --work=sweep
##
## WHAT SHE CAN DO. A cat with "lines" is talked to with the button (one line at a time, never the same
## twice in a row); then for a while the button strokes it. A cat without lines is stroked: it leaves its
## work, comes to her, is stroked and goes back to its place (stroking.gd). It looks up when she comes near
## and says hello with a paw, once, and then not again for a good while.
##
## FROM YOUR CODE, any time: cat.work = "drink" (or "" to rest: cat.rest("loaf")), cat.pause(3.0),
## cat.say("Miau!"), cat.look_at_place(where, 2.0), cat.greet(), cat.called.connect(...) and the body itself,
## cat.body (walking_cat.gd): reach(), hold(), carry(), throw_to(), beat, on_beat, on_throw.
## Set `cat.busy = true` while a game of yours moves it: then it does nothing of its own.
##
## SEVERAL THAT DO SOMETHING TOGETHER:
##
##   BusyCat.group([cat1, cat2, cat3], {"as": "band", "beat": 0.5}) -> cat_group.gd, see there
##
##   "company"  they look at each other, drink to each other, and only one of them says hello to her
##   "band"     they play in time (`beat` seconds from beat to beat) and rest together
##   "story"    the first one reads or tells; the others look at it and laugh when it laughs
##   "ball"     they throw a ball to each other and catch it (work "throw" for all of them)
##   "chess"    two at one board, face to face, 0.56 m apart
##   "party"    they dance, clap and cheer in the same time

const Pal := preload("res://scripts/pal.gd")
const Planet := preload("res://scripts/planet.gd")
const WalkingCat := preload("res://scripts/walking_cat.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Works := preload("res://scripts/cat_works/all.gd")
const CatWay := preload("res://scripts/cat_way.gd")
const Stroking := preload("res://scripts/stroking.gd")
const Decor := preload("res://scripts/decor.gd")
const Group := preload("res://scripts/cat_group.gd")

## How near she must be to talk to it, and when it notices her, in metres.
const TALK_NEAR := 2.0
const SEES := 3.6
## Something else she can use wins over a cat that is not this much nearer.
const OTHERS_FIRST := 0.30
## It says hello again only after so many seconds, and no two cats do at the same time.
const HELLO_REST := 100.0
const HELLO_APART := 3.5
const RESTS := ["sit", "loaf", "sleep", "wash", "stretch"]
## How far from its middle animals keep and the rocket does not land.
const ROOM := {"sweep": 0.75, "paint": 0.8, "stir": 0.8, "throw": 0.7, "knead": 0.8, "bake": 1.0, "water": 0.9, "feed": 1.2, "laundry": 0.95,
	"fish": 0.6, "roast": 0.8, "sauna": 0.8, "telescope": 0.8, "chess": 0.7, "kite": 0.7, "pram": 0.9, "dance": 0.6, "push": 0.7, "tail": 0.6, "claw": 0.6,
	"lantern": 0.7, "bubbles": 0.6, "pounce": 0.8, "pass": 0.6}
const WORDS := ["Miau!", "Mau!", "Mrrau!", "Miu?"]

enum { AT_WORK, TALKING, WITH_HER, GOING_HOME }

## She has talked to it, or stroked it: called("talk") or called("pet").
signal called(what: String)

var world
var player: Node3D
## The cat itself (walking_cat.gd).
var body: Node3D
var cat_name := ""
var lines: Array = []
var home := Transform3D.IDENTITY   # its place on this node
## True while something of yours moves it.
var busy := false
var greets := true
var pet := true
var solid: Node3D
## The group it belongs to, if any (cat_group.gd).
var group_of: Node

## What it does now: one of the works, or "" when it rests. Setting it ends whatever it does.
var work := "":
	set(what):
		work = what
		if body != null and _doing == AT_WORK:
			work = _do(what)
		else:
			_new_work = true  # as soon as it has time

var _new_work := false
var _how := {}
var _choices: Array = []
var _every := Vector2(25.0, 60.0)
var _until := 20.0
var _doing := AT_WORK
var _last_line := -1
var _petting: Node
var _way: CatWay
var _hello_in := 0.0
var _look_for := 0.0
var _look_place := Vector3.INF
var _glance_in := 5.0
var _pet_next := 0.0        # for how long the button strokes it although it has lines
var _near := false
var _dice := RandomNumberGenerator.new()

static var _last_hello := -100.0


## Puts a cat into the world; see the top of this file.
static func place(where, dir: Vector3, toward: Vector3, how := {}) -> Node3D:
	var one := new()
	one.world = where
	one._how = how
	one.player = where.player
	var under: Node3D = how.get("seat", how.get("on"))
	if under != null:
		under.add_child(one)
	elif how.get("parent") != null:
		var parent: Node3D = how["parent"]
		parent.add_child(one)
		one.global_transform = where.global_transform * Transform3D(where.planet.upright_basis(dir, toward), where.planet.ground_point(dir))
	else:
		where.stand(one, dir, toward)
	return one


## Lets several of them do something together; see cat_group.gd.
static func group(cats: Array, how := {}) -> Node:
	return Group.join(cats, how)


func _ready() -> void:
	_dice.randomize()
	add_to_group("interactable")
	if player == null and world != null:
		player = world.player
	cat_name = _how.get("name", "")
	lines = _how.get("lines", [])
	greets = _how.get("greets", true)
	pet = _how.get("pet", not _how.get("moves", false))
	_every = _how.get("every", _every)
	body = WalkingCat.new()
	if cat_name != "":
		body.voice = cat_name
	_dress()
	body.scale = Vector3.ONE * float(_how.get("size", 1.0))
	if _how.has("lies"):
		body.seat = "back"
		body.slope = _how["lies"]
	elif _how.get("seat") != null:
		body.seat = "peek" if _how.get("work", "") == "peek" else "chair"
	body.tool_colors = _how.get("tool", {})
	body.tool_kind = _how.get("thing", "ball")
	body.tool_place = _how.get("pot", _how.get("spot", Vector3.ZERO))
	_choices = ([_how.get("work", "")] + (_how.get("also", []) as Array)).filter(_can)
	# It has been at it for long already, and no two begin at the same moment.
	var first: String = work if work != "" else String(_how.get("work", ""))
	if Works.has(first) and _can(first):
		body.work = first
		work = first
	else:
		work = ""
		body.sitting = true
		body.rest = first if first in RESTS else "sit"
	add_child(body)
	_until = _dice.randf_range(_every.x, _every.y) * _dice.randf_range(0.3, 1.0)
	_glance_in = _dice.randf_range(2.0, 9.0)
	var moves: bool = _how.get("moves", false)
	if _how.get("seat") == null and _how.get("solid", true) and not moves:
		_make_solid(first == "lounge" or _how.has("lies"))
	if not moves:
		var dir: Vector3 = (global_position - (world as Node3D).global_position).normalized()
		if _how.get("seat") == null and _how.get("on") == null:
			add_to_group("keep_clear")
			set_meta("radius", 1.0)
			world.note_thing(dir, float(ROOM.get(Works.ALSO.get(first, first), 0.5)))
		if world.get("horizon") != null:  # (on the other planets the place that made it lets it rest: far/far_places.gd)
			world.horizon.watch(self, dir, 0.6, 1.5, true)


## True if it can do that where it is: nobody sweeps on a bench.
func _can(what: String) -> bool:
	if what == "":
		return true
	if not Works.has(what):
		if body.seat != "peek":
			return true
	elif body.seat in (Works.make(what).seats + [""] if what != "peek" else ["peek"]):
		return true
	push_warning("BusyCat: '%s' cannot be done on a seat (%s)" % [what, cat_name])
	return false


## She cannot walk through it, but the camera looks past it.
func _make_solid(lying: bool) -> void:
	solid = Node3D.new()
	add_child(solid)
	if lying:
		Decor.solid_box(solid, Vector3(0.24, 0.20, 0.52), Vector3(0.0, 0.10, 0.10))
	else:
		Decor.solid_cylinder(solid, 0.15, 0.55)
	for one in solid.find_children("*", "StaticBody3D", true, false):
		one.collision_layer = 4
		one.collision_mask = 0
		one.add_to_group("cat_body")


func _dress() -> void:
	var coat = _how.get("coat", {})
	if coat is String:
		coat = Cast.NAMED.get(coat, Cast.KEEPERS.get(coat, {}))
	if not (coat as Dictionary).has("fur") and not Cast.NAMED.has(cat_name):
		# One of the common coats, always the same one in the same place.
		var at := global_position
		Cast.dress(body, Cast.CROWD[absi(int(at.x * 7.3) + int(at.y * 3.1) + int(at.z * 5.7) + cat_name.hash() % 97) % Cast.CROWD.size()])
	Cast.dress(body, coat)
	Cast.dress(body, Cast.named(cat_name))
	var more: String = _how.get("gear", "")
	if more != "":
		body.gear = more if body.gear == "" else body.gear + "," + more


func _process(delta: float) -> void:
	_hello_in -= delta
	_pet_next -= delta
	if _look_for > 0.0:
		_look_for -= delta
		var at := _look_place
		if at == Vector3.INF and player != null:
			at = player.global_position + Planet.up(player.global_position) * 0.75
		body.watch_point = at
		body.watching = _look_for > 0.0
	if busy:
		return
	match _doing:
		AT_WORK:
			_mind_her(delta)
			if _choices.size() > 1:
				_until -= delta
				if _until <= 0.0 and _look_for <= 0.0:
					_until = _dice.randf_range(_every.x, _every.y)
					var others := _choices.filter(func(what: String) -> bool: return what != work and what != body.rest or work == "" and Works.has(what))
					if not others.is_empty():
						work = others[_dice.randi() % others.size()]
		TALKING:
			if cat_name == "" and not body.is_speaking():
				_go_on()
		GOING_HOME:
			if _way != null and _way.step(delta):
				_way = null
				_at_home()


## It sees her coming, says hello once, and looks up at her now and then.
func _mind_her(delta: float) -> void:
	if player == null or not greets:
		return
	var away := player.global_position.distance_to(global_position)
	_near = away < SEES
	if not _near or _asleep():
		return
	var now := Time.get_ticks_msec() * 0.001
	if _hello_in <= 0.0 and now - _last_hello > HELLO_APART and (group_of == null or group_of.may_greet(self)):
		_hello_in = HELLO_REST
		_last_hello = now
		_look_for = 4.0
		_look_place = Vector3.INF
		_glance_in = _dice.randf_range(7.0, 14.0)
		body.greet()
		return
	_glance_in -= delta
	if _glance_in <= 0.0 and away < SEES * 0.8:
		_glance_in = _dice.randf_range(7.0, 16.0)
		_look_for = _dice.randf_range(1.2, 2.2)
		_look_place = Vector3.INF


func _asleep() -> bool:
	return (work == "" and body.rest == "sleep") or (body._doing != null and body._doing.act in ["nap", "nod"])


## Takes up a work or a way to rest, and tells which work it is ("": it rests).
func _do(what: String) -> String:
	if Works.has(what) and _can(what):
		body.work = what
		body.sitting = false
		return what
	body.work = ""
	body.sitting = true
	body.rest = what if what in RESTS else String(_how.get("rest", "sit"))
	return ""


## Rests like this: "sit", "loaf", "sleep", "wash", "stretch".
func rest(how := "sit") -> void:
	work = how


func pause(seconds: float) -> void:
	body.pause(seconds)


func greet() -> void:
	body.greet()


func say(text: String, seconds := 2.4) -> void:
	body.say(text, seconds)


## Turns its eyes and its head to a place in the world for a while (Vector3.INF: to her).
func look_at_place(where: Vector3, seconds := 2.0) -> void:
	_look_place = where
	_look_for = seconds


# ------------------------------------------------------------ the button

func reach_distance(from: Vector3) -> float:
	if busy or _doing != AT_WORK or (lines.is_empty() and not pet):
		return INF
	var away := from.distance_to(body.global_position)
	return away + OTHERS_FIRST if away < TALK_NEAR else INF


func _would_pet() -> bool:
	return pet and (lines.is_empty() or _pet_next > 0.0)


func prompt() -> String:
	if _would_pet():
		return "[E]  Silitä"
	return "[E]  Juttele (%s)" % cat_name if cat_name != "" else "[E]  Juttele"


func interact(who: Node) -> void:
	if _doing != AT_WORK or busy:
		return
	if _would_pet():
		_pet_next = 0.0
		_come_to(who)
	else:
		_talk()


## Says one of its lines, not the one it said last.
func _talk() -> void:
	var i := _dice.randi() % lines.size()
	if lines.size() > 1 and i == _last_line:
		i = (i + 1) % lines.size()
	if _last_line < 0:
		i = 0  # the first one first
	_last_line = i
	_pet_next = 12.0
	_look_place = Vector3.INF
	called.emit("talk")
	Sfx.play("meow", -4.0, _dice.randf_range(0.95, 1.2))
	if cat_name == "":
		var long := 1.6 + String(lines[i]).length() * 0.055
		body.say(lines[i], long)
		_look_for = long + 0.3
		body.pause(long)
		_doing = TALKING
		return
	var hud := get_tree().root.find_child("Hud", true, false)
	if hud == null:
		return
	_doing = TALKING
	_look_for = 600.0
	body.pause(600.0)
	hud.say(cat_name, [lines[i]], _talked)


func _talked() -> void:
	if _doing == TALKING:
		_go_on()
	_look_for = 0.6
	if body._doing != null:
		body._doing.go_on(0.5)


## It has time again for whatever it is to do now.
func _go_on() -> void:
	_doing = AT_WORK
	if _new_work:
		_new_work = false
		work = work


## It puts its work away and comes to be stroked.
func _come_to(who: Node) -> void:
	_doing = WITH_HER
	_hello_in = HELLO_REST
	_look_for = 0.0
	called.emit("pet")
	body.work = ""
	body.sitting = false
	_be_solid(false)
	_petting = Stroking.start(who, body, _petted)


func _petted() -> void:
	_petting = null
	if not is_inside_tree() or _doing != WITH_HER:
		return
	_pet_next = 0.0
	_doing = GOING_HOME
	body.watching = false
	_way = CatWay.new(body, global_transform, 0.8)


func _at_home() -> void:
	body.transform = Transform3D(Basis.from_scale(body.scale), Vector3.ZERO)
	body.pace = 0.0
	body.spin = 0.0
	_doing = AT_WORK
	_be_solid(true)
	work = work if work != "" else String(body.rest)
	_until = maxf(_until, 12.0)


func _be_solid(on: bool) -> void:
	if solid != null:
		for one in solid.find_children("*", "StaticBody3D", true, false):
			one.collision_layer = 4 if on else 0


## The horizon lets it rest while it is out of sight. If it was on its way, it is at home then.
func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED and body != null and _doing in [GOING_HOME, WITH_HER] and is_inside_tree():
		if _petting != null and is_instance_valid(_petting):
			_petting.done = Callable()
			_petting.stop()
			_petting = null
		_way = null
		_at_home()
