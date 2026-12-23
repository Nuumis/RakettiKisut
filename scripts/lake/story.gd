extends Node3D
## Naava, the scout leader, tells a story by the fire, five lines, when she is asked; the next time another one.

const STORIES := [
	["Olipa kerran järvi, jossa asui pikkuinen valokala.",
		"Joka ilta se ui hiljaa rannan ohi ja katseli telttoja.",
		"Eräänä yönä kissanpentu eksyi, eikä löytänyt omaa telttaansa.",
		"Silloin valokala hyppäsi korkealle ja loisti kuin lyhty.",
		"Pentu löysi perille. Ja valokalasta tuli taivaan kirkkain tähti!"],
	["Tiedättekö, miksi kuikka huutaa öisin?",
		"Kauan sitten kuikka pudotti laulunsa järven pohjaan.",
		"Se sukelsi sitä joka yö, ja saukko piti sille lyhtyä.",
		"Viimein laulu löytyi ison kiven alta. Se oli aivan märkä!",
		"Siksi kuikan laulu kuulostaa yhä siltä kuin se tulisi veden alta."],
]

var world
var naava: Node3D
var kittens: Array = []

var _which := 0
var _telling := false


func _ready() -> void:
	add_to_group("interactable")


func reach_distance(from: Vector3) -> float:
	var far := from.distance_to(global_position)
	return far if not _telling and far < 1.9 else INF


func prompt() -> String:
	return "[E]  Kuuntele tarina"


func interact(_who: Node) -> void:
	var hud := get_tree().root.find_child("Hud", true, false)
	if hud == null:
		return
	_telling = true
	naava.look_at_place(world.player.global_position + world.player.global_basis.y * 0.8, 40.0)
	for kitten: Node3D in kittens:
		kitten.look_at_place(naava.global_position + naava.global_basis.y * 0.5, 40.0)
	hud.say("Naava", STORIES[_which % STORIES.size()], _told)
	_which += 1


func _told() -> void:
	_telling = false
	naava.look_at_place(global_position, 0.3)
	for kitten: Node3D in kittens:
		kitten.look_at_place(global_position, 0.3)
	if not kittens.is_empty():
		kittens[_which % kittens.size()].say("Vielä toinen!")
