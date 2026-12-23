extends "res://scripts/props/rest.gd"
## The mat in the tent: she crawls in from its open end and lies on her back, and sees the stars that are painted on its roof.

var _tent: Node3D


func _ready() -> void:
	super()
	_tent = get_parent()
	pose = "lie"
	word = "Kömmi telttaan"


func reach_distance(from: Vector3) -> float:
	if _who != null:
		return super(from)
	var far := from.distance_to(_tent.to_global(Vector3(0.0, 0.1, -1.75)))
	return far if far < 1.2 else INF


func interact(who: Node3D) -> void:
	var lies_down := _who == null
	super(who)
	if lies_down and _who != null:
		who.rig.show_from(func() -> Transform3D:
			var sway := 0.02 * sin(Time.get_ticks_msec() * 0.0004)
			var eye: Vector3 = _tent.to_global(Vector3(0.12 + sway, 0.50, 1.02))
			return Transform3D(Basis(), eye).looking_at(_tent.to_global(Vector3(-0.02, 1.06, -0.45)), _tent.global_basis.y), 1.1)


func get_up(way := Vector3.ZERO) -> void:
	if _who != null and not _off:
		_who.rig.stop_showing(0.7)
	super(way)


func _forget() -> void:
	if _who != null and is_instance_valid(_who) and not _off:
		_who.rig.stop_showing(0.5)
	super()


func _way_off(_way: Vector3) -> Transform3D:
	return _start
