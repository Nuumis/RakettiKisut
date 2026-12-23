extends RefCounted
## The game with a fish on the line, without anything to look at: how far the fish still is,
## what it does, and what comes of her holding the button or letting go. fishing.gd shows
## it, and the test plays hundreds of these in a moment to see how long they take.
##
##     fight.begin(Facts.of("pike"), 82.0, Game.rod_stats(), false)
##     for word in fight.step(delta, holding):  ...
##
## While the fish rests, holding the button reels it in. Before it pulls it gives a warning
## for a moment, and then she lets go. Holding on while it pulls spoils nothing with most
## fish; only those that can slip off do so in the end, and they come back tired.
## Doing it well is nicer: letting go in time tires the fish, and a press right when it
## rests again heaves it a good bit nearer.
##
## step() gives back what happened: "warn", "pull", "rest", "heave", "tired", "jump" (it leaps
## with this pull), "wake", "run" (a legend is off again), "beat", "slip" and "landed".
##
## `way` "heavy" is no fish but a thing from the bottom: it never pulls, but it sticks in the
## mud here and there ("stuck"), and comes off with a jerk ("loose").

enum Mood { REST, WARN, PULL }

## How the fish of each `way` behave: how long they rest and pull (seconds, from-to), how
## fast they get away while they pull (parts of the whole way in a second), and how easily
## they come while they rest.
const WAYS := {
	"calm": {"rest": [1.5, 2.3], "pull": [0.35, 0.55], "away": 0.04, "ease": 1.0},
	"dart": {"rest": [0.75, 1.35], "pull": [0.3, 0.45], "away": 0.08, "ease": 1.12},
	"strong": {"rest": [1.3, 2.0], "pull": [0.9, 1.5], "away": 0.07, "ease": 1.0},
	"jump": {"rest": [1.2, 1.9], "pull": [0.95, 0.95], "away": 0.05, "ease": 1.05},
	"dive": {"rest": [1.5, 2.3], "pull": [0.8, 1.2], "away": 0.1, "ease": 0.85},
	"dance": {"rest": [0.95, 0.95], "pull": [0.55, 0.55], "away": 0.05, "ease": 1.2},
	"sleepy": {"rest": [0.6, 1.0], "pull": [0.45, 0.8], "away": 0.08, "ease": 1.0},
	"heavy": {"rest": [900.0, 900.0], "pull": [0.3, 0.3], "away": 0.0, "ease": 1.0},
}
## How long hauling up a thing takes, and where on the way it sticks for a moment.
const HAUL := 1.9
const STICKS := [0.66, 0.3]
const STUCK := 0.38
## How long the warning before a pull is, in seconds.
const WARNING := 0.34
## Letting go this soon after a pull began is in time.
const IN_TIME := 0.45
## Pressing this soon after a fish begins to rest heaves it nearer.
const HEAVE := 0.42
## Short taps count as holding for this long.
const TAP := 0.24
## What a legend does after each of its runs.
const LEGEND_RUNS := ["jump", "strong", "dive", "jump"]

var left := 1.0
var mood := Mood.REST
var time := 0.0
## 0 to 1: how near it is to slipping off (only for the fish that can).
var strain := 0.0
## 0 to 1: how tired it is; a tired fish pulls for a shorter time.
var tired := 0.0
var way := "calm"
var asleep := false
## How hard it pulls just now, 0 to 1, for the rod, the line and the sound.
var force := 0.0
## Heaves in a row.
var row := 0
## How often this same fish has slipped off already. The second time it has had enough: after
## that it holds on, whatever she does, and she who never lets go gets it as well.
var slipped := 0

var _work := 3.0
var _hold := 1.4
var _slips := false
var _easy := false
var _next := 0.0
var _long := 1.0
var _held := 0.0
var _was := false
var _good := false
var _said := false
var _runs: Array = []
var _legend := false
var _run_left := 0.0
var _sticks: Array = []
var _stuck := 0.0


## How many seconds of reeling it takes with a plain rod, if the fish only rested.
static func work(cm: float, rare: int) -> float:
	var much := 1.9 + 1.4 * smoothstep(8.0, 32.0, cm) + 1.9 * smoothstep(30.0, 65.0, cm) + 2.6 * smoothstep(60.0, 120.0, cm)
	return much * [1.0, 1.12, 1.3, 1.5][clampi(rare, 0, 3)]


func begin(info: Dictionary, cm: float, rod: Dictionary, easy := false) -> void:
	way = info["way"] if WAYS.has(info["way"]) else "calm"
	_easy = easy
	_work = 3.0 if easy else work(cm, info["rare"]) / pow(float(rod["reel"]), 0.6)
	_hold = float(rod["hold"])
	_slips = info["escape"] and not easy and slipped < 2
	left = 1.0
	strain = 0.0
	tired = clampf(tired, 0.0, 0.6)
	time = 0.0
	row = 0
	asleep = way == "sleepy" and not easy
	mood = Mood.REST
	_long = _span("rest") * 0.8
	_next = _long
	_held = 0.0
	_was = false
	_good = false
	_said = false
	_run_left = 0.0
	_legend = int(info["rare"]) >= 3
	_runs = [0.68, 0.36] if _legend and not easy else []
	_stuck = 0.0
	_sticks = []
	if way == "heavy":
		_work = HAUL
		_slips = false
		_sticks = STICKS.duplicate()


## The strike was perfect: half of the way is done already.
func half_way() -> void:
	left = minf(left, 0.55)
	_sticks = _sticks.filter(func(at: float) -> bool: return at < 0.5)
	_runs = _runs.filter(func(at: float) -> bool: return at < 0.5)


func step(delta: float, holding: bool) -> Array[String]:
	var told: Array[String] = []
	time += delta
	var pressed := holding and not _was
	_was = holding
	_held = TAP if holding else maxf(0.0, _held - delta)
	if _easy:
		# The first fish of the story: any way of pressing brings it in, and none at all does too, more slowly.
		left -= delta / _work * (1.0 if _held > 0.0 else 0.45)
		force = 0.45 + 0.1 * sin(time * 7.0)
		if left <= 0.0:
			told.append("landed")
		return told
	if way == "heavy":
		if _stuck > 0.0:
			_stuck -= delta * (1.0 if holding else 0.5)
			force = move_toward(force, 1.0, delta * 9.0)
			if _stuck <= 0.0:
				told.append("loose")
			return told
		left -= delta / _work * (1.0 if _held > 0.0 else 0.3)
		force = move_toward(force, 0.72 if _held > 0.0 else 0.4, delta * 5.0)
		if left <= 0.0:
			left = 0.0
			told.append("landed")
		elif not _sticks.is_empty() and left < float(_sticks[0]):
			_sticks.pop_front()
			_stuck = STUCK
			told.append("stuck")
		return told
	if _run_left > 0.0:
		# A legend is off again, and nothing can hold it. It soon has enough.
		_run_left -= delta
		left = minf(1.0, left + delta * 0.2)
		force = 1.0
		if _run_left <= 0.0:
			_rest(told)
		return told
	_next -= delta
	match mood:
		Mood.REST:
			if asleep:
				if left < 0.55:
					asleep = false
					told.append("wake")
					_pull(told)
					_next = 1.1
			elif _next <= 0.0:
				mood = Mood.WARN
				_next = WARNING
				told.append("warn")
		Mood.WARN:
			if _next <= 0.0:
				_pull(told)
		Mood.PULL:
			if _next <= 0.0:
				_rest(told)
	var info: Dictionary = WAYS[way]
	if mood == Mood.PULL:
		var since := _long - _next
		var too_long := holding and since > IN_TIME
		if holding:
			_good = _good and since <= IN_TIME
		left = minf(1.0, left + float(info["away"]) * delta * (1.4 if too_long else 0.7) * (1.0 - tired * 0.5))
		if _slips and holding and since > 0.12:
			strain += delta / _hold
			if strain >= 1.0:
				told.append("slip")
				return told
		elif not holding:
			strain = maxf(0.0, strain - delta * 0.7 / _hold)
		force = move_toward(force, 1.0 if holding else 0.72, delta * 8.0)
		return told
	# It rests: hold on and reel.
	if pressed and mood == Mood.REST and _long - _next < HEAVE and _said:
		_said = false
		row += 1
		left -= (0.42 + 0.1 * mini(row, 4)) / _work * (1.5 if way == "dance" else 1.0)
		told.append("heave")
	if _held > 0.0:
		# (kalat) No fight goes on for ever: when it has lasted a while the fish comes more and more easily.
		var weary := 1.0 + 0.14 * maxf(0.0, time - (18.0 if _legend else 7.0))
		left -= delta / _work * float(info["ease"]) * (1.5 if asleep else 1.0) * weary
	else:
		# It tires by itself, too: nothing ever stands quite still.
		left -= delta / _work * 0.12
	if not holding:
		strain = maxf(0.0, strain - delta * 0.7 / _hold)
	force = move_toward(force, 0.5 if _held > 0.0 else 0.22, delta * 5.0)
	if left <= 0.0:
		left = 0.0
		told.append("landed")
	elif not _runs.is_empty() and left < float(_runs[0]):
		_runs.pop_front()
		way = LEGEND_RUNS[(_runs.size() + 1) % LEGEND_RUNS.size()]
		_run_left = 1.1
		mood = Mood.PULL
		told.append("run")
	return told


func _pull(told: Array[String]) -> void:
	mood = Mood.PULL
	_long = _span("pull") * (1.0 - 0.45 * tired)
	_next = _long
	_good = true
	told.append("jump" if way == "jump" else "pull")


func _rest(told: Array[String]) -> void:
	mood = Mood.REST
	_long = _span("rest") * (1.0 + 0.3 * tired)
	_next = _long
	_said = true
	told.append("rest")
	if way == "dance":
		told.append("beat")
	if _good:
		tired = minf(1.0, tired + 0.16)
		told.append("tired")
	else:
		row = 0
	_good = false


func _span(what: String) -> float:
	var between: Array = WAYS[way][what]
	return randf_range(between[0], between[1])
