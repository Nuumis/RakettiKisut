extends RefCounted
## Fishes with the button like a child would, for the tests of fishing. `how` it plays:
##   good      strikes soon, lets go in time, heaves when the fish rests again
##   child     slow, late, and sometimes holds on when the ring is red
##   always    holds the button down whatever happens
##   never     throws, and then presses nothing at all
##   early     taps all the time while the fish is still coming
##   late      strikes when it is nearly too late, and lets go too late
##   masher    taps and taps
##
##     var one := Angler.new(tree, fishing, "child")
##     var told: Dictionary = await one.fish()
##     told: "seconds" (from the press to the fish in her arms), "all" (until she can throw again),
##           "bite" (seconds until the first bite), "fight" (seconds with it on the line), "what" (the
##           catch, {} if there was none), "missed" (how often it got away and came back), "calm" (the longest
##           time in which nothing at all happened)

const STEP := 1.0 / 60.0

var tree: SceneTree
var fishing: Node3D
var how := "good"
## Pretends that time runs so many times faster than the rest of the world.
var fast := 1

var _down := false
var _seen_mood := 0
var _mood_for := 0.0
var _will := true
var _tap := 0.0
var _slow := 0.3


func _init(the_tree: SceneTree, what: Node3D, plays := "good") -> void:
	tree = the_tree
	fishing = what
	how = plays


func fish(most := 90.0) -> Dictionary:
	var told := {"seconds": -1.0, "all": 0.0, "bite": -1.0, "fight": 0.0, "what": {}, "missed": 0, "calm": 0.0}
	var got := func(what: Dictionary) -> void: told["what"] = what.duplicate()
	var away := func(_id: String) -> void: told["missed"] += 1
	fishing.caught.connect(got)
	fishing.got_away.connect(away)
	var time := 0.0
	var state := -1
	var since := 0.0
	button(true)
	await tree.process_frame
	await tree.process_frame
	button(false)
	if fishing.state == fishing.State.IDLE:
		# (Perhaps another thing answered the button.)
		fishing.start()
	while time < most:
		await tree.process_frame
		for k in fast - 1:
			fishing._process(STEP)
			fishing.shadows._process(STEP)
			time += STEP
			since += STEP
			_live(STEP)
		var step: float = fishing.get_process_delta_time()
		time += step
		since += step
		if fishing.state != state:
			state = fishing.state
			since = 0.0
			_slow = {"good": randf_range(0.2, 0.5), "child": randf_range(0.45, 1.1), "always": 0.0, "never": 0.0, "early": 0.3, "late": randf_range(1.5, 2.1), "masher": 0.0}[how]
			if state == fishing.State.BITE and told["bite"] < 0.0:
				told["bite"] = time
			if state == fishing.State.SHOW:
				told["seconds"] = time
		if state == fishing.State.FIGHT:
			told["fight"] += step * fast
		if state == fishing.State.IDLE:
			break
		_live(step)
		button(_wants(since))
	button(false)
	told["all"] = time
	fishing.caught.disconnect(got)
	fishing.got_away.disconnect(away)
	return told


## The mood of the fish as she notices it: a moment later.
func _live(delta: float) -> void:
	_tap = fmod(_tap + delta, 0.26)
	if fishing.state != fishing.State.FIGHT:
		_seen_mood = 0
		_mood_for = 0.0
		return
	if fishing.fight.mood == _seen_mood:
		_mood_for = 0.0
		return
	_mood_for += delta
	if _mood_for > {"good": 0.16, "child": 0.4, "late": 0.75}.get(how, 0.2):
		_seen_mood = fishing.fight.mood
		_mood_for = 0.0
		_will = randf() < 0.3  # (a child does not always let go)


## Is the button down now?
func _wants(since: float) -> bool:
	var S = fishing.State
	match fishing.state:
		S.AIM:
			return how == "always" and (since < 0.9 or fishing._easy)
		S.CAST:
			return how == "always" or (how == "masher" and _tap < 0.13)
		S.WAIT:
			if how == "always":
				return true
			if how in ["early", "masher"]:
				return _tap < 0.13
			return how == "child" and fmod(since, 1.9) > 1.8
		S.BITE:
			match how:
				"never":
					return false
				"always":
					return true
				"masher":
					return _tap < 0.13
			return since > _slow
		S.FIGHT:
			match how:
				"never":
					return false
				"always":
					return true
				"masher":
					return _tap < 0.13
				"child":
					return _seen_mood != 2 or _will
			return _seen_mood == 0
		S.SHOW:
			if how == "never":
				return false
			if how == "always":
				return since < 0.3 or fmod(since, 2.0) < 1.7
			if how in ["masher", "early"]:
				return _tap < 0.13
			return since > (1.5 if how == "good" else 2.2) and fmod(since, 0.4) < 0.2
	return false


func button(down: bool) -> void:
	if down == _down:
		return
	_down = down
	var event := InputEventAction.new()
	event.action = "interact"
	event.pressed = down
	Input.parse_input_event(event)


## A place on the shore of a water of this kind, where she can throw; she is put there. Vector3.ZERO: none.
static func stand_by(space: Node, kind: String, number := 0) -> Vector3:
	var fishing = space.fishing
	var planet: Node3D = fishing.planet
	var player = space.player
	var dice := RandomNumberGenerator.new()
	dice.seed = 77 + number * 13
	var radius: float = planet.ground_radius
	for tries in 60000:
		var dir := Vector3(dice.randfn(), dice.randfn(), dice.randfn()).normalized()
		if planet.water_kind(dir) != kind or planet.water_depth(dir) < 0.35:
			continue
		# Walks ashore from there.
		var way := dir.cross(Vector3(dice.randfn(), dice.randfn(), dice.randfn())).normalized()
		for k in range(1, 60):
			var at := dir.rotated(way, k * 0.25 / radius)
			if planet.water_depth(at) > 0.0:
				continue
			var shore := dir.rotated(way, (k * 0.25 + 0.5) / radius)
			if planet.water_depth(shore) > 0.0 or absf(planet.height(shore) - planet.water_level) > 1.6:
				break
			# (No other water near, so that all she catches comes from this one.)
			var alone := true
			for a in 16:
				for metres: float in [2.0, 4.0, 6.0]:
					var near: Vector3 = fishing._along(shore, dir.cross(shore).normalized().rotated(shore, a * TAU / 16.0), metres)
					alone = alone and planet.water_kind(near) in ["", kind]
			if not alone:
				break
			player.place(shore, dir)
			fishing._look_cache = {}
			var ahead: Dictionary = fishing._look_ahead()
			if not ahead.is_empty() and float(ahead["last"]) - float(ahead["first"]) > 1.0 and planet.water_kind(fishing._water_ahead()) == kind:
				return shore
			break
	return Vector3.ZERO
