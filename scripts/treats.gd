extends RefCounted
## Good things to eat and drink, and what they are made of: from the café and the
## kiosks, the forest, the farm and the bakery. items.gd adds these to the rest of
## the things there are and tells what each word means.
##
## All of them share one place in the action bar: it shows the one she has chosen
## (Game.treat_now()), △ eats it, and the button of the lures opens the rest
## (ui_treats.gd). Animals like some of them, picnics need them, and the bakery
## turns what grows into something better.
##
##   treat   true = it lives in that shared place
##   drink   true = she drinks it
##   model   what it looks like in her hand and on a plate: a name in props.gd
##           (the same as its id if this is not there): one portion of it. Props.make(id) may be more of it
##           than that: the whole cake, a loaf on its board, a jug of juice
##   photo   how its small picture sees it: [turn, tip] in degrees (ui/photo.gd)
##
## How she holds each of them is told in treat_models.gd.

const TREATS := {
	# ---- from the oven
	"bun": {"name": "Pulla", "photo": [20, -28], "desc": "Pehmeä, pullea ja vielä lämmin.", "price": 3, "sell": 2, "stack": true, "use": "treat", "treat": true},
	"cinnamon_bun": {"name": "Korvapuusti", "photo": [38, -20], "desc": "Kanelia joka kierteessä.", "price": 4, "sell": 3, "stack": true, "use": "treat", "treat": true},
	"bread": {"name": "Leipä", "model": "bread:small", "photo": [-28, -32], "desc": "Rapea kuori. Ankatkin pitävät siitä.", "price": 2, "sell": 1, "stack": true, "use": "treat", "treat": true},
	"sandwich": {"name": "Voileipä", "photo": [24, -42], "desc": "Juustoa, kurkkua ja vähän salaattia.", "price": 4, "sell": 2, "stack": true, "use": "treat", "treat": true},
	"cookie": {"name": "Suklaakeksi", "photo": [10, -62], "desc": "Rouskuu ja sulaa suuhun.", "price": 3, "sell": 2, "stack": true, "use": "treat", "treat": true},
	"star_cookie": {"name": "Tähtikeksi", "photo": [8, -70], "desc": "Yökylän omaa piparia.", "price": 3, "sell": 2, "stack": true, "use": "treat", "treat": true},
	"pancake": {"name": "Lettu", "photo": [18, -38], "desc": "Ohut, ruskea ja täynnä hilloa.", "price": 4, "sell": 3, "stack": true, "use": "treat", "treat": true},
	"strawberry_cake": {"name": "Mansikkakakku", "model": "strawberry_cake:slice", "photo": [40, -22], "desc": "Juhlapala! Päällä on iso mansikka.", "price": 9, "sell": 8, "stack": true, "use": "treat", "treat": true},
	"blueberry_pie": {"name": "Mustikkapiirakka", "photo": [38, -34], "desc": "Tästä kieli menee siniseksi.", "price": 7, "sell": 7, "stack": true, "use": "treat", "treat": true},
	"carrot_cake": {"name": "Porkkanakakku", "photo": [32, -28], "desc": "Kakku, josta pupukin haaveilee.", "price": 7, "sell": 7, "stack": true, "use": "treat", "treat": true},
	"pizza": {"name": "Pizza", "photo": [28, -55], "desc": "Juusto venyy ja venyy.", "price": 6, "sell": 5, "stack": true, "use": "treat", "treat": true},

	# ---- cold and hot
	"ice_cream": {"name": "Vaniljajäätelö", "model": "ice_cream:vanilla", "photo": [20, -8], "desc": "Kylmä kuin lumipallo, mutta parempaa.", "price": 4, "stack": true, "use": "treat", "treat": true},
	"ice_cream_strawberry": {"name": "Mansikkajäätelö", "photo": [20, -8], "desc": "Vaaleanpunaista ja kylmää.", "price": 4, "stack": true, "use": "treat", "treat": true},
	"ice_cream_blueberry": {"name": "Mustikkajäätelö", "photo": [20, -8], "desc": "Sinistä kuin iltataivas.", "price": 4, "stack": true, "use": "treat", "treat": true},
	"juice": {"name": "Marjamehu", "model": "juice:glass", "photo": [-15, -14], "desc": "Puristettu metsän marjoista.", "price": 3, "sell": 2, "stack": true, "use": "treat", "treat": true, "drink": true},
	"cocoa": {"name": "Kaakao", "photo": [18, -20], "desc": "Lämmintä, ja päällä vaahtokarkki.", "price": 4, "stack": true, "use": "treat", "treat": true, "drink": true},
	"milk": {"name": "Maito", "photo": [12, -10], "desc": "Suoraan lehmältä. Kiitos, Mansikki!", "price": 3, "sell": 3, "stack": true, "use": "treat", "treat": true, "drink": true},

	# ---- over the fire
	"sausage": {"name": "Makkara", "model": "sausage:short", "photo": [14, -5], "desc": "Paistettu nuotiolla tikun nokassa.", "price": 4, "sell": 2, "stack": true, "use": "treat", "treat": true},
	"marshmallow": {"name": "Vaahtokarkki", "model": "marshmallow:short", "photo": [14, -12], "desc": "Kultainen päältä, pehmeä sisältä.", "price": 3, "sell": 1, "stack": true, "use": "treat", "treat": true},

	# ---- what grows
	"apple": {"name": "Omena", "model": "apple:red", "photo": [20, -14], "desc": "Rapea ja mehukas. Poninkin herkku.", "price": 2, "sell": 2, "stack": true, "use": "treat", "treat": true},
	"strawberry": {"name": "Mansikka", "photo": [10, -10], "desc": "Auringossa kypsynyt.", "price": 3, "sell": 3, "stack": true, "use": "treat", "treat": true},
	"blueberry": {"name": "Mustikat", "photo": [10, -24], "desc": "Kourallinen metsästä.", "sell": 2, "stack": true, "use": "treat", "treat": true},
	"lingonberry": {"name": "Puolukat", "photo": [0, -20], "desc": "Punaisia ja vähän kirpeitä.", "sell": 2, "stack": true, "use": "treat", "treat": true},
	"raspberry": {"name": "Vadelmat", "photo": [6, -34], "desc": "Makeita. Mesikin tykkää.", "sell": 3, "stack": true, "use": "treat", "treat": true},
	"carrot": {"name": "Porkkana", "photo": [140, -50], "desc": "Rousk! Pupujen lempiruokaa.", "price": 2, "sell": 3, "stack": true, "use": "treat", "treat": true},
	"pea": {"name": "Herneenpalko", "photo": [12, -26], "desc": "Poks! Sisällä on viisi hernettä.", "sell": 2, "stack": true, "use": "treat", "treat": true},
	"honey": {"name": "Hunaja", "photo": [14, -20], "desc": "Mehiläisten lahja.", "price": 6, "sell": 5, "stack": true, "use": "treat", "treat": true},

	# ---- what other things are made of
	"egg": {"name": "Muna", "photo": [14, -20], "desc": "Lämmin, juuri pesästä.", "price": 2, "sell": 2, "stack": true},
	"flour": {"name": "Jauhot", "photo": [22, -14], "desc": "Myllyssä jauhettua. Tästä leivotaan!", "price": 3, "sell": 3, "stack": true},
	"pumpkin": {"name": "Kurpitsa", "photo": [20, -20], "desc": "Suuri ja oranssi kuin aurinko.", "sell": 8, "stack": true},
	"sunflower": {"name": "Auringonkukka", "photo": [16, -4], "desc": "Katsoo aina aurinkoon päin.", "sell": 4, "stack": true},
	"wool": {"name": "Villa", "photo": [18, -18], "desc": "Pehmeää kuin pilvi.", "sell": 6, "stack": true},
	"bouquet": {"name": "Kukkakimppu", "photo": [10, -10], "desc": "Itse poimittu. Anna se jollekin!", "sell": 3, "stack": true, "gadget": true, "calls": "bouquet_giver", "verb": "anna"},  # (puisto) △: meadow/bouquet.gd
}
