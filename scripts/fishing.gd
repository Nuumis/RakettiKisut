extends Node3D
## Fishing, at any water. Shadows of fish glide under the surface (fish_shadows.gd), and it is
## they that bite. One button does everything:
##   a tap of □        throws the float to the best place in front of her
##   holding □         a ring glides out over the water and back; letting go throws there
##   while she waits   the fish comes, sniffs, circles, nudges; a tap jerks the lure and makes it curious
##   the float sinks   □ within a good while hooks it; at once is "Täydellinen!"
##   on the line       hold □ while the ring round the fish is green, let go while it is red (fishing_fight.gd)
##   in her arms       she shows it to us with its card; □ goes on, and the next □ throws there again
## Nothing is ever lost: a fish that is missed comes back, one that slips off waves its tail and
## comes back tired.
## What makes her throw once more is in fisher.gd: points and ranks, and luck: each catch in a
## row at the same water brings little stars round her float, and with them bigger and rarer
## fish. Bubbles tell where something lies at the bottom; a golden shadow is a golden fish; and
## every water has a legend, a huge shadow that takes her hook when she knows the water well.
##
## The parts: water_marks.gd (rings and drops), fishing_tackle.gd (rod, line, float),
## fishing_poses.gd (how she stands and holds things), fishing_sounds.gd, ui_catch.gd (the card),
## fishing_facts.gd (what each fish is like). `player` and `planet` must be set before this is added.
##
## For other parts of the game: the signals below, `contest` (fishing_contest.gd) and `reach_more`.

const Pal := preload("res://scripts/pal.gd")
const Items := preload("res://scripts/items.gd")
const Facts := preload("res://scripts/fishing_facts.gd")
const Fight := preload("res://scripts/fishing_fight.gd")
const Marks := preload("res://scripts/water_marks.gd")
const Build := preload("res://scripts/build.gd")
const Shadows := preload("res://scripts/fish_shadows.gd")
const Tackle := preload("res://scripts/fishing_tackle.gd")
const Poses := preload("res://scripts/fishing_poses.gd")
const Sounds := preload("res://scripts/fishing_sounds.gd")
const Card := preload("res://scripts/ui_catch.gd")
const Voices := preload("res://scripts/voices.gd")
const Fisher := preload("res://scripts/fisher.gd")
const Gear := preload("res://scripts/gear.gd")
const Things := preload("res://scripts/fishing_things.gd")
const Clay := preload("res://scripts/clay.gd")
const RING := preload("res://shaders/brush_ring.gdshader")

enum State { IDLE, CAST, WAIT, BITE, FIGHT, REEL, AIM, SHOW }

## The float has come down at `dir` (a direction from the planet's middle).
signal threw(dir: Vector3)
## A fish is in her arms: {"id", "cm", "golden", "rare", "first", "record", "before", "count", "water", "perfect",
## "earned"}, or a thing from the bottom: {"id", "find": true, "line", "coins", "item", "first", "count", "water", "earned"}.
signal caught(what: Dictionary)
## One slipped off or was not pulled in time.
signal got_away(id: String)

## How long she has to react to a bite, in seconds. Generous on purpose.
const BITE_WINDOW := 1.8
## A pull this soon after the bite ended still hooks the fish.
const LATE_GRACE := 0.6
## A strike this quick is perfect.
const PERFECT := 0.35
## A press shorter than this is a tap: the float goes to the best place by itself.
const TAP := 0.24
## How long the rod goes back before it is thrown, and how long the fish flies into her arms.
const WIND_UP := 0.2
const REEL_TIME := 0.74
## How far from her the float may land, and how near the water must start.
const CAST_NEAREST := 0.8
const CAST_FURTHEST := 5.6
const OFFERED := 4.2
const CAST_FROM_BOAT := 2.2
## The water must be at least this deep where the float lands.
const DEEP_ENOUGH := 0.3
## A fish this near to the float comes to it, in metres; further off another rises from the deep.
const COMES_FROM := 4.2
## What the ring round the fish and the line say.
const GREEN := Color("b5ec84")
const YELLOW := Color("ffd84a")
const RED := Color("f0323c")
const THREAD := Color("fffbe2")
## The first few catches have a line of help on the screen.
const HELPS := 4
## So many catches in a row at the same water, and there is a star round her float (another, another ...).
const STARS_AT := [1.0, 3.0, 6.0, 10.0, 15.0]

var player: Node3D
var planet: Node3D:
	set(value):
		planet = value
		if marks != null:
			if is_active():
				stop()
			_row_at = Vector3.ZERO
			row = floorf(row * 0.4)
			marks.clear()
			shadows.planet = value
			shadows.clear()
var state := State.IDLE
var marks: Marks
var shadows: Shadows
var tackle: Tackle
var poses: Poses
var sounds: Sounds
var card: Card
var fight := Fight.new()

## 0 to 5, the stars round her float: bigger fish, rarer fish, more golden ones.
var luck := 0.0
## Catches in a row at this water (half ones for a perfect strike).
var row := 0.0
## Metres added to how far she can throw, besides what her rod and line do.
var reach_more := 0.0
## A contest is on (fishing_contest.gd): the card is shorter, no surprises and no legends.
var contest := false

var _time := 0.0
var _wait := 0.0
var _target := Vector3.ZERO  # where the float rests on the water
var _shore := Vector3.ZERO   # where the line meets the water nearest her
var _just_missed := false
var _one: Shadows.Fish       # the fish that comes, bites and is on the line
## What kind of fish it is. (Tests may choose.)
var _species: String:
	get:
		return _one.id if _one != null else "fish"
	set(id):
		if _one != null:
			_one.id = id
			shadows.grow(_one, Facts.length(id, luck))
## It pulls, or is about to: let go.
var _thrashing: bool:
	get:
		return state == State.FIGHT and fight.mood != Fight.Mood.REST

var _way := Vector3.FORWARD   # from her to the float, along the ground
var _near := 1.0              # metres to the water's edge that way, and to where it bit
var _far := 3.0
var _stood := Vector3.ZERO
var _again := Vector3.ZERO    # she threw there last, from here
var _again_from := Vector3.ZERO
var _tapped := true
var _spot := Vector3.ZERO     # where the ring is, while she aims
var _steer := 0.0
var _push_time := 0.0
var _bob := Poses.Spring.new()
var _sag := Poses.Spring.new(0.3)
var _tilt := Poses.Spring.new()
var _from := Vector3.ZERO
var _flight := 0.6
var _nudges := 0
var _jerk_rest := 0.0
var _jerks := 0
var _clock := 0.0             # seconds of fishing, and when she pressed last
var _pressed_at := -9.0
var _tapping := false
var _coming := 0.0
var _side := Vector3.ZERO
var _swing := Poses.Spring.new()
var _kick := Poses.Spring.new()
var _shown_left := 1.0
var _wake_in := 0.0
var _buzz_in := 0.0
var _heave_left := 0.0
var _leap := -1.0
var _leap_side := 1.0
var _dir_now := Vector3.UP
var _fish: Node3D             # the model, when it is out of the water
var _fish_id := ""
var _fish_at := Transform3D.IDENTITY
var _perfect := false
var _easy := false
var _shown_way := ""
var _catch := {}
var _turn_from := Vector3.ZERO
var _turn_to := Vector3.ZERO
var _turned := 1.0
var _turn_quick := 2.5
var _told := {}
var _away := {}               # the fish she has put away or let go, for a moment
var _ring: MeshInstance3D
var _ring_ink: ShaderMaterial
var _ring_seen := 0.0
var _ring_color := GREEN
var _alert: Label3D
var _look_cache := {}
var _way_wait := 0.0  # until the ducks are looked at again
var _was_pitch := NAN
var _blocked := false
var _row_at := Vector3.ZERO   # where the last one was caught, and how long ago
var _row_since := 0.0
var _stars_out := 0
var _stars_seen := 0
var _tease := false           # the legend has gone by, and did not bite
var _frog := {}               # who lived in the boot
var _casts_since_find := 0
var _rod_reach := 0.0         # metres that her rod and line add
var _casts_since_legend := 0
var _legend_rest := 0         # so many casts until a legend may take her hook again


func _ready() -> void:
	add_to_group("interactable")
	marks = Marks.new()
	marks.name = "Marks"
	add_child(marks)
	sounds = Sounds.new()
	sounds.name = "Sounds"
	add_child(sounds)
	shadows = Shadows.new()
	shadows.name = "FishShadows"
	shadows.player = player
	shadows.planet = planet
	shadows.marks = marks
	shadows.sounds = sounds
	shadows.pick = pick_at
	shadows.measure = func(id: String) -> float: return Facts.length(id, luck)
	shadows.gild = func() -> bool: return Fisher.open() and randf() < Fisher.golden_chance(Game.lure(), luck)
	shadows.legend_of = func(kind: String) -> String: return Fisher.legend_of(kind) if Fisher.open() and not contest else ""
	add_child(shadows)
	tackle = Tackle.new()
	tackle.name = "Tackle"
	add_child(tackle)
	poses = Poses.new()
	poses.girl = player.girl
	poses.tackle = tackle

	_ring_ink = ShaderMaterial.new()
	_ring_ink.shader = RING
	_ring_ink.render_priority = 2
	_ring = MeshInstance3D.new()
	_ring.name = "Ring"
	_ring.mesh = PlaneMesh.new()
	(_ring.mesh as PlaneMesh).size = Vector2(2.0, 2.0)
	_ring.material_override = _ring_ink
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.extra_cull_margin = 3.0
	add_child(_ring)

	_alert = Label3D.new()
	_alert.text = "!"
	_alert.font = load("res://fonts/names.tres")
	_alert.font_size = 190
	_alert.pixel_size = 0.0068
	_alert.modulate = Pal.SCARLET
	_alert.outline_size = 44
	_alert.outline_modulate = Color("fffbe6")
	_alert.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_alert.no_depth_test = true
	_alert.render_priority = 12
	_alert.outline_render_priority = 11
	add_child(_alert)

	# The card is drawn on the full-size screen, not in the small 3D picture.
	card = Card.new()
	card.name = "Catch"
	card.custom_viewport = get_tree().root
	card.heard = func(what: String, pitch: float) -> void:
		match what:
			"tick":
				sounds.play("tick", -6.0, pitch)
			"counted":
				sounds.play("tick", 0.0, 1.9)
			"luck", "coins":
				sounds.play(what, -4.0, pitch)
			"gift":
				sounds.play("pling", -3.0, pitch)
			_:
				sounds.play(what)
				_buzz(0.3, 0.2, 0.08)
	add_child(card)
	_hide_all()


func is_active() -> bool:
	return state != State.IDLE


# ------------------------------------------------------------ "press □"

## While fishing this always wins the □ button. Otherwise it is offered when
## she stands at the edge of water, facing it, and not swimming.
func reach_distance(_from_there: Vector3) -> float:
	if state != State.IDLE:
		return -1.0
	if player.swimming or player.indoors or (player.riding and player.boat == null):
		return INF
	if player.boat != null and Game.best_rod() == "":
		return INF  # out boating without a rod: no need to mention it all the time
	if Game.best_rod() == "" and planet.arc(player.global_position.normalized(), planet.pond_dir) > planet.pond_radius + 7.0:
		return INF  # and only by the pond of the village, where Mirri tells about it: elsewhere she feeds ducks and dives
	var ahead := _look_ahead()
	if ahead.is_empty():
		return INF
	return 1.2 if player.boat != null or is_easy() or float(ahead["first"]) < OFFERED else INF


func prompt() -> String:
	match state:
		State.IDLE:
			if Game.best_rod() == "":
				return "Tarvitset ongen. Sen saa tavarakaupasta."
			return "[E]  Kalasta    [U]" if _has_lures() else "[E]  Kalasta"
		State.WAIT:
			return "Odota, että koho uppoaa…" if _helps() else ""
		State.BITE:
			return "[E]  VEDÄ!"
		State.FIGHT:
			if not _helps():
				return ""
			return "Päästä irti! Kala riuhtoo." if fight.mood == Fight.Mood.PULL else "[E]  Pidä pohjassa ja kelaa!"
		State.SHOW:
			return "[E]  Jatka" if _time > 2.6 else ""
	return ""


## Only somebody who has not caught many fish yet needs words for it.
func _helps() -> bool:
	var many := 0
	for id: String in Game.caught():
		many += int(Game.caught()[id])
	return many < HELPS


func _has_lures() -> bool:
	for id in Items.ITEMS:
		if Items.ITEMS[id].has("lure") and Game.has(id):
			return true
	return false


func interact(_who: Node) -> void:
	if state != State.IDLE:
		press()
	elif Game.best_rod() == "":
		Sfx.play("nope")
		Game.toast.emit("Tarvitset ensin ongen!")
	else:
		_begin(false)


## Throws the line out onto the water in front of her.
func start() -> void:
	_begin(true)


func _begin(tapped: bool) -> void:
	if state != State.IDLE:
		return
	var landing := _water_ahead()
	if landing == Vector3.ZERO:
		return
	_finish_away()
	_tapped = tapped
	_easy = is_easy()
	_weigh_luck()
	_stood = player.global_position
	_spot = landing
	_steer = 0.0
	_ring_seen = 0.0
	_perfect = false
	fight.tired = 0.0
	fight.slipped = 0
	_was_pitch = player.rig.pitch if is_nan(_was_pitch) else _was_pitch
	_turn_toward(landing, 0.16)
	poses.seated = player.riding
	poses.begin()
	poses.go("wind")
	sounds.prepare()
	sounds.play("wind", -4.0)
	_set_state(State.AIM)


## □ was pressed while fishing (holding it down is read in _process).
func press() -> void:
	_tapping = _clock - _pressed_at < 0.45
	_pressed_at = _clock
	match state:
		State.BITE:
			_strike()
		State.WAIT:
			if _just_missed and _time < LATE_GRACE:
				# A pull a moment too late still counts: nobody loses a fish to a slow finger.
				_strike()
			else:
				_jerk()
		State.SHOW:
			if _time > _shows_least():
				_go_on()


## Reels in and puts the rod away without a fish.
func stop() -> void:
	if state == State.IDLE:
		return
	if state == State.SHOW:
		_put_away()
	elif state == State.REEL:
		# It was on its way to her arms: it counts.
		_land_it()
		_put_away()
	if _one != null:
		shadows.free_fish(_one, state == State.FIGHT or state == State.BITE)
		_one = null
	_set_state(State.IDLE)
	_turned = 1.0
	poses.end()
	_hide_all()
	_view_back(0.7)


## The stick is pushed while she fishes: true if it ends the fishing. A push of `metres`
## seconds is asked again every step (player.gd and boat.gd).
func lets_go(wish: Vector3, delta: float) -> bool:
	_push_time += delta
	match state:
		State.CAST, State.WAIT:
			return _push_time > 0.12
		State.SHOW:
			return _time > maxf(0.7, _shows_least()) and _push_time > 0.12
		State.BITE, State.FIGHT:
			# The stick leans the rod; only a long push away from the water means that she wants to go.
			return _push_time > 0.9 and (wish == Vector3.ZERO or wish.normalized().dot(_way) < -0.55)
	return false


## The first fish of the story are easy ones: they bite soon, hold on, and come in 3 seconds.
static func is_easy() -> bool:
	return not Game.extra.get("rocket_fixed", false) and int(Game.extra.get("story", 0)) <= 2 and Game.fish_total() < 2


# ------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if planet == null or player == null:
		return
	delta = minf(delta, 0.1)
	_row_since += delta
	if _row_since > 200.0:
		# A long rest: some of the luck has gone, not all of it.
		_row_since = 100.0
		row = floorf(row * 0.6)
	_turn_round(delta)
	_live_away(delta)
	_live_frog(delta)
	_make_way(delta)
	if state == State.IDLE:
		if not is_nan(_was_pitch):
			_view_live(delta)
		return
	# A window is open: everything waits.
	_blocked = Game.ui_open
	var now := 0.0 if _blocked else delta
	_time += now
	_clock += now
	if _push_time > 0.0 and Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() < 0.05:
		_push_time = 0.0
	if state != State.SHOW and state != State.REEL and _carried_off():
		stop()
		return
	_steer = lerpf(_steer, Input.get_axis("move_left", "move_right") if not Game.input_blocked() else 0.0, 1.0 - exp(-8.0 * delta))
	match state:
		State.AIM:
			_aim(now)
		State.CAST:
			_fly(now)
		State.WAIT:
			_waiting(now)
		State.BITE:
			_biting(now)
		State.FIGHT:
			_fight(now)
		State.REEL:
			_bring_in(now)
		State.SHOW:
			_show(now)
	if state == State.IDLE:
		return
	poses.live(delta)
	_draw_line(now)
	_draw_ring(delta)
	_view_live(delta)


## Ducks and swans glide aside from her line and her float.
func _make_way(delta: float) -> void:
	_way_wait -= delta
	if _way_wait > 0.0 or state in [State.IDLE, State.AIM, State.SHOW]:
		return
	_way_wait = 0.3
	var life: Variant = planet.get("wildlife")
	if not life is Node or not "beasts" in life:
		return
	var here: Vector3 = player.global_position.normalized()
	var to: Vector3 = _dir_now if state in [State.FIGHT, State.REEL] else _target.normalized()
	var far := _metres(here, to)
	var way := _way_to(here, to)
	for b: Variant in life.beasts:
		if not b.how == "water" or not b.awake or _metres(here, b.place) > far + 1.6:
			continue
		var side := _metres(here, b.place) * way.signed_angle_to(_way_to(here, b.place), here)
		if absf(side) > 1.0 or _metres(here, b.goal) * absf(way.signed_angle_to(_way_to(here, b.goal), here)) > 1.4 and b.going:
			continue
		var out := way.rotated(here, PI * 0.5 * (1.0 if side >= 0.0 else -1.0))
		for metres: float in [2.0, 1.5, -2.2]:
			var there := _along(b.place, (out - b.place * out.dot(b.place)).normalized() * signf(metres), absf(metres))
			if planet.water_depth(there) > 0.2:
				b.goal = there
				b.going = true
				break


## Somebody has put her somewhere else.
func _carried_off() -> bool:
	if player.boat != null:
		return _target != Vector3.ZERO and state != State.AIM and _metres(player.global_position.normalized(), _target.normalized()) > 14.0
	return player.global_position.distance_to(_stood) > 2.5


# ------------------------------------------------------------ her luck

## Catches in a row, made into stars. At another water there are fewer of them.
func _weigh_luck() -> void:
	luck = 0.0
	if not Fisher.open():
		row = 0.0
		return
	if row > 0.0 and _row_at != Vector3.ZERO and player.global_position.distance_to(_row_at) > 26.0:
		row = floorf(row * 0.4)
		_row_at = player.global_position
	for least: float in STARS_AT:
		luck += 1.0 if row >= least else 0.0
	_stars_seen = mini(_stars_seen, int(luck))


## The stars come out round the float, one after another; a new one rings.
func _show_luck() -> void:
	if _stars_out >= int(luck) or _time < 0.3 + 0.13 * _stars_out:
		return
	_stars_out += 1
	tackle.show_stars(_stars_out)
	if _stars_out > _stars_seen:
		_stars_seen = _stars_out
		sounds.play("luck", -4.0, [1.0, 1.122, 1.26, 1.498, 1.682][_stars_out - 1])
		marks.stars(_target + _target.normalized() * 0.25, 5, Marks.GOLDEN, 1.1, 0.04, 0.6)


# ------------------------------------------------------------ the cast

## The rod is over her shoulder. A tap throws at once; while she holds, the ring goes out and back.
func _aim(delta: float) -> void:
	# (Who never lets go throws too, after a while: with the first fish of the story almost at once.)
	var holding := not _tapped and Input.is_action_pressed("interact") and not Game.input_blocked() and _time < (0.6 if _easy else 6.5)
	poses.look_at = _spot * (planet.water_level + 0.3)
	if holding:
		if _time > TAP:
			var here: Vector3 = player.global_position.normalized()
			if absf(_steer) > 0.1:
				_look_cache = {}
				var turned := _way_to(here, _spot).rotated(here, -_steer * 1.1 * delta)
				if _stretch(here, turned).x > 0.0:
					player.face_toward(_along(here, turned, 5.0))
					_turned = 1.0
			var ahead := _look_ahead()
			if not ahead.is_empty():
				# From near to far and back again, slower at both ends.
				var span: float = maxf(float(ahead["last"]) - float(ahead["first"]) - 0.25, 0.1)
				var beat := (_time - TAP) / (0.75 + span * 0.24)
				_spot = _beside_leaves(_along(here, ahead["way"], float(ahead["first"]) + 0.2 + span * (0.5 - 0.5 * cos(beat * PI))))
			_ring_seen = move_toward(_ring_seen, 1.0, delta * 8.0)
		return
	if _time < WIND_UP:
		return
	if _ring_seen <= 0.0 or _easy:
		_spot = _best_place()
	_throw(_spot)


func _throw(dir: Vector3) -> void:
	var here: Vector3 = player.global_position.normalized()
	dir = _beside_leaves(dir)
	_target = dir * (planet.water_level + 0.04)
	_way = _way_to(here, dir)
	_far = _metres(here, dir)
	var stretch := _stretch(here, _way)
	_near = stretch.x if stretch.x > 0.0 else maxf(_far - 1.6, 0.6)
	_shore = _along(here, _way, _near) * (planet.water_level + 0.04)
	_again = dir
	_again_from = player.global_position
	_turn_toward(dir, 0.12)
	_flight = 0.36 + 0.052 * _far
	tackle.take_out(Fisher.float_kind())
	_stars_out = 0
	tackle.show_stars(0)
	_sag.to(-0.1)
	_from = player.girl.rod_tip()
	poses.go("throw")
	poses.look_at = _target
	sounds.play("whip")
	_buzz(0.25, 0.0, 0.08)
	_set_state(State.CAST)


## Not onto one of the big leaves, but beside it.
func _beside_leaves(dir: Vector3) -> Vector3:
	var free := shadows.beside_leaves(dir, 0.28)
	return free if free == dir or planet.water_depth(free) > DEEP_ENOUGH else dir


func _fly(_delta: float) -> void:
	var up := _target.normalized()
	# The float leaves when the rod has come forward.
	var k := clampf((_time - 0.085) / _flight, 0.0, 1.0)
	if k <= 0.0:
		_from = player.girl.rod_tip()
		tackle.put_float(_from - up * 0.12)
		return
	if not _told.has("out"):
		_told["out"] = true
		sounds.play("line", -2.0, lerpf(1.15, 0.9, clampf(_far / 6.0, 0.0, 1.0)))
	var on := on_water(up)
	var at := _from.lerp(on, k) + up * sin(k * PI) * (0.35 + 0.17 * _far)
	tackle.put_float(at, (1.0 - k) * 1.4, -_way, _time * 9.0)
	_sag.goal = -0.16 * _far * sin(k * PI)
	if k >= 1.0:
		_plop()


## It comes down on the water.
func _plop() -> void:
	var up := _target.normalized()
	marks.ring(on_water(up), 0.7, 1.4)
	marks.ring(on_water(up), 0.42, 1.1, 0.14)
	for k in 5:
		var a := k * TAU / 5.0 + randf()
		var side := up.cross(Vector3(0.31, 0.2, 0.93)).normalized().rotated(up, a)
		marks.drop(on_water(up), side * 0.5 + up * randf_range(1.2, 1.9), 0.02, 0.5)
	sounds.play("plop_in")
	_buzz(0.2, 0.25, 0.06)
	_bob.to(0.0)
	_bob.speed = -1.5
	_sag.goal = 0.2
	shadows.plop(up)
	poses.go("wait")
	threw.emit(up)
	_call_a_fish()


# ------------------------------------------------------------ the wait

## Chooses who comes: the shadow nearest to the float, or one that rises from the deep; and now
## and then nobody does, and it is a thing at the bottom that her hook has found.
func _call_a_fish() -> void:
	var up := _target.normalized()
	var kind: String = planet.water_kind(up)
	_tease = false
	if _one == null and not _easy and not contest and Fisher.open():
		_casts_since_find += 1
		var good := shadows.luck_at(up)
		if _casts_since_find > 5 and randf() < Fisher.find_chance(good, Game.lure()):
			_casts_since_find = 0
			_one = shadows.sink(up, Fisher.find(kind))
		if good > 0.3:
			shadows.move_bubbles()
	# (One that she has met stays away for a good while; till then it only comes to look at her float.)
	_legend_rest -= 1
	var ready := not _easy and not contest and _legend_rest <= 0 and Fisher.legend_ready(kind, luck)
	if _one == null and ready and shadows.legend_here() == null:
		# The first time it comes soon; an old friend comes back more seldom.
		_casts_since_legend += 1
		if _casts_since_legend > 2 and randf() < (0.3 if int(Game.caught().get(Fisher.legend_of(kind), 0)) == 0 else 0.05):
			_casts_since_legend = 0
			shadows.send_legend(up)
	if _one == null:
		_one = shadows.nearest(up, 1.8 if _easy else COMES_FROM, Game.lure(), ready)
		if _one == null or not _one.legend:
			# The legend of the water only has a look at it, for now.
			_tease = shadows.tempt_legend(up, COMES_FROM + 1.5)
	if _one == null:
		_one = shadows.call_up(up, 1.9 if _easy else 3.0)
	if _one.thing:
		_one.mood = Shadows.Mood.HELD
		_wait_for_bite(randf_range(2.6, 3.8))
		return
	_one.mood = Shadows.Mood.LED
	_one.leader = null
	_one.tour = []
	_one.deep_goal = 0.25
	var away := _metres(_one.dir, up)
	var wait := clampf(away / 1.5, 0.5, 2.0) + randf_range(1.6, 3.0)
	if Game.lure() != "":
		wait *= 0.86 * Fisher.lure_says(Game.lure(), "wait")
	if _one.legend:
		wait = randf_range(4.6, 5.6)
		shadows.scatter_from(_one.dir, 5.0)
	if _easy:
		wait = randf_range(1.8, 2.3)
	elif contest:
		# The fish of the lake have heard the whistle too.
		_wait_for_bite(maxf(wait * 0.55, 1.2))
		return
	_wait_for_bite(maxf(wait, 1.9))


func _wait_for_bite(seconds: float, after_a_miss := false) -> void:
	_wait = seconds
	_just_missed = after_a_miss
	_nudges = 0
	_jerk_rest = 0.0
	_jerks = 0
	_side = Vector3.ZERO
	_set_state(State.WAIT)


## The wait is a little play: the fish comes, sniffs, swims round, nudges, and takes it.
func _waiting(delta: float) -> void:
	var up := _target.normalized()
	_jerk_rest = maxf(0.0, _jerk_rest - delta)
	_bob.goal = 0.0
	var k := clampf(_time / maxf(_wait, 0.01), 0.0, 1.0)
	if _one == null or not _one in shadows.fish:
		_one = null
		_call_a_fish()
		return
	_show_luck()
	if _one.thing:
		_feeling(delta, k)
		return
	if _tease and k > 0.25 and not _told.has("tease"):
		# The big one goes by right under the float.
		var near: float = shadows.legend_near(up)
		if near < 1.2:
			_told["tease"] = true
			_bob.speed -= 0.9
			_tilt.speed += 6.0
			marks.ring(on_water(up), 0.8, 1.4)
			sounds.play("nibble", -2.0, 0.6)
			poses.nod(0.3)
			_buzz(0.1, 0.5, 0.3)
	if _side == Vector3.ZERO:
		_side = _way_to(up, _one.dir)
	var reach := _one.long * 0.5
	var gap := _metres(_one.dir, up)
	var quick := _wait < 2.7
	poses.look_at = _target if k < 0.3 else shadows.on_water(_one.dir).lerp(_target, 0.4)
	if k > 0.3 and poses.doing() == "wait":
		poses.go("look")
	_one.look_at = up
	if k < 0.42:
		# It comes, not quite straight.
		_one.goal = _off(up, _side.rotated(up, 0.35 * sin(_time * 1.7)), 0.4 + reach)
		var left := maxf(0.42 * _wait - _time, 0.12)
		_one.pace = clampf((gap - 0.3 - reach) / left * 1.35, 0.35, 3.2)
	elif k < 0.56:
		# It sniffs.
		_one.goal = _off(up, _side, 0.1 + reach)
		_one.pace = 0.45
	elif k < 0.74 and not quick:
		# All round the float.
		var a := (k - 0.56) / 0.18 * TAU * 0.85
		_one.goal = _off(up, _side.rotated(up, a + 0.5), 0.3 + reach * 0.9)
		_one.pace = 1.7 + reach
	else:
		if not quick and _nudges == 0:
			_side = _way_to(up, _one.dir)
		for n in 2:
			if k > 0.76 + n * 0.11 and _nudges == n:
				_nudge()
		if k > 0.945:
			_one.goal = up
			_one.pace = 2.6
		elif _coming > 0.0:
			_coming -= delta
			_one.goal = _off(up, _side, reach * 0.7)
			_one.pace = 2.4
		else:
			_one.goal = _off(up, _side, 0.22 + reach)
			_one.pace = 0.7
	_float_rides(delta)
	if _time >= _wait:
		_bite()


## Nobody comes, but bubbles do: her hook has caught on something down there.
func _feeling(delta: float, k: float) -> void:
	var up := _target.normalized()
	poses.look_at = _target
	if k > 0.3 and poses.doing() == "wait":
		poses.go("look")
	_wake_in -= delta
	if _wake_in <= 0.0:
		_wake_in = lerpf(0.5, 0.16, k)
		var side := up.cross(Vector3(0.31, 0.2, 0.93)).normalized().rotated(up, randf() * TAU)
		marks.bubble(on_water(_off(up, side, randf_range(0.08, 0.4))), randf_range(0.08, 0.17), randf_range(0.5, 0.8))
	for n in 2:
		if k > 0.5 + n * 0.25 and _nudges == n:
			_nudge()
	_float_rides(delta)
	_bob.goal = -0.05 * smoothstep(0.6, 1.0, k)
	if _time >= _wait:
		_bite()


## The fish pushes the float with its nose.
func _nudge() -> void:
	_nudges += 1
	_coming = 0.16
	var up := _target.normalized()
	_bob.speed -= 1.05
	_tilt.speed += 5.0 if _nudges % 2 == 1 else -5.0
	marks.ring(on_water(up), 0.34, 0.8)
	sounds.play("nibble", -3.0, randf_range(0.95, 1.1))
	poses.nod(0.22)
	_buzz(0.3, 0.0, 0.05)


## A tap while she waits: the lure hops, and the fish gets curious and comes sooner.
func _jerk() -> void:
	if _jerk_rest > 0.0:
		return
	_jerk_rest = 0.3
	var up := _target.normalized()
	_bob.speed += 0.95
	marks.ring(on_water(up), 0.4, 0.9)
	marks.drop(on_water(up), up * 1.4 + _way * randf_range(-0.4, 0.4), 0.018, 0.45)
	sounds.play("drip", -4.0, randf_range(0.92, 1.12))
	poses.go("twitch")
	_told["twitch"] = _time
	_buzz(0.12, 0.0, 0.04)
	# Two of them make it curious; more are only fun. (Never so much that the bite comes with the tap itself.)
	_jerks += 1
	if _jerks <= 2:
		_time = maxf(_time, minf(_time + 0.45, _wait - 0.45))
	if _one != null and _one.mood == Shadows.Mood.LED:
		_one.dart(1.4, 0.15)


## The float rides on the water.
func _float_rides(delta: float) -> void:
	var up := _target.normalized()
	_bob.go(delta, 13.0, 0.22)
	_tilt.goal = 0.1 + 0.05 * sin(_time * 1.9)
	_tilt.go(delta, 10.0, 0.25)
	_sag.goal = 0.2
	tackle.put_float(on_water(up) + up * (_bob.at + 0.014 * sin(_time * 2.3) + 0.012), _tilt.at, -_way, 0.3 * sin(_time * 0.7))
	if _told.has("twitch") and _time - float(_told["twitch"]) > 0.2:
		_told.erase("twitch")
		poses.go("wait")


# ------------------------------------------------------------ the bite and the strike

func _bite() -> void:
	var up := _target.normalized()
	_one.mood = Shadows.Mood.HELD
	_one.deep_goal = 0.1
	_one.dir = up
	_bob.goal = -0.17
	_bob.speed = -3.4
	marks.ring(on_water(up), 0.95, 1.3)
	marks.ring(on_water(up), 0.55, 1.0, 0.1)
	marks.splash(on_water(up), 0.22 + 0.1 * _one.size)
	sounds.play("gulp_down", 1.0, [1.15, 1.0, 0.88, 0.75][_one.size])
	poses.go("bite")
	poses.nod(0.5)
	_buzz(0.7, 0.5, 0.18)
	_stars_out = 0
	tackle.show_stars(0)
	_set_state(State.BITE)
	_alert.visible = true


func _biting(delta: float) -> void:
	var up := _target.normalized()
	_bob.goal = -0.17 - 0.03 * sin(_time * 24.0)
	_bob.go(delta, 24.0, 0.5)
	_sag.goal = 0.03
	_one.thrash = 0.5
	_one.head = _one.head.rotated(up, sin(_time * 9.0) * delta * 3.0)
	_pull_on(0.75 + 0.15 * sin(_time * 21.0), shadows.on_water(up))
	poses.shiver = 0.35
	tackle.put_float(on_water(up) + up * _bob.at, 0.5, _way, _time * 2.0)
	_wake_in -= delta
	if _wake_in <= 0.0:
		_wake_in = 0.34
		marks.ring(on_water(up), 0.5, 0.8)
		_buzz(0.35, 0.1, 0.06)
	# The "!" jumps up and hangs there.
	var t := minf(_time / 0.24, 1.0)
	_alert.scale = Vector3.ONE * maxf(0.01, 1.0 - pow(2.0, -8.0 * t) * cos(t * 9.0) if t < 1.0 else 1.0 + 0.06 * sin(_time * 12.0))
	_alert.global_position = on_water(up) + up * (0.62 + 0.1 * sin(minf(_time * 6.0, PI)))
	if _time > 0.6 and Input.is_action_pressed("interact") and not Game.input_blocked():
		# A button that has been held down all the time pulls as well, only a little later.
		_strike()
	elif _easy:
		# It never lets go, and in the end it hooks itself.
		if _time > 7.0:
			_strike()
	elif _time >= BITE_WINDOW:
		_let_go()


## Nobody pulled. Never mind: it is still hungry, and comes back.
func _let_go() -> void:
	var up := _target.normalized()
	_alert.visible = false
	_bob.speed = 2.2
	_one.thrash = 0.0
	_one.mood = Shadows.Mood.LED
	_one.dart(2.2, 0.35)
	marks.ring(on_water(up), 0.6, 1.0)
	sounds.play("drip", 0.0, 0.8)
	poses.shiver = 0.0
	poses.pull = 0.0
	poses.go("wait")
	got_away.emit(_one.id)
	_wait_for_bite(randf_range(2.3, 3.2), true)


## She pulls, and the hook holds: the fish is on the line.
func _strike() -> void:
	var up := _target.normalized()
	# (She who taps and taps without looking hooks it as well, but it is not perfect.)
	_perfect = state == State.BITE and _time <= PERFECT and not _tapping
	_alert.visible = false
	var info := Facts.of(_one.id)
	fight.begin(info, _one.cm, Fisher.rod(), _easy)
	if _perfect:
		fight.half_way()
	_one.mood = Shadows.Mood.HELD
	_one.deep_goal = 0.2
	_dir_now = up
	_swing.to(0.0)
	_kick.to(0.0)
	_shown_left = 1.0
	_heave_left = 0.3
	_leap = -1.0
	_wake_in = 0.0
	poses.go("strike")
	poses.shiver = 0.0
	marks.splash(on_water(up), 0.35 + 0.22 * _one.size)
	sounds.play("strike")
	sounds.play("small_splash", -4.0, 1.2 - 0.15 * _one.size)
	_buzz(0.5, 0.7, 0.16)
	if _perfect:
		sounds.play("perfect")
		marks.stars(on_water(up) + up * 0.15, 11, Marks.GOLDEN, 2.6, 0.06, 0.8)
		var camera := get_viewport().get_camera_3d()
		if camera != null:
			card.word("Täydellinen!", _on_screen(camera, on_water(up) + up * 1.0))
	_ring_seen = 0.0
	_ring_color = GREEN
	_set_state(State.FIGHT)


# ------------------------------------------------------------ the fight

func _fight(delta: float) -> void:
	var holding := Input.is_action_pressed("interact") and not Game.input_blocked()
	if delta > 0.0:
		for word in fight.step(delta, holding):
			_react(word)
			if state != State.FIGHT:
				return
	var pulling := fight.mood == Fight.Mood.PULL
	var here: Vector3 = player.global_position.normalized()
	_shown_left = lerpf(_shown_left, fight.left, 1.0 - exp(-7.0 * delta))
	# Where the fish is: nearer and nearer, to this side and that, and out again while it pulls.
	var big := float(_one.size)
	_kick.goal = (0.3 + 0.16 * big) * fight.force if pulling else 0.0
	_kick.go(delta, 9.0, 0.6)
	var metres := lerpf(_near + 0.1, _far, _shown_left) + _kick.at
	if not pulling:
		_swing.goal = lerpf(_swing.goal, 0.16 * sin(_time * 1.3), 1.0 - exp(-1.2 * delta))
	_swing.go(delta, 6.5 if pulling else 3.0, 0.8)
	var width := minf(1.5 / maxf(metres, 1.0), 0.62)
	var was := _dir_now
	var dir := _along(here, _way.rotated(here, -_swing.at * width), metres)
	for k in 5:
		if planet.water_depth(dir) > 0.18:
			break
		dir = _along(here, _way.rotated(here, -_swing.at * width * (0.7 - 0.17 * k)), metres + 0.08 * k)
	var beside := shadows.beside_leaves(dir, 0.15 + minf(_one.long, 1.2) * 0.25)
	if planet.water_depth(beside) > 0.18:
		dir = beside
	_dir_now = dir
	_leaping(delta)
	var going := dir - was
	var home := _way_to(dir, here)
	var nose := home.rotated(dir, 0.35 * sin(_time * 5.0))
	if pulling and going.length() * float(planet.ground_radius) > 0.004:
		nose = (going - dir * going.dot(dir)).normalized().slerp(-home, 0.25)
	if delta > 0.0:
		_one.head = _turn_to_way(_one.head, nose, dir, 1.0 - exp(-(9.0 if pulling else 6.0) * delta))
	_one.dir = dir
	_one.speed = 1.6 if pulling else (0.9 if holding else 0.35)
	_one.thrash = move_toward(_one.thrash, 1.0 if pulling else 0.25, delta * 5.0)
	_one.deep_goal = 0.92 if fight.way == "dive" and pulling else (0.05 if pulling else 0.3)
	var at := on_water(dir)
	_splash_about(delta, pulling, at, dir)
	_rod_and_line(delta, pulling, holding, at, dir)
	_pull_ring(pulling)


## What the fish did, or what came of what she did.
func _react(word: String) -> void:
	var at := on_water(_dir_now)
	var big: int = _one.size
	match word:
		"warn":
			poses.nod(0.12)
			sounds.play("warn", -7.0)
			_buzz(0.15, 0.0, 0.05)
		"pull", "jump", "run":
			_swing.goal = -signf(_swing.at if absf(_swing.at) > 0.05 else randf_range(-1.0, 1.0)) * randf_range(0.7, 1.0)
			poses.go("pull")
			poses.nod(0.35)
			marks.splash(at, 0.25 + 0.24 * big)
			sounds.play("small_splash" if big < 2 else "big_splash", -5.0, 1.2 - 0.14 * big)
			_buzz(0.3, 0.45 + 0.12 * big, 0.16)
			_wake_in = 0.2
			if word == "jump" or (word == "run" and fight.way == "jump"):
				_leap = 0.0
				_leap_side = signf(_swing.goal)
		"wake":
			sounds.play("wake")
			marks.stars(at + _dir_now * 0.3, 4, [Pal.SCARLET, YELLOW], 1.6, 0.05, 0.5)
		"rest":
			poses.go("fight")
			_ring_color = GREEN
		"heave":
			_heave_left = 0.26
			poses.go("heave")
			sounds.play("heave", -3.0, 1.0 + 0.09 * mini(fight.row, 5))
			marks.splash(at, 0.2 + 0.12 * big)
			marks.stars(at + _dir_now * 0.12, 3 + mini(fight.row, 4), Marks.GOLDEN, 1.7, 0.045, 0.55)
			_buzz(0.35, 0.2, 0.08)
		"stuck":
			sounds.play("wake", -8.0, 0.6)
			poses.nod(0.3)
			_buzz(0.2, 0.5, 0.3)
		"loose":
			_heave_left = 0.26
			poses.go("heave")
			sounds.play("plop_in", -2.0, 0.75)
			marks.splash(at, 0.4)
			for k in 5:
				marks.bubble(at + _way * randf_range(-0.3, 0.3) + _way.cross(_dir_now) * randf_range(-0.3, 0.3), randf_range(0.1, 0.22), 0.7, 0.05 * k)
			_buzz(0.4, 0.4, 0.12)
		"slip":
			_slip_off()
		"landed":
			_begin_landing()


## It has slipped off the hook: it leaps once, waves its tail and comes back, a bit tired.
func _slip_off() -> void:
	var at := on_water(_dir_now)
	marks.splash(at, 0.5 + 0.25 * _one.size)
	sounds.play("slap", 0.0, 0.8)
	sounds.play("big_splash", -6.0)
	_buzz(0.2, 0.5, 0.2)
	got_away.emit(_one.id)
	_start_away("wave", _one.id, _one.cm, Transform3D(_level(_dir_now, _way_to(_dir_now, _target.normalized())), at), at + _way * 0.5)
	_hide_fish()
	fight.tired = 0.5
	fight.slipped += 1
	_one.thrash = 0.0
	_one.mood = Shadows.Mood.LED
	_one.dart(3.0, 0.5)
	_bob.to(0.1)
	_ring_seen = 0.0
	poses.pull = 0.0
	poses.shiver = 0.0
	poses.lean_rod(0.0)
	poses.go("wait")
	sounds.quiet()
	_wait_for_bite(randf_range(2.8, 3.6))


## Out of the water in an arc, and back in.
func _leaping(delta: float) -> void:
	if _leap < 0.0:
		return
	var before := _leap
	_leap += delta / 0.86
	var up := _dir_now
	var high := 0.42 + minf(_one.long, 1.7) * 0.42
	var along := _way.cross(up) * _leap_side
	var at := on_water(up) + up * sin(clampf(_leap, 0.0, 1.0) * PI) * high
	if before <= 0.0:
		_one.mood = Shadows.Mood.AIR
		_take_model(_one.id, _one.cm)
		sounds.play("big_splash" if _one.size > 1 else "small_splash", -3.0, 1.15)
	if _leap >= 1.0:
		_leap = -1.0
		_one.mood = Shadows.Mood.HELD
		_hide_fish()
		marks.splash(on_water(up), 0.45 + 0.3 * _one.size)
		sounds.play("big_splash" if _one.size > 1 else "small_splash", -1.0, 0.95)
		_buzz(0.3, 0.6, 0.14)
		return
	var slope := cos(_leap * PI) * 1.0
	var nose := (along * cos(slope) + up * sin(slope)).normalized()
	var turned := Basis.looking_at(nose, up).rotated(nose, sin(_leap * PI) * 0.9 * _leap_side)
	_fish.global_transform = Transform3D(turned.rotated(up, sin(_leap * 23.0) * 0.22), at)
	Facts.wiggle(_fish, 5.0, delta)
	if randf() < delta * 40.0:
		marks.drop(at, up * 0.5 + along * randf_range(-0.6, 0.6), 0.02, 0.55)


func _splash_about(delta: float, pulling: bool, at: Vector3, dir: Vector3) -> void:
	_wake_in -= delta
	var deep: bool = fight.way == "dive"
	if pulling and _leap < 0.0 and not deep:
		# Its back and its tail show while it thrashes about.
		_take_model(_one.id, _one.cm)
		var high: float = _fish.get_meta("high")
		var roll := sin(_time * 14.0) * 0.6
		var tip := sin(_time * 11.0)
		var lies := _level(dir, _one.head).rotated(dir, sin(_time * 21.0) * 0.3).rotated(_one.head, roll)
		_fish.global_transform = Transform3D(lies * Basis(Vector3.RIGHT, 0.12 + 0.3 * tip), at + dir * (high * 0.12 + 0.05 * absf(tip)))
		Facts.wiggle(_fish, 6.0, delta)
	elif _leap < 0.0 and _fish != null and _fish.visible:
		_hide_fish()
		marks.ring(at, 0.6, 1.0)
	if _wake_in <= 0.0:
		_wake_in = 0.21 if pulling else 0.55
		if _one.thing:
			_wake_in = 0.13
			marks.bubble(at + _way * randf_range(-0.25, 0.25) + _way.cross(dir) * randf_range(-0.25, 0.25), randf_range(0.08, 0.18), 0.6)
			if randf() < 0.3:
				marks.ring(at, 0.5, 0.9)
		elif pulling and _leap < 0.0:
			if deep:
				marks.bubble(at + _way * randf_range(-0.2, 0.2), 0.16)
				marks.ring(at, 0.5, 0.8)
			else:
				marks.splash(at, 0.16 + 0.17 * _one.size)
				sounds.play("slap", -9.0 + 2.0 * _one.size, randf_range(1.0, 1.25) - 0.15 * _one.size)
		elif _leap < 0.0:
			marks.ring(at + _one.head * _one.long * 0.45, 0.26 + _one.long * 0.12, 0.8)


func _rod_and_line(delta: float, pulling: bool, holding: bool, at: Vector3, dir: Vector3) -> void:
	var big := float(_one.size)
	var heavy := 0.55 + 0.27 * big
	var hook := _mouth(at, dir)
	_pull_on((0.3 + 1.05 * fight.force) * heavy, hook)
	_heave_left -= delta
	if _heave_left <= 0.0 and poses.doing() in ["heave", "strike"]:
		poses.go("pull" if pulling else "fight")
	poses.look_at = at
	poses.lean_rod(clampf(-_swing.at * 24.0 + _steer * 26.0, -40.0, 40.0))
	poses.shiver = move_toward(poses.shiver, (0.9 if holding else 0.3) * (0.5 + 0.2 * big) if pulling else 0.0, delta * 6.0)
	# The reel turns and clicks, faster the nearer the fish is.
	var reeling := holding and not pulling
	var turn := sounds.reel((0.55 + 0.45 * (1.0 - fight.left)) if reeling else 0.0, 1.0 - fight.left, delta)
	tackle.turn_reel(-turn)
	if reeling:
		poses.pump(minf(delta, 0.05) * 60.0 + 3.5 * sin(_time * 8.0) * minf(delta, 0.05) * 20.0)
	elif pulling and holding:
		# The line runs out under her thumb.
		tackle.turn_reel(delta * 9.0)
	var strained := fight.strain if fight.strain > 0.0 else (0.5 if pulling and holding else 0.0)
	sounds.hum((0.5 + 0.5 * strained) if pulling and holding else (0.16 if pulling else 0.0), 0.9 + 0.55 * strained + 0.1 * fight.force)
	_sag.goal = 0.0 if holding or pulling else 0.12
	_buzz_in -= delta
	if pulling and holding and _buzz_in <= 0.0:
		_buzz_in = 0.09
		_buzz(0.15 + 0.4 * strained, 0.2 + 0.4 * strained, 0.1)
	if _leap < 0.0:
		var under := -0.13 if pulling else -0.045
		_bob.goal = under
		_bob.go(delta, 16.0, 0.4)
		tackle.put_float(hook + dir * (_bob.at + 0.02 * sin(_time * 15.0)), 0.75 if holding or pulling else 0.3, _way_to(dir, player.global_position.normalized()), _time * 1.5)
	else:
		tackle.put_float(hook.lerp(player.girl.rod_tip(), 0.1), 0.9, _way, _time * 5.0)


## Where the line holds the fish.
func _mouth(at: Vector3, dir: Vector3) -> Vector3:
	if _fish != null and _fish.visible:
		return _fish.global_transform * Vector3(0.0, 0.0, -float(_fish.get_meta("long")) * 0.5 - 0.02)
	return at + _one.head * _one.long * 0.42 + dir * 0.01


func _pull_on(how_hard: float, from: Vector3) -> void:
	poses.pull = how_hard
	poses.pull_from = from


## The colour round the fish says what to do: green, reel; red, let go.
func _pull_ring(pulling: bool) -> void:
	_ring_seen = move_toward(_ring_seen, 1.0, get_process_delta_time() * 6.0)
	if pulling:
		_ring_color = RED
	elif fight.mood == Fight.Mood.WARN:
		_ring_color = YELLOW if fmod(_time, 0.14) < 0.09 else RED
	else:
		_ring_color = GREEN


# ------------------------------------------------------------ the landing

## The fish comes out of the water and flies to her in an arc.
func _begin_landing() -> void:
	var at := on_water(_dir_now)
	_take_model(_one.id, _one.cm)
	_shown_way = Poses.way_to_show(_fish.get_meta("long")) if not _one.thing else "thing"
	if not _one.thing and load("res://scripts/fish_models.gd").upright(_one.id):
		_shown_way = "thing"  # (kalat: an octopus looks at us, and does not lie across her arms)
	poses.turn = deg_to_rad(float(Gear.FINDS[_one.id]["turn"])) if _one.thing else (0.9 if _one.id == "seahorse" else 0.0)
	_fish_at = Transform3D(_level(_dir_now, _way_to(_dir_now, player.global_position.normalized())), at)
	_fish.global_transform = _fish_at
	marks.splash(at, 0.5 + 0.34 * _one.size, -_way * 0.6)
	sounds.play("big_splash" if _one.size > 0 else "small_splash", 0.0, 1.2 - 0.13 * _one.size)
	sounds.quiet()
	_buzz(0.4, 0.7, 0.2)
	poses.pull = 0.6
	poses.shiver = 0.0
	poses.lean_rod(0.0)
	poses.go("land")
	_ring_seen = 0.0
	_set_state(State.REEL)


func _bring_in(delta: float) -> void:
	var up: Vector3 = player.global_position.normalized()
	var k := clampf(_time / REEL_TIME, 0.0, 1.0)
	if k > 0.42 and not _told.has("arms"):
		# She lets go of the rod and stretches out her arms.
		_told["arms"] = true
		tackle.put_away()
		poses.show(_shown_way, _fish.get_meta("long"), _fish.get_meta("high"), _fish.get_meta("wide"))
	var to := poses.fish_place() if _told.has("arms") else Transform3D(player.global_basis.orthonormalized(), player.global_position + up * 0.6 + _way * 0.2)
	var at := _fish_at.origin.lerp(to.origin, smoothstep(0.0, 1.0, k) * 0.35 + k * 0.65) + up * sin(k * PI) * (0.75 + 0.16 * _far)
	var turned := _fish_at.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), smoothstep(0.35, 1.0, k))
	var spin := (1.0 - k) * (1.0 - k) * TAU * (1.0 if _one.size < 2 else 0.35)
	_fish.global_transform = Transform3D(Basis(turned) * Basis(Vector3.RIGHT, spin + sin(k * PI) * 0.8) * Basis(Vector3.UP, sin(_time * 26.0) * 0.25 * (1.0 - k)), at)
	Facts.wiggle(_fish, 6.0, delta)
	poses.look_at = at
	if not _told.has("arms"):
		tackle.put_float(_fish.global_transform * Vector3(0.0, 0.05, -float(_fish.get_meta("long")) * 0.5), 0.4, _way)
	if randf() < delta * 55.0:
		marks.drop(at, up * randf_range(-0.2, 0.6) + _way * randf_range(-0.5, 0.5), randf_range(0.014, 0.026), 0.6)
	if k >= 1.0:
		_land_it()


## She has it: it goes into the fish book, and its card is on the way.
func _land_it() -> void:
	if _one == null:
		return
	if _one.thing:
		_land_thing()
	else:
		_land_fish()
	shadows.remove(_one)
	_one = null
	row += 1.5 if _perfect else 1.0
	_row_at = player.global_position
	_row_since = 0.0
	caught.emit(_catch)
	sounds.play("hup")
	_buzz(0.4, 0.55, 0.12)
	poses.bump()
	_set_state(State.SHOW)
	# She turns round with it, to the one who looks.
	_turn_from = player.facing
	var up: Vector3 = player.global_position.normalized()
	var camera: Camera3D = player.rig.camera
	var face := camera.global_position - player.global_position
	face = face - up * face.dot(up)
	if contest:
		# No time for pictures: she holds it up beside her, and the view stays where it is.
		_turn_toward((player.global_position + face + player.rig.forward(up).cross(up) * face.length() * 0.8).normalized(), 0.3)
		return
	if not player.riding:
		_turn_toward((player.global_position + face).normalized(), 0.42)
	player.rig.show_from(_portrait, 0.75, true)


func _land_fish() -> void:
	var id := _one.id
	var info := Facts.of(id)
	var golden: bool = _one.golden
	_catch = {"id": id, "name": info["name"], "cm": _one.cm, "rare": info["rare"], "golden": golden, "most": info["cm"][1], "keep": info["keep"],
			"water": planet.water_kind(_target.normalized()), "perfect": _perfect, "gifts": []}
	if _fish != null:
		_catch["slim"] = float(_fish.get_meta("high")) / maxf(float(_fish.get_meta("long")), 0.01)
	_catch.merge(Game.landed(id, _one.cm, golden))
	if contest:
		# (A new rank can wait: there is no room for the ribbon now.)
		_catch["short"] = true
		Fisher.add_points(Fisher.points_for(_catch))
	else:
		_catch["earned"] = Fisher.earn(Fisher.points_for(_catch))
		_catch["gifts"].append_array(_catch["earned"]["gifts"])
	Fisher.nothing_new = 0 if _catch.get("first", false) else Fisher.nothing_new + 1
	if int(info["rare"]) >= 3:
		_legend_rest = randi_range(18, 30)
	if info["keep"]:
		# It goes back to its water, and leaves her something to remember it by.
		if info["keepsake"] != "" and Items.ITEMS.has(info["keepsake"]) and not Game.has(info["keepsake"]):
			Game.add(info["keepsake"])
			_catch["gifts"].append(info["keepsake"])
		Game.save_game()
	else:
		Game.bag_fish(id, _one.cm, golden)  # this also saves, and shows a new kind on the wall at home
		_catch["ordered"] = Fisher.ordered(id, _one.cm)


## It was no fish.
func _land_thing() -> void:
	var id := _one.id
	var before := Game.coins
	_catch = {"id": id, "name": Facts.of(id)["name"], "find": true, "cm": 0.0, "rare": 0, "golden": false, "keep": false, "water": planet.water_kind(_target.normalized()), "perfect": _perfect, "gifts": []}
	_catch.merge(Fisher.take_find(id))
	if _catch["bottle"]:
		_catch["item"] = Game.found_bottle()
		_catch["coins"] = maxi(0, Game.coins - before)
	if float(_catch["luck"]) > 0.0:
		row = maxf(row, STARS_AT[int(_catch["luck"]) - 1])
	_catch["earned"] = Fisher.earn(Fisher.points_for(_catch))
	_catch["gifts"].append_array(_catch["earned"]["gifts"])
	Game.changed.emit()
	Game.save_game()


## How long she shows it at least: longer when there is something to be glad about.
func _shows_least() -> float:
	if _catch.is_empty():
		return 0.55
	if contest:
		return 0.4
	if (_catch.get("earned", {}) as Dictionary).get("rank_up", false):
		return 2.2
	if int(_catch["rare"]) >= 3:
		return 2.0
	return 1.1 if _catch.get("first", false) or _catch.get("record", false) or _catch.get("find", false) else 0.55


# ------------------------------------------------------------ she shows it

func _show(delta: float) -> void:
	var up: Vector3 = player.global_position.normalized()
	var place := poses.fish_place(sin(_time * 9.0) * exp(-_time * 1.4) * 2.0 + 0.5 * sin(_time * 3.1))
	_fish.global_transform = place
	Facts.wiggle(_fish, lerpf(5.0, 1.4, smoothstep(0.0, 1.6, _time)) + (2.0 if fmod(_time, 2.3) < 0.35 else 0.0), delta)
	poses.look_at = player.rig.camera.global_position if _time > 0.25 else Vector3.ZERO
	if _time < 1.8 and randf() < delta * 14.0:
		marks.drop(place * Vector3(0.0, -0.03, randf_range(-0.4, 0.4) * float(_fish.get_meta("long"))), up * -0.2, 0.014, 0.5)
	if _time > 0.3 and not _told.has("tada"):
		_told["tada"] = true
		poses.laughing = true
		var rare: int = _catch["rare"]
		sounds.play(["pling", "tune", "big_tune", "legend"][rare] if not _catch.get("find", false) else "found", 0.0 if rare > 0 else 1.0)
		if rare >= 3 and _catch.get("first", false):
			# All fish of the water leap for joy.
			shadows.feast(5.0)
		if _catch["golden"]:
			sounds.play("gold", -2.0)
		var colors: Array = Marks.GOLDEN if rare > 0 or _catch["golden"] else [Color("fffbe2"), Color("bfe8d2")]
		marks.stars(place.origin + up * 0.1, [6, 11, 18, 30][rare] + (12 if _catch["golden"] else 0), colors, [1.8, 2.2, 2.7, 3.2][rare], 0.05 + 0.008 * rare, 0.8 + 0.15 * rare)
	if _time > (0.42 if not contest else 0.12) and not _told.has("card"):
		_told["card"] = true
		card.show_catch(_catch)
		if _catch["first"] and not _catch.get("find", false):
			var words := Voices.find(Voices.NARRATOR, "Uusi kala kalakirjaan: %s!" % String(_catch["name"]).to_lower())
			if words != null:
				Sfx.speak_next(words)
	if _catch["id"] == "find_boot" and _time > 0.8 and _frog.is_empty() and not _told.has("frog"):
		_told["frog"] = true
		_wake_the_frog(place)
	if (_catch["golden"] or int(_catch["rare"]) >= 2 or _catch["id"] == "find_star") and _time > 0.5:
		# It shines.
		_wake_in -= delta
		if _wake_in <= 0.0:
			_wake_in = 0.16
			var spot := place * Vector3(0.0, randf_range(-0.4, 0.5) * float(_fish.get_meta("high")), randf_range(-0.5, 0.5) * float(_fish.get_meta("long")))
			marks.stars(spot, 1, Marks.GOLDEN, 0.25, 0.04, 0.6)
	if contest and _time > 1.25:
		_go_on()
		return
	if _shown_way == "giant" and int(_time / 1.5) > int(_told.get("slaps", 0)):
		_told["slaps"] = int(_time / 1.5)
		sounds.play("slap", -8.0, 0.8)
		poses.tug()


## Where the camera stands while she shows her fish: in front of her, she on the left and
## room for the card on the right.
func _portrait() -> Transform3D:
	var up: Vector3 = player.global_position.normalized()
	var ahead: Vector3 = _turn_to if _turned < 1.0 and _turn_to != Vector3.ZERO else player.facing
	ahead = (ahead - up * ahead.dot(up)).normalized()
	var how: Array = {"small": [1.75, 0.72, 0.4], "middle": [1.85, 0.66, 0.46], "big": [2.25, 0.62, 0.56], "giant": [2.6, 0.62, 0.62], "thing": [1.8, 0.7, 0.44]}[_shown_way]
	if _shown_way == "giant" and _fish != null:
		# All of it must be in the picture.
		var more := maxf(0.0, float(_fish.get_meta("long")) - 1.1)
		how = [2.6 + more * 1.25, 0.62 + more * 0.42, 0.62 + more * 0.36]
	var right := up.cross(ahead)  # (to the right in the picture)
	var look: Vector3 = player.global_position + up * float(how[1]) + right * float(how[2])
	var eye := look + ahead * float(how[0]) + up * 0.2
	# Not down in the grass, when the shore rises behind her: as high above it as her chin.
	var low: float = maxf(planet.height(eye.normalized()), planet.water_level) + 0.62
	# And high enough to see her over the edge of the shore, from her knees up.
	var feet: float = player.global_position.length() + 0.22
	for k in range(1, 8):
		var ground: float = planet.height(player.global_position.lerp(eye, k / 8.0).normalized()) + 0.04
		low = maxf(low, minf(feet + (ground - feet) * 8.0 / k, feet + 1.9))
	if eye.length() < low:
		eye = eye.normalized() * low
	# Nothing may stand between them.
	var way := eye - player.global_position - up * 0.7
	var ray := PhysicsRayQueryParameters3D.create(player.global_position + up * 0.7, eye + way.normalized() * 0.25, 1)
	ray.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		eye = player.global_position + up * 0.7 + way.normalized() * maxf((hit["position"] - player.global_position - up * 0.7).length() - 0.3, 0.9)
	return Transform3D(Basis.IDENTITY, eye).looking_at(look, up)


## She has seen it: the fish goes into her bag, and she turns back to the water.
func _go_on() -> void:
	_put_away()
	_set_state(State.IDLE)
	poses.end()
	_hide_all()
	if not player.riding:
		_turn_toward(_again, 0.3)
	_view_back(0.55)


## What becomes of the fish she was showing.
func _put_away() -> void:
	card.close()
	_frog_goes_home()
	if _fish == null or _catch.is_empty():
		return
	var at := _fish.global_transform
	if _catch.get("keep", false):
		# A legend goes back to its water.
		_start_away("home", _catch["id"], _catch["cm"], at, on_water(_again))
	else:
		sounds.play("heave", -8.0, 1.5)
		_start_away("bag", _catch["id"], _catch["cm"], at, player.global_position)
	_hide_fish()
	_catch = {}


# ---- the frog that lived in the boot

## It leaps out of the boot and onto her head, and sits there as long as she shows the boot.
func _wake_the_frog(boot: Transform3D) -> void:
	var node := Node3D.new()
	var sits := Things.frog()
	var leaps := Things.frog(true)
	for one: Node3D in [sits, leaps]:
		Build.no_shadows(one)
		node.add_child(one)
	add_child(node)
	var from: Vector3 = boot * ((_fish.get_meta("rest") as Transform3D) * Clay.mark("fishing_boot", "inside"))
	_frog = {"node": node, "sits": sits, "leaps": leaps, "does": "out", "from": from, "to": Vector3.ZERO, "t": 0.0, "croaks": 0}
	sounds.play("frog", -2.0, 1.15)
	node.global_position = from


func _frog_goes_home() -> void:
	if _frog.is_empty() or _frog["does"] == "home":
		return
	_frog["does"] = "home"
	_frog["from"] = (_frog["node"] as Node3D).global_position
	_frog["to"] = on_water(_again)
	_frog["t"] = 0.0
	sounds.play("frog", -4.0, 1.3)


func _live_frog(delta: float) -> void:
	if _frog.is_empty():
		return
	var node: Node3D = _frog["node"]
	_frog["t"] = float(_frog["t"]) + delta
	var t: float = _frog["t"]
	var up: Vector3 = player.global_position.normalized()
	var head: Node3D = player.girl.parts["head"]
	var seat: Vector3 = head.global_transform * Vector3(0.0, 0.232, 0.03)
	var front: Vector3 = -player.girl.global_basis.z
	var in_air: bool = _frog["does"] != "sit"
	(_frog["sits"] as Node3D).visible = not in_air
	(_frog["leaps"] as Node3D).visible = in_air
	match _frog["does"]:
		"out":
			var k := clampf(t / 0.62, 0.0, 1.0)
			var at: Vector3 = (_frog["from"] as Vector3).lerp(seat, k) + up * sin(k * PI) * 0.34 + front * sin(k * PI) * 0.16
			node.global_transform = Transform3D(Basis.looking_at((front * 0.4 + up * cos(k * PI)).normalized(), up.lerp(front, 0.02)), at)
			if k >= 1.0:
				_frog["does"] = "sit"
				_frog["t"] = 0.0
				sounds.play("slap", -14.0, 1.5)
				poses.nod(0.25)
		"sit":
			# It lands with a squash, breathes, and has something to say.
			var squash := 1.0 - 0.35 * exp(-t * 9.0) * cos(t * 24.0) + 0.03 * sin(t * 5.0)
			node.global_transform = Transform3D(Basis.looking_at(front, up).scaled_local(Vector3(2.0 - squash, squash, 2.0 - squash) * 1.15), seat)
			if t > 0.55 + 2.4 * int(_frog["croaks"]) and int(_frog["croaks"]) < 3:
				_frog["croaks"] = int(_frog["croaks"]) + 1
				sounds.play("frog", -5.0)
		"home":
			var k := clampf(t / 0.85, 0.0, 1.0)
			var from: Vector3 = _frog["from"]
			var to: Vector3 = _frog["to"]
			var ahead := (to - from - up * (to - from).dot(up)).normalized()
			node.global_transform = Transform3D(Basis.looking_at((ahead + up * cos(k * PI) * 1.3).normalized(), up).scaled_local(Vector3.ONE * 1.15), from.lerp(to, k) + up * sin(k * PI) * 0.8)
			if k >= 1.0:
				marks.splash(to, 0.3)
				sounds.play("small_splash", -6.0, 1.3)
				node.queue_free()
				_frog = {}


# ------------------------------------------------------------ a fish on its way out of the picture

## "bag": it hops into the bag on her back; "home": it leaps back into the water; "wave": it
## leaps out once and waves its tail.
func _start_away(how: String, id: String, cm: float, at: Transform3D, to: Vector3) -> void:
	_finish_away()
	var model := Facts.model(id, cm, _catch.get("golden", false))
	add_child(model)
	model.global_transform = at
	_away = {"how": how, "fish": model, "from": at, "to": to, "t": 0.0, "id": id, "cm": cm}


func _live_away(delta: float) -> void:
	if _away.is_empty():
		return
	var how: String = _away["how"]
	_away["t"] = float(_away["t"]) + delta / {"bag": 0.3, "home": 0.8, "wave": 0.95}[how]
	var t := minf(_away["t"], 1.0)
	var model: Node3D = _away["fish"]
	var from: Transform3D = _away["from"]
	var up := from.origin.normalized()
	Facts.wiggle(model, 5.0, delta)
	match how:
		"bag":
			var body: Node3D = player.girl.parts["body"]
			var to := body.global_transform * Vector3(0.0, 0.56, 0.14)
			var small := lerpf(1.0, 0.08, t * t)
			model.global_transform = Transform3D(from.basis.orthonormalized().rotated(up, t * 3.0).scaled(Vector3.ONE * small), from.origin.lerp(to, t) + up * sin(t * PI) * 0.35)
		"home":
			var to: Vector3 = _away["to"]
			var ahead := (to - from.origin - up * (to - from.origin).dot(up)).normalized()
			var nose := (ahead * 0.7 + up * cos(t * PI) * 1.1).normalized()
			var goal := Basis.looking_at(nose, up).get_rotation_quaternion()
			model.global_transform = Transform3D(Basis(from.basis.get_rotation_quaternion().slerp(goal, smoothstep(0.0, 0.4, t))), from.origin.lerp(to, t) + up * sin(t * PI) * 0.9)
		"wave":
			# Up out of the water tail first, a wave to her, and down.
			var ahead: Vector3 = -from.basis.z
			var high := sin(t * PI) * (0.35 + 0.35 * float(model.get_meta("long")))
			var turned := Basis.looking_at((ahead * 0.35 - up).normalized(), ahead)
			model.global_transform = Transform3D(turned.rotated(ahead, sin(t * 22.0) * 0.5), from.origin.lerp(_away["to"], t) + up * (high - 0.12))
			if randf() < delta * 30.0:
				marks.drop(model.global_position + up * 0.2, up * 1.2 + ahead * randf_range(-0.8, 0.8), 0.02, 0.5)
	if t >= 1.0:
		_finish_away()


func _finish_away() -> void:
	if _away.is_empty():
		return
	var how: String = _away["how"]
	(_away["fish"] as Node).queue_free()
	if how == "bag":
		Sfx.play("pop", -8.0, 1.25)
	else:
		marks.splash(on_water((_away["to"] as Vector3).normalized()), 0.9 if how == "home" else 0.45)
		sounds.play("big_splash" if how == "home" else "small_splash", -3.0)
	if how == "home":
		var back := shadows.call_up((_away["to"] as Vector3).normalized(), 0.6, _away["id"], _away["cm"])
		back.dir = (_away["to"] as Vector3).normalized()
		back.fade = 0.7
		shadows.free_fish(back, true)
		back.mood = Shadows.Mood.AWAY
	_away = {}


# ------------------------------------------------------------ which fish, and where

## Chooses which fish bites, from the kind of water, the lure, the rod and her luck.
func _pick_fish() -> String:
	return pick_at(_target.normalized())


## The same for any place in the water: this is also how the shadows are chosen.
func pick_at(dir: Vector3) -> String:
	var kind: String = planet.water_kind(dir)
	return Fisher.pick(kind if kind != "" else "pond", Game.lure(), luck)


## How far she can throw, in metres.
func furthest() -> float:
	return CAST_FURTHEST + reach_more + _rod_reach


## Where the float should land: the water in front of her, a little way out.
## Vector3.ZERO if there is no water there deep enough.
func _water_ahead() -> Vector3:
	var ahead := _look_ahead()
	if ahead.is_empty():
		return Vector3.ZERO
	# Out a bit beyond the edge, but never across to the far bank.
	var first: float = ahead["first"]
	var metres := minf(first + 2.3, (first + float(ahead["last"])) * 0.5 + 0.5)
	return _along(player.global_position.normalized(), ahead["way"], metres)


## The water she could throw into: {"way", "first", "last"} (metres along that way), or
## nothing. It is looked for where she faces and a good way to both sides, and for the
## first fish of the story all round her.
func _look_ahead() -> Dictionary:
	var at: Vector3 = player.global_position
	if not _look_cache.is_empty():
		var fresh: bool = Engine.get_physics_frames() - int(_look_cache["when"]) < 30
		if fresh and _turned >= 1.0 and at.distance_to(_look_cache["at"]) < 0.12 and (player.facing as Vector3).dot(_look_cache["facing"]) > 0.997:
			return _look_cache["water"]
	var here := at.normalized()
	# (While she is still turning back to the water, that is where she will face.)
	var ahead: Vector3 = _turn_to if _turned < 1.0 and _turn_to != Vector3.ZERO and state == State.IDLE else player.facing
	ahead = (ahead - here * ahead.dot(here)).normalized()
	var found := {}
	_rod_reach = Fisher.reach()
	if planet.bank_distance(here) < CAST_FURTHEST + 2.0 or player.boat != null:
		var turns: Array = [0.0, 18.0, -18.0, 38.0, -38.0, 58.0, -58.0] if player.boat == null else [0.0, 25.0, -25.0, 50.0, -50.0]
		if player.boat == null and is_easy():
			turns.append_array([85.0, -85.0, 115.0, -115.0, 150.0, -150.0, 180.0])
		for turn: float in turns:
			var way := ahead.rotated(here, deg_to_rad(turn))
			var stretch := _stretch(here, way)
			if stretch.x < 0.0:
				continue
			# (A mere sliver of water beside her nose is not worth it if there is more of it next to that.)
			if found.is_empty() or (float(found["last"]) - float(found["first"]) < 0.7 and stretch.y - stretch.x > 1.2):
				found = {"way": way, "first": stretch.x, "last": stretch.y}
			if stretch.y - stretch.x >= 0.7:
				break
	_look_cache = {"at": at, "facing": player.facing, "when": Engine.get_physics_frames(), "water": found}
	return found


## Where along `ahead` there is water deep enough: from so many metres to so many, or (-1, -1).
func _stretch(here: Vector3, ahead: Vector3) -> Vector2:
	var first := -1.0
	var last := -1.0
	# From a boat the float has to land beyond the bow, and the boat still
	# glides on a little while it stops.
	var metres := CAST_NEAREST
	var glide := 0.0
	if player.boat != null:
		glide = player.boat.speed * player.boat.speed / (2.0 * player.boat.FISHING_BRAKE)
		metres = CAST_FROM_BOAT + glide
	while metres <= furthest() + glide:
		if planet.water_depth(_along(here, ahead, metres)) > DEEP_ENOUGH:
			if first < 0.0:
				first = metres
			last = metres
		elif first >= 0.0:
			break
		metres += 0.25
	return Vector2(first, last)


## Where a tap throws: just ahead of the best shadow in front of her, into the bubbles, or
## a good middle cast. If she has just fished here, there again.
func _best_place() -> Vector3:
	var here: Vector3 = player.global_position.normalized()
	if _again != Vector3.ZERO and player.global_position.distance_to(_again_from) < 0.6 and _way_to(here, _again).dot(player.facing) > 0.5:
		return _again
	var ahead := _look_ahead()
	if ahead.is_empty():
		return _spot
	var best := _water_ahead()
	var most := 0.0
	for one in shadows.fish:
		if one.mood != Shadows.Mood.ROAM or one.fade < 0.5:
			continue
		var dir := _off(one.dir, one.head, 0.45 + one.long * 0.35)
		var worth := _worth(here, ahead["way"], dir) * (1.0 + 0.55 * one.size + (1.5 if one.golden else 0.0))
		if worth > most:
			most = worth
			best = dir
	if shadows.good != Vector3.ZERO:
		var worth := _worth(here, ahead["way"], shadows.good) * 1.7
		if worth > most:
			best = shadows.good
	best = _beside_leaves(best)
	var seen := shadows.before_leaves(best, 0.4)
	return seen if planet.water_depth(seen) > DEEP_ENOUGH else best


## How good a place is to throw at: 0 if she cannot, and more the straighter ahead it is.
func _worth(here: Vector3, ahead: Vector3, dir: Vector3) -> float:
	var metres := _metres(here, dir)
	if metres > furthest() or metres < 1.0:
		return 0.0
	var way := _way_to(here, dir)
	var off := absf(ahead.signed_angle_to(way, here))
	if off > 0.75 or shadows.before_leaves(dir, 0.4) != dir:
		return 0.0
	var stretch := _stretch(here, way)
	if stretch.x < 0.0 or metres < stretch.x or metres > stretch.y:
		return 0.0
	return 1.0 - 0.7 * off


# ------------------------------------------------------------ little helpers

func _along(from: Vector3, ahead: Vector3, metres: float) -> Vector3:
	var angle: float = metres / planet.ground_radius
	return (from * cos(angle) + ahead * sin(angle)).normalized()


func _off(dir: Vector3, way: Vector3, metres: float) -> Vector3:
	return _along(dir, way, metres)


func _metres(a: Vector3, b: Vector3) -> float:
	return a.angle_to(b) * float(planet.ground_radius)


## The way along the ground from one place to another.
static func _way_to(from: Vector3, to: Vector3) -> Vector3:
	return Shadows._toward(from, to)


static func _turn_to_way(now: Vector3, goal: Vector3, up: Vector3, part: float) -> Vector3:
	return now.rotated(up, now.signed_angle_to(goal, up) * part).normalized()


## A frame that lies on the water at `dir`, its nose (-Z) along `head`.
static func _level(dir: Vector3, head: Vector3) -> Basis:
	return Basis.looking_at((head - dir * head.dot(dir)).normalized(), dir)


func on_water(dir: Vector3) -> Vector3:
	return shadows.on_water(dir)


func _set_state(next: State) -> void:
	state = next
	_time = 0.0
	_push_time = 0.0
	_told = {}
	# The surf of the water planet lies down where she fishes.
	if planet != null and planet.get("waves") != null and "calm" in planet.waves:
		planet.waves.calm = player.global_position.normalized() if next != State.IDLE else Vector3.ZERO


func _hide_all() -> void:
	tackle.put_away()
	_ring.visible = false
	_ring_seen = 0.0
	_alert.visible = false
	sounds.quiet()
	_hide_fish()


func _take_model(id: String, cm: float) -> void:
	if _fish == null or _fish_id != id + str(cm):
		if _fish != null:
			_fish.queue_free()
		_fish = Facts.model(id, cm, _one != null and _one.golden)
		_fish_id = id + str(cm)
		add_child(_fish)
	_fish.visible = true


func _hide_fish() -> void:
	if _fish != null:
		_fish.visible = false


func _on_screen(camera: Camera3D, at: Vector3) -> Vector2:
	var small := Vector2(get_viewport().get_visible_rect().size)
	var big := get_tree().root.get_visible_rect().size
	return camera.unproject_position(at) / small * big if not camera.is_position_behind(at) else big * 0.5


## The line, from the tip of the rod to the float.
func _draw_line(delta: float) -> void:
	if state in [State.AIM, State.SHOW] or _told.has("arms"):
		return
	_sag.go(delta, 12.0, 0.45)
	var color := THREAD
	var tremble := 0.0
	if state == State.FIGHT:
		var holding := Input.is_action_pressed("interact")
		if fight.mood == Fight.Mood.PULL:
			color = RED if holding else YELLOW
			tremble = 0.012 + 0.03 * fight.force
		elif holding:
			color = GREEN.lerp(THREAD, 0.45)
			tremble = 0.004
	elif state == State.BITE:
		tremble = 0.02
	var up := tackle.float_at().normalized()
	tackle.stretch(player.girl.rod_tip(), tackle.float_at() + up * (0.1 if state in [State.CAST, State.WAIT] else 0.05), _sag.at, tremble, color, delta)


## The ring: where the float will fall, or round the fish on the line.
func _draw_ring(delta: float) -> void:
	_ring.visible = _ring_seen > 0.01 and state in [State.AIM, State.FIGHT]
	if not _ring.visible:
		return
	var at := _spot if state == State.AIM else _dir_now
	var wide := 0.34 + 0.02 * sin(_time * 7.0)
	var jag := 0.0
	var color := Color("fff6d0")
	if state == State.FIGHT:
		color = _ring_color
		wide = 0.34 + _one.long * 0.4
		if fight.mood == Fight.Mood.PULL:
			jag = 1.0
			wide *= 1.08 + 0.05 * sin(_time * 31.0)
		else:
			wide *= 1.0 + 0.03 * sin(_time * 6.0)
	var up := at
	var side := up.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	_ring.global_transform = Transform3D(Basis(side, up, side.cross(up)), on_water(at) + up * 0.012)
	var was: float = _ring_ink.get_shader_parameter(&"wide") if _ring_seen > 0.3 and _ring_ink.get_shader_parameter(&"wide") != null else wide
	_ring_ink.set_shader_parameter(&"wide", lerpf(was, wide, 1.0 - exp(-16.0 * delta)))
	_ring_ink.set_shader_parameter(&"thick", 0.085 if state == State.FIGHT else 0.06)
	_ring_ink.set_shader_parameter(&"jag", jag)
	_ring_ink.set_shader_parameter(&"turn", _time * (2.6 if jag > 0.0 else 0.5))
	_ring_ink.set_shader_parameter(&"seen", _ring_seen)
	_ring_ink.set_shader_parameter(&"paint", color)


# ------------------------------------------------------------ turning round

## She turns to face `dir` (a place on the planet) in so many seconds.
func _turn_toward(dir: Vector3, seconds: float) -> void:
	var up: Vector3 = player.global_position.normalized()
	_turn_from = player.facing
	_turn_to = _way_to(up, dir)
	_turned = 0.0
	_turn_quick = 1.0 / maxf(seconds, 0.01)


func _turn_round(delta: float) -> void:
	if _turned >= 1.0:
		return
	_turned = minf(1.0, _turned + delta * _turn_quick)
	if state == State.IDLE and (player.velocity as Vector3).length() > 0.6:
		_turned = 1.0
		return
	var up: Vector3 = player.global_position.normalized()
	var all := _turn_from.signed_angle_to(_turn_to, up)
	player.face_toward(_along(up, _turn_from.rotated(up, all * smoothstep(0.0, 1.0, _turned)), 5.0))


# ------------------------------------------------------------ the camera

const VIEW_PITCH := deg_to_rad(-31.0)
## In each state: how far out over the water the camera looks (-1: a good part of the way to the
## float) and how far to her right (so that she is not in the way), how much nearer it comes,
## and how much narrower the view is.
const VIEWS := {
	State.AIM: [1.2, 0.55, 0.7, 0.0], State.CAST: [-1.0, 0.75, 0.8, 0.0], State.WAIT: [-1.0, 0.75, 1.15, 5.0], State.BITE: [-1.0, 0.6, 1.5, 17.0],
	State.FIGHT: [-1.0, 0.75, 1.25, 11.0], State.REEL: [0.4, 0.4, 0.9, 2.0], State.SHOW: [0.0, 0.0, 0.0, 14.0],
}


## While she fishes the view rises, looks out over the water, and comes a little nearer when it counts.
func _view_live(delta: float) -> void:
	var rig: Node3D = player.rig
	if state == State.IDLE:
		# Back to how it was, unless she turns the view herself.
		if rig._look_rest < 0.3 or absf(rig.pitch - _was_pitch) < 0.01:
			_was_pitch = NAN
		else:
			rig.pitch = lerpf(rig.pitch, _was_pitch, 1.0 - exp(-3.0 * delta))
		return
	var view: Array = VIEWS[state]
	var up: Vector3 = player.global_position.normalized()
	var way: Vector3 = _way if state != State.AIM else player.facing
	# (A fish close to her is looked down at, past her ear, so that she does not hide it.)
	var close := 0.0
	if state in [State.WAIT, State.BITE, State.FIGHT]:
		close = 1.0 - smoothstep(1.3, 3.0, _metres(up, _dir_now if state == State.FIGHT else _target.normalized()))
	if rig._look_rest > 0.7 and state != State.SHOW:
		rig.pitch = lerpf(rig.pitch, minf(VIEW_PITCH - deg_to_rad(9.0) * close, _was_pitch), 1.0 - exp(-2.8 * delta))
		# ...and it comes round behind her, if it was elsewhere.
		var turn: float = rig.forward(up).signed_angle_to(way, up)
		rig.global_basis = rig.global_basis.rotated(up, turn * (1.0 - exp(-2.2 * delta))).orthonormalized()
	var right: Vector3 = rig.forward(up).cross(up)
	var ahead: float = view[0]
	var closer := 0.0
	var farther := 0.0
	if ahead < 0.0:
		var out := _far if state != State.FIGHT else _metres(up, _dir_now)
		ahead = clampf(out * 0.36, 0.8, 1.75)
		# (She is to be seen herself, also when it is far away, and with a boat round her.)
		farther = clampf((out - 4.0) * 0.28, 0.0, 0.7)
		if player.boat != null:
			ahead *= 0.62
			farther += 0.75
	if state == State.WAIT:
		# It creeps nearer while the fish makes up its mind.
		closer = smoothstep(0.0, 1.0, clampf(_time / maxf(_wait, 0.1), 0.0, 1.0))
	rig.beside = way * ahead + right * (float(view[1]) + 0.35 * close)
	rig.nearer = float(view[2]) + 0.2 * closer - 0.35 * close - farther
	rig.narrow = float(view[3]) + 8.0 * closer


func _view_back(seconds: float) -> void:
	player.rig.stop_showing(seconds)
	player.rig.beside = Vector3.ZERO
	player.rig.narrow = 0.0
	player.rig.nearer = 0.0


## A light tremble in the controller she holds.
func _buzz(quick: float, slow: float, seconds: float) -> void:
	if Controls.last_pad >= 0 and not Controls.testing:
		Input.start_joy_vibration(Controls.last_pad, clampf(quick, 0.0, 1.0) * 0.6, clampf(slow, 0.0, 1.0) * 0.6, seconds)
