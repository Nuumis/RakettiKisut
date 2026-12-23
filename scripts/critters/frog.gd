extends "res://scripts/critters/small_body.gd"
## Frogs. Variant: 0 green, 1 dark as a leaf with golden spots, 2 rose, 3 the little blue one of the jungle.
##
## It sits, breathes with its throat and thinks. Then it goes in one long jump, sits and thinks again; its critter may
## move on as evenly as it likes. Now and then it blows itself up and sings, or a fly passes by.

const NAME := "sammakko"
const HABIT := ["ground", 0.55, 3.5]
const VOICE := "ribbit"
const FOOD := []

const COATS := [
	{},
	{"skin": [Color("4f9a6a"), Color("2f7050")], "spot": [Color("e5c85a"), Color("b8943c")], "belly": [Color("f4eab0"), Color("d2bd7c")]},
	{"skin": [Color("f0a0a4"), Color("cb7480")], "spot": [Color("dd7b88"), Color("b0566a")], "belly": [Color("fff0e2"), Color("e0c0b2")]},
	{"skin": [Color("55a8dc"), Color("3577ae")], "spot": [Color("33476e"), Color("23304e")], "belly": [Color("ffd05e"), Color("dc9f3a")]},
]
## How long a jump is, how high, and how long it takes.
const FAR := 0.62
const HIGH := 0.24
const TAKES := 0.46

var _at := Vector3.ZERO      # where it sits, in the space its critter moves in
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _jump := -1.0            # how long ago it began to jump; below zero: it sits
var _croaked := false
var _legs := {}


func _init() -> void:
	model = "frog"
	shadow = false
	turns = 0.35
	acts = {"look": 3.0, "sing": 2.5, "lick": 2.0, "wipe": 1.0, "turn": 1.5}
	calm_acts = ["look", "sing", "lick"]
	lasts = {"look": 2.0, "sing": 2.8, "lick": 1.5, "wipe": 1.8, "turn": 1.0, "leap": 1.0, "munch": 1.4}


func build() -> void:
	paints = COATS[critter.variant % COATS.size()]
	super()


func _set_down() -> void:
	_at = _here.origin
	_jump = -1.0
	for n: String in ["l", "r"]:
		var hip: Vector3 = _rest["thigh_" + n]
		_legs[n] = [(_rest["shin_" + n] as Vector3) - hip, (_rest["foot_" + n] as Vector3) - (_rest["shin_" + n] as Vector3), Clay.mark(model, "tip_" + n) - (_rest["foot_" + n] as Vector3)]


func _begin(what: String) -> void:
	_croaked = false
	if what == "sing":
		sound("ribbit", 9.0, -14.0, 3500)


func _pose(delta: float) -> void:
	var stretch := 0.0     # its hind legs: 0 folded, 1 straight out behind
	var press := 0.0       # it gathers itself for the jump
	var arms := 0.0        # + reach ahead, - lie back along its sides
	var up := 0.0
	var tip := 0.0
	var ahead := Vector3.ZERO
	var back := _here.affine_inverse()
	var scale_now := maxf(_here.basis.x.length(), 0.001) * size
	if afloat:
		_at = _here.origin
		_jump = -1.0
		# A stroke, and a long glide.
		var beat := fposmod(time * (0.35 + speed * 0.7), 1.0)
		stretch = smoothstep(0.0, 0.22, beat) * (1.0 - smoothstep(0.6, 1.0, beat)) if speed > 0.05 else 0.35 + 0.15 * sin(time * 1.4)
		arms = -stretch * 0.8
		up = -0.075 + 0.006 * sin(time * 1.8)
		tip = -0.30
	else:
		var gone := _here.origin.distance_to(_at)
		if _jump < 0.0 and (gone > FAR * 0.45 * scale_now or act == "leap" and act_at < 0.02 and delta > 0.0):
			_jump = 0.0
			_from = _at
		if _jump >= 0.0:
			_jump += delta * quick
			const PRESS := 0.16
			press = smoothstep(0.0, PRESS * 0.8, _jump) * (1.0 - smoothstep(PRESS, PRESS + 0.05, _jump))
			var t := clampf((_jump - PRESS) / TAKES, 0.0, 1.0)
			# It lands as far ahead of its critter as it was behind it.
			var on := _here.basis.orthonormalized() * Vector3(0.0, 0.0, -minf(speed * scale_now * 0.35, FAR * 0.5 * scale_now)) if speed > 0.05 else Vector3.ZERO
			_to = _here.origin + on
			_at = _from.lerp(_to, t)
			var long := clampf(_from.distance_to(_to) / (FAR * scale_now), 0.45, 1.3)
			up = 4.0 * t * (1.0 - t) * HIGH * long
			stretch = smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(0.52, 0.86, t))
			arms = -1.0 * smoothstep(0.0, 0.25, t) + 1.9 * smoothstep(0.45, 0.8, t)
			if t > 0.8:
				arms *= 1.0 - smoothstep(0.86, 1.0, t)
			tip = lerpf(0.55, -0.62, smoothstep(0.05, 0.92, t)) * sin(clampf(t * 1.15, 0.0, 1.0) * PI) if t > 0.0 else 0.0
			if t >= 1.0:
				_jump = -1.0
				_swing["squash"] = [0.55, 0.0]
				sound("squish", 3.0, -26.0)
		ahead = back * _at / size if size > 0.0 else Vector3.ZERO
		ahead.y = 0.0
	var squash := s("squash", 0.0, 3.4, 0.42) + press * 0.5
	var sing := doing("sing", 0.2, 0.15)
	var pulse := maxf(0.0, sin(time * 13.0)) * 0.5 + maxf(0.0, sin(act_at * 11.0)) * sing
	var breath := 0.06 * sin(time * 15.0) * (1.0 - sing)
	var blow := s("blow", sing * (1.35 + 0.5 * pulse), 4.0, 0.6)
	grow("throat", Vector3(1.0 + blow * 0.95 + breath, 1.0 + blow * 0.80 + breath, 1.0 + blow * 0.90 + breath * 1.5))
	shift("throat", Vector3(0.0, -0.012 * blow, -0.020 * blow))
	var wipe := doing("wipe")
	var turned := doing("turn", 0.4, 0.4) * 0.5 * act_side
	var lie := s("lie", 1.0 if critter.mood in ["sleep", "lie"] else 0.0, 1.5, 0.9)
	shift("body", ahead + Vector3(0.0, up - 0.026 * squash - 0.014 * lie - 0.01 * wipe, 0.0))
	turn("body", s("tip", tip + press * 0.16 + gaze.y * 0.15 + sing * 0.12, 9.0, 0.8), gaze.x * (0.0 if _jump >= 0.0 else 0.6) + turned, wipe * 0.10 * act_side)
	grow("body", Vector3(1.0 + squash * 0.10, 1.0 - squash * 0.16, 1.0 + squash * 0.05 + stretch * 0.10))
	# Its tongue: out like lightning, and back more slowly, with the fly.
	var lick := 0.0
	if act == "lick":
		var k := part()
		lick = smoothstep(0.38, 0.42, k) * (1.0 - smoothstep(0.46, 0.58, k))
		shut = maxf(shut, swell(clampf((k - 0.58) / 0.36, 0.0, 1.0), 0.3, 0.4))
		if k > 0.38 and not _croaked:
			_croaked = true
			sound("plop", 5.0, -20.0)
	elif act == "munch":
		lick = 0.6 * maxf(0.0, sin(part() * PI * 4.0))
	grow("tongue", Vector3(1.0, 1.0, 1.0) * maxf(lick, 0.001))
	turn("tongue", 0.35 * sin(gaze.x * 3.0) * lick)
	for n: String in ["l", "r"]:
		var side := -1.0 if n == "l" else 1.0
		var rest: Array = _legs[n]
		# Folded beside it, or straight out behind: they pass the side on their way.
		var goal := [Vector3(0.20 * side, -0.16, 1.0), Vector3(0.05 * side, -0.10, 1.0), Vector3(0.12 * side, -0.25, 1.0)]
		var by := [Vector3(1.0 * side, -0.2, 0.2), Vector3(0.2 * side, -0.4, 1.0), Vector3(0.7 * side, -0.9, 0.1)]
		var to := []
		for i in 3:
			var one := (rest[i] as Vector3).normalized()
			var mid := (by[i] as Vector3).normalized()
			to.append(one.slerp(mid, stretch * 2.0) if stretch < 0.5 else mid.slerp((goal[i] as Vector3).normalized(), stretch * 2.0 - 1.0))
		aim(["thigh_" + n, "shin_" + n, "foot_" + n], rest, to)
		var hand := arms * 1.15
		var washing := wipe if side == -act_side else 0.0
		turn("arm_" + n, hand - 0.10 * squash + washing * (1.9 + 0.25 * sin(time * 14.0)), 0.0, side * (0.35 * absf(arms) + washing * 0.35 - 0.35 * lie))
	if critter.mood == "sleep":
		shut = 1.0


## She pets it: a jump on the spot, and a song.
func joy() -> void:
	if afloat:
		play("sing")
		return
	play("leap")
	sound("ribbit", 9.0, -14.0)
