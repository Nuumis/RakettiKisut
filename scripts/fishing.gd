extends Node3D
## Fishing, at any water. Stand at the edge facing the water and press □ to
## cast. When the float dips and a "!" pops up, press □ to hook the fish.
## Then the reeling game: the fish takes turns resting and thrashing.
##   - While it rests (green), hold □ to reel it closer.
##   - While it thrashes (red), let go and wait.
## Holding on while it thrashes only stops the reeling for most fish; the big
## rare ones (hauki, kultakala) can wiggle free if she holds on too long.
## Nothing is ever lost: a missed fish just means waiting for the next one.
##
## Which fish bites depends on the kind of water, her lure and her rod (see
## FISH in items.gd). `player` and `planet` must be set before this is added.

const Pal := preload("res://scripts/pal.gd")
const Icon := preload("res://scripts/icon.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Style := preload("res://scripts/ui_style.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Items := preload("res://scripts/items.gd")

enum State { IDLE, CAST, WAIT, BITE, FIGHT, REEL }

## How long a fish takes to come along, in seconds: somewhere between these two.
## A lure makes it a quarter sooner.
const WAIT_SHORTEST := 4.5
const WAIT_LONGEST := 9.0
## How long she has to react to a bite, in seconds. Generous on purpose.
const BITE_WINDOW := 1.8
## A pull this soon after the bite ended still hooks the fish.
const LATE_GRACE := 0.6
const CAST_TIME := 0.6
const REEL_TIME := 0.65
## How far the reeling game moves the fish in a second of holding, with a
## plain rod and an easy fish (1.0 is the whole way).
const REEL_SPEED := 0.32
## How far from her the float may land, and how near the water must start.
const CAST_NEAREST := 0.8
const CAST_FURTHEST := 4.5
const CAST_FROM_BOAT := 2.2
## The water must be at least this deep where the float lands.
const DEEP_ENOUGH := 0.3

var player: Node3D
var planet: Node3D
var state := State.IDLE

var _time := 0.0
var _wait := 0.0
var _target := Vector3.ZERO  # where the float rests on the water
var _shore := Vector3.ZERO   # where the line meets the water nearest her
var _just_missed := false
var _hinted_at := -100000
var _species := "fish"
## The reeling game: how far the fish still is (1 = where it bit, 0 = caught),
## whether it is thrashing now, how long until it changes, and how long she
## has held on while it thrashed.
var _distance := 1.0
var _thrashing := false
var _turn_left := 0.0
var _strain := 0.0
var _next_splash := 0.0

var _float: Node3D
var _line: MeshInstance3D
var _alert: Label3D
var _fish: Node3D
var _meter: FightMeter


func _ready() -> void:
	add_to_group("interactable")
	_float = Node3D.new()
	Build.sphere(_float, 0.08, Mat.pair(Pal.RED), Vector3(0.0, 0.03, 0.0), Vector3.ONE, 8)
	Build.sphere(_float, 0.07, Mat.pair(Pal.WHITE), Vector3(0.0, -0.03, 0.0), Vector3.ONE, 8)
	Build.cylinder(_float, 0.012, 0.012, 0.14, Mat.pair(Pal.DARK), Vector3(0.0, 0.14, 0.0), Vector3.ZERO, 5)
	add_child(_float)

	var thread := CylinderMesh.new()
	thread.top_radius = 0.012
	thread.bottom_radius = 0.012
	thread.height = 1.0
	thread.radial_segments = 4
	thread.rings = 1
	_line = MeshInstance3D.new()
	_line.mesh = thread
	_line.material_override = Mat.glow(Pal.WHITE[0])
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line)

	_alert = Label3D.new()
	_alert.text = "!"
	_alert.font_size = 160
	_alert.pixel_size = 0.011
	_alert.modulate = Pal.SCARLET
	_alert.outline_size = 36
	_alert.outline_modulate = Pal.LEMON
	_alert.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_alert.no_depth_test = true
	add_child(_alert)

	# The meter is drawn on the full-size screen, not in the small 3D picture.
	var screen := CanvasLayer.new()
	screen.layer = 9
	screen.custom_viewport = get_tree().root
	add_child(screen)
	_meter = FightMeter.new()
	screen.add_child(_meter)
	_hide_all()


func is_active() -> bool:
	return state != State.IDLE


# ------------------------------------------------------------ "press □"

## While fishing this always wins the □ button. Otherwise it is offered when
## she stands at the edge of water, facing it, and not swimming.
func reach_distance(_from: Vector3) -> float:
	if state != State.IDLE:
		return -1.0
	if player.swimming or player.indoors or (player.riding and player.boat == null):
		return INF
	if player.boat != null and Game.best_rod() == "":
		return INF  # out boating without a rod: no need to mention it all the time
	return 1.2 if _water_ahead() != Vector3.ZERO else INF


func prompt() -> String:
	match state:
		State.IDLE:
			if Game.best_rod() == "":
				return "Tarvitset ongen. Sen saa tavarakaupasta."
			return "[E]  Kalasta    [U]" if _has_lures() else "[E]  Kalasta"
		State.WAIT:
			return "Odota, että koho uppoaa…"
		State.BITE:
			return "[E]  VEDÄ!"
		State.FIGHT:
			return "Odota! Kala riuhtoo." if _thrashing else "[E]  Pidä pohjassa ja kelaa!"
	return ""


func _has_lures() -> bool:
	for id in Items.ITEMS:
		if Items.ITEMS[id].has("lure") and Game.has(id):
			return true
	return false


func interact(_who: Node) -> void:
	if state == State.IDLE:
		if Game.best_rod() == "":
			Sfx.play("nope")
			Game.toast.emit("Tarvitset ensin ongen!")
		else:
			start()
	else:
		press()


## Throws the line out onto the water in front of her.
func start() -> void:
	if state != State.IDLE:
		return
	var landing := _water_ahead()
	if landing == Vector3.ZERO:
		return
	_target = landing * (planet.water_level + 0.04)
	player.face_toward(landing)
	player.girl.hold_rod(true)
	player.girl.cast()
	_float.visible = true
	_line.visible = true
	_set_state(State.CAST)
	Sfx.play("cast")


## □ was pressed while fishing (holding it down is read in _process).
func press() -> void:
	match state:
		State.BITE:
			_hook()
		State.WAIT:
			if _just_missed and _time < LATE_GRACE:
				# A pull a moment too late still counts: nobody loses a fish to a slow finger.
				_hook()
			elif Time.get_ticks_msec() - _hinted_at > 4000:
				# Pressing too early never spoils anything; it only earns a gentle reminder.
				_hinted_at = Time.get_ticks_msec()
				Game.toast.emit("Odota, että koho uppoaa!")


## Reels in and puts the rod away without a fish.
func stop() -> void:
	_set_state(State.IDLE)
	_hide_all()
	player.girl.hold_rod(false)


# ------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if state == State.IDLE:
		return
	_time += delta
	var up := _target.normalized()
	match state:
		State.CAST:
			var k := minf(_time / CAST_TIME, 1.0)
			var tip: Vector3 = player.girl.rod_tip()
			_float.global_position = tip.lerp(_target, k) + up * sin(k * PI) * 1.6
			if k >= 1.0:
				_wait_for_bite()
				planet.splash(_target)
				Sfx.play("plop")
		State.WAIT:
			_float.global_position = _target + up * (sin(_time * 2.4) * 0.025 + planet.swell(up))
			if _time >= _wait:
				_species = _pick_fish()
				_set_state(State.BITE)
				_alert.visible = true
				_alert.global_position = _target + up * 1.3
				planet.splash(_target)
				Sfx.play("bite")
		State.BITE:
			_float.global_position = _target - up * (0.1 + 0.03 * sin(_time * 30.0) - planet.swell(up))
			_alert.scale = Vector3.ONE * (1.0 + 0.15 * sin(_time * 14.0))
			if _time >= BITE_WINDOW:
				# It got away. Never mind, another one will come along.
				_alert.visible = false
				_wait_for_bite(true)
		State.FIGHT:
			_fight(delta)
		State.REEL:
			var k := minf(_time / REEL_TIME, 1.0)
			var above_her: Vector3 = player.global_position + player.global_basis.y * 1.6
			_fish.global_position = _shore.lerp(above_her, k) + up * sin(k * PI) * 1.8
			_fish.rotate_object_local(Vector3.RIGHT, delta * 13.0)
			_float.global_position = _fish.global_position
			if k >= 1.0:
				_landed()
	if state != State.IDLE:
		_update_line()


## One moment of the reeling game.
func _fight(delta: float) -> void:
	var info: Dictionary = Items.FISH[_species]
	var pull: float = info["pull"]
	var rod := Game.rod_stats()
	var holding := Input.is_action_pressed("interact") and not Game.input_blocked()

	_turn_left -= delta
	if _turn_left <= 0.0:
		_thrashing = not _thrashing
		if _thrashing:
			_turn_left = randf_range(0.5, 1.0) * (0.7 + 0.3 * pull)
			Sfx.play("splash", -8.0, randf_range(0.9, 1.2))
		else:
			_turn_left = randf_range(1.2, 2.2)

	if _thrashing:
		# The fish pulls away a little; holding on now only strains the line.
		_distance = minf(1.0, _distance + 0.02 * pull * delta)
		if holding:
			_strain += delta
		else:
			_strain = maxf(0.0, _strain - delta * 0.7)
		_next_splash -= delta
		if _next_splash <= 0.0:
			_next_splash = 0.35
			planet.splash(_float.global_position)
		if info["escape"] and _strain > float(rod["hold"]):
			# Only the big rare ones can wiggle free. Another fish will come.
			Game.toast.emit("Voi! Kala karkasi. Odota rauhassa, kun se riuhtoo.")
			_meter.visible = false
			_wait_for_bite()
			return
	elif holding:
		_distance -= REEL_SPEED * float(rod["reel"]) / (0.6 + 0.4 * pull) * delta
	else:
		# Strain only eases off while she lets go, so holding on through
		# thrash after thrash adds up.
		_strain = maxf(0.0, _strain - delta * 0.7)

	# The float comes closer as she reels, and shakes while the fish thrashes.
	var up := _target.normalized()
	var shake := Vector3(sin(_time * 40.0), 0.0, cos(_time * 37.0)) * (0.05 if _thrashing else 0.0)
	_float.global_position = _shore.lerp(_target, _distance) + up * (planet.swell(up) - 0.06) + shake
	_meter.show_fight(_distance, _thrashing, _strain / float(rod["hold"]) if info["escape"] else -1.0, holding)

	if _distance <= 0.0:
		_set_state(State.REEL)
		_meter.visible = false
		_fish.visible = true
		planet.splash(_shore)
		Sfx.play("splash")


## The fish is out of the water: into her bag and into the fish book.
func _landed() -> void:
	var fish_name: String = Items.ITEMS[_species]["name"]
	stop()
	var first := Game.note_catch(_species)
	Game.add(_species)  # this also saves, and shows a new kind on the wall at home
	Sfx.play("catch")
	player.girl.celebrate()
	if Game.fish_total() == 1 and Game.count(_species) == 1 and Game.caught().size() == 1:
		Game.toast.emit("Sait kalan: %s! Myy se kioskille." % fish_name.to_lower())
	elif first:
		Game.toast.emit("Uusi kala kalakirjaan: %s!" % fish_name.to_lower())
	else:
		Game.toast.emit("Sait kalan: %s!" % fish_name.to_lower())


# ------------------------------------------------------------ helpers

## The fish is hooked: the reeling game starts.
func _hook() -> void:
	_set_state(State.FIGHT)
	_alert.visible = false
	_distance = 1.0
	_thrashing = false
	_turn_left = randf_range(0.6, 1.2)
	_strain = 0.0
	if _fish != null:
		_fish.queue_free()
	_fish = Decor.fish(_species)
	_fish.visible = false
	add_child(_fish)
	planet.splash(_target)
	Sfx.play("splash", -4.0)


func _wait_for_bite(after_a_miss := false) -> void:
	_set_state(State.WAIT)
	var wait := randf_range(WAIT_SHORTEST, WAIT_LONGEST)
	if Game.lure() != "":
		wait *= 0.75
	_wait = wait
	_just_missed = after_a_miss


## Chooses which fish bites, from the kind of water, the lure and the rod.
func _pick_fish() -> String:
	var kind: String = planet.water_kind(_target.normalized())
	if kind == "":
		kind = "pond"
	var lure := Game.lure()
	var likes: Dictionary = Items.ITEMS[lure]["lure"] if lure != "" else {}
	var rare_bonus: float = Game.rod_stats()["rare"]
	var choices := {}
	var total := 0.0
	for id in Items.FISH:
		var waters: Dictionary = Items.FISH[id]["waters"]
		if not waters.has(kind):
			continue
		var chance: float = waters[kind] * float(likes.get(id, 1.0))
		if Items.FISH[id]["escape"]:
			chance *= rare_bonus
		choices[id] = chance
		total += chance
	var roll := randf() * total
	for id in choices:
		roll -= choices[id]
		if roll <= 0.0:
			return id
	return "fish"


## Where the float should land: the water in front of her, a little way out.
## Vector3.ZERO if there is no water there deep enough.
func _water_ahead() -> Vector3:
	var here: Vector3 = player.global_position.normalized()
	var ahead: Vector3 = player.facing
	ahead = (ahead - here * ahead.dot(here)).normalized()
	var first := -1.0
	var last := -1.0
	# From a boat the float has to land beyond the bow, and the boat still
	# glides on a little while it stops.
	var metres := CAST_NEAREST
	var glide := 0.0
	if player.boat != null:
		glide = player.boat.speed * player.boat.speed / (2.0 * player.boat.FISHING_BRAKE)
		metres = CAST_FROM_BOAT + glide
	while metres <= CAST_FURTHEST + glide:
		var spot := _along(here, ahead, metres)
		if planet.water_depth(spot) > DEEP_ENOUGH:
			if first < 0.0:
				first = metres
			last = metres
		elif first >= 0.0:
			break
		metres += 0.25
	if first < 0.0:
		return Vector3.ZERO
	_shore = _along(here, ahead, first) * (planet.water_level + 0.04)
	# Out a bit beyond the edge, but never across to the far bank.
	return _along(here, ahead, minf(first + 2.0, (first + last) * 0.5 + 0.5))


func _along(from: Vector3, ahead: Vector3, metres: float) -> Vector3:
	var angle: float = metres / planet.ground_radius
	return (from * cos(angle) + ahead * sin(angle)).normalized()


func _set_state(next: State) -> void:
	state = next
	_time = 0.0


func _hide_all() -> void:
	_float.visible = false
	_line.visible = false
	_alert.visible = false
	if _fish != null:
		_fish.visible = false
	_meter.visible = false


## Stretches the thin line from the tip of the rod to the float.
func _update_line() -> void:
	var from: Vector3 = player.girl.rod_tip()
	var along := _float.global_position - from
	var length := along.length()
	if length < 0.01:
		return
	var y := along / length
	var x := y.cross(Vector3(0.3, 0.9, 0.1))
	if x.length() < 0.01:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	_line.global_transform = Transform3D(Basis(x, y * length, x.cross(y)), from + along * 0.5)


# ============================================================ the reeling meter

## A strip above the "press" line: the float at the right, her rod at the
## left, and the fish somewhere between. Green while it rests (reel now), red
## while it thrashes (wait). For fish that can escape, a little bar shows how
## close the line is to letting go.
class FightMeter extends Control:
	const WIDTH := 380.0
	const HIGH := 62.0

	var _distance := 1.0
	var _thrashing := false
	var _strain := -1.0
	var _holding := false
	var _hud: Node

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(WIDTH, HIGH)

	func show_fight(distance: float, thrashing: bool, strain: float, holding: bool) -> void:
		_distance = clampf(distance, 0.0, 1.0)
		_thrashing = thrashing
		_strain = strain
		_holding = holding
		# Centred, just above the "press □" line, wherever that is.
		if _hud == null:
			_hud = get_tree().root.find_child("Hud", true, false)
		var screen := get_tree().root.get_visible_rect().size
		position = _hud.free_above(size) if _hud != null else Vector2((screen.x - WIDTH) * 0.5, screen.y - 180.0)
		visible = true
		queue_redraw()

	func _draw() -> void:
		var item := get_canvas_item()
		var edge := Ink.outline(Vector2(WIDTH, HIGH), 10.0, 5, 1.4)
		Ink.shadow(item, edge, Vector2(2.0, 5.0))
		Ink.cut_out(item, edge, Vector2.ZERO, Style.PAPER, Style.PAPER_DEEP, 12.0)
		Ink.ink(item, edge, Vector2.ZERO, 2.4, Style.INK, 5)
		var left := 58.0
		var right := WIDTH - 40.0
		var y := HIGH * 0.5
		# The water, then the line from rod (left) to float (right).
		var water := Ink.by_hand(Ink.egg(Vector2(right - 12.0, y), Vector2(44.0, 18.0)), 1.6, 3)
		Ink.cut_out(item, water, Vector2.ZERO, Color(Pal.WATER[0], 0.75), Color(Pal.WATER[0].darkened(0.2), 0.8), 8.0)
		Icon.paint(self, "rod", Rect2(10.0, y - 22.0, 44.0, 44.0))
		Ink.stroke(item, PackedVector2Array([Vector2(left - 6.0, y), Vector2(right, y)]), 3.0)
		var bob := Ink.egg(Vector2(right + 4.0, y), Vector2(7.5, 9.0))
		draw_colored_polygon(bob, Style.CHOSEN)
		Ink.ink(item, bob, Vector2.ZERO, 2.2)
		# The fish, coloured by what to do now.
		var paint := Style.CHOSEN if _thrashing else Pal.WILLOW
		var at := Vector2(lerpf(left + 16.0, right - 10.0, _distance), y + sin(Time.get_ticks_msec() * 0.04) * (6.0 if _thrashing else 1.5))
		var tail := PackedVector2Array([at + Vector2(13.0, 0.0), at + Vector2(28.0, -11.0), at + Vector2(25.0, 0.0), at + Vector2(28.0, 11.0)])
		draw_colored_polygon(tail, paint.darkened(0.1))
		Ink.ink(item, tail, Vector2.ZERO, 2.4)
		var body := Ink.egg(at, Vector2(19.0, 13.0))
		Ink.cut_out(item, body, Vector2.ZERO, paint, paint.darkened(0.18), 6.0)
		Ink.ink(item, body, Vector2.ZERO, 2.6)
		draw_circle(at + Vector2(-9.0, -2.5), 3.4, Style.INK, true, -1.0, true)
		# How close a rare fish is to wiggling free.
		if _strain > 0.03:
			Ink.stroke(item, PackedVector2Array([Vector2(left, HIGH - 9.0), Vector2(lerpf(left + 6.0, right, clampf(_strain, 0.0, 1.0)), HIGH - 9.0)]), 6.0, Style.CHOSEN, 7)
