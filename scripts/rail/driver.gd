extends "res://scripts/cat.gd"
## A cat who drives a train, or sells the tickets: it sits in its place, watches whoever
## comes near, and can lift a paw and wave.

## How high the paw goes and how far it swings, for a cat of the usual size.
const HIGH := Vector3(-0.105, 0.345, -0.075)

var _wave_left := 0.0
var _lifted_paw := 0.0


## Waves for so many seconds.
func wave(seconds := 2.4) -> void:
	_wave_left = maxf(_wave_left, seconds)
	_happy_left = maxf(_happy_left, seconds)


func is_waving() -> bool:
	return _wave_left > 0.0


func _process(delta: float) -> void:
	_wave_left -= delta
	_lifted_paw = move_toward(_lifted_paw, 1.0 if _wave_left > 0.0 else 0.0, delta * (4.5 if _wave_left > 0.0 else 3.0))
	super(delta)


func _arm(k: int, at: Vector3, fold: float, walk: float) -> void:
	if k == 0 and _lifted_paw > 0.0:
		var up := smoothstep(0.0, 1.0, _lifted_paw)
		var swing := sin(_time * 9.5) * up
		at = at.lerp(HIGH + Vector3(swing * 0.045, -absf(swing) * 0.012, 0.0), up)
		fold = lerpf(fold, 1.9, up)
	super(k, at, fold, walk)
