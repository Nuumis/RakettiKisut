extends "res://scripts/critters/four_legs.gd"
## The monkey: on all fours it trots about with its tail up like a question mark, and it sits like a little person.
## The one that talks, sits on a bench or races (monkey.gd) is this too: its moods "ride" (hands on the handlebars,
## feet on the pegs, the seat at its own place) and "hug" (it holds on to somebody's back).

const NAME := "apina"
const HABIT := ["ground", 0.8, 8.0]
const VOICE := "chirp"
const FOOD := ["berries", "apple", "bun", "cookie", "banana"]

const Monkey := preload("res://scripts/monkey.gd")

## How far a racer leans into the turn.
var lean := 0.0


func build() -> void:
	model = "monkey"
	var coat: Array = Monkey.COATS[critter.variant % Monkey.COATS.size()]
	var skin: Array = coat[1]
	colors = {"fur": coat[0], "skin": skin, "hand": [skin[0].lerp(coat[0][0], 0.28), skin[1].lerp(coat[0][1], 0.28)]}
	look = {"eyes": [Color("6b4030"), Color("33201a")], "fuzz": Vector2(0.09, 70.0)}
	numbers = {
		"gaits": ["walk", "trot", "bound"], "changes": [0.75, 1.75], "bounce": 1.1,
		"graze": Vector2(1.25, 0.85), "dip": 0.42,
		"sit": {K.BOW: 0.55, K.KNEES: 0.95, K.SPREAD: 0.12, K.TAIL_UP: -0.45}, "seat": 0.10, "sit_feet": 0.62, "sit_reach": 0.80, "sit_narrow": 0.55,
		"alert_up": 1.20, "alert": {K.HIP_Y: 0.255, K.HIP_Z: 0.07, K.NECK: 0.35, K.BOW: 0.15, K.KNEES: 0.25, K.TAIL_UP: -0.5},
		"instead": {"lie": "sit"},
		"tail": [0.16, 1.5, 0.30], "tail_run": Vector2(-0.10, 0.05), "ears": 0.3,
		"idle": ["sniff", "scratch", "shake", "yawn"], "idle_sit": ["scratch", "yawn", "wash"], "often": Vector2(3.0, 9.0),
	}
	happy = "cheer"
	super()


## Sitting on something, with the hands and the feet where a rider or a baby has them.
func more_poses(poses: Dictionary) -> void:
	if poses.has("ride"):
		return
	# It nods off where it sits, its chin on its chest.
	var nap: PackedFloat32Array = (poses["sit"] as PackedFloat32Array).duplicate()
	Poses.fill(nap, {K.LID: -0.46, K.LID_LOW: -0.54, K.NECK: nap[K.NECK] - 0.30, K.HEAD: -0.42, K.HEAD_ROLL: 0.16, K.BOW: 0.80, K.EARS: 0.2})
	poses["sleep"] = nap
	for what: String in ["ride", "hug"]:
		var pose: PackedFloat32Array = (poses["sit"] as PackedFloat32Array).duplicate()
		Poses.fill(pose, {K.HIP_Y: 0.075, K.HIP_Z: 0.02, K.PITCH: 1.12, K.BOW: 0.35, K.NECK: 0.55, K.HEAD: 0.02, K.TAIL_UP: -0.35})
		for k in 2:
			var side := -1.0 if k == 0 else 1.0
			if what == "ride":
				Poses.foot(pose, k, Vector3(0.180 * side, 0.225, -0.280), 0.2, 0.0)
				Poses.foot(pose, k + 2, Vector3(0.135 * side, -0.100, -0.150))
			else:
				Poses.foot(pose, k, Vector3(0.105 * side, 0.300, -0.225), 0.4, 0.0)
				Poses.foot(pose, k + 2, Vector3(0.155 * side, 0.030, -0.185), 0.5, 0.0)
		poses[what] = pose


func long_of(what: String) -> float:
	return 1.9 if what == "cheer" else super(what)


func _bend(delta: float) -> void:
	if _pose == "ride":
		_now[K.HEAD_YAW] -= lean * 0.8
		_now[K.HEAD_ROLL] -= lean * 0.35
	super(delta)


func play_own(what: String, t: float, long: float) -> bool:
	if what != "cheer":
		return false
	# It sits down and throws its arms up; a rider keeps one hand on the handlebars.
	var up := hill(t, 0.0, 0.35, long - 0.4, long)
	if _pose != "ride" and _pose != "hug":
		mix_pose("sit", up)
		put_feet("sit", up, [2, 3])
	add(K.HEAD, 0.16 * up)
	add(K.HEAD_ROLL, sin(t * 9.0) * 0.12 * up)
	add(K.JAW, 0.30 * up)
	add(K.HIP_Y, absf(sin(t * 9.0)) * 0.018 * up)
	Poses.hold(rig, _now, _places, _turns)
	for k in 2:
		if _pose == "ride" and k == 0:
			continue
		var side := -1.0 if k == 0 else 1.0
		var first: int = rig.legs[k][0]
		var shoulder: Vector3 = _places[rig.parents[first]] + _turns[rig.parents[first]] * rig.offsets[first]
		put(k, shoulder + Vector3(side * (0.165 + 0.035 * sin(t * 14.0 + k)), 0.165, -0.07), up)
		mix(K.FEET + k * Poses.EACH + 3, 1.4, up)
	smile(hill(t, 0.1, 0.3, long - 0.4, long - 0.1))
	return true
