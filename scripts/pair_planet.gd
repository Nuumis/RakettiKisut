extends "res://scripts/world.gd"
## What the lake planet and the forest planet have in common. They hang so close to each other that she can jump from one
## to the other: an ordinary jump in the open place under the neighbour (world.gd: clearing(), lightness(); player.gd:
## check_jump()) turns her over, and she lands on her feet on the other one.
##
## Both have the same sky and the same evening light in the clearing, so nothing changes at the crossing but the ground.
## On both the clearing lies the same way from the landing place: 29.5 metres to the north, village(CLEARING_AT).

const SkyQuest := preload("res://scripts/sky_quest.gd")
const Nature := preload("res://scripts/nature.gd")
const Planting := preload("res://scripts/planting.gd")
const Props := preload("res://scripts/props.gd")

const CLEARING_AT := Vector2(0.0, -29.5)
## How far from the clearing the landing place is, as an angle.
const TO_PLAZA := 0.7375

var _plants: Planting
var _rest: Array = []  # open places: [where (a direction), how far round it is kept clear]


func _init() -> void:
	house_at = Vector2(-12.5, -7.0)
	sky = {
		"day_horizon": Color("fdf6e2"), "day_zenith": Color("cfe8e6"),
		"dusk_horizon": Color("ffbf94"), "dusk_zenith": Color("8f7fb0"),
		"night_horizon": Color("56507e"), "night_zenith": Color("2c2c50"),
		"cloud_day": Color("fffdf2"), "cloud_day_under": Color("e6e2d6"),
		"cloud_dusk": Color("ffd9c0"), "cloud_night": Color("6a628c"),
		"sun_color": Pal.WHITE[0], "star_color": Pal.LEMON,
		"space_edge": Color("86a8c9"),
	}
	dusk_tint = Vector3(1.0, 0.92, 0.84)
	night_tint = Vector3(0.62, 0.62, 0.82)
	mote_color = Color("fff2c4")


## The landing place in the sun, with the clearing to the north of it.
func _new_planet() -> void:
	planet = Planet.new()
	planet.name = "Planet"
	var under := clearing_of(neighbour_is_ahead())
	var sun := SUN_DIR.normalized()
	var low := (sun - under * sun.dot(under)).normalized()
	planet.plaza_dir = (under * cos(TO_PLAZA) + low * sin(TO_PLAZA)).normalized()
	planet.plaza_south = (low * cos(TO_PLAZA) - under * sin(TO_PLAZA)).normalized()
	planet.plaza_east = planet.plaza_dir.cross(planet.plaza_south)
	planet.pond_radius = 0.0


static func clearing_of(ahead: bool) -> Vector3:
	return ACROSS.normalized() * (1.0 if ahead else -1.0)


func rocket_home() -> Vector3:
	return village(Vector2.ZERO)


## Not under the other planet: it would come down on that one, or between them.
func may_land(dir: Vector3) -> bool:
	return planet.arc(dir, clearing()) > NO_ROCKET


## Beside the clearing, on the side of the landing place.
func nearest_land(dir: Vector3) -> Vector3:
	var middle := clearing()
	var far := planet.arc(dir, middle)
	if far > NO_ROCKET:
		return dir
	var way := dir - middle * dir.dot(middle)
	if way.length() < 0.05:
		way = planet.plaza_dir - middle * planet.plaza_dir.dot(middle)
	return (middle + way.normalized() * tan((NO_ROCKET + 2.0) / planet.ground_radius)).normalized()


func is_free(dir: Vector3, from_day_plaza: float, from_path: float) -> bool:
	return super(dir, from_day_plaza, from_path) and is_open_for_trees(dir)


## True where a tree may stand: not in the clearing, and not in any other open place.
func is_open_for_trees(dir: Vector3) -> bool:
	if planet.arc(dir, clearing()) < CLEARING + 5.5 or planet.arc(dir, planet.plaza_dir) < 9.0 or planet.arc(dir, village(house_at)) < House.SIZE + 2.0:
		return false
	for place: Array in _rest:
		if planet.arc(dir, place[0]) < place[1]:
			return false
	return true


## The open place under the neighbour: a ring of pale stones and small flowers, and in it golden specks that drift
## upward and away. Nothing is written there: one sees where they go.
func _build_clearing(flower: Dictionary) -> void:
	var middle := clearing()
	var rng := RandomNumberGenerator.new()
	rng.seed = 515
	var n := 22
	for k in n:
		var a := TAU * k / n + rng.randf_range(-0.05, 0.05)
		if absf(angle_difference(a, PI * 0.5)) < 0.17:
			continue  # (the path comes in here)
		var at := CLEARING_AT + Vector2.from_angle(a) * (CLEARING - 1.2)
		Nature.put(_plants, "step_stone", village(at), rng, {"size": 0.8})
		if k % 2 == 0:
			Nature.put(_plants, "cairn" if k % 6 == 0 else "stone", village(CLEARING_AT + Vector2.from_angle(a + 0.1) * (CLEARING + 0.3)), rng, {"size": 0.6})
	for k in 6:
		Nature.drift(self, _plants, village(CLEARING_AT + Vector2.from_angle(TAU * (k + 0.5) / 6.0 + 0.2) * (CLEARING + 1.2)), 1.7, flower, rng, 3.2)
	add_child(preload("res://scripts/rising_specks.gd").make(planet.upright_basis(middle, planet.plaza_dir), planet.ground_point(middle)))


## Pools with their shores and what floats on them. `pools`: [where, radius, depth, kind].
func _plant_shores(pools: Array, rng: RandomNumberGenerator) -> void:
	for pool: Array in pools:
		Nature.shore(self, _plants, pool[0], float(pool[1]) + 2.5, rng)
		await rest()
