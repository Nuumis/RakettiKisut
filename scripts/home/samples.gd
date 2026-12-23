extends RefCounted
## The wallpapers, floors and curtains she can choose for the rooms of her home (ui_samples.gd shows
## them, room.gd puts them up). What she has chosen is in Game.extra["decor"]: for each room
## {"wall": id, "floor": id, "cloth": id}; what is not there is the room's own.
##
## A wallpaper and a floor say what the shaders home_wall and home_floor ask for; every colour is a
## [lit, shade] pair. Curtains are the cloth and the cord that ties them.

const PARTS := ["wall", "floor", "cloth"]

const WALLS := {
	"sprig": {"name": "Oksatapetti", "color": [Color("f1e4bd"), Color("cdb287")], "kind": 2, "figure": 3, "cell": 0.42, "a": [Color("a9b887"), Color("81906a")], "b": [Color("dd8f72"), Color("b06a58")], "panel": [Color("93a678"), Color("6d7f5b")]},
	"stripe": {"name": "Raitatapetti", "color": [Color("f8e3d2"), Color("d0a898")], "kind": 1, "cell": 0.34, "a": [Color("ee9f94"), Color("bd6f70")], "b": [Color("dcae58"), Color("a87c3e")], "panel": [Color("f7ead2"), Color("cbb193")]},
	"paw": {"name": "Tassutapetti", "color": [Color("f9df8c"), Color("d5ae67")], "kind": 2, "figure": 4, "cell": 0.44, "a": [Color("e79a52"), Color("b46f42")], "b": [Color("e79a52"), Color("b46f42")], "panel": [Color("cf7350"), Color("9b4f43")]},
	"star": {"name": "Tähtitapetti", "color": [Color("4d6796"), Color("36476f")], "kind": 2, "figure": 2, "cell": 0.42, "a": [Color("fbdf8c"), Color("cca663")], "b": [Color("fbdf8c"), Color("cca663")], "panel": [Color("e8ddc2"), Color("b7a48f")]},
	"heart": {"name": "Sydäntapetti", "color": [Color("bfe0cd"), Color("86ae9f")], "kind": 2, "figure": 1, "cell": 0.40, "a": [Color("e8747a"), Color("b24e5d")], "b": [Color("e8747a"), Color("b24e5d")], "panel": [Color("fbf1da"), Color("cdb99a")]},
	"flower": {"name": "Kukkatapetti", "color": [Color("fbc9a8"), Color("d2947e")], "kind": 2, "figure": 5, "cell": 0.42, "a": [Color("fff3dc"), Color("deb99e")], "b": [Color("e6a83e"), Color("b17838")], "panel": [Color("5fa79d"), Color("40777a")]},
	"moon": {"name": "Kuutapetti", "color": [Color("bfa6d8"), Color("8a76aa")], "kind": 2, "figure": 6, "cell": 0.44, "a": [Color("fff0b8"), Color("d0b585")], "b": [Color("fff0b8"), Color("d0b585")], "panel": [Color("6a5690"), Color("4a3d6c")]},
	"mushroom": {"name": "Sienitapetti", "color": [Color("8db07a"), Color("638060")], "kind": 2, "figure": 7, "cell": 0.48, "a": [Color("d6493f"), Color("a03239")], "b": [Color("fff3da"), Color("d4b99c")], "panel": [Color("a5754c"), Color("765038")]},
	"dot": {"name": "Pallotapetti", "color": [Color("93cbdf"), Color("6397b3")], "kind": 2, "figure": 0, "cell": 0.32, "a": [Color("fff8e2"), Color("cfc9bd")], "b": [Color("fff8e2"), Color("cfc9bd")], "panel": [Color("fbf1da"), Color("cdb99a")]},
	"tile": {"name": "Laattaseinä", "color": [Color("f4ecd4"), Color("c4b79d")], "kind": 3, "figure": 5, "cell": 0.24, "a": [Color("5f93bd"), Color("41698f")], "b": [Color("e8b04a"), Color("b27f3b")], "panel": [Color("5f93bd"), Color("41698f")]},
	"board": {"name": "Lautaseinä", "color": [Color("dfb27e"), Color("a87b58")], "kind": 4, "cell": 0.28, "panel": [Color("c78f5c"), Color("8f6243")]},
}

const FLOORS := {
	"light": {"name": "Vaalea lattia", "color": [Color("ecd5a6"), Color("b99c74")], "a": [Color("e0c48f"), Color("ac8d67")], "kind": 0, "cell": 0.26},
	"red": {"name": "Punaruskea lattia", "color": [Color("a85a3c"), Color("75392e")], "a": [Color("974e36"), Color("68322a")], "kind": 0, "cell": 0.24},
	"bone": {"name": "Kalanruotolattia", "color": [Color("d9a869"), Color("a07349")], "a": [Color("bb8450"), Color("845a3b")], "kind": 3, "cell": 0.14},
	"rose": {"name": "Punainen ruutulattia", "color": [Color("f8ebd2"), Color("c5ad94")], "a": [Color("e58b80"), Color("b05f61")], "kind": 1, "cell": 0.40},
	"sea": {"name": "Sininen ruutulattia", "color": [Color("f4ecd4"), Color("bfb09a")], "a": [Color("6fb0c4"), Color("487f98")], "kind": 1, "cell": 0.40},
}

const CLOTHS := {
	"red": {"name": "Punaiset verhot", "color": [Color("c9303c"), Color("8f1f31")], "tie": [Color("e9b949"), Color("b98631")]},
	"blue": {"name": "Siniset verhot", "color": [Color("4a72ad"), Color("324d7e")], "tie": [Color("fbdf8c"), Color("cca663")]},
	"green": {"name": "Vihreät verhot", "color": [Color("4f9f82"), Color("35705f")], "tie": [Color("f6ecd2"), Color("c9b594")]},
	"yellow": {"name": "Keltaiset verhot", "color": [Color("f4c24e"), Color("bd8a38")], "tie": [Color("d6584a"), Color("a03c3c")]},
	"pink": {"name": "Vaaleanpunaiset verhot", "color": [Color("f3a7a6"), Color("c27580")], "tie": [Color("fff3da"), Color("d4b99c")]},
}


static func all(part: String) -> Dictionary:
	return {"wall": WALLS, "floor": FLOORS, "cloth": CLOTHS}[part]


## What she has chosen for a room: "" is the room's own.
static func chosen(room: String, part: String) -> String:
	var decor: Variant = Game.extra.get("decor", {})
	if not decor is Dictionary or not (decor as Dictionary).get(room, null) is Dictionary:
		return ""
	var id := str(decor[room].get(part, ""))
	return id if all(part).has(id) else ""


static func choose(room: String, part: String, id: String) -> void:
	var decor: Variant = Game.extra.get("decor", {})
	if not decor is Dictionary:
		decor = {}
	if not (decor as Dictionary).get(room, null) is Dictionary:
		decor[room] = {}
	decor[room][part] = id
	Game.extra["decor"] = decor
