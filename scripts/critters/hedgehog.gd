extends "res://scripts/critters/four_legs.gd"
## The hedgehog. It trots along at its own pace, its nose always busy. When she pets it, it rolls up into a
## ball, and after a while a nose peeps out.

const NAME := "siili"
const HABIT := ["ground", 0.45, 5.0]
const VOICE := "blip"
const FOOD := ["apple", "berries"]


func build() -> void:
	model = "hedgehog"
	look = {"eyes": [Color("6b4632"), Color("35211a")], "fuzz": Vector2(0.09, 150.0)}
	numbers = {
		"gaits": ["walk", "trot", "run"], "changes": [0.95, 1.70], "step": 1.15,
		"graze": Vector2(0.9, 0.55), "dip": 0.25,
		"instead": {"sit": ""},
		"lie": {K.LID: 0.7}, "lie_paws": 0.6,
		"sleep": {K.CURL: 1.9, K.BOW: 0.25, K.NECK: -0.35, K.NECK_YAW: 0.75, K.HEAD: -0.18, K.HEAD_YAW: 1.35, K.HEAD_ROLL: 0.20, K.TAIL_YAW: 0.0},
		"alert": {K.HEAD: 0.24, K.NECK: 0.10},
		"turn": 0.8, "up": 0.4, "tail": [0.0, 1.0, 0.0], "ears": 0.3,
		"idle": ["sniff", "sniff", "sniff", "shake", "yawn"],
	}
	happy = "ball"
	super()


func long_of(what: String) -> float:
	return 3.3 if what == "ball" else super(what)


func play_own(what: String, t: float, long: float) -> bool:
	if what != "ball":
		return false
	# In with a snap, a while as a ball that rocks a little, then the nose comes out to see who it was.
	var curled := smoothstep(0.0, 0.28, t) * (1.0 - 0.42 * smoothstep(1.45, 1.75, t)) * (1.0 - smoothstep(2.55, long - 0.1, t))
	var tight := smoothstep(0.55, 1.0, curled)
	roll_up(curled)
	add(K.ROLL, sin((t - 0.3) * 9.0) * 0.16 * tight * exp(-(t - 0.3) * 1.6))
	add(K.LIFT, 0.02 * sin(clampf(t / 0.28, 0.0, 1.0) * PI))
	# Peeping.
	var peeps := hill(t, 1.6, 1.8, 2.5, 2.8)
	add(K.HEAD, 0.35 * peeps + sin(t * 13.0) * 0.05 * peeps)
	mix(K.HEAD_YAW, sin(t * 3.0) * 0.3, peeps)
	smile(hill(t, 2.6, 2.8, long - 0.2, long))
	return true


## 1 is a ball: only spines are to be seen.
func roll_up(much: float) -> void:
	mix(K.HIP_Y, 0.082, much)
	mix(K.HIP_Z, 0.050, much)
	mix(K.PITCH, 0.0, much)
	mix(K.BOW, 2.7, much)
	mix(K.NECK, -1.9, much)
	mix(K.HEAD, -2.75, much)
	mix(K.HEAD_YAW, 0.0, much)
	mix(K.NECK_YAW, 0.0, much)
	mix(K.LID, -0.45, smoothstep(0.7, 1.0, much))
	mix(K.LID_LOW, -0.55, smoothstep(0.7, 1.0, much))
	for k in 4:
		put(k, Vector3(rig.soles[k].x * 0.55, 0.045, -0.012 if k < 2 else 0.022), much)
