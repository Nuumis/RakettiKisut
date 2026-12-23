extends Node3D
## The lake of the home planet, the summer of a Finnish child: the beach where the road from the village ends, a jetty with
## a diving tower, a rowing boat, an islet with a lighthouse, and the camp on the other shore.
## (home_planet.gd LAKE_AT, BEACH_AT, ISLET_AT and CAMP_AT. What stands here is in scripts/lake/, its models in models/lake.py.)
##
## Everything is measured round the middle of the lake: shore(degrees, metres) with 0 to the east, 90 south, 180 west, 270 north;
## the water's edge is at about 12.3 metres, the top of the bank at 13. What is where:
##     200-240  the beach (beach.gd); the road comes down to it at 217
##     248      the jetty begins, with a bend, and the diving tower goes on from its end (tower.gd), the boat beside it (row_boat.gd)
##     270      the river comes in
##      45      the islet, 4.2 metres from the middle (islet.gd)
##     347      the camp, 21 metres away (camp.gd)
##     60-120   the fishing contest (fishing_contest.gd, its MIDDLE)
##      12      the sauna, with a jetty of its own (sauna.gd)
##     346      the canoe on the water beside that jetty (canoe.gd, the rowing boat made otherwise)
##     313      here they skip stones (games/stones.gd), from (9, -9.6) toward (-10, 8): between the tower and the judges' raft and past
##              the islet the water is kept open, about a metre and a half to each side
##     154      an old punt in the reeds, a nest at 161, a bench at 170 (shore.gd: what stands on the way round, and the bathing raft)
##     141      the river goes out; a plank bridge over it
##
## home_planet.gd makes this part, sets `world` and adds it to the world.
##
## What is not seen at once (the cats, what is in the sauna and in the tent, the surf) is made just after the start, piece by piece: later().
## It is never night here (the sun stands over the village and the lake), but lamps and fires look right in the dark: test stage "night_...".

const Props := preload("res://scripts/props.gd")
const Planting := preload("res://scripts/planting.gd")
const WaterMarks := preload("res://scripts/water_marks.gd")
const Beach := preload("res://scripts/lake/beach.gd")
const Tower := preload("res://scripts/lake/tower.gd")
const RowBoat := preload("res://scripts/lake/row_boat.gd")
const Canoe := preload("res://scripts/lake/canoe.gd")
const Islet := preload("res://scripts/lake/islet.gd")
const Gulls := preload("res://scripts/lake/gulls.gd")
const Sauna := preload("res://scripts/lake/sauna.gd")
const Camp := preload("res://scripts/lake/camp.gd")
const Shore := preload("res://scripts/lake/shore.gd")
const Steam := preload("res://scripts/lake/steam.gd")
const Surf := preload("res://scripts/lake/surf.gd")

const LilyPads := preload("res://scripts/lily_pads.gd")

## The jetty, and where the tower on its end looks; metres east and south of the middle of the lake.
const JETTY := [Vector2(-5.9, -12.3), Vector2(-4.7, -8.9), Vector2(-3.0, -7.6)]
const DIVE_TO := Vector2(6.6, -3.9)
const RAFT := Vector2(9.0, -5.3)
const MOORING := Vector2(-6.75, -9.3)
const CANOE := Vector2(10.75, -2.55)
const SAUNA := [12.0, 17.3]  # degrees, metres
const BRIDGE := [Vector2(-12.2, 5.9), Vector2(-7.4, 12.4)]

var world
var marks: WaterMarks
var plants: Planting
var jetty: Node3D
var tower: Tower
var boat: RowBoat
var canoe: Canoe
var islet: Islet
var beach: Beach
var gulls: Gulls
var sauna: Sauna
var steam: Steam
var way_round: Shore
var camp: Camp
var beside: Array = []  # what of the lake stands in the world itself, not in this


func at(place: Vector2) -> Vector3:
	return world.around(world.LAKE_AT, place)


func shore(degrees: float, metres: float) -> Vector3:
	return world.around(world.LAKE_AT, Vector2.from_angle(deg_to_rad(degrees)) * metres)


func _ready() -> void:
	var began := Time.get_ticks_usec()
	_lap_at = began
	var first: int = world.get_child_count()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4611
	marks = WaterMarks.new()
	add_child(marks)
	plants = Planting.new()
	plants.name = "LakePlants"
	plants.world = world
	add_child(plants)
	jetty = Props.jetty(world, [at(JETTY[0]), at(JETTY[1])], at(JETTY[2]), 1.4, {"head": 1.5})
	_lap("jetty")
	_build_tower()
	_lap("tower")
	_build_boat()
	_lap("boat")
	beach = _part(Beach.new())
	beach.side = self
	beach.build(plants, rng)
	_lap("beach")
	var surf := Surf.new()
	add_child(surf)
	later(surf.lay.bind(world, self, 183.0, 241.0))
	_lap("surf")
	_build_sauna()
	_lap("sauna")
	canoe = Canoe.new()
	canoe.world = world
	canoe.marks = marks
	canoe.mooring = at(CANOE)
	canoe.mooring_toward = at(CANOE + Vector2(-6.0, 0.4))
	canoe.obstacles = boat.obstacles
	canoe.landings = boat.landings
	canoe.other = boat
	boat.other = canoe
	add_child(canoe)
	_lap("canoe")
	camp = _part(Camp.new())
	camp.steam = steam
	camp.side = self
	camp.build(plants, rng)
	_lap("camp")
	way_round = _part(Shore.new())
	way_round.side = self
	way_round.marks = marks
	way_round.build(plants, rng)
	_lap("way")
	boat.obstacles.append([at(Shore.HOP), 1.45])
	boat.obstacles.append([shore(154.0, 11.9), 1.3])
	islet = _part(Islet.new())
	islet.marks = marks
	islet.boat = boat
	islet.side = self
	gulls = _part(Gulls.new())
	islet.gulls = gulls
	islet.build(plants, rng)
	_lap("islet")
	for post: int in [1, 4]:
		if post < jetty.posts.size():
			gulls.perches.append(jetty.posts[post])
	var level: float = world.planet.water_level
	gulls.perches.append(world.planet.ground_point(shore(186.0, 12.9)))
	gulls.perches.append(world.planet.ground_point(shore(219.0, 12.6)))
	gulls.perches.append(at(Vector2(5.95, 2.1)) * maxf(level + 0.1, world.planet.height(at(Vector2(5.95, 2.1))) + 0.3))
	gulls.perches.append(tower.to_global(Vector3(-0.86, Tower.HIGH + 0.84, -Tower.BACK + 0.10)))
	later(gulls.add.bind(3))
	gulls.chips = beach.chips
	Props.jetty(world, at(BRIDGE[0]), at(BRIDGE[1]), 1.15)
	# On the sand and beside the road that comes down to it one sees the water, not the tall weeds of the country round it.
	for open: Array in [[216.0, 17.0, 7.0], [217.0, 23.0, 4.5], [241.0, 17.0, 4.6], [196.0, 15.0, 4.0], [74.0, 14.6, 4.2], [98.0, 14.4, 2.4]]:
		world.mown.append([shore(open[0], open[1]), open[2]])
	for bare: Array in [[209.0, 23.5, 3.4], [221.0, 22.0, 3.2], [215.0, 29.0, 2.6]]:
		world.note_thing(shore(bare[0], bare[1]), bare[2])  # (no tree of the wild between the road and the view over the water)
	world.hidden.append(["bottle", shore(128.0, 13.2)])
	_lap("rest")
	if Controls.testing or "--slowly" in OS.get_cmdline_user_args():
		print(_laps)
		_laps += "|"
		print("Lake: %.0f ms" % ((Time.get_ticks_usec() - began) / 1000.0))
	beside = world.get_children().slice(first)
	_rest_far_off.call_deferred(beside)
	set_meta(&"waiting", _waiting.size())  # (how many pieces come later; the test asks)


## Cats and small things of the lake are not drawn from far away: from the other end of the valley or from high up a cat is a few
## dots, and there are fifteen of them here.
func _rest_far_off(more: Array) -> void:
	for part: Node in get_children() + more:
		for shape: GeometryInstance3D in part.find_children("*", "GeometryInstance3D", true, false):
			var size := shape.get_aabb().size
			if not shape is MultiMeshInstance3D and shape.visibility_range_end == 0.0 and maxf(size.x, maxf(size.y, size.z)) < 2.2:
				shape.visibility_range_end = 40.0


var _laps := "Lake parts:"
var _lap_at := 0
var _waiting: Array[Callable] = []
var _came: Array = []
var _pictures := 0


func _lap(n: String) -> void:
	var now := Time.get_ticks_usec()
	_laps += " %s %.0f" % [n, (now - _lap_at) / 1000.0]
	_lap_at = now


## Something that is not seen at once, or a cat on a seat of its own: `piece` is made after the start, one in every third picture, so that
## the game begins sooner. (Tests, pictures and a game for two have it now.) It must not tell the world about things: the wild grows meanwhile.
func later(piece: Callable) -> void:
	if world.space == null or world.space.at_once():
		piece.call()
	else:
		_waiting.append(piece)


func _make_waiting() -> void:
	_pictures += 1
	if _pictures % 3 != 0 or not world.built:
		return
	var began := Time.get_ticks_usec()
	var before: int = world.get_child_count()
	(_waiting.pop_front() as Callable).call()
	_came.append_array(world.get_children().slice(before))
	if "--slowly" in OS.get_cmdline_user_args():
		_laps += " %.0f" % ((Time.get_ticks_usec() - began) / 1000.0)
	if _waiting.is_empty():
		_rest_far_off(_came)
		_came.clear()
		world.horizon.find_others()
		if "--slowly" in OS.get_cmdline_user_args():
			print("Lake, later:", _laps.get_slice("|", 1))


func _part(part: Node3D) -> Node3D:
	part.world = world
	add_child(part)
	return part


func _build_tower() -> void:
	tower = Tower.new()
	tower.world = world
	tower.marks = marks
	add_child(tower)
	var end: Transform3D = jetty.end()
	var up := end.basis.y
	var toward := at(DIVE_TO)
	var ahead := (toward - up * toward.dot(up)).normalized()
	tower.build(end.origin + ahead * 0.95, toward)
	tower.seat_judges(at(RAFT))


func _build_boat() -> void:
	boat = RowBoat.new()
	boat.world = world
	boat.marks = marks
	boat.mooring = at(MOORING)
	boat.mooring_toward = at(MOORING + Vector2(3.4, 9.7))
	for s: float in [0.6, 1.4, 2.2, 3.0, jetty.long * 0.6, jetty.long * 0.75, jetty.long]:
		var place: Vector3 = jetty.spot(minf(s, jetty.long)).origin.normalized()
		boat.obstacles.append([place, 1.5 if s >= jetty.long else 0.72])
		boat.landings.append(place)
	for metres: float in [1.5, 3.2, 4.4, 5.4]:
		boat.obstacles.append([(tower.global_transform * Vector3(0.0, 0.0, -metres)).normalized(), 1.05])
	boat.obstacles.append([at(RAFT), 1.45])
	for s: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		boat.obstacles.append([at(BRIDGE[0].lerp(BRIDGE[1], s)), 1.0])
	for pad: Vector2 in LilyPads.TO_ISLET:
		boat.obstacles.append([at(pad), 1.1])
	for bridge: Vector3 in world.bridges:
		if world.planet.arc(bridge, at(Vector2.ZERO)) < 40.0:
			boat.obstacles.append([bridge, 2.2])
	add_child(boat)


func _build_sauna() -> void:
	steam = Steam.new()
	add_child(steam)
	sauna = Sauna.new()
	sauna.steam = steam
	sauna.marks = marks
	sauna.side = self
	var place := shore(SAUNA[0], SAUNA[1])
	world.mown.append([shore(SAUNA[0], 14.0), 4.2])
	sauna.settle(world, place, shore(SAUNA[0], 4.0))
	var pier: Node3D = Props.jetty(world, sauna.to_global(Vector3(-0.85, 0.0, -4.25)).normalized(), at(Vector2(8.9, 0.1)), 1.2, {"head": 1.15})
	for s: float in [1.2, 2.2, 3.2, pier.long]:
		boat.obstacles.append([pier.spot(minf(s, pier.long)).origin.normalized(), 1.35 if s >= pier.long else 0.95])
	boat.landings.append(pier.spot(pier.long).origin.normalized())


func _process(delta: float) -> void:
	if not _waiting.is_empty():
		_make_waiting()
	if world.player != null and sauna.stands:
		sauna.follow(delta)
