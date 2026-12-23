extends Node3D
## The animals of one planet, and how they live together.
##
## Those that were asked for together are a group: they wander about their home, graze with their heads down while
## one of them keeps watch, drink at the water's edge, lie down in the sun and sleep close to each other. The
## little ones keep to their mother, and run off to play and back again. A fox trots past with somewhere to go,
## a squirrel runs up a tree and looks round its edge.
##
## They know her. Shy ones freeze when she comes running, and run a little way off if she comes too near; when she
## stands still or sits, the curious ones come closer to see who she is. She can pet all tame ones with □, and
## if what she has chosen to eat in the action bar suits the animal, □ gives it that instead: then it trusts her
## from then on (Game.extra["animal_friends"]), and comes along with her for a while.
##
## The animals have no physics: each is simply put on the ground (or the water)
## a little further along its way. What they look like is in critter.gd.
##
## A planet makes this, calls add_herd() for each group of animals, and adds it
## with world.gd's add_part().
##
## A new species needs no change here: its body script (critters/<species>.gd) may have these constants:
##   NAME := "poni"                        or {"cow": "lehmä", "calf": "vasikka"} when it serves several species
##   HABIT := ["ground", 1.0, 7.0]         where (ground, water, air), metres in a second, how far from home
##   VOICE := "moo"                        its sound in sfx.gd
##   FOOD := ["apple", "berries"]          what it eats from her hand: ids of treats.gd, or a word of FOODS
##   FLOAT := [0.7, 1.7]                   how high one in the air floats
##   FLIES := true                         takes off when she comes running
##   LIFE := {"graze": 4.0, "rest": 1.0}   what it likes to do (see LIVES), "shy", "lies" and so on

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Planet := preload("res://scripts/planet.gd")
const Critter := preload("res://scripts/critter.gd")
const Decor := preload("res://scripts/decor.gd")
const Clay := preload("res://scripts/clay.gd")
const Stroking := preload("res://scripts/stroking.gd")

## How each kind gets about: [where, speed in metres per second, how far from home it goes].
const HABITS := {
	"rabbit": ["ground", 1.5, 7.0], "fox": ["ground", 1.3, 10.0], "hedgehog": ["ground", 0.45, 5.0],
	"frog": ["ground", 0.9, 3.5], "duck": ["water", 0.55, 4.0], "bird": ["ground", 0.8, 6.0],
	"penguin": ["ground", 0.7, 6.0], "turtle": ["ground", 0.3, 5.0], "crab": ["ground", 0.8, 5.0],
	"ladybug": ["ground", 0.5, 5.0], "snail": ["ground", 0.16, 4.0], "deer": ["ground", 1.0, 10.0],
	"doe": ["ground", 1.0, 10.0], "fawn": ["ground", 1.3, 8.0], "crane": ["ground", 0.6, 6.0],
	"monkey": ["ground", 1.4, 8.0], "parrot": ["ground", 0.7, 7.0],
	"cube_sheep": ["ground", 0.8, 6.0], "cube_chick": ["ground", 0.7, 4.0], "cube_pig": ["ground", 0.9, 6.0],
	"capybara": ["ground", 0.5, 5.0], "seal": ["ground", 0.35, 3.0],
	"butterfly": ["air", 0.9, 5.0], "jelly": ["air", 0.35, 9.0], "dolphin": ["leap", 4.2, 0.0],
}
## How high above the ground the ones in the air float: from and to, in metres.
const FLOATS := {"butterfly": [0.7, 1.7], "jelly": [2.6, 7.5]}
## The sound each makes when it is petted.
const VOICES := {"bird": "chirp", "penguin": "chirp", "duck": "bark", "seal": "bark", "deer": "bleat", "doe": "bleat",
		"fawn": "bleat", "crane": "chirp", "fox": "bark", "frog": "plop", "monkey": "monkey", "parrot": "chirp", "cube_sheep": "bleat", "cube_chick": "chirp", "cube_pig": "bark"}
## These do not mind being petted.
const TAME := ["rabbit", "fox", "hedgehog", "frog", "duck", "bird", "penguin", "turtle", "crab", "ladybug", "snail",
		"deer", "doe", "fawn", "crane", "capybara", "seal", "monkey", "parrot", "cube_sheep", "cube_chick", "cube_pig"]
## What the words in FOOD mean.
const FOODS := {
	"berries": ["strawberry", "blueberry", "lingonberry", "raspberry"], "bread": ["bread", "bun", "sandwich"],
	"greens": ["carrot", "apple", "pea"], "sweet": ["bun", "cinnamon_bun", "cookie", "star_cookie", "pancake"],
}
## How each kind spends its days: how gladly it does each thing, and
##   shy     freezes when she comes running, and runs off a little way
##   rests   how it rests: "lie" or "sit"
##   alone   true: each goes its own way, they are no flock
const LIVES := {
	"rabbit": {"graze": 5.0, "stroll": 2.0, "rest": 2.0, "sleep": 1.0, "shy": true, "rests": "lie"},
	"fox": {"trot": 4.0, "rest": 2.0, "stroll": 1.0, "sleep": 1.5, "drink": 0.7, "rests": "sit", "alone": true},
	"deer": {"graze": 5.0, "stroll": 2.0, "rest": 2.0, "drink": 1.0, "shy": true, "rests": "lie"},
	"hedgehog": {"trot": 4.0, "graze": 3.0, "sleep": 1.0, "alone": true},
	"squirrel": {"climb": 5.0, "graze": 3.0, "stroll": 2.0, "shy": true, "alone": true, "rests": "sit"},
	"mouse": {"stroll": 3.0, "graze": 3.0, "rest": 1.0, "shy": true, "alone": true, "rests": "sit"},
	"badger": {"trot": 3.0, "graze": 4.0, "sleep": 1.5, "drink": 0.6, "alone": true},
	"bear": {"graze": 3.0, "stroll": 2.0, "rest": 2.0, "drink": 0.8, "sleep": 1.0, "shy": true, "rests": "sit"},
	"capybara": {"rest": 4.0, "graze": 3.0, "stroll": 1.0, "sleep": 1.5, "drink": 1.0, "rests": "lie"},
	"monkey": {"stroll": 4.0, "rest": 2.0, "alone": true},
	"sheep": {"graze": 6.0, "stroll": 1.5, "rest": 2.0, "sleep": 0.7, "rests": "lie"},
	"cow": {"graze": 6.0, "stroll": 1.0, "rest": 3.0, "drink": 0.8, "sleep": 0.5, "rests": "lie"},
	"pig": {"graze": 4.0, "stroll": 1.5, "rest": 2.5, "sleep": 1.5, "rests": "lie"},
	"pony": {"graze": 5.0, "stroll": 2.0, "rest": 0.6, "drink": 0.6, "rests": "lie"},
	"goat": {"stroll": 3.0, "graze": 3.0, "rest": 1.0, "rests": "lie"},
}
## What all others do.
const LIFE := {"stroll": 4.0, "graze": 3.0, "rest": 1.0, "rests": "sit", "alone": true}
## How long each of these goes on, in seconds: from, to.
const LASTS := {"stroll": [14.0, 26.0], "trot": [16.0, 30.0], "graze": [26.0, 50.0], "rest": [24.0, 45.0], "sleep": [40.0, 75.0], "drink": [14.0, 20.0], "climb": [22.0, 40.0]}
## The little ones, and whom they keep to.
const MOTHERS := {"fawn": ["doe", "deer"], "lamb": ["sheep"], "calf": ["cow"], "piglet": ["pig"]}
const PET_REACH := 1.9
## What reach_distance() says when there is an animal: just inside the reach of player.gd, so that all other things come first.
const LAST := 2.25
## They only move while she is at most this far away, in metres.
const AWAKE := 60.0
## A bird flies off when she comes this near, running.
const SCARED := 3.0
## She runs if she is quicker than this. Walking frightens nobody.
const RUNS := 5.6
## So many of those that walk are awake at a time (all within 13 metres of her are).
const MOST_AWAKE := 14


class Beast:
	var body: Critter
	var kind := ""
	var how := "ground"
	var home := Vector3.UP
	var place := Vector3.UP
	var goal := Vector3.UP
	var facing := Vector3.FORWARD
	var speed := 1.0
	var roam := 5.0
	var wait := 0.0
	var going := false
	var lift := 0.0
	var awake := true
	## The pool a water bird swims in: its middle and how far it may go from there.
	var pool_radius := 0.0
	## A bird in the air: how far along its flight it is (0 to 1), or -1 on the ground.
	var flight := -1.0
	var from := Vector3.UP
	var age := 0.0
	## Those it lives with, its number among them, its mother if it is a little one.
	var group: Group
	var number := 0
	var mother: Beast
	var called := ""            # its name in the list of her friends
	## What it is doing now, which of the group's doings that is, and for how long the present bit of it goes on.
	var doing := ""
	var part := -1
	var hurry := 1.0            # how much quicker than its own pace it goes
	var pace := 0.0
	var rise := 0.0             # it is still getting up
	var size := 0.4             # how long it is, about
	var shy := false
	var friend := false         # she has fed it: it is not afraid of her any more
	var fled := 0.0             # so long it does not run away again
	var visited := 0.0          # so long it does not come to look at her again
	var visiting := false
	var along := 0.0            # so long it still goes along with her
	var full := 0.0             # so long it is not hungry
	var dashes := 0             # how many more runs it does in its play
	var tip := 0.0              # how steep the ground is under it
	var aim: Array = []         # the trunk it is running to
	## On a tree: [the trunk's foot, the way it stands, how thick it is, how high it can go], how high it is, on which side, how it goes.
	var tree: Array = []
	var high := 0.0
	var side := 0.0
	var climbs := 0             # 1 up, -1 down, 0 it sits and looks
	var hay := 0.0              # (maatila) so long there is hay for it at `hay_at`, and where it stands to eat it
	var hay_at := Vector3.ZERO
	var hay_from := Vector3.ZERO


## Animals that live together.
class Group:
	var kind := ""
	var members: Array[Beast] = []
	var middle := Vector3.UP
	var home := Vector3.UP
	var roam := 5.0
	var doing := ""
	var part := 0
	var left := 0.0
	var guard := 0
	var water = null            # where they drink: null not looked for yet, Vector3.ZERO there is none
	var life := {}


## Set by the planet before this is added to it.
var world

var beasts: Array[Beast] = []

var _planet: Planet
var _rng := RandomNumberGenerator.new()
var _nearest: Beast
var _look_round := 0
var _planned: Array = []
var _called := {}               # how many there are at each place already
var _groups: Array[Group] = []
## What she does: how fast she goes, and how long she has been standing still.
var _rush := 0.0
var _still := 0.0
var _tick := 0
var _awake := AWAKE
## The one that eats from her hand: {"beast", "id", "time", "pose"}.
var _meal := {}
var _shown := 0.0               # so long the camera still stays there, to see how glad it is
var _meal_view := Transform3D.IDENTITY   # where the camera is then


## Asks for `count` animals of one kind. `variants` are the coats to pick from.
## Without a `home` each gets a place of its own somewhere on the planet.
func add_herd(kind: String, count: int, variants: Array, home := Vector3.ZERO, spread := 4.0) -> void:
	_planned.append([kind, count, variants, home, spread])


func _ready() -> void:
	_know_pens()  # (maatila)
	add_to_group("interactable")
	_planet = world.planet
	_rng.seed = 4242
	# (On a planet that is built while she already plays elsewhere, one herd now and then: the first of each kind takes a while.)
	var slowly: bool = world.space != null and world.space.slowly
	for plan in _planned:
		_settle_herd(plan[0], plan[1], plan[2], plan[3], plan[4])
		if slowly:
			for k in 4:
				await get_tree().process_frame
	for b in beasts:
		if MOTHERS.has(b.kind):
			_find_mother(b)


func _find_mother(b: Beast) -> void:
	var best := 16.0
	for other in beasts:
		if other.kind in MOTHERS[b.kind] and _planet.arc(other.place, b.place) < best:
			best = _planet.arc(other.place, b.place)
			b.mother = other


func _settle_herd(kind: String, count: int, variants: Array, home: Vector3, spread: float) -> void:
	var habit: Array = Critter.fact(kind, "HABIT", HABITS.get(kind, ["ground", 0.8, 5.0]))
	var floats: Array = Critter.fact(kind, "FLOAT", FLOATS.get(kind, []))
	var life: Dictionary = LIVES.get(Critter.KIN.get(kind, kind), Critter.fact(kind, "LIFE", LIFE))
	var g: Group
	var friends: Array = Game.extra.get("animal_friends", [])
	# What they are called in the list of her friends: by where they live, so that new herds elsewhere change nothing.
	var called := "%s/%s/%s" % [world.title, kind, "free" if home == Vector3.ZERO else "%d,%d,%d" % [roundi(home.x * 40.0), roundi(home.y * 40.0), roundi(home.z * 40.0)]]
	var before: int = _called.get(called, 0)
	_called[called] = before + count
	for i in count:
		var b := Beast.new()
		b.kind = kind
		b.how = habit[0]
		b.speed = habit[1] * _rng.randf_range(0.85, 1.15)
		b.roam = habit[2]
		b.age = _rng.randf() * 20.0
		# Those that go alone are a group of one; a flock that is let loose on the whole planet lives in threes.
		if g == null or life.get("alone", false) or home == Vector3.ZERO and g.members.size() >= 3:
			g = Group.new()
			g.kind = kind
			g.life = life
			g.roam = habit[2]
			g.left = _rng.randf_range(0.0, 8.0)
			_groups.append(g)
		var spot := _find_home(b, home, spread) if home != Vector3.ZERO or g.members.is_empty() else _find_home(b, g.home, 2.5)
		if spot == Vector3.ZERO:
			continue
		b.home = spot
		b.place = spot
		b.goal = spot
		b.wait = _rng.randf_range(0.5, 6.0)
		b.facing = spot.cross(Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn())).normalized()
		if not floats.is_empty():
			b.lift = _rng.randf_range(floats[0], floats[1])
		if g.members.is_empty():
			g.home = spot
			g.middle = spot
		b.group = g
		if not _pens.is_empty() and _pen_of(spot) >= 0:
			g.roam = minf(g.roam, b.roam)  # (maatila: and its herd neither)
		b.number = g.members.size()
		b.shy = g.life.get("shy", false)
		b.called = "%s/%d" % [called, before + i]
		b.friend = friends.has(b.called)
		g.members.append(b)
		b.body = Critter.new()
		b.body.species = kind
		b.body.variant = variants[i % variants.size()]
		add_child(b.body)
		if b.body.own != null and b.body.own.get("rig") != null:
			b.size = b.body.own.rig.leg
		beasts.append(b)
		_show(b)


## (maatila) Which of the world's paddocks (home_planet.gd `pens`) this place is in, or -1. Animals do not go through fences.
var _pens: Array = []   # [middle, cosine of how far it reaches, east, south, its corners seen from the middle]


func _know_pens() -> void:
	for ring: Array in world.get("pens") if world.get("pens") != null else []:
		var middle := Vector3.ZERO
		for corner: Vector3 in ring:
			middle += corner
		middle = middle.normalized()
		var east := middle.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		var south := middle.cross(east).normalized()
		var points := PackedVector2Array()
		var far := 1.0
		for corner: Vector3 in ring:
			points.append(Vector2(corner.dot(east), corner.dot(south)))
			far = minf(far, corner.dot(middle))
		_pens.append([middle, far, east, south, points])


func _pen_of(dir: Vector3) -> int:
	for i in _pens.size():
		var pen: Array = _pens[i]
		if dir.dot(pen[0]) >= float(pen[1]) and Geometry2D.is_point_in_polygon(Vector2(dir.dot(pen[2]), dir.dot(pen[3])), pen[4]):
			return i
	return -1


func _find_home(b: Beast, home: Vector3, spread: float) -> Vector3:
	if b.how == "water" or b.how == "leap":
		# `home` is the middle of the pool and `spread` how far from it they swim.
		b.pool_radius = spread
		return _near(home, spread * 0.7)
	# (maatila: who lives inside a fence wants no farther than its paddock is wide)
	var pen := _pen_of(home) if b.how == "ground" and home != Vector3.ZERO and not _pens.is_empty() else -1
	if pen >= 0:
		b.roam = minf(b.roam, acos(float(_pens[pen][1])) * _planet.ground_radius * 0.62)
	var best := Vector3.ZERO  # (if none is good enough, the one with the most ways out)
	var most := -1
	for attempt in 120:
		# (Where plants fill the place, it looks further and further out.)
		var dir := _near(home, spread * (1.0 + maxf(attempt - 40, 0.0) * 0.035)) if home != Vector3.ZERO else Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()).normalized()
		if b.how == "ground" and home != Vector3.ZERO and not _pens.is_empty() and _pen_of(dir) != _pen_of(home):
			continue
		if b.how == "air" or (world.may_walk(dir) and (home != Vector3.ZERO or world.is_free(dir, 9.0, 0.5))):
			if b.how == "air":
				return dir
			var ways := _ways_from(dir, b.roam)
			if ways >= 4:  # (puisto: was 3)
				return dir
			if ways > most:
				most = ways
				best = dir
	return best


## Into how many of eight directions one can walk away from there (it stops counting at four).
func _ways_from(dir: Vector3, roam: float) -> int:
	var ways := 0
	var out := dir.cross(Vector3(0.31, 0.2, 0.93)).normalized() * roam * 0.65 / _planet.ground_radius
	for k in 8:
		ways += int(_way_is_clear(dir, (dir + out.rotated(dir, k * TAU / 8.0)).normalized()))
		if ways >= 4:
			break
	return ways


## A random place within `metres` of `middle`.
func _near(middle: Vector3, metres: float) -> Vector3:
	var east := middle.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var bearing := _rng.randf() * TAU
	return _planet.offset_dir(middle, east, middle.cross(east).normalized(),
			Vector2(cos(bearing), sin(bearing)) * sqrt(_rng.randf()) * metres)


# ------------------------------------------------------------ petting

func reach_distance(from: Vector3) -> float:
	_nearest = null
	var best := PET_REACH
	for b in beasts:
		if not b.awake or b.flight >= 0.0 or b.how in ["air", "leap"] or not (TAME.has(b.kind) or b.body.own != null):
			continue
		# (Measured to its flank, not to its middle: a cow is longer than she is.)
		var distance := from.distance_to(b.body.global_position) - maxf(b.size - 0.35, 0.0) * 0.7
		if distance < best:
			best = distance
			_nearest = b
	# Anything else she can use there wins, however near the animal is.
	return LAST + best * 0.05 if _nearest != null and _meal.is_empty() else INF


func prompt() -> String:
	if _nearest == null:
		return ""
	var known := Critter.name_of(_nearest.kind)
	return ("[E]  Syötä (%s)" if food_for(_nearest) != "" else "[E]  Silitä (%s)") % known


func interact(_who: Node) -> void:
	reach_distance(world.player.global_position)
	if _nearest == null:
		return
	var food := food_for(_nearest)
	if food != "":
		feed(_nearest, food)
	else:
		pet(_nearest)


func pet(b: Beast) -> void:
	b.going = false
	b.wait = maxf(b.wait, 2.8)
	b.visiting = false
	if b.tree.is_empty():
		_rouse(b)
	_call(b, -4.0)
	heart(self, _over(b), _up_of(b))
	var player: Node3D = world.player
	player.face_toward(b.body.global_position)
	if b.tree.is_empty() and b.how == "ground" and b.body.own != null and b.body.own.has_method("brow") and not player.riding and player.girl.on_floor and _planet.cube_edge <= 0.0:
		_stroke(b)
	else:
		b.body.wiggle()
	b.along = maxf(b.along, _rng.randf_range(9.0, 14.0)) if b.friend or _rng.randf() < 0.5 else 0.0


## She holds out her hand, it puts its head into it, and she strokes it from the brow to behind the ears, twice.
## Then it shows how glad it is. (Told in _meal, like feeding: it comes to her in the same way.)
func _stroke(b: Beast) -> void:
	_drop_meal()
	var player: Node3D = world.player
	var rig = b.body.own.rig
	# (The big ones bow their heads: her hand must reach, and their noses are to stay out of her face.)
	var tall: float = rig.top.y - rig.mouth.y
	var mouth := clampf(rig.mouth.y, 0.02, maxf(0.57 - tall, 0.28))
	var crown := mouth + tall
	var kneels := crown < 0.46
	var pose := _hand_out.bind(kneels, clampf((0.20 - crown) / 0.14, 0.0, 1.0) if kneels else clampf((0.78 - crown) / 0.32, 0.0, 1.0))
	_meal = {"beast": b, "id": "", "time": 0.0, "pose": pose, "at": player.global_position, "eaten": false, "reach": 0.3, "high": mouth, "far": 0.40 - absf(rig.mouth.z - rig.top.z) * 0.5, "on": 0.0, "hand": Vector3.ZERO, "beat": 0}
	_shown = 0.0
	player.girl.hold_thing(Node3D.new())  # (an empty hand)
	player.girl.pose_as(pose, 0.3)
	player.rig.show_from(_beside_them.bind(1.0), 1.1, true)


const ONE_STROKE := 1.25

## Kneeling beside a small one, or bending a little toward a big one; her right hand on its head.
func _hand_out(_t: float, girl: Node3D, kneels: bool, low: float) -> Dictionary:
	if _meal.is_empty() or _meal["hand"] == Vector3.ZERO:
		return {}
	var on: float = _meal["on"]
	var up := Stroking.KNEEL if kneels else 0.0
	var lean := (lerpf(-0.12, -0.30, on) - 0.38 * low) if kneels else -0.05 - 0.26 * low * lerpf(0.5, 1.0, on)
	var arm: Array = Stroking.arm_to(girl, _meal["hand"], 1.0, lean, up)
	var at: Vector3 = girl.global_transform.affine_inverse() * (_meal["hand"] as Vector3)
	var glad: bool = on > 0.6
	var legs := [0.16, 0.16, 1.62, 1.62] if kneels else [0.0, 0.0, 0.0, 0.0]
	return {"pose": legs + [0.55 if kneels else 0.10, arm[0], 0.06, arm[1], 0.9 if kneels else 0.25, arm[2], 0.09, lean], "up": up,
			"head": Vector3(clampf((at.y - 0.80 - up) * 0.75, -0.42, 0.05) - lean * 0.3, clampf(-at.x * 0.6, -0.3, 0.3), 0.07 * sin(float(_meal["time"]) * 2.6) * on),
			"eyes": 1.0 if glad and int(float(_meal["time"]) / ONE_STROKE) % 2 == 1 and fposmod(_meal["time"], ONE_STROKE) > 0.45 else 0.0, "laugh": glad, "tail": 0.7}


## The hand on its way, picture by picture, once its head is there.
func _go_on_stroking(b: Beast, delta: float) -> void:
	var own = b.body.own
	var time: float = _meal["time"]
	var up := _up_of(b)
	var t := fposmod(time - 0.35, ONE_STROKE)
	var strokes := 2.0 * ONE_STROKE + 0.35
	var on := smoothstep(0.15, 0.45, time) * (1.0 - smoothstep(strokes, strokes + 0.3, time))
	# Over its head slowly, and back to the brow through the air.
	var s := smoothstep(0.05, ONE_STROKE * 0.70, t)
	var touch := smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(ONE_STROKE * 0.70, ONE_STROKE * 0.80, t))
	if t > ONE_STROKE * 0.76:
		s = 1.0 - smoothstep(ONE_STROKE * 0.76, ONE_STROKE, t)
	own.stroked = s
	own.stroke_press = touch * on
	var spot: Vector3 = own.brow(s).origin + up * (0.018 + 0.05 * (1.0 - touch))
	_meal["hand"] = (_meal["hand"] as Vector3).lerp(spot, 1.0 - exp(-13.0 * delta))
	_meal["on"] = on
	var beat := int((time - 0.35 + ONE_STROKE * 0.5) / ONE_STROKE)
	if beat > int(_meal["beat"]) and beat < 3:
		_meal["beat"] = beat
		Sfx.paws("cat_pet", -10.0, randf_range(0.9, 1.1))
		if beat == 2:
			heart(self, _over(b), up)
	if time > strokes + 0.35:
		own.stroke_press = 0.0
		b.body.wiggle()
		var long: float = own.long_of(own.happy)
		b.wait = maxf(b.wait, long + 0.3)
		_drop_meal(clampf(long - 0.3, 1.0, 3.2))


func _over(b: Beast) -> Vector3:
	var top := 1.6 if b.kind in ["deer", "doe", "crane"] else (1.15 if b.kind == "monkey" else 0.75)
	if b.body.own != null:
		top = b.body.own.top()
	return b.body.global_position + (_up_of(b) if b.tree.is_empty() else b.body.global_basis.y) * top


func _up_of(b: Beast) -> Vector3:
	return _planet.up_at(b.body.global_position)


## Its own sound, and a low one for the big, a high one for the small.
func _call(b: Beast, volume := -6.0) -> void:
	var voice: String = Critter.fact(b.kind, "VOICE", VOICES.get(b.kind, "blip"))
	var high := 1.3 if MOTHERS.has(b.kind) else 1.0
	Sfx.play(voice if Sfx.has_sound(voice) else VOICES.get(b.kind, "blip"), volume, randf_range(0.92, 1.12) * high)


## It stops what it was doing and stands up.
func _rouse(b: Beast) -> void:
	if b.body.mood in ["sit", "lie", "sleep"]:
		b.rise = 1.4
	b.body.mood = ""


# ------------------------------------------------------------ eating from her hand

## The treat in her action bar, if this animal would like it now; else "".
func food_for(b: Beast) -> String:
	if b.full > 0.0 or b.how != "ground" or not b.tree.is_empty() or world.player.riding:
		return ""
	var likes: Array = Critter.fact(b.kind, "FOOD", [])
	var id := Game.treat_now()
	if id == "milk" and b.kind in SUCKLES:
		return id
	if id == "" or likes.is_empty():
		return ""
	for word: String in likes:
		if id == word or id in FOODS.get(word, []):
			return id
	return ""


## (maatila) These little ones drink milk from her bottle.
const SUCKLES := ["lamb", "calf", "piglet", "foal", "kid"]

## She holds `id` out to it. It comes, eats, and is her friend from then on. If she goes away before that, nothing is gone.
func feed(b: Beast, id: String) -> void:
	_drop_meal()
	_rouse(b)
	b.going = false
	b.visiting = false
	var player: Node3D = world.player
	player.face_toward(b.body.global_position)
	var mouth := _mouth_height(b)
	var pose := _hold_out.bind(clampf(1.0 - (mouth - 0.10) / 0.42, 0.0, 1.0), smoothstep(0.75, 1.0, mouth))
	_meal = {"beast": b, "id": id, "time": 0.0, "pose": pose, "at": player.global_position, "eaten": false, "reach": 0.3, "hand": Vector3.ZERO}
	if mouth < 0.24:
		# (To the small ones she holds it right down on the ground.)
		var up := _planet.up_at(player.global_position)
		var to: Vector3 = b.body.global_position - player.global_position
		to = (to - up * to.dot(up)).normalized()
		_meal["hand"] = player.global_position + to * 0.42 + up * maxf(mouth, 0.045) - to.cross(up) * 0.05
	var bottle := id == "milk"
	var food := Decor.held(id)
	player.girl.hold_thing(food, false)
	# A small one gets a small piece. Its mouth is to be at the food, not in her hand with the food through its head.
	var box := _box_of(food)
	var big: float = maxf(box.size.x, maxf(box.size.y, box.size.z))
	var head := 0.2
	if b.body.own != null and b.body.own.get("rig") != null:
		head = (b.body.own.rig.mouth - b.body.own.rig.rest[b.body.own.rig.head]).length()
	var piece := clampf(maxf(head * 0.75, 0.055) / maxf(big, 0.01), 0.25, 1.0)
	if bottle:
		_meal["bottle"] = 0.0
	# (And it is held in her fingertips, or her fist would hide it.)
	var out := 0.045 * (1.0 - piece)
	for part: Node3D in food.get_children():
		part.position.z -= out / piece
	food.scale = Vector3.ONE * piece
	_meal["food"] = food
	_meal["piece"] = piece
	_meal["before"] = clampf(-box.position.z * piece + out - 0.02, 0.0, 0.08)
	_shown = 0.0
	player.girl.pose_as(pose, 0.25)
	player.rig.show_from(_beside_them.bind(-1.0), 1.1, true)


## The camera while she feeds or strokes one: from the side of the hand that does it, near enough to see both faces.
func _beside_them(side: float) -> Transform3D:
	if _meal.is_empty():
		return _meal_view
	var b: Beast = _meal["beast"]
	var player: Node3D = world.player
	var up := _planet.up_at(player.global_position)
	var to: Vector3 = b.body.global_position - player.global_position
	to = (to - up * to.dot(up)).normalized()
	if not _meal.has("to"):
		_meal["to"] = to
	to = (_meal["to"] as Vector3).slerp(to, 0.05).normalized()
	_meal["to"] = to
	var tall := clampf(b.body.own.top() if b.body.own != null else 0.4, 0.3, 1.1)
	var middle: Vector3 = player.global_position + to * (0.22 + tall * 0.12) + up * (0.40 + tall * 0.08)
	var far := 1.05 + tall * 0.65
	var from := Vector3.ZERO
	if not _meal.has("way"):
		# From this side or the other, straight or a little from in front or behind, wherever nothing stands in the way:
		# not where a house is or a boat either, for not all of them is solid.
		_meal["way"] = Vector2(side, -0.10)
		var clear := false
		for careful: bool in [true, false]:
			for along: float in [-0.10, 0.55, -0.65]:
				for way: float in [side, -side]:
					from = _seen_from(middle, to, up, Vector2(way, along), far, tall)
					if not clear and _nothing_between(middle + up * 0.2, from) and not (careful and world.has_method("is_taken") and world.is_taken(from.normalized())):
						_meal["way"] = Vector2(way, along)
						clear = true
	from = _seen_from(middle, to, up, _meal["way"], far, tall)
	var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(middle + up * 0.2, from, 1))
	if not hit.is_empty():
		from = middle + ((hit["position"] as Vector3) - middle) * 0.85 + up * 0.15
	_meal_view = Transform3D(Basis(), from).looking_at(middle, up)
	return _meal_view


static func _seen_from(middle: Vector3, to: Vector3, up: Vector3, way: Vector2, far: float, tall: float) -> Vector3:
	return middle + (to.cross(up) * way.x + to * way.y).limit_length(1.0) * far + up * (0.20 + tall * 0.10)


func _nothing_between(a: Vector3, z: Vector3) -> bool:
	var ball := SphereShape3D.new()
	ball.radius = 0.2
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = ball
	ask.transform.origin = z
	ask.collision_mask = 5
	ask.exclude = [world.player.get_rid()]
	var space: PhysicsDirectSpaceState3D = world.player.get_world_3d().direct_space_state
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a, z, 1)).is_empty() and space.intersect_shape(ask, 1).is_empty()


## How big a thing is, with all its parts, as it stands by itself.
static func _box_of(thing: Node3D) -> AABB:
	var box := AABB()
	for part: Node in thing.find_children("*", "VisualInstance3D", true, false):
		var at := Transform3D.IDENTITY
		var up: Node = part
		while up != thing:
			at = (up as Node3D).transform * at
			up = up.get_parent()
		var its: AABB = at * (part as VisualInstance3D).get_aabb()
		box = its if box.size == Vector3.ZERO else box.merge(its)
	return box


func _mouth_height(b: Beast) -> float:
	var own = b.body.own
	return own.rig.mouth.y * 0.8 if own != null and own.get("rig") != null else 0.25


## Her left hand holds it out: she bends down for the small ones, and reaches up for those with antlers.
func _hold_out(_t: float, _girl: Node3D, low: float, tall: float) -> Dictionary:
	var down := smoothstep(0.0, 1.0, low)
	var at: Vector3 = _meal.get("hand", Vector3.ZERO)
	if at != Vector3.ZERO:
		var up := _planet.up_at(at)
		var lean := -0.34 - 0.36 * clampf((0.20 - (at.length() - _girl.global_position.length())) / 0.16, 0.0, 1.0)
		var arm: Array = Stroking.arm_to(_girl, at + up * 0.02, -1.0, lean, Stroking.KNEEL)
		return {"pose": [0.16, 0.16, 1.62, 1.62, arm[0], 0.45, arm[1], 0.08, arm[2], 0.9, 0.10, lean], "up": Stroking.KNEEL,
				"head": Vector3(-0.30 - lean * 0.3, 0.0, 0.0), "tail": 0.8, "laugh": _meal.get("eaten", false)}
	return {"pose": [1.25 * down, 0.25 * down, 2.0 * down, 1.35 * down, lerpf(1.32, 0.92, down) + 0.50 * tall, null, 0.12, null, 0.12, null, null, lerpf(-0.05, -0.26, down)],
			"up": -0.17 * down, "head": Vector3(-0.10 - 0.16 * down + 0.32 * tall, 0.0, 0.0), "tail": 0.8, "laugh": _meal.get("eaten", false)}


func _go_on_eating(delta: float) -> void:
	var b: Beast = _meal["beast"]
	var player: Node3D = world.player
	var girl: Node3D = player.girl
	# (She walks on when she wants to.)
	_meal["pushed"] = float(_meal.get("pushed", 0.0)) + delta if _wants_away() else 0.0
	if girl._posture != _meal["pose"] or player.riding or player.indoors or player.global_position.distance_to(_meal["at"]) > 0.7 or _meal["pushed"] > 0.12:
		_drop_meal()
		return
	var strokes: bool = _meal["id"] == ""
	# It comes to her hand: the mouth is to be where the food is.
	# (Where her hand is going to be, not where it is while she still bends down.)
	var hand: Vector3 = girl._own_l.global_position if _meal["hand"] == Vector3.ZERO else _meal["hand"]
	if strokes:
		var ahead: Vector3 = (b.body.global_position - player.global_position).normalized()
		hand = player.global_position + ahead * float(_meal["far"])
		if _meal["time"] <= 0.0:
			var low: float = float(_meal["high"]) + 0.10
			var out: Vector3 = player.global_position + ahead * 0.24 + _planet.up_at(player.global_position) * low
			_meal["hand"] = out if _meal["hand"] == Vector3.ZERO else (_meal["hand"] as Vector3).lerp(out, 1.0 - exp(-8.0 * delta))
	if _meal["time"] <= 0.0 and float(_meal.get("wait", 0.0)) < 0.5:
		var high := hand.length() - _planet.height(b.place) if _planet.cube_edge <= 0.0 else 0.4
		high = _meal.get("high", high)
		_meal["reach"] = b.body.own.reach_to(high) if b.body.own != null and b.body.own.has_method("reach_to") else b.size * 0.8 + 0.1
	var her := hand.normalized()
	var to := (her - b.place * her.dot(b.place)).normalized()
	var left := _planet.arc(her, b.place) - float(_meal["reach"]) - float(_meal.get("before", 0.0))
	_turn(b, to, delta * 1.4)
	var turned := b.facing.dot(to)
	if (absf(left) >= 0.03 or turned < 0.96 or float(_meal.get("wait", 0.0)) < 0.35) and _meal["time"] <= 0.0:
		# (It turns round first, and only then walks: nose to her, never tail to her.)
		var speed := minf(maxf(b.speed * 1.4, 0.8), absf(left) / delta) * signf(left) * clampf((turned - 0.5) * 2.0, 0.0, 1.0)
		_step_along(b, to, speed, delta)
		_meal["wait"] = float(_meal.get("wait", 0.0)) + delta
		if _meal["wait"] > 5.0:
			_meal["time"] = 0.01
		return
	b.body.pace = 0.0
	b.pace = 0.0
	_show(b)
	var before: float = _meal["time"]
	if _meal.has("bottle"):
		# (maatila: it sucks and sucks, and gulps.)
		_meal["time"] = before + delta * 0.58
		_meal["bottle"] += delta
		if not _meal["eaten"] and is_instance_valid(_meal["food"]):
			_meal["food"].position = Vector3(0.0, 0.004 * sin(_meal["bottle"] * 13.0), 0.010 * sin(_meal["bottle"] * 13.0))
			if fmod(_meal["bottle"], 0.42) < delta:
				Sfx.play("plop", -17.0, randf_range(1.35, 1.6))
	else:
		_meal["time"] = before + delta
	if strokes:
		if before <= 0.02:
			b.body.own.begin("petted")
		_go_on_stroking(b, delta)
		return
	if before <= 0.02:
		if b.body.own != null and b.body.own.has_method("begin") and b.body.own.get("rig") != null:
			b.body.own.begin("munch")
		else:
			b.body.wiggle()
	if not _meal["eaten"] and is_instance_valid(_meal["food"]) and not _meal.has("bottle"):
		# (Bite by bite.)
		_meal["food"].scale = Vector3.ONE * float(_meal["piece"]) * (1.0 if before < 0.35 else (0.75 if before < 0.65 else 0.5))
	if before < 0.95 and _meal["time"] >= 0.95:
		_meal["eaten"] = true
		Game.consume(_meal["id"])
		Sfx.play("crunch" if not _meal.has("bottle") else "pop", -9.0, randf_range(0.95, 1.2))
		girl.hold_thing(null)
	if before < 1.5 and _meal["time"] >= 1.5:
		var first := not b.friend
		b.friend = true
		b.full = 20.0
		b.along = 26.0
		var known: Array = Game.extra.get("animal_friends", [])
		if not known.has(b.called):
			known.append(b.called)
			Game.extra["animal_friends"] = known
			Game.save_game()
		_call(b)
		heart(self, _over(b), _up_of(b))
		if first:
			# Three hearts for a new friend, one after the other.
			for k: int in [1, 2]:
				get_tree().create_timer(0.22 * k).timeout.connect(func() -> void:
					if is_instance_valid(b.body):
						heart(self, _over(b) + world.rig.global_basis.x * (0.24 if k == 1 else -0.24) - _up_of(b) * 0.08, _up_of(b)))
	if _meal["time"] > 2.5:
		girl.celebrate()
		b.body.wiggle()
		b.wait = 1.6
		_drop_meal(1.2)


## The camera goes back behind her (unless somebody else has begun to show something).
func _look_back() -> void:
	_shown = 0.0
	var shot: Callable = world.player.rig._shot
	if shot.is_valid() and shot.get_object() == self:
		world.player.rig.stop_showing(0.9)


func _wants_away() -> bool:
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() > 0.35


## It is over. `stay`: so long the camera still looks at them.
func _drop_meal(stay := 0.0) -> void:
	if _meal.is_empty():
		return
	var girl: Node3D = world.player.girl
	if girl._posture == _meal["pose"]:
		girl.pose_as()
		if not _meal["eaten"]:
			girl.hold_thing(null)
	_shown = stay
	if stay <= 0.0:
		_look_back()
	(_meal["beast"] as Beast).wait = maxf((_meal["beast"] as Beast).wait, 1.0)
	_meal = {}


## A dart or a snowball has landed at `point`: whoever is right there gives a hop.
func surprise(point: Vector3) -> void:
	for b in beasts:
		if b.awake and b.flight < 0.0 and b.body.global_position.distance_to(point) < 1.1:
			if Critter.flies(b.kind):
				_take_wing(b)
				continue
			_rouse(b)
			b.body.wiggle()
			_call(b)


## A little heart that floats up and is gone.
static func heart(parent: Node3D, at: Vector3, up: Vector3) -> void:
	var h := Clay.still(null, "cat_heart")
	parent.add_child(h)
	h.global_position = at
	var camera := parent.get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_to(at) > 0.2:
		h.look_at(camera.global_position, up)
	var float_up := h.create_tween()
	float_up.tween_property(h, "global_position", at + up * 0.8, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	float_up.parallel().tween_property(h, "scale", Vector3.ONE * 0.05, 0.4).set_delay(0.7)
	float_up.tween_callback(h.queue_free)


# ------------------------------------------------------------ moving about

func _physics_process(delta: float) -> void:
	var player: Node3D = world.player
	var girl: Vector3 = player.global_position
	var indoors: bool = player.indoors
	_look_round = (_look_round + 1) % 30
	_tick += 1
	if _look_round == 0:
		_count_the_near(girl)
	_rush = lerpf(_rush, player.velocity.length() if not player.riding else 3.0, 0.2)
	_still = _still + delta if _rush < 0.5 and not indoors else 0.0
	for g in _groups:
		if g.members.size() > 0 and g.members[0].awake and g.members[0].how == "ground":
			g.left -= delta
			if g.left <= 0.0:
				_plan(g)
	if not _meal.is_empty():
		_go_on_eating(delta)
	elif _shown > 0.0:
		_shown -= delta
		if _shown <= 0.0 or _wants_away() or player.riding or indoors or player.velocity.length() > 1.0:
			_look_back()
	for i in beasts.size():
		var b := beasts[i]
		if i % 30 == _look_round:
			# Those far away rest, to save work.
			b.awake = not indoors and b.body.global_position.distance_to(girl) < (AWAKE if b.how != "ground" else _awake)
			b.body.set_process(b.awake)
		if not b.awake:
			continue
		if not _meal.is_empty() and _meal["beast"] == b:
			continue
		b.age += delta
		match b.how:
			"leap":
				_leap(b, delta)
			_:
				if b.flight >= 0.0:
					_fly(b, delta)
				else:
					var away := b.body.global_position.distance_to(girl)
					# Far away every third step is enough.
					if away < (14.0 if Controls.light else 25.0):
						_live(b, delta, away)
					elif (i + _tick) % 3 == 0:
						_live(b, delta * 3.0, away)


## Only so many of those that walk are awake at a time; those close to her always are.
func _count_the_near(girl: Vector3) -> void:
	var far := PackedFloat32Array()
	for b in beasts:
		if b.how == "ground":
			far.append(b.body.global_position.distance_to(girl))
	far.sort()
	var most := MOST_AWAKE if not Controls.light else 9
	_awake = clampf(far[most], 13.0, AWAKE) if far.size() > most else AWAKE


## How close two of them may come to each other.
func _room(b: Beast, other: Beast) -> float:
	return (b.size + other.size) * (0.62 if b.group == other.group or b.mother == other or other.mother == b else 0.85) + 0.08


## True if somebody else stands at that place, or is going there.
func _is_taken(b: Beast, spot: Vector3) -> bool:
	for other in beasts:
		if other != b and other.awake and other.how == "ground" and _planet.arc(spot, other.goal if other.going else other.place) < _room(b, other):
			return true
	return false


## Where this one walks, others stand: it goes round them, a little to the side. (All of it only near her.)
func _step_aside(b: Beast, delta: float) -> void:
	for other in beasts:
		if other == b or not other.awake or other.how != "ground" or other.place.dot(b.place) < 0.99 or not other.tree.is_empty():
			continue
		var room := _room(b, other)
		var away := b.place - other.place
		var far := away.length() * _planet.ground_radius
		if far < room and far > 0.001:
			var out := away.normalized()
			# (Past it, on the side where it is already, and never backwards.)
			out = (out - b.facing * minf(out.dot(b.facing), 0.0) * 0.6).normalized()
			var spot := (b.place + out * minf((room - far) * 3.0, 1.0) * delta / _planet.ground_radius).normalized()
			if world.may_walk(spot):
				b.place = spot


# (area elaimet2) The big lily leaves of the ponds and the lake, [where, metres]: those who swim go round them.
var _leaves: Array = []
var _leaves_known := false


## The leaf that is nearer than `more` metres to that spot of the water, or [].
func _leaf_at(spot: Vector3, more: float) -> Array:
	if not _leaves_known:
		_leaves_known = true
		var pads: Node = world.get_node_or_null("LilyPads")
		if pads != null:
			for leaf: Dictionary in pads._leaves:
				_leaves.append([_planet.to_local(leaf["node"].global_position).normalized(), leaf["size"]])
	for leaf: Array in _leaves:
		if _planet.arc(spot, leaf[0]) < leaf[1] + more:
			return leaf
	return []


## It has swum `step` metres straight toward its goal: past a leaf it slides along the edge instead.
func _round_the_leaves(b: Beast, step: float) -> void:
	var room := 0.22 + b.size * 0.4
	var leaf := _leaf_at(b.place, room)
	if leaf.is_empty():
		return
	var out: Vector3 = (b.place - leaf[0]).normalized()
	var along := out.cross(b.place).normalized()
	along *= signf(along.dot(b.goal - b.place) + 0.0001)
	var inside: float = leaf[1] + room - _planet.arc(b.place, leaf[0])
	if _planet.arc(b.goal, leaf[0]) < leaf[1] + room:
		b.goal = b.place  # (it wanted under the leaf: here is just as good)
	b.place = (b.place + (along * step + out * minf(inside, step * 1.6)) / _planet.ground_radius).normalized()


# ---- what a group does

## They finish what they are doing and begin something else, all together but not all at once.
func _plan(g: Group) -> void:
	var before := g.doing
	var all := 0.0
	var wishes := {}
	for what: String in LASTS:
		if g.life.has(what) and what != before:
			if what == "drink" and _water_of(g) == Vector3.ZERO or what == "climb" and _trees_near(g.home).is_empty():
				continue
			wishes[what] = g.life[what]
			all += wishes[what]
	var pick := _rng.randf() * all
	g.doing = before if before != "" else "stroll"
	for what: String in wishes:
		pick -= wishes[what]
		if pick <= 0.0:
			g.doing = what
			break
	g.left = _rng.randf_range(LASTS[g.doing][0], LASTS[g.doing][1])
	g.part += 1
	g.guard = _rng.randi() % maxi(g.members.size(), 1)
	if g.doing != "drink":
		for attempt in 5:
			var spot := _near(g.home, g.roam * 0.8)
			if world.may_walk(spot) and _way_is_clear(g.middle, spot):
				g.middle = spot
				break
	else:
		g.middle = _water_of(g)


## A place at the edge of the nearest water that they can walk straight to, or ZERO.
func _water_of(g: Group) -> Vector3:
	if g.water == null:
		g.water = Vector3.ZERO
		var best := g.roam * 1.6 + 4.0
		var out := g.home.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		for k in 20:
			var way := out.rotated(g.home, k * TAU / 20.0)
			var far := 0.0
			while far < best:
				var spot := (g.home + way * tan(far / _planet.ground_radius)).normalized()
				var bank := _planet.bank_distance(spot)
				if bank < 0.4:
					break
				if bank < 0.95:
					if world.may_walk(spot) and _way_is_clear(g.home, spot):
						best = far
						g.water = spot
					break
				# (No nearer than this can the water be; so the search goes in long strides.)
				far += maxf(bank - 0.7, 0.3)
	return g.water


## Which way the water is.
func _to_water(from: Vector3) -> Vector3:
	var east := from.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var best := INF
	var way := east
	for k in 8:
		var to := east.rotated(from, k * TAU / 8.0)
		var bank := _planet.bank_distance((from + to * 0.8 / _planet.ground_radius).normalized())
		if bank < best:
			best = bank
			way = to
	return way


## How far it is from there to where the water really begins (the sand goes on down under it a little way).
func _to_the_edge(from: Vector3, way: Vector3) -> float:
	var far := 0.0
	while far < 2.5 and _planet.water_depth((from + way * far / _planet.ground_radius).normalized()) < 0.015:
		far += 0.08
	return far


# ---- what one of them does

func _live(b: Beast, delta: float, away: float) -> void:
	var girl: Vector3 = world.player.global_position
	var asleep := b.body.mood == "sleep"
	b.fled = maxf(b.fled - delta, 0.0)
	b.visited = maxf(b.visited - delta, 0.0)
	b.along = maxf(b.along - delta, 0.0)
	b.full = maxf(b.full - delta, 0.0)
	b.hay = maxf(b.hay - delta, 0.0)
	b.body.watching = not asleep and away < (8.0 if b.size > 0.35 or b.shy else 4.5) and (not b.going or away < 3.0)
	if b.body.watching:
		b.body.watch_point = girl + _planet.up_at(girl) * 0.8
	if Critter.flies(b.kind) and away < SCARED and _rush > 5.0:
		_take_wing(b)
		return
	if not b.tree.is_empty():
		_on_tree(b, delta, away)
		return
	if b.how == "ground":
		if b.shy and not b.friend and _rush > RUNS and away < 7.5 and _she_comes(b) and _startle(b, away):
			pass
		elif b.along > 0.0 and away > 1.5 and not world.player.riding and _go_along(b, away):
			pass
		elif _still > 2.5 and away < 7.0 and b.visited <= 0.0 and b.along <= 0.0 and b.part >= 0:
			_come_to_look(b, away)
		if away < 0.85 + b.size * 0.8 and b.hurry < 2.0 and b.hay <= 0.0:  # (maatila: hay comes first)
			b.going = false  # she is right beside it: wait for her
			b.wait = maxf(b.wait, 1.0)
	if not b.going:
		b.pace = 0.0
		b.body.pace = 0.0
		b.wait -= delta
		if b.wait <= 0.0:
			_choose(b)
		if b.how != "ground":
			_show(b)
		return
	if b.rise > 0.0:
		# It gets up first.
		b.rise -= delta
		if b.body.own == null or not b.body.own.has_method("is_up") or b.body.own.is_up():
			b.rise = 0.0
		b.body.pace = 0.0
		return
	var flat := b.goal - b.place * b.goal.dot(b.place)
	var left := _planet.arc(b.place, b.goal)
	if left < 0.12 or flat.length() < 0.0001:
		_arrive(b)
		return
	var want := flat.normalized()
	if b.how != "ground":
		var step := minf(b.speed * delta, left)
		var was := b.place
		b.place = b.place.slerp(b.goal, clampf(step / left, 0.0, 1.0)).normalized()
		if b.how == "water":
			_round_the_leaves(b, step)
		b.body.pace = b.speed
		_turn(b, (b.place - was * b.place.dot(was)).normalized(), delta)
		_show(b)
		return
	var off := absf(b.facing.signed_angle_to(want, b.place))
	if left < 0.45 and off > 1.0:
		_arrive(b)
		return
	# It turns first and goes where its nose points; it starts softly and slows down before it stops.
	var top := b.speed * b.hurry
	var speed := top * clampf((cos(off) - 0.15) / 0.75, 0.0, 1.0) * clampf(left / (0.25 + top * 0.35), 0.25, 1.0)
	b.pace = move_toward(b.pace, speed, delta * (2.0 + top * 1.6))
	_turn(b, want, delta * clampf(0.75 + b.hurry * 0.35, 1.0, 2.2))
	_step_aside(b, delta)
	_step_along(b, want, b.pace, delta)


## One step ahead (`way`: where it wants to get). What stands in its way it walks round, if it can.
func _step_along(b: Beast, _way: Vector3, speed: float, delta: float) -> void:
	var was := b.place
	b.place = (b.place + b.facing * speed * delta / _planet.ground_radius).normalized()
	if not _pens.is_empty() and b.how == "ground" and _pen_of(b.place) != _pen_of(was):
		b.place = was  # a fence
		b.going = false
		b.wait = 0.6
	b.facing = (b.facing - b.place * b.facing.dot(b.place)).normalized()
	b.body.pace = absf(speed)
	_show(b)


func _arrive(b: Beast) -> void:
	b.going = false
	b.pace = 0.0
	b.body.pace = 0.0
	b.wait = _rng.randf_range(0.2, 0.9)
	if not b.aim.is_empty():
		_climb(b, b.aim)
		b.aim = []
	elif b.how != "ground":
		b.wait = _rng.randf_range(1.5, 7.0) if b.how != "air" else 0.3
	elif b.visiting:
		b.visiting = false
		b.wait = _rng.randf_range(5.0, 9.0)
		if _rng.randf() < 0.6 and b.group.life.get("rests", "") == "sit":
			b.body.mood = "sit"
	elif b.dashes > 0:
		b.wait = _rng.randf_range(0.0, 0.5)
	elif b.hay > 0.0:
		b.wait = 0.0


## (maatila) Somebody has put hay down at `spot`: whoever eats that and lives on this side of the fence comes and eats round it.
const EATS_HAY := ["cow", "calf", "sheep", "lamb", "goat", "kid", "foal"]

func serve(spot: Vector3, from: float, seconds: float) -> int:
	var guests: Array[Beast] = []
	var pen := _pen_of(spot)
	for b in beasts:
		if b.kind in EATS_HAY and _pen_of(b.place) == pen and _planet.arc(b.place, spot) < from:
			guests.append(b)
	guests.sort_custom(func(a: Beast, b: Beast) -> bool: return _planet.arc(a.place, spot) < _planet.arc(b.place, spot))
	var taken: Array[float] = []
	for b in guests:
		# Each from its own side, as near to where it comes from as there is room.
		var way := (b.place - spot * b.place.dot(spot)).normalized()
		var turn := 0.0
		var lips: float = maxf(-b.body.own.rig.mouth.z, 0.2) if b.body.own != null and b.body.own.get("rig") != null else b.size
		for k in 13:
			var by := (0.5 * ceilf(k / 2.0)) * (1.0 if k % 2 else -1.0)
			var angle := wrapf(_east_of(spot).signed_angle_to(way, spot) + by, -PI, PI)
			if world.may_walk((spot + way.rotated(spot, by) * (lips + 0.28) / _planet.ground_radius).normalized()) and taken.all(func(other: float) -> bool: return absf(wrapf(other - angle, -PI, PI)) > 0.85):
				turn = by
				taken.append(angle)
				break
		b.hay_from = (spot + way.rotated(spot, turn) * (lips + 0.28) / _planet.ground_radius).normalized()
		b.hay_at = spot
		b.hay = seconds * _rng.randf_range(0.85, 1.0)
		b.visiting = false
		b.along = 0.0
		b.going = false
		b.wait = _rng.randf_range(0.15, 0.7)
		if b.body.mood == "sleep":
			_rouse(b)
	if not guests.is_empty():
		_call(guests[0])
	return guests.size()


func _at_the_hay(b: Beast) -> bool:
	if _planet.arc(b.place, b.hay_from) > 0.3:
		if _planet.arc(b.place, b.hay_at) < 1.5 and not _way_is_clear(b.place, b.hay_from):
			b.hay_from = b.place  # (it stretches its neck)
		elif not (_set_off(b, b.hay_from, 2.3) or _set_off(b, _near(b.hay_from, 0.7), 2.3) or _set_off(b, _near(b.place, 2.0), 1.6)):
			b.wait = 0.4  # (something is in the way: it tries again)
			return true
		else:
			return true
	b.facing = (b.hay_at - b.place * b.hay_at.dot(b.place)).normalized()
	_show(b)
	if b.body.mood != "eat":
		b.body.mood = "eat"
		if _rng.randf() < 0.5:
			heart(world, _over(b), _up_of(b))
	b.wait = _rng.randf_range(3.0, 6.0)
	return true


func _turn(b: Beast, want: Vector3, delta: float) -> void:
	b.facing = (b.facing - b.place * b.facing.dot(b.place)).normalized()
	if want.length() > 0.5:
		var turn := b.facing.signed_angle_to(want, b.place)
		var quick := 3.5 if b.size < 0.3 else 2.6
		b.facing = b.facing.rotated(b.place, clampf(turn, -quick * delta, quick * delta))


## Off it goes. False if there is something in the way.
func _set_off(b: Beast, goal: Vector3, hurry := 1.0) -> bool:
	if b.how == "ground" and not _way_is_clear(b.place, goal):
		return false
	_rouse(b)
	b.aim = []
	b.goal = goal
	b.hurry = hurry
	b.going = true
	return true


## What it does next, now that it has nothing to do.
func _choose(b: Beast) -> void:
	b.wait = _rng.randf_range(1.0, 3.0)
	if b.how != "ground":
		b.goal = _near(b.home, b.roam if b.how != "water" else b.pool_radius)
		for attempt in 8:  # (area elaimet2: not under a big lily leaf, and not on the shore)
			if b.how != "water" or _planet.water_depth(b.goal) > 0.25 and _leaf_at(b.goal, 0.5).is_empty():
				break
			b.goal = _near(b.home, b.pool_radius)
		b.going = true
		return
	if b.hay > 0.0 and _at_the_hay(b):
		return
	var g := b.group
	if b.mother != null and _with_mother(b):
		return
	if g.doing == "":
		_plan(g)
	var fresh := b.part != g.part
	if fresh and b.part >= 0 and _rng.randf() < 0.6:
		# Not all at the same moment.
		b.part = g.part
		b.doing = "later"
		b.wait = _rng.randf_range(0.3, 4.0)
		return
	fresh = fresh or b.doing == "later"
	b.part = g.part
	b.doing = g.doing
	match g.doing:
		"stroll":
			b.body.mood = ""
			if fresh or _rng.randf() < 0.5:
				_set_off(b, _place_in(g, b, 1.4 + b.size * 2.0))
			else:
				b.wait = _rng.randf_range(2.0, 6.0)
		"trot":
			# With somewhere to go: from one end of its land to the other, a sniff, and on.
			if not _set_off(b, _near(b.home, b.roam * 1.35), 1.35 if b.size > 0.25 else 1.15):
				b.wait = 0.4
		"graze":
			if fresh and _planet.arc(b.place, g.middle) > 2.5 + b.size * 4.0:
				_set_off(b, _place_in(g, b, 1.0 + b.size * 2.4))
			elif b.number == g.guard and g.members.size() > 2 and b.shy:
				b.body.mood = "alert"
				b.wait = _rng.randf_range(4.0, 8.0)
				g.guard = _rng.randi() % g.members.size()
			elif b.body.mood == "eat" and _rng.randf() < 0.75:
				# A step on, to the next tuft.
				if not _set_off(b, (b.place + b.facing.rotated(b.place, _rng.randf_range(-0.8, 0.8)) * (0.35 + b.size * _rng.randf_range(0.9, 2.2)) / _planet.ground_radius).normalized(), 0.6):
					b.wait = 0.3
					b.facing = b.facing.rotated(b.place, 0.9)
					_show(b)
			else:
				b.body.mood = "eat"
				b.wait = _rng.randf_range(4.0, 10.0)
		"drink":
			if _planet.bank_distance(b.place) > 1.1 or fresh:
				var along := _to_water(g.middle).cross(g.middle).normalized()
				var spot := (g.middle + along * (b.number - (g.members.size() - 1) * 0.5) * (0.5 + b.size * 1.6) / _planet.ground_radius).normalized()
				if not _set_off(b, spot if world.may_walk(spot) else g.middle) and not _set_off(b, g.middle):
					# (Something is in the way: by its home, from where the way is known to be clear, or a little aside.)
					if _planet.arc(b.place, g.home) < 0.6 or not _set_off(b, g.home):
						if not _set_off(b, _near(b.place, 3.5)):
							b.wait = 0.5
			else:
				# (The last steps: until its lips reach the water. The small ones go right to the edge.)
				var to := _to_water(b.place)
				var lips: float = maxf(-b.body.own.rig.mouth.z, 0.3) if b.body.own != null and b.body.own.get("rig") != null else 0.5
				var dry := _to_the_edge(b.place, to) - lips
				if dry > 0.16 and b.body.mood != "drink":
					_rouse(b)
					b.goal = (b.place + to * dry / _planet.ground_radius).normalized()
					b.hurry = 0.7
					b.going = true
					return
				b.facing = to
				_show(b)
				b.body.mood = "drink"
				b.wait = _rng.randf_range(4.0, 7.0)
		"rest", "sleep":
			var how: String = "sleep" if g.doing == "sleep" else g.life.get("rests", "sit")
			if fresh and not g.life.get("alone", false):
				if _set_off(b, _place_in(g, b, 0.0)):
					return
			b.body.mood = how
			b.wait = _rng.randf_range(6.0, 12.0) if g.left > 6.0 else g.left + 0.1
			# One of them is awake a little longer, another gets up earlier.
			if how == "sleep" and b.shy and b.number == g.guard and g.members.size() > 1:
				b.body.mood = g.life.get("rests", "sit")
		"climb":
			_to_a_tree(b)


## Its place in the group: spread out over `wide` metres, or (0) close to each other, two and two.
func _place_in(g: Group, b: Beast, wide: float) -> Vector3:
	var east := g.middle.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var south := g.middle.cross(east).normalized()
	for attempt in 5:
		var at: Vector2
		if wide <= 0.0:
			var pair := b.number / 2
			at = Vector2.from_angle(pair * 2.4 + 0.4) * (0.0 if pair == 0 else 0.5 + b.size * 3.0)
			at += Vector2(0.24 + b.size * 0.62, 0.0) * (1.0 if b.number % 2 == 0 else -1.0)
		else:
			at = Vector2.from_angle(b.number * 2.4 + g.part + _rng.randf_range(-0.6, 0.6)) * wide * sqrt((b.number + _rng.randf_range(0.2, 0.9)) / maxf(g.members.size(), 1.0))
		var spot := _planet.offset_dir(g.middle, east, south, at)
		if world.may_walk(spot) and (attempt == 4 or not _is_taken(b, spot)):
			return spot
		wide = maxf(wide, 1.0) + 0.3 + b.size * 0.5
	return g.middle


# ---- the little ones

## Near its mother it does what she does; now and then it has to run. True if it knew what to do.
func _with_mother(b: Beast) -> bool:
	var m := b.mother
	var far := _planet.arc(b.place, m.place)
	var beside := (m.place + m.facing.cross(m.place).normalized() * (0.35 + m.size * 0.75) * (1.0 if b.number % 2 == 0 else -1.0) / _planet.ground_radius).normalized()
	if b.dashes > 0:
		b.dashes -= 1
		if b.dashes == 0:
			return _set_off(b, beside, 2.6)
		if _rng.randf() < 0.3 and b.body.own != null:
			b.body.wiggle()
			b.wait = 1.3
			return true
		if not _set_off(b, _near(m.place, 4.5), 3.2):
			b.wait = 0.2
		return true
	if far > 2.2 + m.size:
		return _set_off(b, beside, 1.8)
	if m.going:
		return _set_off(b, (beside + m.facing * 0.8 / _planet.ground_radius).normalized(), 1.2)
	if _rng.randf() < 0.28 and m.body.mood != "sleep":
		b.dashes = _rng.randi_range(3, 6)
		b.wait = 0.1
		return true
	b.body.mood = m.body.mood if m.body.mood in ["eat", "lie", "sleep", "drink"] and not (m.body.mood == "drink" and far > 1.0) else ""
	b.wait = _rng.randf_range(2.0, 6.0)
	return true


# ---- how they take her

## True if she runs toward it, or nearly.
func _she_comes(b: Beast) -> bool:
	var to: Vector3 = b.body.global_position - world.player.global_position
	return world.player.velocity.dot(to) > 0.35 * world.player.velocity.length() * to.length()


## It freezes; if she comes too near, it runs off a little way, and then it looks back.
func _startle(b: Beast, away: float) -> bool:
	if away < 3.6 and b.fled <= 0.0:
		if b.group.life.has("climb"):
			b.fled = 9.0
			if _to_a_tree(b, 3.0):
				return true
		var out: Vector3 = b.place - world.player.global_position.normalized()
		out = (out - b.place * out.dot(b.place)).normalized()
		for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
			var spot := (b.place + out.rotated(b.place, turn) * _rng.randf_range(4.5, 6.5) / _planet.ground_radius).normalized()
			if _set_off(b, spot, 3.0 if b.size < 0.3 else 3.6):
				b.fled = 9.0
				b.visiting = false
				b.rise = minf(b.rise, 0.25)
				return true
	if b.going and b.hurry > 2.0:
		return true
	b.going = false
	b.visiting = false
	if b.body.mood != "alert":
		b.body.mood = "alert"
	b.wait = maxf(b.wait, _rng.randf_range(1.4, 2.6))
	return true


## She stands still: who is that? It comes near enough to be petted, stops and looks up at her.
func _come_to_look(b: Beast, away: float) -> void:
	b.visited = _rng.randf_range(6.0, 14.0)
	if away < 1.9 or b.body.mood == "sleep" or _rng.randf() > (0.8 if b.friend else 0.45):
		return
	# (Not all of them, and never in a ring round her.)
	var guests := 0
	for other in b.group.members:
		guests += int(other.visiting or other != b and other.body.global_position.distance_to(world.player.global_position) < 2.0)
	if guests >= 2:
		return
	var her: Vector3 = world.player.global_position.normalized()
	var back := (b.place - her * b.place.dot(her)).normalized().rotated(her, _rng.randf_range(-0.5, 0.5))
	var spot := (her + back * (0.95 + b.size * 0.9) / _planet.ground_radius).normalized()
	if world.may_walk(spot) and _set_off(b, spot, 1.0):
		b.visiting = true
		b.visited = _rng.randf_range(22.0, 40.0)


## It has been petted or fed and comes along with her. False if it does not (any more).
func _go_along(b: Beast, away: float) -> bool:
	if away > 14.0 or _planet.arc(b.place, b.home) > maxf(b.roam * 2.5, 18.0):
		b.along = 0.0
		return false
	if away < 2.0 + b.size and not b.going:
		b.wait = maxf(b.wait, 0.4)
		return true
	if b.going and _tick % 12 != 0:
		return true
	var her: Vector3 = world.player.global_position.normalized()
	var back := (b.place - her * b.place.dot(her)).normalized()
	var spot := (her + back * (1.35 + b.size * 0.8) / _planet.ground_radius).normalized()
	if away < 2.1 + b.size:
		b.wait = maxf(b.wait, 0.4)
		return true
	var quick := clampf(maxf(_rush, away * 0.8), b.speed, minf(6.0, maxf(1.9 * sqrt(9.81 * b.size), b.speed))) / b.speed
	if world.may_walk(spot) and _set_off(b, spot, quick):
		return true
	# Something is in the way: round it, on one side or the other.
	var to := (her - b.place * her.dot(b.place)).normalized()
	for turn: float in [0.5, -0.5, 0.95, -0.95, 1.4, -1.4]:
		for part: float in [0.7, 0.4]:
			if _set_off(b, (b.place + to.rotated(b.place, turn * (1.0 if b.number % 2 == 0 else -1.0)) * away * part / _planet.ground_radius).normalized(), quick):
				return true
	b.wait = maxf(b.wait, 0.4)
	return true


# ---- up a tree

## Trunks that can be climbed near `dir`, each [dir, foot, axis, thick, high] (planting.gd tells them to the world).
func _trees_near(dir: Vector3, metres := 9.0) -> Array:
	var all = world.get("trunks")
	if all == null:
		return []
	var near := cos(metres / _planet.ground_radius)
	return (all as Array).filter(func(t: Array) -> bool: return dir.dot(t[0]) > near)


func _to_a_tree(b: Beast, hurry := 2.2) -> bool:
	var trees := _trees_near(b.place, 7.5)
	trees.sort_custom(func(one: Array, two: Array) -> bool: return b.place.dot(one[0]) > b.place.dot(two[0]))
	if trees.size() > 3 and hurry < 3.0:
		trees = [trees[_rng.randi() % mini(trees.size(), 5)]] + trees
	for t: Array in trees.slice(0, 4):
		var out := b.place - (t[0] as Vector3) * b.place.dot(t[0])
		if out.length() < 0.0001:
			out = b.facing
		# (The place beside a trunk is "taken": it goes to the edge of that and hops on.)
		if _planet.arc(b.place, t[0]) < 1.15:
			_climb(b, t)
			return true
		var spot: Vector3 = ((t[0] as Vector3) + out.normalized() * 1.0 / _planet.ground_radius).normalized()
		if _set_off(b, spot, hurry):
			b.aim = t
			return true
	return false


func _climb(b: Beast, t: Array) -> void:
	_rouse(b)
	b.going = false
	b.tree = t
	b.high = 0.05
	b.climbs = 1
	var axis: Vector3 = t[2]
	var out: Vector3 = b.body.global_position - t[1]
	out = (out - axis * out.dot(axis)).normalized()
	b.side = _east_of(axis).signed_angle_to(out, axis)
	b.wait = 0.0


static func _east_of(axis: Vector3) -> Vector3:
	return axis.cross(Vector3(0.31, 0.2, 0.93)).normalized()


func _on_tree(b: Beast, delta: float, away: float) -> void:
	var t := b.tree
	var axis: Vector3 = t[2]
	var most := minf(float(t[4]) * 0.72, 2.3)
	if b.climbs != 0:
		var speed := 1.5 if b.climbs > 0 else 0.9
		b.pace = move_toward(b.pace, speed, delta * 6.0)
		b.high += b.pace * b.climbs * delta
		b.side += delta * 0.9 * (1.0 if b.number % 2 == 0 else -1.0)
		b.body.pace = b.pace
		if b.climbs > 0 and b.high >= most:
			b.climbs = 0
			b.wait = _rng.randf_range(4.0, 10.0)
		elif b.climbs < 0 and b.high <= 0.03:
			# Down again: it goes on from the foot of the tree.
			b.tree = []
			b.pace = 0.0
			b.body.pace = 0.0
			var out := _east_of(axis).rotated(axis, b.side)
			b.place = (t[0] + out * (float(t[3]) + 0.95) / _planet.ground_radius).normalized()
			b.facing = (out - b.place * out.dot(b.place)).normalized()
			b.wait = _rng.randf_range(0.5, 2.0)
			b.body.mood = ""
			_show(b)
			return
	else:
		b.pace = 0.0
		b.body.pace = 0.0
		b.wait -= delta
		# It looks at her round the edge of the trunk, and keeps the tree between them.
		if away < 9.0:
			var her: Vector3 = world.player.global_position - t[1]
			her = (her - axis * her.dot(axis)).normalized()
			var hers := _east_of(axis).signed_angle_to(her, axis)
			var edge := hers + (1.35 if angle_difference(hers, b.side) > 0.0 else -1.35)
			var turn := clampf(angle_difference(b.side, edge), -delta * 1.6, delta * 1.6)
			b.side += turn
			b.body.pace = absf(turn) / delta * float(t[3]) if absf(turn) > delta * 0.4 else 0.0
		if b.wait <= 0.0 and not (away < 5.0 and _rush > RUNS):
			b.climbs = -1
	var radial := _east_of(axis).rotated(axis, b.side)
	# (Trunks grow thinner upward.)
	var thick := float(t[3]) * lerpf(1.0, 0.74, clampf(b.high / maxf(float(t[4]), 0.1), 0.0, 1.0))
	var ahead := axis if b.climbs >= 0 else -axis
	var hop := clampf(b.high / 0.25, 0.0, 1.0)
	b.body.transform = Transform3D(Basis.looking_at(ahead, radial), t[1] + axis * (b.high + 0.12 * hop) + radial * thick)


func _way_is_clear(from: Vector3, to: Vector3) -> bool:
	var steps := maxi(1, ceili(_planet.arc(from, to) / 0.8))
	# (One that stands in something, because she has built it there, may first walk out.)
	var free: bool = world.may_walk(from)
	var pen := _pen_of(from) if not _pens.is_empty() else -1
	for i in range(1, steps + 1):
		if not _pens.is_empty() and _pen_of(from.slerp(to, float(i) / steps).normalized()) != pen:
			return false
		if world.may_walk(from.slerp(to, float(i) / steps).normalized()):
			free = true
		elif free:
			return false
	return free


## Puts the body where the animal is.
func _show(b: Beast) -> void:
	var at: Vector3
	match b.how:
		"water":
			at = b.place * _planet.water_level
		"air":
			at = b.place * (maxf(_planet.height(b.place), _planet.ground_radius) + b.lift + sin(b.age * 0.7) * 0.3)
		_:
			at = _planet.ground_point(b.place)
	var up := _planet.up_at(at)
	if b.how == "air" and _planet.cube_edge > 0.0:
		at = _planet.ground_point(b.place)
		up = _planet.up_at(at)
		at += up * (b.lift + sin(b.age * 0.7) * 0.3)
	var facing := (b.facing - up * b.facing.dot(up)).normalized()
	var frame := Basis.looking_at(facing, up)
	if b.how == "ground" and _planet.cube_edge <= 0.0:
		# It stands as the ground slopes.
		var half := maxf(b.size * 0.7, 0.12)
		var rise := _planet.height(b.place + facing * half / _planet.ground_radius) - _planet.height(b.place - facing * half / _planet.ground_radius)
		b.tip = lerpf(b.tip, clampf(atan2(rise, half * 2.0), -0.45, 0.45), 0.25)
		frame = frame.rotated(frame.x, b.tip * 0.9)
	b.body.transform = Transform3D(frame, at)


# ---- a bird in the air

func _take_wing(b: Beast) -> void:
	for attempt in 8:
		var spot := _near(b.home, b.roam + 4.0)
		if world.may_walk(spot) and _planet.ground_radius * spot.angle_to(b.place) > 4.0:
			b.from = b.place
			b.goal = spot
			b.flight = 0.0
			b.going = false
			b.body.flying = true
			b.body.pace = 0.0
			Sfx.play("chirp", -10.0, randf_range(0.95, 1.3))
			return


func _fly(b: Beast, delta: float) -> void:
	var length := maxf(_planet.ground_radius * b.from.angle_to(b.goal), 1.0)
	b.flight = minf(b.flight + delta * 5.5 / length, 1.0)
	b.place = b.from.slerp(b.goal, b.flight).normalized()
	_turn(b, (b.goal - b.place * b.goal.dot(b.place)).normalized(), delta * 2.0)
	_show(b)
	b.body.global_position += _planet.up_at(b.body.global_position) * sin(b.flight * PI) * 3.2
	if b.flight >= 1.0:
		b.flight = -1.0
		b.body.flying = false
		b.wait = _rng.randf_range(2.0, 6.0)


# ---- a dolphin: swims round and round, and leaps out of the water now and then

func _leap(b: Beast, delta: float) -> void:
	var axis: Vector3 = b.home
	var east := axis.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var south := axis.cross(east).normalized()
	var round_it := _planet.ground_radius * sin(b.pool_radius / _planet.ground_radius)
	var angle := b.age * b.speed / round_it
	var out := b.pool_radius + 3.0 * sin(b.age * 0.21)
	b.place = _planet.offset_dir(axis, east, south, Vector2(cos(angle), sin(angle)) * out)
	var next := _planet.offset_dir(axis, east, south, Vector2(cos(angle + 0.02), sin(angle + 0.02)) * out)
	var ahead := (next - b.place * next.dot(b.place)).normalized()
	# One leap every few seconds; in between it is under water with its fin showing.
	var beat := fposmod(b.age, 5.0)
	var height := -0.45
	var tip := 0.0
	if beat < 1.3:
		height = -0.45 + sin(beat / 1.3 * PI) * 2.0
		tip = cos(beat / 1.3 * PI) * 0.9
		if beat < delta * 1.5 or beat > 1.3 - delta * 1.5:
			_planet.splash(b.place)
			if b.body.global_position.distance_to(world.player.global_position) < 25.0:
				Sfx.play("splash", -14.0)
	var frame := Basis.looking_at(ahead, b.place)
	frame = frame.rotated(frame.x, tip)
	b.body.transform = Transform3D(frame, b.place * (_planet.water_level + height))
