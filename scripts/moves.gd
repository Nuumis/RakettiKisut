extends RefCounted
## Tells her about her tricks (player.gd), one at a time and each only once: a
## trick she has already found by herself is never explained.
## What she has done is remembered in Game.extra["moves"]: trick -> how many times.

## [the trick, what she must have done first and how many times, the message]
const TIPS := [
	["flip", "jump", 4, "Paina ✕ vielä kerran ilmassa, niin teet kuperkeikan!"],
	["dash", "jump", 5, "Paina ○ ilmassa, niin syöksyt eteenpäin!"],
	["kick", "wall", 1, "Hyppää seinää päin ja paina ✕ uudestaan, niin ponnistat seinästä!"],
]
## A trick is counted no further than this.
const ENOUGH := 5
## When all tricks and all tips are in the list, there is nothing left to tell.
const ALL := 8
## Tips do not come closer together than this, in seconds.
const REST := 12.0

static var _next_tip := 0.0
static var _last_wall := 0.0


static func note(what: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if what == "wall":
		# Sliding is told of on every step: count it once for each slide.
		var fresh := now - _last_wall > 0.5
		_last_wall = now
		if not fresh:
			return
	var done = Game.extra.get("moves", {})
	if typeof(done) != TYPE_DICTIONARY:
		done = {}
	if done.size() >= ALL and int(done.get(what, 0)) >= ENOUGH:
		return  # she knows it all
	done[what] = mini(int(done.get(what, 0)) + 1, ENOUGH)
	Game.extra["moves"] = done
	if now < _next_tip:
		return
	for tip in TIPS:
		# With the jetpack or the wings on, ✕ in the air does something else.
		if tip[0] == "flip" and (Game.is_wearing("jetpack") or Game.is_wearing("butterfly_wings")):
			continue
		if what == tip[1] and int(done.get(tip[0], 0)) == 0 and int(done[what]) >= int(tip[2]) and not done.has("told_" + String(tip[0])):
			done["told_" + String(tip[0])] = 1
			_next_tip = now + REST
			Game.toast.emit(tip[3])
			return
