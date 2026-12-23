extends Node3D
## The kitten on the merry-go-round, who has been waiting there for somebody to push. When it starts it turns
## round and holds on to the post in the middle; the faster it goes, the more it hangs outward, until it flies
## behind its own paws like a flag. Afterwards it sits there and its head goes round.

const WalkingCat := preload("res://scripts/walking_cat.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Planet := preload("res://scripts/planet.gd")
const Puffs := preload("res://scripts/puffs.gd")

const COCOA := [Color("8a5f4b"), Color("5f4244")]
const COAT := {"build": "kitten", "fur": [Color("f6e8cc"), Color("cdb8a8")], "belly": [Color("fffaf0"), Color("d8cbc6")], "mask": COCOA, "ears": COCOA, "socks": COCOA, "sock_height": 0.4, "tail_tip": COCOA, "tip_length": 0.6}
const AT := 76.0              # its place on the plate, in degrees
const FAR := 36.0
const POST := 0.072           # how thick the post is
const HOLDS := 0.50           # how high it holds on to it

var merry                     # set both before it is added to the plate
var world
var cat: Node3D
var flying := 0.0             # 1: like a flag

var _in := 0.0                # 1: it has hold of the post
var _wild := 0.0
var _giddy := 0.0
var _time := 0.0
var _stars := 0.0
var _wait := 0.0


func _ready() -> void:
	cat = WalkingCat.new()
	Cast.dress(cat, COAT)
	add_child(cat)
	cat.sitting = true
	_put()


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		return
	var her: Vector3 = world.player.global_position
	var away := her.distance_to(global_position)
	if away > FAR and merry.turning <= 0.0:
		_wait = 0.6
		return
	_time += delta
	var fast: float = merry.turning
	var rides: bool = (merry.busy and merry._phase < merry.OFF) or fast > 1.0
	if rides and _in <= 0.0:
		cat.wiggle()
	_in = move_toward(_in, 1.0 if rides else 0.0, delta * 2.4)
	var was := flying
	flying = lerpf(flying, smoothstep(2.3, 3.5, fast) if rides else 0.0, 1.0 - exp(-delta * 2.6))
	if was < 0.35 and flying >= 0.35 and _wild < 0.35:
		Sfx.play("meow2", -9.0 - away * 0.5, randf_range(1.35, 1.5))
	_wild = maxf(_wild, flying)
	if not rides and _wild > 0.5 and _in < 0.5:
		_giddy = 1.0
		_stars = 0.0
	if not rides and _in < 0.5:
		_wild = 0.0
	_giddy = move_toward(_giddy, 0.0, delta * 0.32)
	_stars -= delta
	if _giddy > 0.45 and _stars <= 0.0 and away < 20.0:
		_stars = 0.55
		Puffs.stars(world.player, cat.to_global(Vector3(0.0, 0.52, -0.05)), global_basis.y.normalized())
	cat.watching = away < 6.0 and not rides and _giddy < 0.3
	cat.watch_point = her + Planet.up(her) * 0.7
	_put()


func _put() -> void:
	var a := deg_to_rad(AT)
	var out := Vector3(sin(a), 0.0, -cos(a))
	var side := Vector3(cos(a), 0.0, sin(a))
	var turned := smoothstep(0.0, 1.0, _in)
	var far := lerpf(lerpf(0.52, 0.285, turned), 0.40, flying)
	# (It is always a little behind: the air holds it back.)
	var lag := 0.42 * flying + 0.05 * flying * sin(_time * 7.0)
	var facing := Basis.looking_at(out, Vector3.UP) * Basis(Vector3.UP, 0.35 * (1.0 - turned) + PI * turned)
	var lean := 0.10 * turned * clampf(float(merry.turning) / 2.3, 0.0, 1.0) * (1.0 - flying) + flying * (-0.10 + 0.07 * sin(_time * 9.0))
	var swing := _giddy * smoothstep(0.0, 0.2, _giddy)
	facing = facing * Basis(Vector3.RIGHT, lean + 0.13 * swing * cos(_time * 6.5)) * Basis(Vector3.BACK, 0.17 * swing * sin(_time * 6.5) + 0.10 * flying * sin(_time * 8.0 + 1.0))
	var at := out * far - side * lag * far * 0.55 + Vector3(0.0, merry.FLOOR + flying * (0.17 + 0.03 * sin(_time * 8.0)), 0.0)
	cat.transform = Transform3D(Basis(Vector3.UP, -lag * 0.5) * facing, at)
	cat.sitting = flying < 0.12
	cat.leaping = smoothstep(0.1, 0.8, flying)
	if _in > 0.7 and merry.turning > 0.0:
		for paw in 2:
			var hand := out * POST * 0.9 + side * (0.045 if paw == 0 else -0.045) + Vector3(0.0, HOLDS + (0.03 if paw == 0 else -0.03), 0.0)
			cat.reach(paw, global_transform * hand, global_basis * -(out * 0.8 + side * (0.5 if paw == 0 else -0.5)))
