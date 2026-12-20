extends Node3D
## The martian kitties: green, lilac, blue and lime cats with glowing feelers,
## who stroll about the village on Mars. They look at her when she comes near,
## say something funny when she talks to them, and when she jumps they all
## jump too, as high as one does on Mars.
##
## mars_planet.gd makes this and sets `world`.

const Planet := preload("res://scripts/planet.gd")
const WalkingCat := preload("res://scripts/walking_cat.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Wildlife := preload("res://scripts/wildlife.gd")

## Where each lives, in metres from the landing place (x is east, y south).
const HOMES := [Vector2(4.5, 6.5), Vector2(-5.0, -6.5), Vector2(8.0, -2.0), Vector2(-5.5, 8.5), Vector2(1.5, 12.0),
		Vector2(5.5, -14.0), Vector2(-17.0, 6.0), Vector2(20.0, -9.0), Vector2(-25.0, -13.0), Vector2(27.0, 5.0)]
## How far from home one goes, and how fast, in metres (per second).
const ROAM := 7.0
const PACE := 0.9
const REACH := 2.0
## They only move while she is at most this far away.
const AWAKE := 55.0
## Within this of her they hop when she does.
const COPY := 11.0
const JUMP := 5.6
const GRAVITY := 19.0

const WORDS := ["Miau-piip!", "Piip puup miau!", "Marsissa on\nkaksi kuuta!", "Täällä auringonlasku\non sininen!", "Hypitään yhdessä!",
		"Katso, minun\ntuntosarveni hohtavat!", "Tykkäätkö limsasta?\nMinä tykkään!", "Onko sinun planeettasi\nvihreä?", "Mrr-piip!", "Kraatereissa on\nkiva pyöriä!"]


class Kitty:
	var body: WalkingCat
	var home := Vector3.UP
	var place := Vector3.UP
	var goal := Vector3.UP
	var facing := Vector3.FORWARD
	var speed := 0.0
	var wait := 1.0
	var high := 0.0
	var rise := 0.0
	var hop_in := -1.0
	var said := 0


## Set by the planet before this is added to it.
var world

var kitties: Array[Kitty] = []

var _rng := RandomNumberGenerator.new()
var _nearest: Kitty
var _she_jumped := false


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("hears_toots")
	_rng.seed = 77
	for i in HOMES.size():
		var k := Kitty.new()
		var coat: Array = world.COATS[i % world.COATS.size()]
		k.body = WalkingCat.new()
		k.body.voice = "Marskissa"
		k.body.fur = coat[0]
		k.body.belly = coat[1]
		k.body.feelers = true
		k.body.feeler_glow = coat[2]
		k.body.build = ["cat", "round", "slim", "kitten", "fluffy"][i % 5]
		if i % 3 == 1:
			k.body.stripes = [coat[0][1], coat[0][1].darkened(0.2)]
			k.body.freckles = true
		k.body.scale = Vector3.ONE * _rng.randf_range(1.15, 1.45)
		add_child(k.body)
		k.home = world.village(HOMES[i])
		k.place = k.home
		k.goal = k.home
		k.facing = k.home.cross(Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn())).normalized()
		k.wait = _rng.randf_range(0.5, 5.0)
		k.said = i * 3
		kitties.append(k)
		_show(k)


func _process(delta: float) -> void:
	var player = world.player
	var girl: Vector3 = player.global_position
	var up := girl.normalized()
	# Her jump: all of a sudden she is on her way up.
	var going_up: bool = not player.riding and player.velocity.dot(up) > 3.5
	var jumped := going_up and not _she_jumped
	_she_jumped = going_up
	for k in kitties:
		var away := girl.distance_to(k.body.global_position)
		if away > AWAKE or player.indoors:
			continue
		if jumped and away < COPY and k.high <= 0.0 and k.hop_in < 0.0:
			k.hop_in = _rng.randf_range(0.08, 0.5)
		if k.hop_in >= 0.0:
			k.hop_in -= delta
			if k.hop_in < 0.0:
				k.rise = JUMP * _rng.randf_range(0.8, 1.1)
				k.high = 0.01
				k.wait = maxf(k.wait, 1.6)
		if k.high > 0.0:
			k.rise -= GRAVITY * world.planet.pull * delta
			k.high = maxf(0.0, k.high + k.rise * delta)
			if k.high <= 0.0:
				k.body.wiggle()
		k.body.watching = away < 6.5
		k.body.watch_point = girl + up * 0.8
		_stroll(k, delta, away)
		_show(k)


func _stroll(k: Kitty, delta: float, away: float) -> void:
	var planet: Planet = world.planet
	if away < 2.2:
		k.wait = maxf(k.wait, 0.7)  # it stops to look at her
		if k.body.rest != "loaf":
			k.body.rest = "sit"
	if k.wait > 0.0:
		k.wait -= delta
		k.speed = move_toward(k.speed, 0.0, delta * 3.0)
		k.body.sitting = k.wait > 2.0 and k.high <= 0.0
		if k.wait <= 0.0:
			k.goal = _near(k.home, ROAM)
			k.body.sitting = false
	else:
		var to := k.goal - k.place * k.goal.dot(k.place)
		if planet.arc(k.place, k.goal) < 0.3 or to.length() < 0.0001:
			k.wait = _rng.randf_range(1.0, 7.0)
			k.body.rest = Cast.RESTS.pick_random()
		else:
			k.facing = k.facing.slerp(to.normalized(), minf(1.0, 4.0 * delta)).normalized()
			k.speed = move_toward(k.speed, PACE, delta * 2.0)
	if k.speed > 0.01 and k.body.how_upright() > 0.9:
		var next := (k.place + k.facing * (k.speed * delta / Planet.RADIUS)).normalized()
		if world.may_walk(next) or not world.may_walk(k.place):
			k.place = next
		else:
			k.wait = _rng.randf_range(0.4, 2.0)
			k.goal = k.home
	k.facing = (k.facing - k.place * k.facing.dot(k.place)).normalized()
	k.body.pace = k.speed


func _show(k: Kitty) -> void:
	var size := k.body.scale.x
	k.body.transform = Transform3D(Basis.looking_at(k.facing, k.place).scaled(Vector3.ONE * size), world.planet.ground_point(k.place) + k.place * k.high)


func _near(middle: Vector3, metres: float) -> Vector3:
	for attempt in 12:
		var aside := Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()).cross(middle).normalized()
		var spot := (middle + aside * (_rng.randf_range(1.0, metres) / Planet.RADIUS)).normalized()
		if world.may_walk(spot):
			return spot
	return middle


# ------------------------------------------------------------ talking to one

func reach_distance(from: Vector3) -> float:
	_nearest = null
	var best := REACH
	for k in kitties:
		var distance := from.distance_to(k.body.global_position)
		if distance < best:
			best = distance
			_nearest = k
	# Anything else she can use there wins.
	return best + 0.35 if _nearest != null else INF


func prompt() -> String:
	return "[E]  Juttele" if _nearest != null else ""


func interact(_who: Node) -> void:
	reach_distance(world.player.global_position)
	if _nearest == null:
		return
	_nearest.wait = maxf(_nearest.wait, 3.5)
	_nearest.body.say(WORDS[_nearest.said % WORDS.size()], 3.2)
	_nearest.said += 1
	_piip(_nearest)
	Wildlife.heart(self, _nearest.body.global_position + _nearest.place * 0.8, _nearest.place)


func _piip(k: Kitty) -> void:
	k.body.wiggle()
	Sfx.play("meow", -3.0, _rng.randf_range(1.35, 1.6))
	Sfx.play("blip", -10.0, 1.8)


## The rover toots: whoever is near toots back.
func hear_toot(from: Vector3) -> void:
	if not can_process():
		return
	for k in kitties:
		if k.body.global_position.distance_to(from) < 14.0 and not k.body.is_speaking():
			k.body.say("Piip piip!" if k.said % 2 == 0 else "Tööt!", 1.6)
			k.said += 1
			k.hop_in = _rng.randf_range(0.1, 0.6)
