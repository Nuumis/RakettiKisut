extends Node3D
## The notice board of the village: paper notes with a drawing on each, read one at a time (ui_note.gd). What they tell is
## gossip about places she can walk to. Every time she comes there is another one on top. Beside it stands the map board,
## which opens the map of the planet (ui_map.gd, by the area "aarteet") when there is one.

const Props := preload("res://scripts/props.gd")
const Touchable := preload("res://scripts/touchable.gd")
const PAGE := "res://scripts/ui_note.gd"
const MAP := "res://scripts/ui_map.gd"

const AT := Vector2(-2.7, 9.8)
const MAP_AT := Vector2(-2.75, 12.4)

## What is drawn (a function of ui_note.gd), who wrote it (the colour of its fur), the words.
const NOTES := [
	["mill", "e8dcb8", "Myllärin kissa etsii apua leipomiseen."],
	["pike", "8e887a", "Joku on nähnyt järvellä valtavan hauen!"],
	["bell", "57505f", "Kiipeä torniin ja soita kelloa. Koko kylä kuulee!"],
	["wish", "ea9550", "Heitä kolikko suihkulähteeseen ja toivo jotain."],
	["slide", "f4f0bb", "Leikkipuiston liukumäki on kylän vauhdikkain."],
	["train", "6f93b0", "Juna pysähtyy asemalla. Hyppää kyytiin!"],
	["fire", "ea9550", "Lammella on nuotio. Makkaraa voi paistaa itse."],
	["cake", "ee8a8a", "Kahvilassa on tänään mansikkakakkua."],
	["door", "7a5340", "Koputa oveen. Joku voi olla kotona!"],
	["flowers", "8f5f7e", "Niityllä kukkii. Hyppää heinikkoon!"],
	["sock", "f4f0bb", "Kadonnut: punainen sukka. Se toinen on tallella."],
	["moon", "4c4670", "Yökylässä palavat aina lyhdyt. Juna vie sinne!"],
]

var world
var village


func _ready() -> void:
	var out := Props.start(world)
	var board: Node3D = out.put("notice_board", world.village(AT), world.village(Vector2(-1.7, 6.0)))
	_touch(board, "Lue", _read)
	if ResourceLoader.exists(MAP):
		var chart: Node3D = out.put("notice_board:blank", world.village(MAP_AT), world.village(Vector2(0.4, 11.8)))
		_touch(chart, "Katso karttaa", func() -> void: Game.page_requested.emit(MAP, {}))
	out.finish()


func _touch(board: Node3D, word: String, done: Callable) -> void:
	var spot := Touchable.new()
	spot.word = word
	spot.near = 1.35
	spot.done = done
	spot.position = Vector3(0.0, 0.0, -0.55)
	board.add_child(spot)


func _read() -> void:
	var next := int(Game.extra.get("notes", 0)) % NOTES.size()
	Game.page_requested.emit(PAGE, {"notes": NOTES, "first": next})
