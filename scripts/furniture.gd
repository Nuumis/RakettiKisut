extends RefCounted
## Things for her home. items.gd adds these to the rest of the things there are.
## Once bought, each appears in its own place there (home.gd).

const FURNITURE := {
	"furn_rug": {"name": "Pyöreä matto", "desc": "Kotiin, lattialle.", "bought": "Ostit maton! Se on nyt kotonasi.",
			"price": 15, "stack": false, "home": true},
	"furn_lamp": {"name": "Lattiavalaisin", "desc": "Kotiin, lämmin valo.", "bought": "Ostit valaisimen! Se on nyt kotonasi.",
			"price": 20, "stack": false, "home": true},
	"furn_plant": {"name": "Ruukkukasvi", "desc": "Kotiin, ikkunan viereen.", "bought": "Ostit kasvin! Se on nyt kotonasi.",
			"price": 12, "stack": false, "home": true},
	"furn_chair": {"name": "Nojatuoli", "desc": "Kotiin, mukava istua.", "bought": "Ostit nojatuolin! Se on nyt kotonasi.",
			"price": 25, "stack": false, "home": true},
	"furn_train": {"name": "Pikkujuna", "desc": "Leikkihuoneeseen. Kulkee ovien yli!", "bought": "Ostit pikkujunan! Se kulkee nyt leikkihuoneessa.",
			"price": 60, "stack": false, "home": true, "photo": [-52, -16, "res://scripts/furniture.gd:train"]},
	"furn_dollhouse": {"name": "Nukkekoti", "desc": "Leikkihuoneeseen. Siellä asuu kolme pientä kissaa.", "bought": "Ostit nukkekodin! Se on nyt leikkihuoneessa.",
			"price": 45, "stack": false, "home": true, "photo": [-150, -12, "res://scripts/furniture.gd:dollhouse"]},
	"furn_piano": {"name": "Piano", "desc": "Tupaan. Soita sillä laulu!", "bought": "Ostit pianon! Se on nyt tuvassa.",
			"price": 60, "stack": false, "home": true, "photo": [-155, -10, "res://scripts/furniture.gd:piano"]},
	"furn_gramophone": {"name": "Levysoitin", "desc": "Tupaan. Siinä on kolme levyä.", "bought": "Ostit levysoittimen! Se on nyt tuvassa.",
			"price": 45, "stack": false, "home": true, "photo": [-150, -14, "res://scripts/furniture.gd:gramophone"]},
	"furn_disco": {"name": "Diskopallo", "desc": "Tuvan kattoon. Nyt tanssitaan!", "bought": "Ostit diskopallon! Se on nyt tuvan katossa.",
			"price": 40, "stack": false, "home": true, "photo": [-160, -6, "res://scripts/furniture.gd:disco"]},
	"furn_rocking": {"name": "Keinutuoli", "desc": "Tupaan, takan ääreen.", "bought": "Ostit keinutuolin! Se on nyt tuvassa.",
			"price": 28, "stack": false, "home": true, "photo": [-32, -12, "res://scripts/furniture.gd:rocking"]},
	"furn_cuckoo": {"name": "Käkikello", "desc": "Tuvan seinälle. Kuka sieltä kurkistaa?", "bought": "Ostit käkikellon! Se on nyt tuvan seinällä.",
			"price": 26, "stack": false, "home": true, "photo": [-160, -6, "res://scripts/furniture.gd:cuckoo"]},
	"furn_palm": {"name": "Kiipeilypalmu", "desc": "Tupaan. Siihen muuttaa kissa!", "bought": "Ostit kiipeilypalmun! Siinä asuu nyt kissa.",
			"price": 50, "stack": false, "home": true, "photo": [-160, -8, "res://scripts/furniture.gd:palm"]},
	"furn_sunflower": {"name": "Auringonkukka", "desc": "Tupaan. Se katsoo sinua.", "bought": "Ostit auringonkukan! Se on nyt tuvassa.",
			"price": 12, "stack": false, "home": true, "photo": [-160, -10, "res://scripts/furniture.gd:sunflower"]},
	"furn_icecream": {"name": "Jäätelökärry", "desc": "Tupaan. Jäätelöä joka päivä!", "bought": "Ostit jäätelökärryn! Se on nyt tuvassa.",
			"price": 55, "stack": false, "home": true, "photo": [-150, -12, "res://scripts/furniture.gd:icecream"]},
	"furn_robot": {"name": "Lakaisurobotti", "desc": "Tupaan. Pentu ajaa sillä.", "bought": "Ostit lakaisurobotin! Se ajelee nyt tuvassa.",
			"price": 48, "stack": false, "home": true, "photo": [-28, -24, "res://scripts/furniture.gd:robot"]},
	"furn_rug_rag": {"name": "Räsymatto", "desc": "Tupaan, pöydän alle.", "bought": "Ostit räsymaton! Se on nyt tuvassa.",
			"price": 16, "stack": false, "home": true, "photo": [20, -38, "res://scripts/furniture.gd:rug_rag"]},
	"furn_roses": {"name": "Ruusuköynnös", "desc": "Vaatehuoneen oven ympärille.", "bought": "Ostit ruusuköynnöksen! Se kukkii nyt tuvassa.",
			"price": 24, "stack": false, "home": true, "photo": [180, -4, "res://scripts/furniture.gd:roses"]},
	"furn_fairy": {"name": "Valonauhat", "desc": "Tuvan seinille.", "bought": "Ostit valonauhat! Ne ovat nyt tuvassa.",
			"price": 18, "stack": false, "home": true, "photo": [180, -4, "res://scripts/furniture.gd:fairy"]},
	"furn_teddy": {"name": "Jättinalle", "desc": "Makuuhuoneeseen. Sitä voi halata.", "bought": "Ostit jättinallen! Se odottaa halausta makuuhuoneessa.",
			"price": 40, "stack": false, "home": true, "photo": [-160, -8, "res://scripts/furniture.gd:teddy"]},
	"furn_starlamp": {"name": "Tähtilamppu", "desc": "Makuuhuoneeseen. Se tekee tähtiä kattoon.", "bought": "Ostit tähtilampun! Se on nyt makuuhuoneessa.",
			"price": 32, "stack": false, "home": true, "photo": [-160, -12, "res://scripts/furniture.gd:starlamp"]},
	"furn_bookcase": {"name": "Kirjatalo", "desc": "Makuuhuoneeseen. Lue vaikka joka ilta!", "bought": "Ostit kirjatalon! Se on nyt makuuhuoneessa.",
			"price": 30, "stack": false, "home": true, "photo": [-155, -8, "res://scripts/furniture.gd:bookcase"]},
	"furn_snowglobe": {"name": "Lumipallo", "desc": "Makuuhuoneeseen. Ravista, niin siellä sataa lunta.", "bought": "Ostit lumipallon! Se on nyt makuuhuoneessa.",
			"price": 18, "stack": false, "home": true, "photo": [-160, -12, "res://scripts/furniture.gd:snowglobe"]},
	"furn_moonlamp": {"name": "Kuulamppu", "desc": "Makuuhuoneen kattoon. Siinä nukkuu pentu.", "bought": "Ostit kuulampun! Se loistaa nyt makuuhuoneessa.",
			"price": 28, "stack": false, "home": true, "photo": [-170, -4, "res://scripts/furniture.gd:moonlamp"]},
	"furn_basket": {"name": "Kissankori", "desc": "Makuuhuoneeseen. Siihen muuttaa kissa!", "bought": "Ostit kissankorin! Siinä nukkuu nyt kissa.",
			"price": 38, "stack": false, "home": true, "photo": [-30, -26, "res://scripts/furniture.gd:basket"]},
	"furn_cloudrug": {"name": "Pilvimatto", "desc": "Makuuhuoneeseen, sängyn viereen.", "bought": "Ostit pilvimaton! Se on nyt sängyn vieressä.",
			"price": 20, "stack": false, "home": true, "photo": [20, -40, "res://scripts/furniture.gd:cloudrug"]},
	"furn_portrait": {"name": "Muotokuva", "desc": "Tupaan. Kuvassa olet sinä!", "bought": "Ostit muotokuvan! Se on nyt tuvan seinällä.",
			"price": 35, "stack": false, "home": true, "photo": [180, -3, "res://scripts/furniture.gd:portrait"]},
	"furn_throne": {"name": "Kuninkaallinen tyyny", "desc": "Vaatehuoneeseen. Siihen muuttaa hieno kissa!", "bought": "Ostit kuninkaallisen tyynyn! Siinä istuu nyt valkoinen kissa.",
			"price": 60, "stack": false, "home": true, "photo": [-160, -10, "res://scripts/furniture.gd:throne"]},
	"furn_perfume": {"name": "Tuoksupullo", "desc": "Vaatehuoneeseen. Puh, ja tuoksut ihanalta!", "bought": "Ostit tuoksupullon! Se on nyt vaatehuoneessa.",
			"price": 22, "stack": false, "home": true, "photo": [-168, -10, "res://scripts/furniture.gd:perfume"]},
	"furn_ducks": {"name": "Ankanpoikaset", "desc": "Kylpyammeeseen. Niitä on kolme.", "bought": "Ostit ankanpoikaset! Ne uivat nyt ammeessa.",
			"price": 14, "stack": false, "home": true, "photo": [-20, -14, "res://scripts/furniture.gd:ducks"]},
	"furn_bubbles": {"name": "Kuplavalas", "desc": "Kylpyhuoneeseen. Se puhaltaa kuplia.", "bought": "Ostit kuplavalaan! Se on nyt kylpyhuoneessa.",
			"price": 30, "stack": false, "home": true, "photo": [-165, -10, "res://scripts/furniture.gd:bubbles"]},
	"furn_fishmobile": {"name": "Kalamobile", "desc": "Kylpyhuoneen kattoon.", "bought": "Ostit kalamobilen! Kalat uivat nyt kylpyhuoneen katossa.",
			"price": 18, "stack": false, "home": true, "photo": [-170, -4, "res://scripts/furniture.gd:fishmobile"]},
	"furn_snapper": {"name": "Napsukasvi", "desc": "Kylpyhuoneeseen. Se syö keksejä.", "bought": "Ostit napsukasvin! Se odottaa keksiä kylpyhuoneessa.",
			"price": 26, "stack": false, "home": true, "photo": [-20, -8, "res://scripts/furniture.gd:snapper"]},
	"furn_goldfish": {"name": "Kultakala", "desc": "Kylpyhuoneeseen. Muista ruokkia se!", "bought": "Ostit kultakalan! Se ui nyt kylpyhuoneessa.",
			"price": 20, "stack": false, "home": true, "photo": [-20, -10, "res://scripts/furniture.gd:goldfish"]},
	"furn_swing": {"name": "Sisäkeinu", "desc": "Leikkihuoneen kattoon. Hui, miten lujaa!", "bought": "Ostit sisäkeinun! Se on nyt leikkihuoneessa.",
			"price": 36, "stack": false, "home": true, "photo": [-25, -8, "res://scripts/furniture.gd:swing"]},
	"furn_tea": {"name": "Teekutsut", "desc": "Leikkihuoneeseen. Vieraat ovat jo paikalla.", "bought": "Ostit teekutsut! Vieraat odottavat leikkihuoneessa.",
			"price": 34, "stack": false, "home": true, "photo": [155, -20, "res://scripts/furniture.gd:tea"]},
	"furn_hopscotch": {"name": "Ruutumatto", "desc": "Leikkihuoneeseen. Ruudut laulavat, kun hypit.", "bought": "Ostit ruutumaton! Se on nyt leikkihuoneessa.",
			"price": 24, "stack": false, "home": true, "photo": [35, -48, "res://scripts/furniture.gd:hopscotch"]},
	"furn_mushroom": {"name": "Sienilamppu", "desc": "Leikkihuoneeseen. Se vaihtaa väriä.", "bought": "Ostit sienilampun! Se on nyt leikkihuoneessa.",
			"price": 22, "stack": false, "home": true, "photo": [-165, -14, "res://scripts/furniture.gd:mushroom"]},
	"furn_lanterns": {"name": "Paperilyhdyt", "desc": "Leikkihuoneen kattoon.", "bought": "Ostit paperilyhdyt! Ne loistavat nyt leikkihuoneessa.",
			"price": 20, "stack": false, "home": true, "photo": [-172, -4, "res://scripts/furniture.gd:lanterns"]},
	"furn_lava": {"name": "Laavalamppu", "desc": "Tornihuoneeseen. Sitä voi katsella pitkään.", "bought": "Ostit laavalampun! Se on nyt tornihuoneessa.",
			"price": 18, "stack": false, "home": true, "photo": [-165, -8, "res://scripts/furniture.gd:lava"]},
	"furn_cactus": {"name": "Tanssiva kaktus", "desc": "Tornihuoneeseen. Kastele, niin se tanssii!", "bought": "Ostit tanssivan kaktuksen! Se on nyt tornihuoneessa.",
			"price": 16, "stack": false, "home": true, "photo": [-165, -8, "res://scripts/furniture.gd:cactus"]},
	"furn_nest": {"name": "Ikkunapesä", "desc": "Tornihuoneeseen. Siihen muuttaa kissa!", "bought": "Ostit ikkunapesän! Siinä asuu nyt musta kissa.",
			"price": 42, "stack": false, "home": true, "photo": [-155, -18, "res://scripts/furniture.gd:nest"]},
	"furn_knight": {"name": "Kissaritari", "desc": "Kokoelmahuoneeseen. Se vartioi aarteita.", "bought": "Ostit kissaritarin! Se vartioi nyt kokoelmahuonetta.",
			"price": 55, "stack": false, "home": true, "photo": [-22, -6, "res://scripts/furniture.gd:knight"]},
	"furn_seabench": {"name": "Samettipenkki", "desc": "Kokoelmahuoneeseen, akvaarion eteen.", "bought": "Ostit samettipenkin! Istu katselemaan kaloja.",
			"price": 24, "stack": false, "home": true, "photo": [-28, -14, "res://scripts/furniture.gd:seabench"]},
}


# What stands in the shop's pictures ("photo", see ui/photo.gd): the same things that the rooms in scripts/home show.

const Pal := preload("res://scripts/pal.gd")
const HOME := "res://scripts/home/"
## name -> which script paints it, and with which function.
const MODELS := {
	"train_engine": ["toy_train.gd", "_paint_engine"], "train_coach": ["toy_train.gd", "_paint_coach"], "dollhouse": ["leikkihuone.gd", "paint_dollhouse"],
	"piano": ["goods/piano.gd", "paint_whole"], "gramophone": ["goods/gramophone.gd", "paint_whole"], "rocking": ["goods/rocking_chair.gd", "paint"],
	"cuckoo": ["goods/cuckoo.gd", "paint_whole"], "goldfish": ["goods/goldfish.gd", "paint_whole"],
	"palm": ["goods/palm.gd", "paint_tree_whole"], "basket": ["goods/basket.gd", "paint_basket"], "nest": ["goods/nest.gd", "paint_nest"], "robot": ["goods/robot.gd", "paint_whole"],
	"disco": ["goods/disco.gd", "paint_whole"], "icecream": ["goods/icecream.gd", "paint_whole"], "sunflower": ["goods/sunflower.gd", "paint_whole"],
	"roses": ["goods/plain.gd", "rose_photo"], "fairy": ["goods/plain.gd", "lights_photo"], "ragrug": ["goods/plain.gd", "rag_rug_photo"],
	"portrait": ["goods/portrait.gd", "paint_whole"], "teddy": ["goods/teddy.gd", "paint_whole"], "starlamp": ["goods/star_lamp.gd", "paint_whole"], "bookcase": ["goods/bookcase.gd", "paint"],
	"snowglobe": ["goods/snow_globe.gd", "paint_whole"], "moonlamp": ["goods/moon_lamp.gd", "paint_whole"], "cloudrug": ["goods/plain.gd", "cloud_photo"],
	"ducks": ["goods/ducks.gd", "paint_whole"], "bubbles": ["goods/bubbles.gd", "paint_whole"], "fishmobile": ["goods/fish_mobile.gd", "paint_whole"],
	"snapper": ["goods/snapper.gd", "paint_whole"], "swing": ["goods/garden_swing.gd", "paint_whole"], "tea": ["goods/tea.gd", "paint_whole"],
	"hopscotch": ["goods/hopscotch.gd", "paint"], "mushroom": ["goods/mushroom.gd", "paint_whole"], "lanterns": ["goods/lanterns.gd", "paint_whole"],
	"lava": ["goods/lava.gd", "paint_whole"], "cactus": ["goods/cactus.gd", "paint_whole"], "knight": ["goods/knight.gd", "paint_whole"],
	"seabench": ["goods/sea_bench.gd", "paint"], "throne": ["goods/throne.gd", "paint"], "perfume": ["goods/perfume.gd", "paint_whole"],
}


static func _painted(make: Callable, at := Transform3D.IDENTITY, under: Node3D = null) -> Node3D:
	var root := under if under != null else Node3D.new()
	var p: RefCounted = (load(HOME + "paint.gd") as GDScript).new()
	make.call(p)
	var it: Node3D = p.shown()
	it.transform = at
	root.add_child(it)
	return root


## One of MODELS by itself (gd.sh studio koti NAME --make=res://scripts/furniture.gd:sample --with=piano,rocking --row).
static func sample(what: String) -> Node3D:
	return _painted(Callable(load(HOME + String(MODELS[what][0])) as GDScript, MODELS[what][1]))


## Several, for the studio: --make=res://scripts/furniture.gd:samples --with=piano,rocking,...
static func samples(a := "", b := "", c := "", d := "", e := "", f := "", g := "", h := "") -> Array:
	return [a, b, c, d, e, f, g, h].filter(func(it: String) -> bool: return it != "").map(sample)


## What a cat lives in, with the cat (one of cloth, a picture needs no more).
static func _with_cat(what: String, at: Transform3D, tall: float, fur: Array, ribbon: Array) -> Node3D:
	var root := sample(what)
	return _painted(func(p: RefCounted) -> void: (load(HOME + "plush.gd") as GDScript).kitten(p, at, tall, {"wood": fur, "foot": fur}, ribbon), Transform3D.IDENTITY, root)


static func train() -> Node3D:
	var root := sample("train_engine")
	var coach := sample("train_coach")
	coach.position = Vector3(0.0, 0.0, 0.33)
	root.add_child(coach)
	return root


static func dollhouse() -> Node3D:
	return sample("dollhouse")


static func piano() -> Node3D:
	return sample("piano")


static func gramophone() -> Node3D:
	return sample("gramophone")


static func disco() -> Node3D:
	return sample("disco")


static func rocking() -> Node3D:
	return sample("rocking")


static func cuckoo() -> Node3D:
	return sample("cuckoo")


static func palm() -> Node3D:
	return _with_cat("palm", Transform3D(Basis(Vector3.UP, PI + 0.35), Vector3(-0.23, 0.850, 0.275)), 0.38, Pal.GINGER, Pal.CLOTH["SKY"])


static func sunflower() -> Node3D:
	return sample("sunflower")


static func icecream() -> Node3D:
	return sample("icecream")


static func robot() -> Node3D:
	return sample("robot")


static func rug_rag() -> Node3D:
	return sample("ragrug")


static func roses() -> Node3D:
	return sample("roses")


static func fairy() -> Node3D:
	return sample("fairy")


static func teddy() -> Node3D:
	return sample("teddy")


static func starlamp() -> Node3D:
	return sample("starlamp")


static func bookcase() -> Node3D:
	return sample("bookcase")


static func snowglobe() -> Node3D:
	return sample("snowglobe")


static func moonlamp() -> Node3D:
	return sample("moonlamp")


static func basket() -> Node3D:
	return _with_cat("basket", Transform3D(Basis(Vector3.UP, 0.2), Vector3(0.0, 0.08, 0.0)), 0.44, [Color("8d97a8"), Color("626c80")], Pal.YELLOW)


static func cloudrug() -> Node3D:
	return sample("cloudrug")


static func portrait() -> Node3D:
	return sample("portrait")


static func throne() -> Node3D:
	return _with_cat("throne", Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.64, 0.0)), 0.46, [Color("fbf6ec"), Color("d2cadb")], Pal.RED)


static func perfume() -> Node3D:
	return sample("perfume")


static func ducks() -> Node3D:
	return sample("ducks")


static func bubbles() -> Node3D:
	return sample("bubbles")


static func fishmobile() -> Node3D:
	return sample("fishmobile")


static func snapper() -> Node3D:
	return sample("snapper")


static func goldfish() -> Node3D:
	return sample("goldfish")


static func swing() -> Node3D:
	return sample("swing")


static func tea() -> Node3D:
	return sample("tea")


static func hopscotch() -> Node3D:
	return sample("hopscotch")


static func mushroom() -> Node3D:
	return sample("mushroom")


static func lanterns() -> Node3D:
	return sample("lanterns")


static func lava() -> Node3D:
	return sample("lava")


static func cactus() -> Node3D:
	return sample("cactus")


static func nest() -> Node3D:
	return _with_cat("nest", Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, 0.225)), 0.46, Pal.CLOTH["BLACK"], Pal.RED)


static func knight() -> Node3D:
	return sample("knight")


static func seabench() -> Node3D:
	return sample("seabench")
