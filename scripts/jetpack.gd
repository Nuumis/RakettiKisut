extends Node3D
## The jetpack (rakettireppu) on her back. Holding "jump" in the air lifts her,
## as long as there is fuel; standing on anything fills the tanks again. It
## cannot go higher than LIMIT above the ground, so it is no use for getting to
## another planet, but it reaches the top of the biggest mushrooms. With it on
## she also falls softly.
##
## With it chosen in the action bar, △ calls it: it comes flying and lands on
## her back, wherever she is. △ again sends it away.
##
## With the sky stone from the meteor in its frame (sky_quest.gd) the tanks never run dry and nothing holds her down:
## then she can fly off this planet, and to every other one (soar.gd).
##
## player.gd makes this and asks lift() for her speed up or down on every step.

const Pal := preload("res://scripts/pal.gd")
const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Planet := preload("res://scripts/planet.gd")
const Outfit := preload("res://scripts/outfit.gd")

## How long it can burn in one go, in seconds: at first, and with the bigger
## tanks from the snail (mushroom_quest.gd).
const FUEL := 4.0
const BIG_FUEL := 7.0
## How high above the ground it can lift her, in metres.
const LIMIT := 13.0
const CLIMB := 5.2
const ENDLESS_CLIMB := 9.0
const PUSH := 34.0
const SOFT_FALL := 5.5
## How long it takes to fly to her, or away, in seconds.
const COMING := 0.55
## Full again after this many seconds on the ground.
const FILLING := 1.2

## Set by player.gd.
var player
## What it is called in items.gd, and what is said indoors. (The butterfly wings
## are used in just the same way, see wings.gd.)
var item := "jetpack"
var only_outside := "Rakettireppu lentää vain ulkona!"

var fuel := FUEL
var burning := false
## How high above the ground she is, in metres, while she wears it.
var height := 0.0

var _flames: Array[Node3D] = []
var _gauge: Gauge
var _time := 0.0
var _hiss := 0.0
var _was_worn := false
var _stone: Node3D
## The jetpack on its way to her (+) or from her (-), and how far it has come (0 to 1).
var _flying: Node3D
var _way := 0.0
var _come := 0.0
var _said := -99.0


func _ready() -> void:
	add_to_group("jetpack")
	var screen := CanvasLayer.new()
	screen.layer = 8
	screen.custom_viewport = get_tree().root
	add_child(screen)
	_gauge = Gauge.new()
	screen.add_child(_gauge)
	if item == "jetpack":
		Game.changed.connect(_look_for_stone)


## She carries the sky stone (step CARRY of sky_quest.gd) and has a jetpack now: in it goes.
func _look_for_stone() -> void:
	if int(Game.extra.get("sky", 0)) == 5 and Game.has(item) and not Game.extra.get("sky_stone", false):
		take_stone.call_deferred()


## The stone jumps into the frame of the jetpack. (She puts it on, so that she sees it happen.)
func take_stone() -> void:
	if Game.extra.get("sky_stone", false) or not Game.has(item):
		return
	Game.extra["sky_stone"] = true
	Game.extra["sky"] = 6
	if not player.indoors and works_here():
		Game.wear(item)
	Game.save_game()
	Game.changed.emit()
	Sfx.play("chime")
	Game.toast.emit("Lentokivi kiinnittyi rakettireppuun. Nyt voit lentää avaruuteen!")
	var up := Planet.up(player.global_position)
	preload("res://scripts/puffs.gd").stars(player, player.global_position + up * 0.7, up)
	player.girl.celebrate()


## △ with the jetpack chosen: onto her back, or off it again.
func call_here() -> void:
	if not Game.has(item) or _flying != null:
		return
	if player.indoors:
		Sfx.play("nope")
		Game.toast.emit(only_outside)
		return
	if not works_here() and not Game.is_wearing(item):
		Sfx.play("nope")
		return
	if player.soar.on:
		return  # not up here
	if player.riding:
		Sfx.play("nope")
		Game.toast.emit("Nouse ensin pois kyydistä!")
		return
	_way = -1.0 if Game.is_wearing(item) else 1.0
	_come = 1.0 if _way < 0.0 else 0.0
	_flying = Outfit.piece(item)
	for side: float in [-1.0, 1.0] if item == "jetpack" else []:
		var flame := Build.cylinder(_flying, 0.045, 0.0, 0.34, Mat.glow(Color("f7a83c")), Vector3(0.08 * side, -0.2, 0.02), Vector3.ZERO, 8)
		Build.no_shadows(flame)
	player.add_child(_flying)
	Sfx.play("whoosh", -4.0, 1.1)
	if _way < 0.0:
		Game.take_off(item)
	_fly_in(0.0)


## Moves it along an arc between the sky behind her and her back.
func _fly_in(delta: float) -> void:
	_come = clampf(_come + _way * delta / COMING, 0.0, 1.0)
	var left := 1.0 - _come
	var rest: Transform3D = player.girl.transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.46, 0.18))
	_flying.transform = rest * Transform3D(Basis(Vector3.RIGHT, -0.9 * left) * Basis(Vector3.UP, 5.0 * left * left), Vector3(0.0, 4.2 * left * left, 2.6 * left * (1.0 - 0.3 * left)))
	if delta <= 0.0 or (_way > 0.0 and _come < 1.0) or (_way < 0.0 and _come > 0.0):
		return
	_flying.queue_free()
	_flying = null
	if _way > 0.0:
		Game.wear(item)
		Sfx.play("blip", -2.0, 1.6)
		player.girl.land(0.5)


func worn() -> bool:
	return Game.is_wearing(item) and not player.indoors and works_here()


## On the climbing planet the jetpack is only a thing on her back.
func works_here() -> bool:
	var world: Node = player.get_parent().get("here")
	return world == null or world.jetpack_works


## Never empty, and as high as she likes.
func endless() -> bool:
	return item == "jetpack" and Game.extra.get("sky_stone", false)


func tank() -> float:
	return BIG_FUEL if Game.extra.get("big_tank", false) else FUEL


## Her speed up or down after the jetpack has had its say. `airborne` is true
## when she has no ground under her feet, `held` when "jump" is held down.
func lift(delta: float, rising: float, airborne: bool, held: bool) -> float:
	burning = false
	if not worn():
		height = 0.0
		return rising
	if not airborne:
		fuel = minf(tank(), fuel + tank() / FILLING * delta)
	height = above_ground()
	var world: Node = player.get_parent().get("here")
	if airborne and held and world != null and not world.may_fly():
		_grumble(world.why_no_flying())
		return maxf(rising, -SOFT_FALL)
	if airborne and held and endless():
		burning = true
		fuel = tank()
		rising = maxf(rising, move_toward(rising, ENDLESS_CLIMB, PUSH * delta))
	elif airborne and held and fuel > 0.0 and rising < CLIMB:
		burning = true
		fuel = maxf(0.0, fuel - delta)
		# Near the top it only keeps her where she is.
		rising = move_toward(rising, clampf((LIMIT - height) * 2.0, -2.0, CLIMB), PUSH * delta)
	elif airborne:
		rising = maxf(rising, -SOFT_FALL)
	return rising


## How high her feet are above the ground or the water.
func above_ground() -> float:
	var planet: Planet = player.planet
	if planet.cube_edge > 0.0:
		return planet.high(player.global_position)
	var dir: Vector3 = player.global_position.normalized()
	return player.global_position.length() - maxf(planet.height(dir), planet.water_level)


## Says why it does not burn here, now and then.
func _grumble(why: String) -> void:
	if _time - _said > 12.0:
		_said = _time
		Sfx.play("nope")
		Game.toast.emit(why)


func _process(delta: float) -> void:
	_time += delta
	if _flying != null:
		_fly_in(delta)
	var on := worn()
	if on and not _was_worn:
		fuel = tank()
	_was_worn = on
	_gauge.part = fuel / tank()
	_gauge.visible = on and not endless() and not player.riding and not Game.ui_open and (burning or fuel < tank() - 0.02)
	if on and _flames.is_empty():
		_flames = flames(player.girl)
	if on and _stone == null and item == "jetpack":
		_stone = stone(player.girl)
	if _stone != null:
		_stone.visible = Game.is_wearing(item) and endless()
	for i in _flames.size():
		var flame := _flames[i]
		flame.visible = burning
		flame.scale = Vector3(1.0, 0.8 + 0.35 * absf(sin(_time * 31.0 + i * 1.7)), 1.0)
	if burning:
		_hiss -= delta
		if _hiss <= 0.0:
			_hiss = 0.3
			Sfx.play("whoosh", -15.0, randf_range(1.1, 1.3))
	else:
		_hiss = 0.0


## The sky stone, in a ring between the tops of the tanks.
static func stone(girl: Node3D) -> Node3D:
	var it := Build.pivot(girl.parts["body"], Vector3(0.0, 0.595, 0.225))
	Build.torus(it, 0.052, 0.07, Mat.pair(Pal.YELLOW), Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	gem(it, 0.052)
	Build.no_shadows(it)
	return it


## The stone itself: a drop of evening sky, pointed at both ends, with a light heart.
static func gem(to: Node3D, size: float) -> void:
	Build.lathe(to, [Vector3(0.0, 1.35, 0.0) * size, Vector3(0.62, 0.62, 0.0) * size, Vector3(0.95, 0.0, 0.0) * size, Vector3(0.62, -0.62, 0.0) * size, Vector3(0.0, -1.35, 0.0) * size], Mat.glow(Color("b58cff")), Vector3.ZERO, Vector3.ZERO, 6)
	Build.sphere(to, size * 0.42, Mat.glow(Color("fff2ff")), Vector3(0.0, size * 0.35, size * 0.72), Vector3(1.0, 1.0, 0.5), 8)
	Build.sphere(to, size * 0.2, Mat.glow(Color("8ff0ff")), Vector3(-size * 0.3, -size * 0.3, size * 0.72), Vector3.ONE, 6)


## A flame under each tank, in the same place as the tanks in outfit.gd.
static func flames(girl: Node3D) -> Array[Node3D]:
	var both: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var flame := Build.pivot(girl.parts["body"], Vector3(0.08 * side, 0.275, 0.18))
		Build.cylinder(flame, 0.045, 0.0, 0.3, Mat.glow(Color("f7a83c")), Vector3(0.0, -0.15, 0.0), Vector3.ZERO, 8)
		Build.cylinder(flame, 0.028, 0.0, 0.18, Mat.glow(Color("fff3b0")), Vector3(0.0, -0.09, 0.004), Vector3.ZERO, 8)
		Build.no_shadows(flame)
		flame.visible = false
		both.append(flame)
	return both


## The fuel left, as a small upright bar beside her.
class Gauge extends Control:
	var part := 1.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	func _process(_delta: float) -> void:
		if visible:
			position = get_tree().root.get_visible_rect().size * Vector2(0.5, 0.5) + Vector2(86.0, -20.0)
			queue_redraw()

	func _draw() -> void:
		# A little glass of paper that is filled with paint.
		var item := get_canvas_item()
		var glass := Ink.outline(Vector2(22.0, 120.0), 9.0, 6, 1.1)
		Ink.shadow(item, glass, Vector2(2.0, 4.0))
		Ink.cut_out(item, glass, Vector2.ZERO, Style.PAPER, Style.PAPER_DEEP, 6.0)
		var high := 112.0 * clampf(part, 0.0, 1.0)
		if high > 5.0:
			var paint := Pal.GOLD if part > 0.3 else Style.CHOSEN
			Ink.cut_out(item, Ink.outline(Vector2(14.0, high), minf(6.0, high * 0.4), 3, 0.6), Vector2(4.0, 116.0 - high), paint, paint.darkened(0.18), 5.0)
		Ink.ink(item, glass, Vector2.ZERO, 2.4, Style.INK, 6)
