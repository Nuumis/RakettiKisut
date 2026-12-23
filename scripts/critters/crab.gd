extends "res://scripts/critters/small_body.gd"
## Crabs. Variant: 0 red, 1 orange, 2 blue. A crab goes sideways: wherever it is sent, it turns its flank there first.
## It waves with one claw at whoever comes by, and snips in time when it is happy.

const NAME := "rapu"
const HABIT := ["ground", 0.55, 5.0]
const VOICE := "snip"
const FOOD := ["bread", "berries"]

const COATS := [
	{},
	{"shell": [Color("f5a04a"), Color("c96f34")], "spot": [Color("ffc06a"), Color("db8b45")]},
	{"shell": [Color("5a9ed0"), Color("3b71a4")], "spot": [Color("8cc6e6"), Color("5b96be")]},
]

var _stride := 0.0
var _side := 1.0
var _snips := 0


func _init() -> void:
	model = "crab"
	shadow = false
	quick = 1.0
	turns = 1.0
	acts = {"look": 3.0, "wave": 3.0, "snip": 2.0, "munch": 2.0, "dig": 1.0}
	calm_acts = ["look", "snip"]
	lasts = {"look": 1.8, "wave": 2.4, "snip": 1.4, "munch": 2.6, "dig": 2.0, "dance": 3.4}


func build() -> void:
	paints = COATS[critter.variant % COATS.size()]
	super()
	_side = 1.0 if rng.randf() < 0.5 else -1.0


func _begin(_what: String) -> void:
	_snips = 0


func _pose(delta: float) -> void:
	var going := s("going", 1.0 if speed > 0.03 else 0.0, 3.0, 0.9)
	_stride += delta * clampf(speed / 0.15, 0.0, 5.0)
	# Its flank goes first; it looks where it goes with its eyes.
	var yaw := s("yaw", (PI * 0.5 * _side if speed > 0.03 else 0.0), 2.0, 0.8)
	var dance := doing("dance", 0.1, 0.12)
	var beat := act_at * TAU * 1.6
	var rest := s("rest", 1.0 if critter.mood in ["sit", "lie", "sleep"] else 0.0, 1.6, 1.0)
	var dig := doing("dig")
	var hop := absf(sin(beat * 0.5)) * dance
	shift("body", Vector3(0.028 * sin(beat * 0.5) * dance, -0.040 * rest + 0.030 * hop + 0.007 * sin(_stride * TAU * 2.0) * going - 0.014 * dig, 0.0))
	turn("body", 0.05 * going, yaw, 0.16 * sin(beat * 0.5) * dance + 0.05 * sin(_stride * TAU) * going + 0.05 * sin(time * 20.0) * dig)
	var wave := doing("wave", 0.12, 0.15)
	var snip := doing("snip", 0.1, 0.1)
	var munch := doing("munch", 0.15, 0.15)
	if (act == "dance" or act == "snip") and floorf(act_at * 3.2) > _snips and act_at < act_long - 0.4:
		_snips = int(act_at * 3.2)
		sound("snip", 7.0, -20.0)
	for n: String in ["l", "r"]:
		var side := -1.0 if n == "l" else 1.0
		var mine := 1.0 if side == act_side else 0.0
		var up := wave * mine * (1.0 + 0.25 * sin(act_at * 11.0)) + dance * (0.75 + 0.45 * sin(beat + (0.0 if side > 0.0 else PI)))
		var feed := munch * maxf(0.0, sin(act_at * 8.0 + (0.0 if side > 0.0 else PI)))
		turn("arm_" + n, s("arm_x" + n, up * 0.5 - 0.14 * rest - 0.2 * going, 5.0, 0.6), side * (0.75 * feed + 0.15 * munch), s("arm_z" + n, side * (up * 0.55 - 0.18 * munch), 5.0, 0.6))
		turn("claw_" + n, 0.35 * feed, side * 0.5 * feed, side * (0.35 * wave * mine * sin(act_at * 11.0 - 0.8) + 0.5 * feed))
		var open := 0.10 + 0.10 * maxf(0.0, sin(time * 1.7 + side)) + 0.45 * maxf(0.0, sin(act_at * TAU * 3.2)) * maxf(snip, dance) + 0.3 * wave * mine * maxf(0.0, sin(act_at * 11.0))
		turn("snip_" + n, 0.0, 0.0, side * open)
		var eye := s("eye" + n, 0.0 if rest < 0.5 else 0.6, 2.0, 0.8)
		turn("stalk_" + n, -0.9 * eye * (1.0 if critter.mood == "sleep" else 0.35) + gaze.y * 0.2 + 0.10 * sin(beat - 0.6) * dance, (gaze.x - yaw * 0.35) * 0.7, -side * 0.12 * sin(time * 1.1 + side) + 0.25 * sin(beat * 0.5 - 0.7) * dance)
		grow("stalk_" + n, Vector3(1.0, 1.0 - 0.45 * sin(_blink * PI), 1.0))
		for leg in 3:
			# The legs of one side pull while those of the other push; neighbours take turns.
			var on := stride(_stride + 0.5 * (leg % 2) + (0.25 if side > 0.0 else 0.0), 0.45)
			var tap := maxf(0.0, sin(beat + leg * 1.4)) * dance * 0.3 + maxf(0.0, sin(time * 18.0 + leg * 2.0 + side)) * dig * 0.4
			turn("leg_%s%d" % [n, leg + 1], 0.0, 0.0, side * ((on.y * 0.42 + side * _side * on.x * -0.24) * going + tap + 0.30 * rest) - 0.2 * sin(beat * 0.5) * dance * side * side)
			shift("leg_%s%d" % [n, leg + 1], Vector3(0.0, 0.0, 0.0))


func joy() -> void:
	play("dance")
