extends Node3D
## What there is at a station besides its platform: the house (or the shelter up on the bridge), the bell
## that calls the train, the cat who sells tickets, luggage, lamps. train.gd makes one for each station.
##
## Places are in the station's own metres, as in train.gd: x along the line, z across it (less than zero
## is the platform's side), and heights above the smooth height of the line.

const House := preload("res://scripts/rail/station_house.gd")
const Building := preload("res://scripts/building.gd")
const Clay := preload("res://scripts/clay.gd")
const Props := preload("res://scripts/props.gd")
const Clock := preload("res://scripts/props/clock.gd")
const Driver := preload("res://scripts/rail/driver.gd")
const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")

## Where the house stands: its front is this far from the line, and its door is so far along it.
const HOUSE_X := -3.05
const HOUSE_Z := -3.98
## Where the shelter of the high line stands.
const SHELTER_X := -2.35
const SHELTER_Z := -2.88

var train
var which := 0
var clerk: Driver
var bell: Node3D

var _high := false
var _floor := 0.14


func _ready() -> void:
	_high = train.raise > 0.0
	name = "Station%d" % which
	if _high:
		_shelter()
	else:
		_house()


## A node with its zero at (x, z) of the station on the platform's floor, its front (-Z) toward the line.
func _stand_at(node: Node3D, x: float, z: float, turn := 0.0) -> Node3D:
	var at: Vector3 = train._station_spot(which, x, z)
	var toward: Vector3 = train._station_spot(which, x, z + 1.0)
	node.transform = Transform3D(train._planet.upright_basis(at, toward) * Basis(Vector3.UP, deg_to_rad(turn)), at * (train._r + _floor))
	add_child(node)
	return node


func _house() -> void:
	var house := House.house()
	_stand_at(house, HOUSE_X, HOUSE_Z)
	house.add_to_group("keep_clear")
	house.set_meta("radius", 3.6)
	# The hands of the clock, on all four sides.
	for turn: float in [0.0, 90.0]:
		var hands := Clock.new()
		hands.face = [0.0, House.CLOCK_UP, House.TOWER_WIDE * 0.5 + 0.082, House.CLOCK_WIDE]
		hands.position = House.TOWER
		hands.rotation_degrees.y = turn
		house.add_child(hands)
	for lamp: Vector3 in House.LANTERNS:
		Props.shine(house, lamp + Vector3(0.0, -0.28, 0.0), 3.4)
	_bell(house, House.BELL)
	# The cat at the ticket window.
	clerk = Driver.new()
	clerk.kind = "station" if which == 0 else "station_night"
	clerk.look_target = train._player
	clerk.position = House.TICKETS + Vector3(0.0, 0.03, 0.27)
	house.add_child(clerk)
	clerk.scale = Vector3.ONE * 1.32
	var tickets := Tickets.new()
	tickets.station = self
	tickets.position = House.TICKETS + Vector3(0.0, 0.0, -0.3)
	house.add_child(tickets)
	# A bench under the canopy, tubs of flowers, the barrow with the luggage, a lamp at the end.
	var bench := Props.make("bench:cat")
	bench.position = Vector3(2.28, 0.0, -0.46)
	house.add_child(bench)
	var tub := Props.make("flower_pot:3")
	tub.position = Vector3(-0.62, 0.0, -0.30)
	house.add_child(tub)
	var barrow := Clay.still(self, "rail_barrow")
	remove_child(barrow)
	_stand_at(barrow, 3.25, -2.95, 14.0)
	_solid(barrow, Vector3(1.5, 0.9, 0.62), Vector3(0.1, 0.42, 0.0))
	_stand_at(Props.make("lamp"), 4.0, -3.3)
	_stand_at(Props.make("planter_box"), 1.95, -3.32)
	train.world.note_thing(train._station_spot(which, HOUSE_X, HOUSE_Z - 1.2), 3.2)
	_watch(HOUSE_X * 0.5, -3.4, 6.0, 7.2)


func _shelter() -> void:
	var shelter := House.shelter()
	_stand_at(shelter, SHELTER_X, SHELTER_Z)
	for lamp: Vector3 in House.SHELTER_LANTERNS:
		Props.shine(shelter, lamp + Vector3(0.0, -0.28, 0.0), 3.2)
	var bench := Props.make("bench")
	bench.position = Vector3(0.45, 0.02, 0.20)
	shelter.add_child(bench)
	var pot := Props.make("flower_pot:2")
	pot.position = Vector3(-1.05, 0.02, 0.25)
	shelter.add_child(pot)
	# The bell has a post of its own by the railing.
	var post := Node3D.new()
	_stand_at(post, 1.35, -3.42)
	var b := Building.new(3)
	b.crook = Vector4.ZERO
	b.room(1.0, 1.0, 0.0, 1.0)
	b.post_on(b.frame, Vector3.ZERO, 2.14, 0.15, Building.CORNER)
	b.cover(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.0)), Building.slope(Vector3(-0.32, 2.44, 0.02), Vector3(0.32, 2.44, 0.02), Vector3(-0.32, 2.12, -0.46), Vector3(0.32, 2.12, -0.46), 0.02, 0.0, 0.05), 0.55, House.SEA, {"each": 0.2, "rows": 3, "rafters": false})
	b.cover(Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), Building.slope(Vector3(-0.32, 2.44, 0.02), Vector3(0.32, 2.44, 0.02), Vector3(-0.32, 2.20, -0.32), Vector3(0.32, 2.20, -0.32), 0.02, 0.0, 0.05), 0.4, House.SEA, {"each": 0.2, "rows": 2, "rafters": false})
	b.solids.clear()
	b.solid_post(b.frame, 0.1, 2.1)
	post.add_child(b.finish())
	_bell(post, Vector3(0.0, 1.78, -0.08))
	_watch(0.0, -2.4, 5.5, 8.5)


func _watch(x: float, z: float, wide: float, high: float) -> void:
	train.world.horizon.watch(self, train._station_spot(which, x, z), wide, high, true)


func _solid(node: Node3D, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	body.add_child(shape)
	body.collision_mask = 0
	node.add_child(body)


func _bell(parent: Node3D, at: Vector3) -> void:
	bell = Bell.new()
	bell.station = self
	bell.position = at
	parent.add_child(bell)


# ------------------------------------------------------------ the bell

## She pulls the rope, the bell rings, and the train answers from wherever it is and comes.
class Bell extends Node3D:
	const ROPE := Vector3(0.0, -0.75, -0.30)
	var station
	var rung := 0
	var _bones: Skeleton3D
	var _bone := 0
	var _swing := 0.0
	var _speed := 0.0
	var _again := 0.0
	var _answer := -1.0

	func _ready() -> void:
		_bones = Clay.body("rail_bell")
		add_child(_bones)
		_bone = _bones.find_bone("bell")
		add_to_group("interactable")
		set_process(false)

	func reach_distance(from: Vector3) -> float:
		var here := to_local(from)
		if here.y < -2.6 or here.y > 0.5:
			return INF
		return maxf(0.0, Vector2(here.x - ROPE.x, here.z - ROPE.z).length() + 0.15) if _again <= 0.0 else INF

	func prompt() -> String:
		return "[E]  Soita kelloa"

	func interact(who: Node) -> void:
		rung += 1
		_again = 1.1
		_answer = 1.0
		_speed = 7.5
		set_process(true)
		Sfx.play("bell", -5.0, randf_range(1.45, 1.52))
		var girl: Node = who.girl
		girl.pose_as(func(seconds: float, _g: Node) -> Dictionary:
			var tug := sin(minf(seconds * 9.0, PI)) * 0.8
			if seconds > 0.75:
				girl.pose_as()
			return {"pose": [null, null, null, null, null, 2.5 - tug, null, 0.1, null, 0.25 + tug * 0.6, null, 0.06], "head": Vector3(0.3, 0.0, 0.0), "laugh": true}, 0.12)
		if station.clerk != null:
			station.clerk.wave(2.2)

	func _process(delta: float) -> void:
		_again -= delta
		if _answer > 0.0:
			_answer -= delta
			if _answer <= 0.0:
				station.train.call_to(station.which)
		_speed += (-46.0 * _swing - 0.9 * _speed) * delta
		_swing += _speed * delta
		_bones.set_bone_pose_rotation(_bone, Quaternion(Vector3.RIGHT, clampf(_swing, -0.85, 0.85)))
		if _again < -4.0:
			_bones.reset_bone_pose(_bone)
			_swing = 0.0
			set_process(false)


# ------------------------------------------------------------ the ticket window

## The cat at the window gives her a ticket. It costs nothing: she may ride whenever she likes.
class Tickets extends Node3D:
	var station
	var _has := 0.0
	var _who

	func _ready() -> void:
		add_to_group("interactable")
		set_process(false)

	func reach_distance(from: Vector3) -> float:
		var here := to_local(from)
		return maxf(0.0, Vector2(here.x * 0.8, maxf(0.0, -here.z - 0.2)).length()) if here.z < 0.3 and _has <= 0.0 and absf(here.y) < 1.4 else INF

	func prompt() -> String:
		return "[E]  Ota matkalippu"

	func interact(who: Node) -> void:
		_who = who
		_has = 9.0
		station.clerk.wave(2.6)
		Sfx.play("coin", -9.0, randf_range(1.2, 1.3))
		var ticket := Node3D.new()
		var paper := Clay.still(ticket, "rail_ticket", {}, Vector3(0.0, 0.04, 0.0))
		paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		who.girl.hold_thing(ticket)
		who.girl.celebrate()
		set_process(true)

	func _process(delta: float) -> void:
		_has -= delta
		if _has <= 0.0:
			set_process(false)
			if is_instance_valid(_who):
				_who.girl.hold_thing(null)
