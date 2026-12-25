extends RefCounted
## Every fish there is. items.gd adds these to the rest of the things there
## are, so elsewhere they are found in Items.ITEMS and in Items.FISH (the same
## entries). To add one: write it here, sculpt it in models/fishes_*.py as
## "fish_<id>", and the shops, the fishing game, the fish book and the wall at
## home take it by themselves.
##
##   name, desc   what it is called, and a short line for the fish book
##   sell         what a kiosk pays for a middling one
##   cooks_into   what it is after the campfire. Those without it are not eaten.
##   home         the water whose leaf in the fish book it stands on
##   waters       which kinds of water it lives in and how often it bites there
##                (bigger is more often)
##   pull         how hard it pulls when hooked (1 to 3)
##   escape       whether it can wiggle free (only the big rare ones can)
##   cm           the smallest and the longest there are, true to nature
##   rare         0 common, 1 uncommon, 2 rare, 3 the legend of its water (one in each)
##   way          how it behaves on the line, see fishing_facts.gd
##   likes        the lures it comes for (gear.gd says more of them)
##   photo        how its picture is taken: turned, tipped (degrees), see ui/photo.gd
##   keep         she lets it go again and gets a keepsake ("keepsake", see KEEPSAKES)
##   tale         a story for the book, only the legends have one

const FISHES := {
	# The ponds: the village, the ducks and the farm.
	"fish": {"name": "Ahven", "desc": "Raitapaita, joka nostaa selkäpiikit pystyyn.", "sell": 5, "stack": true, "cooks_into": "cooked_fish", "home": "pond",
			"waters": {"pond": 6.0, "river": 3.0, "lake": 3.0, "night": 2.0, "forest": 5.0}, "pull": 1.0, "escape": false, "cm": [12, 45], "rare": 0, "way": "calm", "likes": ["lure_spoon"], "photo": [62, -10]},
	"roach": {"name": "Särki", "desc": "Punasilmä, joka viihtyy isossa porukassa.", "sell": 3, "stack": true, "cooks_into": "cooked_fish", "home": "pond",
			"waters": {"pond": 5.0, "lake": 3.0, "magic": 3.0}, "pull": 1.0, "escape": false, "cm": [10, 35], "rare": 0, "way": "calm", "likes": [], "photo": [62, -10]},
	"ruffe": {"name": "Kiiski", "desc": "Pieni ja piikikäs. Silti ihan mukava!", "sell": 3, "stack": true, "cooks_into": "cooked_fish", "home": "pond",
			"waters": {"pond": 3.0, "river": 2.0}, "pull": 1.0, "escape": false, "cm": [8, 20], "rare": 0, "way": "dart", "likes": [], "photo": [62, -10]},
	"bleak": {"name": "Salakka", "desc": "Loikkaa illalla ilmaan kärpäsen perään.", "sell": 2, "stack": true, "cooks_into": "cooked_fish", "home": "pond",
			"waters": {"pond": 4.0, "lake": 2.0}, "pull": 1.0, "escape": false, "cm": [10, 20], "rare": 0, "way": "dart", "likes": ["lure_fly"], "photo": [62, -10]},
	"tench": {"name": "Suutari", "desc": "Nukkuu talven mudassa eikä korjaa kenkiä.", "sell": 5, "stack": true, "cooks_into": "cooked_fish", "home": "pond",
			"waters": {"pond": 1.8, "forest": 1.0}, "pull": 1.4, "escape": false, "cm": [20, 60], "rare": 1, "way": "sleepy", "likes": [], "photo": [62, -10]},
	"carp": {"name": "Karppi", "desc": "Viiksekäs herkkusuu. Voi elää 50-vuotiaaksi!", "sell": 7, "stack": true, "cooks_into": "cooked_fish", "home": "pond",
			"waters": {"pond": 0.9}, "pull": 2.2, "escape": false, "cm": [30, 95], "rare": 2, "way": "strong", "likes": ["lure_banana"], "photo": [62, -10]},
	"goldfish": {"name": "Kultakala", "desc": "Muistaa ystävänsä vielä kuukausien päästä.", "sell": 12, "stack": true, "cooks_into": "cooked_fish", "home": "pond",
			"waters": {"pond": 0.3, "river": 0.3, "lake": 0.3, "night": 0.3, "forest": 0.3, "magic": 0.6, "sea": 0.3, "mars": 0.3, "jungle": 0.4}, "pull": 3.0, "escape": true, "cm": [10, 35], "rare": 2, "way": "dance", "likes": ["lure_glow"], "photo": [62, -10]},
	"lilyfish": {"name": "Lummekala", "desc": "Kantaa kukkaa selässään. Perhoset pitävät siitä.", "sell": 8, "stack": true, "home": "pond",
			"waters": {"pond": 1.2, "lake": 0.4}, "pull": 1.3, "escape": false, "cm": [14, 38], "rare": 1, "way": "calm", "likes": ["lure_fly"], "photo": [62, -10]},
	"legend_pond": {"name": "Vanha Veikko", "desc": "Lammen vanhin karppi. Kolikko tuli nenälle toivomuksesta.", "sell": 100, "stack": true, "home": "pond",
			"waters": {"pond": 0.2}, "pull": 2.8, "escape": false, "cm": [118, 136], "rare": 3, "way": "sleepy", "likes": [], "photo": [62, -10],
			"keep": true, "keepsake": "scale_pond", "tale": "Joku heitti kolikon lampeen ja toivoi ystävää. Kolikko osui Veikon nenään, ja toive toteutui."},

	# The rivers.
	"minnow": {"name": "Mutu", "desc": "Vain sormen mittainen, mutta juhla-asu on punainen.", "sell": 2, "stack": true, "cooks_into": "cooked_fish", "home": "river",
			"waters": {"river": 5.0}, "pull": 1.0, "escape": false, "cm": [5, 11], "rare": 0, "way": "dart", "likes": ["lure_fly"], "photo": [62, -10]},
	"sculpin": {"name": "Kivisimppu", "desc": "Näyttää kiveltä. Isä vahtii munia kiven alla.", "sell": 3, "stack": true, "cooks_into": "cooked_fish", "home": "river",
			"waters": {"river": 4.0}, "pull": 1.0, "escape": false, "cm": [6, 14], "rare": 0, "way": "calm", "likes": [], "photo": [48, -22]},
	"trout": {"name": "Taimen", "desc": "Täplikäs loikkija, joka rakastaa koskia.", "sell": 5, "stack": true, "cooks_into": "cooked_fish", "home": "river",
			"waters": {"river": 4.0, "night": 2.0}, "pull": 1.6, "escape": false, "cm": [25, 80], "rare": 0, "way": "jump", "likes": ["lure_fly", "lure_spoon"], "photo": [62, -10]},
	"chub": {"name": "Turpa", "desc": "Odottaa puun alla, että marja putoaa suuhun.", "sell": 4, "stack": true, "cooks_into": "cooked_fish", "home": "river",
			"waters": {"river": 2.0}, "pull": 1.4, "escape": false, "cm": [20, 60], "rare": 1, "way": "calm", "likes": ["lure_fly"], "photo": [62, -10]},
	"grayling": {"name": "Harjus", "desc": "Tuoksuu yrteiltä ja nostaa evän kuin purjeen.", "sell": 5, "stack": true, "cooks_into": "cooked_fish", "home": "river",
			"waters": {"river": 1.8}, "pull": 1.4, "escape": false, "cm": [20, 55], "rare": 1, "way": "dance", "likes": ["lure_fly"], "photo": [62, -10]},
	"brook_trout": {"name": "Purotaimen", "desc": "Asuu pikkuisessa purossa koko elämänsä.", "sell": 5, "stack": true, "cooks_into": "cooked_fish", "home": "river",
			"waters": {"river": 1.6, "forest": 0.8}, "pull": 1.2, "escape": false, "cm": [12, 35], "rare": 1, "way": "jump", "likes": ["lure_fly"], "photo": [62, -10]},
	"crayfish": {"name": "Jokirapu", "desc": "Kun tulee kiire, se ui takaperin.", "sell": 6, "stack": true, "home": "river",
			"waters": {"river": 1.2, "lake": 0.6}, "pull": 1.2, "escape": false, "cm": [7, 16], "rare": 1, "way": "dive", "likes": [], "photo": [40, -38]},
	"legend_river": {"name": "Koski-Kalle", "desc": "Kosken kuningas. Kerää uistimia mitaleiksi.", "sell": 100, "stack": true, "home": "river",
			"waters": {"river": 0.2}, "pull": 3.0, "escape": false, "cm": [128, 150], "rare": 3, "way": "jump", "likes": [], "photo": [62, -10],
			"keep": true, "keepsake": "scale_river", "tale": "Kalle on napannut kaikkien kalamiesten uistimet. Siksi sillä on enemmän mitaleja kuin kenelläkään."},

	# The lake.
	"bream": {"name": "Lahna", "desc": "Leveä kuin vati. Imuroi ruokansa pohjasta.", "sell": 4, "stack": true, "cooks_into": "cooked_fish", "home": "lake",
			"waters": {"lake": 5.0}, "pull": 1.6, "escape": false, "cm": [22, 65], "rare": 0, "way": "strong", "likes": [], "photo": [62, -10]},
	"vendace": {"name": "Muikku", "desc": "Järven hopeaa. Kulkee aina isossa parvessa.", "sell": 2, "stack": true, "cooks_into": "cooked_fish", "home": "lake",
			"waters": {"lake": 5.0}, "pull": 1.0, "escape": false, "cm": [10, 24], "rare": 0, "way": "dart", "likes": [], "photo": [62, -10]},
	"ide": {"name": "Säyne", "desc": "Lähtee keväällä jokeen ennen kaikkia muita.", "sell": 4, "stack": true, "cooks_into": "cooked_fish", "home": "lake",
			"waters": {"lake": 3.0, "river": 2.0}, "pull": 1.4, "escape": false, "cm": [25, 65], "rare": 0, "way": "calm", "likes": [], "photo": [62, -10]},
	"whitefish": {"name": "Siika", "desc": "Iso nenä ja pieni suu. Syö pieniä suupaloja.", "sell": 5, "stack": true, "cooks_into": "cooked_fish", "home": "lake",
			"waters": {"lake": 2.0, "sea": 1.0}, "pull": 1.4, "escape": false, "cm": [20, 55], "rare": 1, "way": "calm", "likes": ["lure_fly"], "photo": [62, -10]},
	"zander": {"name": "Kuha", "desc": "Lasisilmä, joka näkee hämärässäkin.", "sell": 6, "stack": true, "cooks_into": "cooked_fish", "home": "lake",
			"waters": {"lake": 1.8}, "pull": 1.8, "escape": false, "cm": [30, 95], "rare": 1, "way": "dive", "likes": ["lure_spoon", "lure_glow"], "photo": [62, -10]},
	"char": {"name": "Nieriä", "desc": "Rakastaa jääkylmää vettä. Brrr!", "sell": 6, "stack": true, "cooks_into": "cooked_fish", "home": "lake",
			"waters": {"lake": 1.4}, "pull": 1.6, "escape": false, "cm": [25, 75], "rare": 1, "way": "dive", "likes": ["lure_spoon"], "photo": [62, -10]},
	"pike": {"name": "Hauki", "desc": "Väijyy kaislikossa ja syöksyy kuin nuoli.", "sell": 9, "stack": true, "cooks_into": "cooked_fish", "home": "lake",
			"waters": {"lake": 1.2, "river": 0.4, "forest": 0.7}, "pull": 2.6, "escape": true, "cm": [35, 125], "rare": 2, "way": "strong", "likes": ["lure_spoon"], "photo": [58, -12]},
	"lake_salmon": {"name": "Järvilohi", "desc": "Asuu vain Saimaassa, ei missään muualla maailmassa.", "sell": 10, "stack": true, "cooks_into": "cooked_fish", "home": "lake",
			"waters": {"lake": 0.7}, "pull": 2.6, "escape": true, "cm": [40, 100], "rare": 2, "way": "jump", "likes": ["lure_spoon"], "photo": [62, -10]},
	"legend_lake": {"name": "Viiksi-Vallu", "desc": "Jättimonni, jonka viikset ovat leveät kuin ohjaustanko.", "sell": 110, "stack": true, "home": "lake",
			"waters": {"lake": 0.2}, "pull": 2.4, "escape": false, "cm": [230, 262], "rare": 3, "way": "dive", "likes": [], "photo": [48, -10],
			"keep": true, "keepsake": "scale_lake", "tale": "Ennen Suomen järvissä uiskenteli monneja. Vallu on niistä viimeinen, ja se kampaa viiksensä joka aamu."},

	# The dark pond behind the spruces.
	"crucian": {"name": "Ruutana", "desc": "Sitkeä kuin mikä: pärjää jään alla ilman happea.", "sell": 4, "stack": true, "cooks_into": "cooked_fish", "home": "forest",
			"waters": {"forest": 5.0, "pond": 2.0}, "pull": 1.2, "escape": false, "cm": [12, 45], "rare": 0, "way": "calm", "likes": [], "photo": [62, -10]},
	"stickleback": {"name": "Kolmipiikki", "desc": "Isä rakentaa pesän ja hoitaa vauvat.", "sell": 2, "stack": true, "cooks_into": "cooked_fish", "home": "forest",
			"waters": {"forest": 4.0, "sea": 2.0}, "pull": 1.0, "escape": false, "cm": [4, 9], "rare": 0, "way": "dart", "likes": [], "photo": [62, -10]},
	"burbot": {"name": "Made", "desc": "Yksi viiksi leuassa. Tykkää eniten talvesta.", "sell": 5, "stack": true, "cooks_into": "cooked_fish", "home": "forest",
			"waters": {"forest": 2.0, "lake": 0.8}, "pull": 1.6, "escape": false, "cm": [25, 80], "rare": 1, "way": "sleepy", "likes": ["lure_glow"], "photo": [54, -16]},
	"eel": {"name": "Ankerias", "desc": "Osaa luikerrella märän nurmikon yli.", "sell": 6, "stack": true, "cooks_into": "cooked_fish", "home": "forest",
			"waters": {"forest": 1.8}, "pull": 2.0, "escape": false, "cm": [40, 110], "rare": 1, "way": "dance", "likes": [], "photo": [66, -16]},
	"conefish": {"name": "Käpykala", "desc": "Putosi kuusesta veteen ja päätti jäädä.", "sell": 7, "stack": true, "home": "forest",
			"waters": {"forest": 0.9}, "pull": 1.2, "escape": false, "cm": [9, 26], "rare": 2, "way": "dive", "likes": [], "photo": [62, -10]},
	"autumnfish": {"name": "Ruskakala", "desc": "Keväällä keltainen, syksyllä punainen.", "sell": 8, "stack": true, "home": "forest",
			"waters": {"forest": 1.4}, "pull": 1.3, "escape": false, "cm": [12, 34], "rare": 1, "way": "dance", "likes": [], "photo": [62, -10]},
	"legend_forest": {"name": "Tukki-Tauno", "desc": "Kaikki luulivat sitä tukiksi. Sitten tukki hymyili.", "sell": 100, "stack": true, "home": "forest",
			"waters": {"forest": 0.2}, "pull": 2.8, "escape": false, "cm": [138, 160], "rare": 3, "way": "sleepy", "likes": [], "photo": [62, -10],
			"keep": true, "keepsake": "scale_forest", "tale": "Tauno nukkui niin pitkään, että sen selkään kasvoi metsä. Sienet se on istuttanut itse."},

	# The pond beside the magic forest.
	"cloudfish": {"name": "Pilvikala", "desc": "Pehmeä kuin pumpuli. Surullisena siitä sataa.", "sell": 3, "stack": true, "home": "magic",
			"waters": {"magic": 5.0}, "pull": 1.0, "escape": false, "cm": [20, 60], "rare": 0, "way": "sleepy", "likes": [], "photo": [62, -10]},
	"candyfish": {"name": "Karkkikala", "desc": "Näyttää karkilta. Nuolaisu kutittaa sitä!", "sell": 3, "stack": true, "home": "magic",
			"waters": {"magic": 4.0}, "pull": 1.0, "escape": false, "cm": [8, 22], "rare": 0, "way": "dance", "likes": ["lure_banana"], "photo": [62, -10]},
	"rainbow_trout": {"name": "Sateenkaaritaimen", "desc": "Ui kerran sateenkaaren läpi, ja värit jäivät.", "sell": 5, "stack": true, "home": "magic",
			"waters": {"magic": 2.2}, "pull": 1.6, "escape": false, "cm": [25, 80], "rare": 1, "way": "jump", "likes": ["lure_fly"], "photo": [62, -10]},
	"fairy_pike": {"name": "Keijuhauki", "desc": "Lentää lammen yli, kun kukaan ei katso.", "sell": 6, "stack": true, "home": "magic",
			"waters": {"magic": 1.8, "night": 0.7}, "pull": 1.8, "escape": false, "cm": [18, 50], "rare": 1, "way": "jump", "likes": [], "photo": [52, -14]},
	"unicornfish": {"name": "Yksisarviskala", "desc": "Kultainen sarvi ja hieno harja. Hirnuu kuplia.", "sell": 9, "stack": true, "home": "magic",
			"waters": {"magic": 0.9}, "pull": 2.2, "escape": false, "cm": [30, 90], "rare": 2, "way": "dance", "likes": ["lure_glow"], "photo": [62, -10]},
	"legend_magic": {"name": "Lummekuningatar", "desc": "Kun kuningatar ui ohi, lumpeet avautuvat.", "sell": 110, "stack": true, "home": "magic",
			"waters": {"magic": 0.2}, "pull": 2.6, "escape": false, "cm": [92, 108], "rare": 3, "way": "dance", "likes": [], "photo": [62, -10],
			"keep": true, "keepsake": "scale_magic", "tale": "Kuningattaren kruunu on oikea lumme. Se sulkeutuu yöksi ja aukeaa taas aamulla."},

	# The waters of the night side.
	"glowfish": {"name": "Hohtokala", "desc": "Ei tarvitse taskulamppua: se on itse lamppu.", "sell": 3, "stack": true, "cooks_into": "cooked_fish", "home": "night",
			"waters": {"night": 6.0, "magic": 2.0, "mars": 2.0, "jungle": 2.0}, "pull": 1.5, "escape": false, "cm": [15, 45], "rare": 0, "way": "calm", "likes": ["lure_glow"], "photo": [62, -10]},
	"moonfish": {"name": "Kuukala", "desc": "Kaareva kuin kuunsirppi. Keinuu aalloilla.", "sell": 4, "stack": true, "home": "night",
			"waters": {"night": 4.0}, "pull": 1.4, "escape": false, "cm": [15, 55], "rare": 0, "way": "dance", "likes": ["lure_glow"], "photo": [62, -10]},
	"star_perch": {"name": "Tähtiahven", "desc": "Palanen yötaivasta kyljessä. Toivo jotain!", "sell": 5, "stack": true, "home": "night",
			"waters": {"night": 2.2}, "pull": 1.4, "escape": false, "cm": [12, 45], "rare": 1, "way": "dart", "likes": ["lure_glow"], "photo": [62, -10]},
	"dreamfish": {"name": "Unikala", "desc": "Nukkuu aina, myös uidessaan. Hys!", "sell": 5, "stack": true, "home": "night",
			"waters": {"night": 2.0}, "pull": 1.4, "escape": false, "cm": [20, 60], "rare": 1, "way": "sleepy", "likes": [], "photo": [62, -10]},
	"lanternfish": {"name": "Lyhtykala", "desc": "Näyttää eksyneille tien kotiin.", "sell": 8, "stack": true, "home": "night",
			"waters": {"night": 0.9}, "pull": 2.2, "escape": false, "cm": [20, 70], "rare": 2, "way": "dive", "likes": ["lure_glow"], "photo": [50, -8]},
	"legend_night": {"name": "Täysikuu-Tyyne", "desc": "Pyöreä ja tyyni kuin täysikuu.", "sell": 110, "stack": true, "home": "night",
			"waters": {"night": 0.2}, "pull": 2.6, "escape": false, "cm": [168, 192], "rare": 3, "way": "sleepy", "likes": [], "photo": [62, -10],
			"keep": true, "keepsake": "scale_night", "tale": "Kun Tyyne nousee pintaan, yöstä tulee valoisa. Kaikki luulevat, että kuu kylpee."},

	# The sea of the water planet.
	"herring": {"name": "Silakka", "desc": "Pienen pieni silli. Parvessa voi olla tuhansia!", "sell": 2, "stack": true, "cooks_into": "cooked_fish", "home": "sea",
			"waters": {"sea": 6.0}, "pull": 1.0, "escape": false, "cm": [12, 25], "rare": 0, "way": "dart", "likes": [], "photo": [62, -10]},
	"mackerel": {"name": "Makrilli", "desc": "Ei pysähdy koskaan, ei edes nukkumaan.", "sell": 4, "stack": true, "cooks_into": "cooked_fish", "home": "sea",
			"waters": {"sea": 4.0}, "pull": 1.6, "escape": false, "cm": [20, 50], "rare": 0, "way": "dart", "likes": ["lure_spoon"], "photo": [62, -10]},
	"flounder": {"name": "Kampela", "desc": "Molemmat silmät samalla puolella päätä!", "sell": 4, "stack": true, "cooks_into": "cooked_fish", "home": "sea",
			"waters": {"sea": 3.0}, "pull": 1.4, "escape": false, "cm": [18, 50], "rare": 0, "way": "dive", "likes": [], "photo": [-52, -52]},
	"cod": {"name": "Turska", "desc": "Leukaparta ja kolme selkäevää. Osaa murista!", "sell": 4, "stack": true, "cooks_into": "cooked_fish", "home": "sea",
			"waters": {"sea": 3.0}, "pull": 1.8, "escape": false, "cm": [30, 110], "rare": 0, "way": "strong", "likes": ["lure_spoon"], "photo": [62, -10]},
	"clownfish": {"name": "Klovnikala", "desc": "Asuu merivuokossa, joka kutittaa kaikkia muita.", "sell": 5, "stack": true, "home": "sea",
			"waters": {"sea": 2.0}, "pull": 1.0, "escape": false, "cm": [6, 13], "rare": 1, "way": "dance", "likes": [], "photo": [62, -10]},
	"seahorse": {"name": "Merihevonen", "desc": "Ui pystyssä. Isä kantaa vauvat pussissaan.", "sell": 5, "stack": true, "home": "sea",
			"waters": {"sea": 1.7}, "pull": 1.0, "escape": false, "cm": [9, 20], "rare": 1, "way": "calm", "likes": [], "photo": [48, -4]},
	"jellyfish": {"name": "Meduusa", "desc": "Ei luita, ei aivoja eikä kiirettä.", "sell": 4, "stack": true, "home": "sea",
			"waters": {"sea": 1.8}, "pull": 1.0, "escape": false, "cm": [15, 45], "rare": 1, "way": "calm", "likes": [], "photo": [24, -6]},
	"puffer": {"name": "Pallokala", "desc": "Kun se säikähtää, siitä tulee pallo. Puh!", "sell": 5, "stack": true, "home": "sea",
			"waters": {"sea": 1.7}, "pull": 1.4, "escape": false, "cm": [12, 45], "rare": 1, "way": "dance", "likes": [], "photo": [42, -8]},
	"octopus": {"name": "Mustekala", "desc": "Kahdeksan lonkeroa ja kolme sydäntä.", "sell": 6, "stack": true, "home": "sea",
			"waters": {"sea": 1.4}, "pull": 1.8, "escape": false, "cm": [25, 90], "rare": 1, "way": "strong", "likes": [], "photo": [28, -8]},
	"ray": {"name": "Rausku", "desc": "Lentää vedessä kuin leija.", "sell": 6, "stack": true, "home": "sea",
			"waters": {"sea": 1.3}, "pull": 2.0, "escape": false, "cm": [40, 150], "rare": 1, "way": "dive", "likes": [], "photo": [-32, -48]},
	"salmon": {"name": "Lohi", "desc": "Löytää nenällään takaisin kotijokeensa.", "sell": 8, "stack": true, "cooks_into": "cooked_fish", "home": "sea",
			"waters": {"sea": 0.9}, "pull": 2.6, "escape": true, "cm": [45, 130], "rare": 2, "way": "jump", "likes": ["lure_spoon"], "photo": [62, -10]},
	"tuna": {"name": "Tonnikala", "desc": "Ui yhtä lujaa kuin auto ajaa.", "sell": 9, "stack": true, "cooks_into": "cooked_fish", "home": "sea",
			"waters": {"sea": 0.8}, "pull": 2.4, "escape": true, "cm": [60, 240], "rare": 2, "way": "strong", "likes": ["lure_spoon"], "photo": [62, -10]},
	"swordfish": {"name": "Miekkakala", "desc": "Meren nopein miekkailija.", "sell": 11, "stack": true, "cooks_into": "cooked_fish", "home": "sea",
			"waters": {"sea": 0.6}, "pull": 2.4, "escape": true, "cm": [120, 380], "rare": 2, "way": "jump", "likes": ["lure_spoon"], "photo": [56, -10]},
	"legend_sea": {"name": "Vieno Valashai", "desc": "Maailman suurin kala ja kaikkein kiltein.", "sell": 120, "stack": true, "home": "sea",
			"waters": {"sea": 0.2}, "pull": 2.4, "escape": false, "cm": [900, 1010], "rare": 3, "way": "dive", "likes": [], "photo": [52, -6],
			"keep": true, "keepsake": "scale_sea", "tale": "Vieno syö vain pikkuruista planktonia. Pienet keltaiset kalat ovat sen parhaat ystävät."},

	# The spring on Mars.
	"marsfish": {"name": "Marskala", "desc": "Punainen kuin Marsin pöly. Tuntosarvet soittavat radiota.", "sell": 3, "stack": true, "cooks_into": "cooked_fish", "home": "mars",
			"waters": {"mars": 6.0}, "pull": 1.4, "escape": false, "cm": [20, 50], "rare": 0, "way": "dance", "likes": [], "photo": [56, -10]},
	"craterfish": {"name": "Kraaterikala", "desc": "Luulit kiveksi. Sitten se iski silmää.", "sell": 3, "stack": true, "home": "mars",
			"waters": {"mars": 4.0}, "pull": 1.4, "escape": false, "cm": [15, 50], "rare": 0, "way": "dive", "likes": [], "photo": [62, -10]},
	"copperfish": {"name": "Kuparikala", "desc": "Kilahtaa, kun sitä koputtaa.", "sell": 4, "stack": true, "home": "mars",
			"waters": {"mars": 3.0}, "pull": 1.6, "escape": false, "cm": [15, 45], "rare": 0, "way": "calm", "likes": ["lure_spoon"], "photo": [62, -10]},
	"tri_eye": {"name": "Kolmisilmä", "desc": "Yksi silmä eteen, yksi taakse ja yksi karkkeihin.", "sell": 6, "stack": true, "home": "mars",
			"waters": {"mars": 1.8}, "pull": 1.6, "escape": false, "cm": [15, 50], "rare": 1, "way": "dart", "likes": ["lure_banana"], "photo": [50, -8]},
	"ufofish": {"name": "Ufokala", "desc": "Tunnistamaton uiva esine.", "sell": 7, "stack": true, "home": "mars",
			"waters": {"mars": 0.9}, "pull": 2.0, "escape": false, "cm": [20, 60], "rare": 2, "way": "dance", "likes": ["lure_glow"], "photo": [40, -10]},
	"legend_mars": {"name": "Ruoste-Roope", "desc": "Putosi avaruusaluksesta ja päätti ruveta kalaksi.", "sell": 110, "stack": true, "home": "mars",
			"waters": {"mars": 0.2}, "pull": 2.4, "escape": false, "cm": [148, 166], "rare": 3, "way": "strong", "likes": [], "photo": [62, -10],
			"keep": true, "keepsake": "scale_mars", "tale": "Sata vuotta sitten Roope oli ruuvilaatikko. Nyt se on Marsin paras uimari, vaikka vähän narisee."},

	# The lagoon of the jungle planet.
	"neonfish": {"name": "Neonkala", "desc": "Pikkuinen ja kirkas kuin valomainos.", "sell": 3, "stack": true, "cooks_into": "cooked_fish", "home": "jungle",
			"waters": {"jungle": 6.0}, "pull": 1.0, "escape": false, "cm": [3, 6], "rare": 0, "way": "dance", "likes": ["lure_glow"], "photo": [62, -10]},
	"piranha": {"name": "Piraija", "desc": "Hieno hammashymy! Oikeasti aika arka.", "sell": 4, "stack": true, "cooks_into": "cooked_fish", "home": "jungle",
			"waters": {"jungle": 4.0}, "pull": 1.6, "escape": false, "cm": [14, 35], "rare": 0, "way": "dart", "likes": [], "photo": [62, -10]},
	"armor_catfish": {"name": "Panssarimonni", "desc": "Pikku ritari, joka osaa iskeä silmää.", "sell": 3, "stack": true, "home": "jungle",
			"waters": {"jungle": 4.0}, "pull": 1.0, "escape": false, "cm": [5, 11], "rare": 0, "way": "calm", "likes": [], "photo": [52, -14]},
	"leaffish": {"name": "Lehtikala", "desc": "Litteä kuin lehti. Sujahtaa kasvien väliin.", "sell": 5, "stack": true, "home": "jungle",
			"waters": {"jungle": 2.0}, "pull": 1.2, "escape": false, "cm": [9, 20], "rare": 1, "way": "dance", "likes": ["lure_fly"], "photo": [62, -10]},
	"electric_catfish": {"name": "Sähkömonni", "desc": "Kutittaa sähköllä. Tukka nousee pystyyn!", "sell": 6, "stack": true, "home": "jungle",
			"waters": {"jungle": 1.4}, "pull": 2.0, "escape": false, "cm": [30, 105], "rare": 1, "way": "strong", "likes": ["lure_banana"], "photo": [50, -10]},
	"legend_jungle": {"name": "Rouva Rubiini", "desc": "Jokien jättiläinen, jolla on rubiineja pyrstössä.", "sell": 110, "stack": true, "home": "jungle",
			"waters": {"jungle": 0.2}, "pull": 2.4, "escape": false, "cm": [238, 270], "rare": 3, "way": "jump", "likes": [], "photo": [62, -10],
			"keep": true, "keepsake": "scale_jungle", "tale": "Rouva Rubiini nousee pintaan hengittämään ilmaa. Silloin koko viidakko hiljenee katsomaan."},
}

## What the water kinds are called, for the fish book.
const WATER_NAMES := {"pond": "lampi", "river": "joki", "lake": "järvi", "forest": "metsälampi", "magic": "taikalampi", "night": "yön vedet", "sea": "meri", "mars": "Marsin lähde", "jungle": "viidakon laguuni"}

## The colours of each water, for the fish book and the wall at home: light and shade.
const WATER_PAINT := {"pond": ["a9cfa0", "7fae84"], "river": ["9fd3d0", "6dabb0"], "lake": ["98c2de", "6a97bd"], "forest": ["7f9f7c", "567a62"], "magic": ["dcb6e2", "b087c2"],
	"night": ["7d7cb8", "565590"], "sea": ["7fc6cf", "4d99ab"], "mars": ["e6a883", "bd7758"], "jungle": ["a5cf7e", "74a25f"]}

## The leaves of the fish book, and what stands at the top of each.
const LEAVES := [["pond", "Lampi"], ["river", "Joki"], ["lake", "Järvi"], ["forest", "Metsälampi"], ["magic", "Taikalampi"], ["night", "Yön vedet"], ["sea", "Meri"], ["mars", "Marsin lähde"], ["jungle", "Viidakon laguuni"]]

## What she gets when every fish of a water is in the book: coins, and an item if there is one
## (its id in "item"; a garment that is only for girls gives a boy only the coins).
const BOOK_GIFTS := {
	"pond": {"coins": 60, "item": "boots_frog"}, "river": {"coins": 60, "item": "shoes_flippers"}, "lake": {"coins": 80, "item": "hat_swim"},
	"forest": {"coins": 60}, "magic": {"coins": 80}, "night": {"coins": 80}, "sea": {"coins": 120, "item": "glasses_goggles"}, "mars": {"coins": 80}, "jungle": {"coins": 80},
}

## A scale of each legend, to remember it by. They are in Items.ITEMS too.
const KEEPSAKES := {
	"scale_pond": {"name": "Veikon suomu", "desc": "Vanhan Veikon sammaleinen suomu.", "stack": false, "gift": true, "keepsake": true, "photo": [18, -8, "res://scripts/fish_models.gd:scale_pond"]},
	"scale_river": {"name": "Kallen suomu", "desc": "Koski-Kallen täplikäs suomu.", "stack": false, "gift": true, "keepsake": true, "photo": [18, -8, "res://scripts/fish_models.gd:scale_river"]},
	"scale_lake": {"name": "Vallun viiksikarva", "desc": "Monnilla ei ole suomuja, joten Vallu antoi viiksikarvan.", "stack": false, "gift": true, "keepsake": true, "photo": [18, -8, "res://scripts/fish_models.gd:scale_lake"]},
	"scale_forest": {"name": "Taunon suomu", "desc": "Tukki-Taunon suomu näyttää kaarnalta.", "stack": false, "gift": true, "keepsake": true, "photo": [18, -8, "res://scripts/fish_models.gd:scale_forest"]},
	"scale_magic": {"name": "Kuningattaren suomu", "desc": "Tuoksuu lumpeelta.", "stack": false, "gift": true, "keepsake": true, "photo": [18, -8, "res://scripts/fish_models.gd:scale_magic"]},
	"scale_night": {"name": "Tyynen suomu", "desc": "Hohtaa kuin pikkuinen kuu.", "stack": false, "gift": true, "keepsake": true, "photo": [18, -8, "res://scripts/fish_models.gd:scale_night"]},
	"scale_sea": {"name": "Vienon helmi", "desc": "Hailla ei ole irtosuomuja, joten Vieno antoi helmen.", "stack": false, "gift": true, "keepsake": true, "photo": [18, -8, "res://scripts/fish_models.gd:scale_sea"]},
	"scale_mars": {"name": "Roopen niitti", "desc": "Ruoste-Roopen kiiltävin niitti.", "stack": false, "gift": true, "keepsake": true, "photo": [18, -8, "res://scripts/fish_models.gd:scale_mars"]},
	"scale_jungle": {"name": "Rubiinisuomu", "desc": "Rouva Rubiinin punaisin suomu.", "stack": false, "gift": true, "keepsake": true, "photo": [18, -8, "res://scripts/fish_models.gd:scale_jungle"]},
}


## The fish that stand on the leaf of this water in the book, the common ones first and the
## legend last (they are written in this order above).
static func page(water: String) -> Array:
	var ids := []
	for id: String in FISHES:
		if FISHES[id]["home"] == water:
			ids.append(id)
	return ids
