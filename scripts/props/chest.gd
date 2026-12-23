extends Node3D
## A treasure chest: open() lifts its lid, close() lets it down again. It does neither by itself: whoever puts it somewhere
## decides what opens it. `full` = false: the treasure has been taken, and it opens empty.

## The lid is up, and all of it is to be seen.
signal opened
signal closed

## How far its lid goes, in degrees.
const FAR := 108.0

var is_open := false
## The lid; its zero is the hinge.
var lid: Node3D
## What is in it: drawn only while the lid is up.
var treasure: Node3D
var full := true:
	set(value):
		full = value
		if treasure != null:
			treasure.visible = full and (is_open or lid.rotation.x > 0.01)

var _tween: Tween


func open(at_once := false) -> void:
	_go(true, at_once)


func close(at_once := false) -> void:
	_go(false, at_once)


func _go(up: bool, at_once: bool) -> void:
	if up == is_open and not at_once:
		return
	is_open = up
	treasure.visible = full and (up or not at_once)
	var to := deg_to_rad(FAR if up else 0.0)
	if _tween != null:
		_tween.kill()
	if at_once or not is_inside_tree():
		lid.rotation.x = to
		return
	_tween = create_tween()
	if up:
		# It is heavy and creaks, then it falls back and swings a little.
		Sfx.play("creak", -14.0, 0.72)
		_tween.tween_property(lid, "rotation:x", deg_to_rad(9.0), 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tween.tween_property(lid, "rotation:x", to, 0.62).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
		_tween.tween_property(lid, "rotation:x", to - 0.07, 0.16).set_trans(Tween.TRANS_SINE)
		_tween.tween_property(lid, "rotation:x", to, 0.20).set_trans(Tween.TRANS_SINE)
		_tween.finished.connect(opened.emit)
	else:
		_tween.tween_property(lid, "rotation:x", 0.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_tween.tween_property(lid, "rotation:x", 0.05, 0.07)
		_tween.tween_property(lid, "rotation:x", 0.0, 0.08)
		_tween.finished.connect(func() -> void:
			treasure.visible = false
			closed.emit())
