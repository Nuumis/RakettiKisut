extends Node3D
## The changing hut on the beach. □ at its door: she goes in, the curtain is drawn, the hut shakes and rustles, and out she comes
## in her swimming things (she is given some if she has none); □ again and she has her own clothes on.
## What she wore is kept in Game.extra["lake_clothes"].

const Props := preload("res://scripts/props.gd")
const Clay := preload("res://scripts/clay.gd")
const Items := preload("res://scripts/items.gd")

const SWIM := {"girl": ["dress_swimsuit", "hat_swim"], "boy": ["legs_swim", "glasses_goggles"]}
## Clothes that count as swimming things: with one of these on the hut gives her own back.
const WET := ["dress_swimsuit", "dress_wetsuit", "legs_swim"]
const LONG := 2.9

var world

var _house: Node3D
var _curtain: Node3D
var _seat: Node3D
var _who: CharacterBody3D
var _time := 0.0
var _changed := false
var _in := Transform3D.IDENTITY
var _from := Transform3D.IDENTITY


func build() -> void:
	add_to_group("interactable")
	process_physics_priority = -10
	set_physics_process(false)
	_house = Props.make("lake_hut")
	add_child(_house)
	_curtain = Props.make("lake_curtain")
	_curtain.position = Vector3(0.0, 1.55, -0.685)
	_house.add_child(_curtain)
	_draw(0.0)
	_seat = Node3D.new()
	add_child(_seat)
	_in = Transform3D(Basis(), Clay.mark("prop_lake_hut", "inside"))
	world.horizon.watch(self, position.normalized(), 1.3, 2.7)


func _draw(shut: float) -> void:
	# Open, it hangs in folds beside the door.
	_curtain.scale = Vector3(lerpf(0.20, 1.0, shut), 1.0, 1.0)
	_curtain.position.x = lerpf(-0.30, 0.0, shut)


func _is_wet() -> bool:
	return Game.extra.has("lake_clothes") and Game.wearing.values().any(func(id: String) -> bool: return id in WET)


func reach_distance(from: Vector3) -> float:
	return INF if _who != null else from.distance_to(to_global(Vector3(0.0, 0.2, -1.0)))


func prompt() -> String:
	return "[E]  Pue omat vaatteet" if _is_wet() else "[E]  Pue uimavaatteet"


func interact(who: Node) -> void:
	_who = who
	_time = 0.0
	_changed = false
	_from = Transform3D(who.girl.global_basis.orthonormalized(), who.global_position)
	_seat.global_transform = _from
	who.board(_seat)
	who.girl.sit(false)
	set_physics_process(true)
	Sfx.play("step", -6.0)


func _physics_process(delta: float) -> void:
	if _who != null and (not _who.riding or _who._seat != _seat):
		_who = null  # something else took her away
		_house.rotation = Vector3.ZERO
	if _who == null:
		_draw(0.0)
		set_physics_process(false)
		return
	var was := _time
	_time += delta
	var inside := global_transform * _in
	var door := global_transform * Transform3D(Basis(), Vector3(0.0, 0.22, -1.05))
	if _time < 0.75:
		# In at the door, and round.
		var p := _time / 0.75
		var at := _from.origin.lerp(door.origin, smoothstep(0.0, 1.0, p / 0.5)) if p < 0.5 else door.origin.lerp(inside.origin, smoothstep(0.0, 1.0, (p - 0.5) / 0.5))
		var to := global_basis.rotated(global_basis.y, PI)
		_seat.global_transform = Transform3D(_from.basis.slerp(to.orthonormalized(), smoothstep(0.0, 0.5, p)), at)
	else:
		_seat.global_transform = inside if _time < LONG - 0.75 else Transform3D(global_basis, inside.origin.lerp(door.origin, smoothstep(0.0, 0.6, _time - LONG + 0.6)))
	var shut := smoothstep(0.62, 0.92, _time) * (1.0 - smoothstep(LONG - 0.80, LONG - 0.52, _time))
	_draw(shut)
	for when: float in [0.62, LONG - 0.80]:
		if was < when and _time >= when:
			Sfx.play("cloth", -8.0, 1.0 if when < 1.0 else 1.15)
	# The rummaging in there.
	var busy := smoothstep(0.95, 1.15, _time) * (1.0 - smoothstep(1.85, 2.05, _time))
	_house.rotation = Vector3(sin(_time * 23.0) * 0.010, 0.0, sin(_time * 17.0) * 0.022) * busy
	_house.scale = Vector3(1.0 - 0.012 * busy * sin(_time * 21.0), 1.0 + 0.018 * busy * sin(_time * 21.0), 1.0)
	for when: float in [1.10, 1.38, 1.66]:
		if was < when and _time >= when:
			Sfx.play("cloth", -14.0, randf_range(1.2, 1.6))
			Sfx.play("wood", -22.0, randf_range(0.8, 1.1))
	if _time > 1.6 and not _changed:
		_changed = true
		_change()
	if _time >= LONG:
		var who := _who
		_who = null
		who.leave(door.origin.normalized(), door.origin.normalized() - global_basis.z)
		who.global_position = door.origin + global_basis.y * 0.03
		who.girl.celebrate()
		Sfx.play("sparkle", -10.0)


func _change() -> void:
	if _is_wet():
		var own: Dictionary = Game.extra["lake_clothes"]
		Game.extra.erase("lake_clothes")
		var worn := {}
		for part: String in own:
			if Game.has(own[part]):
				worn[part] = own[part]
		Game.wearing = worn
	else:
		Game.extra["lake_clothes"] = Game.wearing.duplicate()
		Game.wearing.erase("shoes")
		Game.wearing.erase("jacket")
		Game.wearing.erase("back")
		Game.wearing.erase("shirt")
		for id: String in SWIM["boy" if Game.look()["kind"] == "boy" else "girl"]:
			if Game.has(id):
				Game.wear(id)
			else:
				Game.add(id)
	Game.changed.emit()
	Game.save_game()
