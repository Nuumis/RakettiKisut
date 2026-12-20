extends Node3D
## Taking aim with whatever she shoots with (the toy blaster, the snow cannon or
## the grappling hook). While L2 (or the right mouse button) is held down the
## camera comes to her eye, and she looks over the gun through its ring. She
## walks slowly then, the view turns more slowly, and a shot goes just where the
## dot is. When it is let go of, the camera glides back behind her.
##
## The gun in front of the camera is another copy of the one in her hand, which
## cannot be seen meanwhile. The kick of a shot is here too, for both ways of
## shooting, and so is the dot in the middle of the screen.
##
## space.gd makes this; camera_rig.gd moves the camera by `aim`, and player.gd
## asks is_on() when she walks.

const Pal := preload("res://scripts/pal.gd")
const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Guns := preload("res://scripts/guns.gd")
const Planet := preload("res://scripts/planet.gd")

## How long the camera takes to her eye and back, in seconds.
const IN := 0.17
const OUT := 0.22
## How far from her eye the ring of the gun is, in metres.
const RING := 0.34
## Where the gun comes from and goes to: down on her right.
const DOWN := Vector3(0.26, -0.34, 0.1)
## She has the gun at her eye: shots go where the dot is.
const SURE := 0.6
## She holds the gun up for this long after a shot from the hip, in seconds.
const UP := 0.7

## Set by space.gd before this is added to it.
var world

## How far she has come into taking aim: 0 to 1, in an even pace.
var _part := 0.0
var _kind := ""
var _gun: Node3D
var _shots := 0
var _since_shot := 9.0
var _up_for := 0.0
var _sway := Vector2.ZERO
var _steps := 0.0
var _was_ahead := Vector3.ZERO
var _was_on := false
var _dot: Dot
## A thing to shoot at is under the dot (blaster.gd asks and tells).
var on_target := false


func _ready() -> void:
	var screen := CanvasLayer.new()
	screen.layer = 8
	screen.custom_viewport = get_tree().root
	add_child(screen)
	_dot = Dot.new()
	_dot.visible = false
	screen.add_child(_dot)


## She is taking aim, or on her way there.
func is_on() -> bool:
	return _was_on


## The gun is at her eye.
func sure() -> bool:
	return _part > SURE


## Everything stops at once: she has gone somewhere else.
func clear() -> void:
	_part = 0.0
	_was_on = false
	_up_for = 0.0
	world.rig.set_aim(0.0)
	_show_gun("")


## Which gun she can take aim with now, or "".
func _can_aim() -> String:
	if world.blaster.held():
		return Game.bar_selected()
	if world.hook.held() and not world.hook.pulling:
		return Game.bar_selected()
	return ""


func _physics_process(delta: float) -> void:
	var kind := _can_aim()
	var on := kind != "" and not Game.input_blocked() and Input.is_action_pressed("aim")
	if on != _was_on:
		_was_on = on
		if on:
			Sfx.play("sight", -12.0)
			world.rig.begin_aim(_seen())
		else:
			world.rig.end_aim(_seen())
	_part = move_toward(_part, 1.0 if on else 0.0, delta / (IN if on else OUT))
	if _part <= 0.0 and _gun != null:
		_show_gun("")
	elif kind != "" and kind != _kind and _part > 0.0:
		_show_gun(kind)
	world.rig.set_aim(smoothstep(0.0, 1.0, _part))
	_since_shot += delta
	_up_for = maxf(0.0, _up_for - delta)
	var girl: Node3D = world.player.girl
	girl.raised = 1.0 if on or _up_for > 0.0 else 0.0
	girl.aim_pitch = world.rig.pitch
	_dot.visible = world.blaster.held()
	_dot.near = _part
	_dot.lit = on_target


## The place in the world she points at: the first thing in the middle of the
## picture that is further away than she is. Far off if there is nothing.
func _seen() -> Vector3:
	return world.blaster.pointed_at()


## True for as long as she keeps turned to where she shoots.
func holds_up() -> bool:
	return _was_on or _up_for > 0.0


## Where a shot leaves from now.
func muzzle() -> Vector3:
	if _gun != null and sure():
		return (_gun.get_node(^"Muzzle") as Node3D).global_position
	return world.player.girl.muzzle()


## A shot has gone off: both copies of the gun kick, and the camera a little.
## `hard` is 1 for a soft dart.
func kick(hard := 1.0) -> void:
	_shots += 1
	_since_shot = 0.0
	_up_for = UP
	_dot.jump()
	world.player.girl.shoot()
	world.rig.shake(hard * (0.9 if sure() else 0.6))


## The last shot has hit something it was meant for.
func tell_hit() -> void:
	_dot.hit()


func _show_gun(kind: String) -> void:
	if kind == _kind:
		return
	_kind = kind
	if _gun != null:
		_gun.queue_free()
		_gun = null
	if kind == "":
		return
	_gun = Guns.model(kind)
	_dress_hands()
	Build.no_shadows(_gun)
	world.rig.camera.add_child(_gun)
	_place_gun(0.0)


## Her left hand, under the gun, with the sleeve of what she wears.
func _dress_hands() -> void:
	var fore := (_gun.get_node(^"Fore") as Node3D).position
	var skin := Mat.pair(Pal.SKIN)
	var hand := Build.pivot(_gun, fore + Vector3(0.0, -0.012, 0.0))
	Build.sphere(hand, 1.0, skin, Vector3(0.0, -0.016, 0.0), Vector3(0.046, 0.03, 0.046), 12)
	Build.rope(hand, [Vector3(-0.03, -0.012, 0.0), Vector3(-0.044, 0.012, -0.004), Vector3(-0.04, 0.034, -0.008)], [0.014, 0.0135, 0.012], skin, 8, 3)
	for k in 3:
		Build.rope(hand, [Vector3(0.028, -0.014, -0.022 + k * 0.022), Vector3(0.044, 0.01, -0.022 + k * 0.022), Vector3(0.038, 0.03, -0.02 + k * 0.022)], [0.0125, 0.012, 0.0105], skin, 8, 3)
	Build.rope(hand, [Vector3(-0.01, -0.03, 0.02), Vector3(-0.07, -0.1, 0.11), Vector3(-0.14, -0.19, 0.22)], [0.026, 0.03, 0.034], skin, 10, 3)
	Build.bake(hand)


func _process(delta: float) -> void:
	if _gun != null:
		_place_gun(delta)


## The ring of the gun is in the middle of the picture, and the gun lags a
## little behind the view, sways as she walks and jumps at a shot.
func _place_gun(delta: float) -> void:
	var rig: Node3D = world.rig
	var camera: Camera3D = rig.camera
	var ahead := -camera.global_basis.z
	if _was_ahead != Vector3.ZERO and delta > 0.0:
		var moved := camera.global_basis.inverse() * (ahead - _was_ahead)
		_sway += Vector2(moved.x, moved.y) * -0.55
	_was_ahead = ahead
	_sway = _sway.limit_length(0.07) * exp(-11.0 * delta)
	var girl: Node3D = world.player.girl
	var pace := clampf(girl.speed / 3.0, 0.0, 1.0) if girl.on_floor else 0.0
	_steps += delta * 7.5
	var walk := Vector3(sin(_steps) * 0.0035, absf(cos(_steps)) * 0.004, 0.0) * pace
	var breath := Vector3(0.0, sin(Time.get_ticks_msec() * 0.0021) * 0.0008, 0.0)
	var kick := exp(-_since_shot * 11.0) * minf(1.0, _since_shot * 70.0 + 0.2)
	var up := smoothstep(0.0, 1.0, _part)
	var sight := (_gun.get_node(^"Sight") as Node3D).position
	var turn := Basis.from_euler(Vector3(kick * 0.1 + _sway.y - (1.0 - up) * 0.5, _sway.x + (1.0 - up) * 0.35, _sway.x * 0.8))
	# It turns about the place where her hand is, so that the ring swings most.
	var at := Vector3(0.0, 0.0, -RING) + DOWN * (1.0 - up) + walk + breath + Vector3(0.0, kick * 0.006, kick * 0.06)
	_gun.transform = Transform3D(turn, at - sight)
	var away: bool = world.hook.is_out() if _kind == Guns.ALL[2] else false
	Guns.pose(_gun, _shots, _since_shot, away, girl.reel)


## The dot in the middle of the screen. From the hip it has a ring round it; at
## her eye the ring of the gun does that. It turns golden on something to shoot at.
class Dot extends Control:
	var near := 0.0
	var lit := false
	var _gold := 0.0
	var _jump := 0.0
	var _hit := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func jump() -> void:
		_jump = 1.0

	func hit() -> void:
		_hit = 1.0

	func _process(delta: float) -> void:
		_gold = move_toward(_gold, 1.0 if lit else 0.0, delta * 8.0)
		_jump = move_toward(_jump, 0.0, delta * 4.0)
		_hit = move_toward(_hit, 0.0, delta * 2.6)
		if visible:
			position = get_tree().root.get_visible_rect().size * 0.5
			queue_redraw()

	func _draw() -> void:
		var item := get_canvas_item()
		var paint := Style.PAGE.lerp(Pal.GOLD, _gold)
		var small := lerpf(1.0, 0.85, near)
		var dot := Ink.egg(Vector2.ZERO, Vector2.ONE * 5.5 * small)
		draw_colored_polygon(dot, paint)
		Ink.ink(item, dot, Vector2.ZERO, 2.6, Style.INK, 2)
		var ring := 1.0 - near
		if ring > 0.02:
			# A ring of one brush stroke.
			var edge := Ink.egg(Vector2.ZERO, Vector2.ONE * (lerpf(26.0, 16.0, ring) + _jump * 9.0 + _gold * 2.0), 30)
			Ink.ink(item, edge, Vector2.ZERO, 5.6, Color(Style.INK, ring), 5)
			Ink.ink(item, edge, Vector2.ZERO, 2.4, Color(paint, ring), 5)
		if _hit > 0.0:
			# Four little strokes that fly out: it hit!
			var out := 1.0 - _hit
			for k in 4:
				var way := Vector2.from_angle(PI * 0.25 + k * PI * 0.5)
				var line := PackedVector2Array([way * (13.0 + 20.0 * out), way * (30.0 + 24.0 * out)])
				Ink.stroke(item, line, 10.0, Color(Style.INK, minf(1.0, _hit * 2.0)), k)
				Ink.stroke(item, line, 5.0, Color(Pal.GOLD, minf(1.0, _hit * 2.0)), k)
