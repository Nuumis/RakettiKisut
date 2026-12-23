extends "res://scripts/critters/paddler.gd"
## Beavers. Variant: 0 brown, 1 a darker one, 2 a little one.
##
## It sits up and gnaws a stick so that its whiskers shake, washes its round belly, swims with only its head above the
## water, and slaps it with its tail. When she pets it, it slaps the ground with its tail, very pleased.

const NAME := "majava"
const HABIT := ["ground", 0.4, 5.0]
const VOICE := "whine"
const FOOD := ["greens", "bread"]

const DARK := {"coat": [Color("7a5344"), Color("553830")], "pale": [Color("b99676"), Color("8f6d56")]}

var _slaps := 0


func _init() -> void:
	model = "beaver"
	quick = 0.8
	turns = 0.9
	stride_long = 0.13
	leg_swing = 0.36
	arch = 0.16
	draft = 0.205
	tail_lift = 0.42
	back_draft = 0.10
	acts = {"look": 3.0, "gnaw": 6.0, "wash": 2.0, "stand": 1.5, "slap": 1.5, "sniff": 1.5}
	calm_acts = ["look", "gnaw", "wash"]
	lasts = {"look": 2.2, "gnaw": 7.0, "wash": 3.4, "stand": 3.0, "slap": 1.9, "sniff": 2.4, "munch": 3.4}


func build() -> void:
	if critter.variant % 3 == 1:
		paints = DARK
	elif critter.variant % 3 == 2:
		size = 0.62
		quick = 1.1
	super()


func _may(name: String) -> bool:
	return (name in ["look", "slap"]) if afloat else true


func _begin(_what: String) -> void:
	_slaps = 0


func _plan(_delta_now: float) -> void:
	var k := part()
	match act:
		"gnaw", "munch":
			var on := swell(k, 0.14, 0.12)
			sit = on
			toy = 1.0 if act == "gnaw" and k > 0.10 and k < 0.92 else 0.0
			var bite := sin(act_at * 26.0) * (1.0 if fposmod(act_at, 1.9) < 1.35 else 0.0)
			arms = [Vector3(0.52 + 0.10 * sin(act_at * 2.0), 0.0, -0.10) * on, Vector3(0.52 - 0.10 * sin(act_at * 2.0), 0.0, -0.10) * on]
			toy_at = Vector3(0.0, -0.105, -0.030)
			head.x = (-0.20 + 0.055 * bite) * on
			head.y = 0.16 * sin(act_at * 2.0) * on
			head.z = 0.12 * sin(act_at * 1.0) * on
		"wash":
			sit = swell(k, 0.2, 0.2)
			var a := sin(act_at * 8.0)
			arms = [Vector3(0.15 + 0.35 * a, 0.0, -0.35) * sit, Vector3(0.15 - 0.35 * a, 0.0, -0.35) * sit]
			head.x = -0.55 * sit
			roll = 0.05 * a * sit
			shut = maxf(shut, 0.6 * sit)
		"stand":
			sit = swell(k, 0.2, 0.2)
			head.y = 0.5 * sin(act_at * 1.5) * sit
		"sniff":
			var on := swell(k)
			head.x = (-0.45 + 0.05 * sin(time * 20.0)) * on
			head.y = 0.4 * sin(act_at * 2.2) * on
		"slap", "glad":
			# Up goes the tail, slowly, and down it comes: one, two, three.
			var on := swell(k, 0.06, 0.08)
			var beat := act_at * 1.75
			var t := fposmod(beat, 1.0)
			tail_up = lerpf(0.95 * smoothstep(0.0, 0.62, t), -0.12, smoothstep(0.66, 0.78, t)) * on
			pitch = -0.10 * smoothstep(0.0, 0.6, t) * (1.0 - smoothstep(0.66, 0.8, t)) * on
			up = 0.012 * sin(clampf((t - 0.76) / 0.2, 0.0, 1.0) * PI) * on
			if t > 0.76 and _slaps <= int(beat) and on > 0.5:
				_slaps = int(beat) + 1
				sound("slap", 12.0, -14.0)
			if act == "glad":
				shut = maxf(shut, 0.8 * on)
				head.z = 0.2 * sin(act_at * 7.0) * on


func joy() -> void:
	play("glad" if not afloat else "slap")
	act_long = 2.3
