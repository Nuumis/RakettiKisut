extends Node3D
## The jetpack (rakettireppu) on her back. Holding "jump" in the air lifts her,
## as long as there is fuel; standing on anything fills the tanks again. It
## cannot go higher than LIMIT above the ground, so it is no use for getting to
## another planet, but it reaches the top of the biggest mushrooms. With it on
## she also falls softly.
##
## player.gd makes this and asks lift() for her speed up or down on every step.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Planet := preload("res://scripts/planet.gd")

## How long it can burn in one go, in seconds: at first, and with the bigger
## tanks from the snail (mushroom_quest.gd).
const FUEL := 4.0
const BIG_FUEL := 7.0
## How high above the ground it can lift her, in metres.
const LIMIT := 13.0
const CLIMB := 5.2
const PUSH := 34.0
const SOFT_FALL := 5.5
## Full again after this many seconds on the ground.
const FILLING := 1.2

## Set by player.gd.
var player

var fuel := FUEL
var burning := false
## How high above the ground she is, in metres, while she wears it.
var height := 0.0

var _flames: Array[Node3D] = []
var _gauge: Gauge
var _time := 0.0
var _hiss := 0.0
var _was_worn := false


func _ready() -> void:
	var screen := CanvasLayer.new()
	screen.layer = 8
	screen.custom_viewport = get_tree().root
	add_child(screen)
	_gauge = Gauge.new()
	screen.add_child(_gauge)


func worn() -> bool:
	return Game.is_wearing("jetpack") and not player.indoors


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
	var up: Vector3 = player.global_position.normalized()
	height = player.global_position.length() - maxf(player.planet.ground_point(up).length(), player.planet.water_level)
	if airborne and held and fuel > 0.0 and rising < CLIMB:
		burning = true
		fuel = maxf(0.0, fuel - delta)
		# Near the top it only keeps her where she is.
		rising = move_toward(rising, clampf((LIMIT - height) * 2.0, -2.0, CLIMB), PUSH * delta)
	elif airborne:
		rising = maxf(rising, -SOFT_FALL)
	return rising


func _process(delta: float) -> void:
	_time += delta
	var on := worn()
	if on and not _was_worn:
		fuel = tank()
	_was_worn = on
	_gauge.part = fuel / tank()
	_gauge.visible = on and not player.riding and not Game.ui_open and (burning or fuel < tank() - 0.02)
	if on and _flames.is_empty():
		_flames = flames(player.girl)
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
		draw_rect(Rect2(-4.0, -4.0, 26.0, 128.0), Pal.COFFEE)
		draw_rect(Rect2(0.0, 0.0, 18.0, 120.0), Color(Pal.LEMON, 0.9))
		var high := 120.0 * clampf(part, 0.0, 1.0)
		draw_rect(Rect2(0.0, 120.0 - high, 18.0, high), Color("f7a83c") if part > 0.3 else Pal.SCARLET)
