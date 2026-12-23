extends "res://scripts/critters/paddler.gd"
## Otters. Variant: 0 brown, 1 a dark one with a white face.
##
## It floats on its back with a mussel on its chest and knocks on it, rolls over and over, dives with its tail
## up, and on land it bounds along, sits up to look and slides on its belly. When she pets it, it squeaks,
## throws itself on its back and holds its cheeks.

const NAME := "saukko"
const HABIT := ["water", 0.5, 5.0]
const VOICE := "chitter"
const FOOD := ["fish"]

const DARK := {"coat": [Color("6b4a3d"), Color("4a322d")], "pale": [Color("f6ead2"), Color("d2bd9c")]}

var _slide := 0.0
var _slides := false
var _mode_left := 5.0
var _knocks := 0


func _init() -> void:
	model = "otter"
	quick = 0.95
	floats = true  # (its herds live in the water; on land: critter.swimming = false)
	turns = 1.0
	acts = {"look": 3.0, "float": 5.0, "spin": 2.0, "dive": 2.0, "wash": 2.0, "stand": 3.0, "sniff": 2.0, "wriggle": 1.6}
	calm_acts = ["look", "wash"]
	lasts = {"look": 2.0, "float": 9.0, "spin": 2.2, "dive": 3.0, "wash": 3.0, "stand": 3.4, "sniff": 2.4, "wriggle": 3.2, "glee": 3.0, "munch": 3.4}
	pause = Vector2(0.4, 2.2)


func build() -> void:
	paints = DARK if critter.variant % 2 == 1 else {}
	super()


func _may(name: String) -> bool:
	return (name in ["float", "spin", "dive", "look", "wash"]) if afloat else not name in ["float", "spin", "dive"]


func _begin(what: String) -> void:
	_knocks = 0
	if what == "glee":
		sound("chitter", 9.0, -13.0)


func _plan(delta: float) -> void:
	var k := part()
	if afloat:
		if act in ["float", "wash", "glee", "munch"]:
			var on := swell(k, 0.14, 0.12)
			on_back = on
			toy = on if act in ["float", "munch"] and k > 0.1 else 0.0
			roll = 0.10 * sin(time * 1.2) * on
			if act == "float" or act == "munch":
				# It knocks on its mussel, looks into it, and knocks again.
				var knock := maxf(0.0, sin(act_at * 9.0)) * (1.0 if fposmod(act_at, 3.0) > 1.4 else 0.0)
				arms = [Vector3(0.55 - 0.45 * knock, 0.0, -0.42) * on, Vector3(0.55 - 0.45 * knock, 0.0, -0.42) * on]
				head.x = -0.25 * on
				if knock > 0.9 and _knocks < int(act_at * 9.0 / TAU):
					_knocks = int(act_at * 9.0 / TAU)
					sound("snip", 6.0, -23.0)
			else:
				_rub(on)
		elif act == "spin":
			roll = TAU * smoothstep(0.08, 0.86, k) * act_side
			shut = maxf(shut, swell(k))
		elif act == "dive":
			var down := swell(k, 0.18, 0.3)
			pitch = -1.05 * smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.55, 0.62, k)) + 0.75 * swell(clampf((k - 0.6) / 0.4, 0.0, 1.0), 0.2, 0.6)
			up = -0.26 * down
			tail_up = 0.6 * down
			tail_side = 0.5 * sin(time * 9.0) * down
		return
	# On land. When it goes fast enough it lies down and slides.
	_mode_left -= delta
	if _mode_left <= 0.0:
		_slides = not _slides and speed > 0.3
		_mode_left = rng.randf_range(1.6, 2.6) if _slides else rng.randf_range(5.0, 11.0)
	_slide = s("slide", 1.0 if _slides and speed > 0.15 else 0.0, 1.8, 0.9)
	if _slide > 0.01:
		up = -0.070 * _slide
		hands_free = _slide
		arms = [Vector3(-1.25, 0.0, 0.35) * _slide, Vector3(-1.25, 0.0, 0.35) * _slide]
		head.x += 0.25 * _slide
		tail_side = 0.3 * sin(time * 7.0) * _slide
	match act:
		"stand":
			sit = swell(k, 0.2, 0.2)
			head.y = 0.5 * sin(act_at * 1.7) * sit
			arms = [Vector3(-0.35, 0.0, 0.0) * sit, Vector3(-0.35, 0.0, 0.0) * sit]
		"wash":
			sit = swell(k, 0.2, 0.2)
			_rub(sit)
		"munch":
			sit = swell(k, 0.2, 0.2)
			arms = [Vector3(0.35, 0.0, -0.35) * sit, Vector3(0.35, 0.0, -0.35) * sit]
			head.x = (-0.45 + 0.10 * sin(time * 17.0)) * sit
		"sniff":
			var on := swell(k)
			head.x = (-0.55 + 0.06 * sin(time * 20.0)) * on
			head.y = 0.45 * sin(act_at * 2.4) * on
		"wriggle", "glee":
			# On its back in the grass, with all four in the air.
			var on := swell(k, 0.14, 0.14)
			roll = PI * smoothstep(0.0, 0.16, k) * act_side + PI * smoothstep(0.84, 1.0, k) * act_side
			up = 0.005 * on
			hands_free = on
			snake = Vector2(0.32 * sin(act_at * 9.0), 0.32 * sin(act_at * 9.0 + 1.4)) * on
			arms = [Vector3(0.6 + 0.3 * sin(act_at * 11.0), 0.0, 0.1) * on, Vector3(0.6 - 0.3 * sin(act_at * 11.0), 0.0, 0.1) * on]
			if act == "glee":
				_rub(on)
			head.x -= 0.35 * on
			tail_side = 0.5 * sin(act_at * 12.0) * on
			shut = maxf(shut, 0.8 * on)


## Both paws to its cheeks, round and round.
func _rub(on: float) -> void:
	var a := sin(act_at * 10.0)
	arms = [Vector3(0.75 + 0.28 * a, 0.3, -0.30) * on, Vector3(0.75 - 0.28 * a, -0.3, -0.30) * on]
	head.x += -0.30 * on
	head.z += 0.16 * a * on
	shut = maxf(shut, 0.85 * on)


func joy() -> void:
	play("glee")
