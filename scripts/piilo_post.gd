extends "res://scripts/piilo_job.gd"
## The part of the job for Piilo that happens on the home planet: Nöpö gets the box that has come all the way from the
## mushroom planet, and sends a bag of clothes back that have grown too small for the kittens. See piilo_job.gd.

const COINS := 10

var _nopo: StoryCat
var _nopo_talks: Callable


func _ready() -> void:
	world.side_quest = self
	var quests: Node = world.get_node_or_null("Quests")
	if quests == null:
		return
	_nopo = quests._nopo
	_nopo_talks = _nopo.talk
	_nopo.talk = _talk
	refresh.call_deferred()


func _talk() -> void:
	if not taking("Nöpö"):
		_nopo_talks.call()
		return
	# (At once, so that nothing can be given twice.)
	Game.coins += COINS
	Sfx.play("catch", -4.0)
	go_to(STEP.BACK)
	say("Nöpö", ["Mrrau! Paketti Piilosta! Kiitos!", "Nämä vaatteet ovat pennuille liian pieniä.", "Veisitkö ne Piiloon?"])


func refresh() -> void:
	if _nopo != null and is_inside_tree() and taking("Nöpö"):
		_nopo.set_mark("!")


func tasks() -> Array:
	if taking("Nöpö"):
		return ["Piilo", [["Vie laatikko Nöpölle", false]]]
	if step() == STEP.BACK:
		return ["Piilo", [["Vie kassi Santtulle Sieniplaneetalle", false]]]
	return []


func wanted() -> String:
	return "box" if taking("Nöpö") else ("back" if step() == STEP.BACK else "")


func _take(what: String) -> Callable:
	if what == "box":
		_in_arms(_pile([[BOX, order()["ribbon"]]]))
		return _hold_box
	_in_right.add_child(_bag_in_hand(Things.AQUA_DEEP))
	return Callable()


func _process(_delta: float) -> void:
	if world.space.here == world:
		_show_hands()


func way() -> Dictionary:
	if not taking("Nöpö") or not on_foot() or away(_nopo.global_position) < 7.0:
		return {}
	return {"point": _nopo.global_position + _nopo.global_position.normalized() * 1.6, "text": "Nöpö", "color": Pal.SCARLET, "on_ground": true}
