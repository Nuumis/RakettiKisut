extends RefCounted
## (area vaatteet) Clothes that are only for boys. See clothes_girl.gd and clothes.gd.

const CLOTHES := {
	# ---- Costumes and overalls ----
	"dress_racer": {"name": "Kisahaalari", "wear": "dress", "style": "overall", "for": "boy", "color": "RED", "trim": "WHITE", "third": "YELLOW", "price": 26},
	"dress_mechanic": {"name": "Rakettimekaanikon haalari", "wear": "dress", "style": "overall", "for": "boy", "color": "DENIM", "trim": "GINGER", "third": "YELLOW", "price": 24},
	"dress_hero": {"name": "Supersankarin asu", "wear": "dress", "style": "hero", "for": "boy", "color": "DENIM", "trim": "RED", "third": "YELLOW", "pattern": "picture", "motif": "bolt", "print": "YELLOW", "size": 0.095, "price": 28},
	"dress_knight": {"name": "Ritarin asu", "wear": "dress", "style": "knight", "for": "boy", "color": "DENIM", "trim": "YELLOW", "third": "WOOD", "pattern": "picture", "motif": "crown", "print": "YELLOW", "print2": "RED", "size": 0.085, "price": 30},
	"dress_knight_red": {"name": "Leijonaritarin asu", "wear": "dress", "style": "knight", "for": "boy", "color": "RED", "trim": "CREAM", "third": "WOOD", "pattern": "picture", "motif": "paw", "print": "LEMON", "size": 0.085, "price": 30},
	"dress_builder": {"name": "Rakentajan haalarit", "wear": "dress", "style": "dungarees", "for": "boy", "color": "MUSTARD", "trim": "MUSTARD", "third": "NAVY", "under": {"style": "buttoned", "color": "BRICK", "trim": "BRICK", "third": "WHITE", "pattern": "checks", "print": "NAVY"}, "price": 22},
	# ---- Shirts ----
	"shirt_sailor": {"name": "Merimiespaita", "wear": "shirt", "style": "sailor", "for": "boy", "color": "WHITE", "trim": "NAVY", "third": "RED", "pattern": "stripes", "print": "SKY", "price": 14},
	"shirt_football_red": {"name": "Punaisten pelipaita", "wear": "shirt", "style": "jersey", "for": "boy", "color": "RED", "trim": "WHITE", "third": "WHITE", "pattern": "picture", "motif": "seven", "print": "WHITE", "size": 0.080, "price": 12},
	"shirt_football_blue": {"name": "Sinisten pelipaita", "wear": "shirt", "style": "jersey", "for": "boy", "color": "DENIM", "trim": "YELLOW", "third": "YELLOW", "pattern": "stripes", "print": "NAVY", "size": 0.060, "price": 12},
	"shirt_football_green": {"name": "Vihreiden pelipaita", "wear": "shirt", "style": "jersey", "for": "boy", "color": "LEAF", "trim": "BLACK", "third": "LIME", "pattern": "picture", "motif": "ball", "print": "WHITE", "print2": "BLACK", "size": 0.080, "price": 12},
	"shirt_waistcoat": {"name": "Juhlaliivi", "wear": "shirt", "style": "waistcoat", "for": "boy", "color": "NAVY", "trim": "RED", "third": "YELLOW", "price": 22},
	"shirt_folk": {"name": "Kansallispuvun liivi", "wear": "shirt", "style": "waistcoat", "for": "boy", "color": "LEAF", "trim": "BERRY", "third": "YELLOW", "pattern": "pinstripes", "print": "RED", "price": 24},
	"shirt_cowboy": {"name": "Cowboypaita", "wear": "shirt", "style": "buttoned", "for": "boy", "color": "BRICK", "trim": "CREAM", "third": "WHITE", "pattern": "checks", "print": "CREAM", "price": 14},
	"shirt_explorer": {"name": "Tutkimusmatkailijan paita", "wear": "shirt", "style": "explorer", "for": "boy", "color": "SAND", "trim": "WOOD", "third": "DARK", "price": 16},
	"shirt_dino": {"name": "Dinohuppari", "wear": "shirt", "style": "dino_hoodie", "for": "boy", "color": "LEAF", "trim": "LIME", "third": "YELLOW", "price": 22},
	"shirt_dragon": {"name": "Lohikäärmehuppari", "wear": "shirt", "style": "dino_hoodie", "for": "boy", "color": "BRICK", "trim": "YELLOW", "third": "MUSTARD", "pattern": "scales", "print": "BERRY", "price": 24, "gift": true},
	"shirt_tee_dino": {"name": "Dinopaita", "wear": "shirt", "style": "tee", "for": "boy", "color": "MINT", "trim": "PINE", "pattern": "picture", "motif": "dino", "print": "PINE", "print2": "YELLOW", "size": 0.100, "price": 10},
	"shirt_bolt": {"name": "Salamapaita", "wear": "shirt", "style": "long", "for": "boy", "color": "BLACK", "trim": "YELLOW", "pattern": "picture", "motif": "bolt", "print": "YELLOW", "size": 0.100, "price": 10},
	# ---- Trousers ----
	"legs_football": {"name": "Pelishortsit", "wear": "legs", "style": "swim", "for": "boy", "color": "WHITE", "trim": "RED", "third": "RED", "price": 10},
	"legs_cargo": {"name": "Taskuhousut", "wear": "legs", "style": "cargo", "for": "boy", "color": "OLIVE", "trim": "BLACK", "third": "YELLOW", "price": 18},
	"legs_explorer": {"name": "Retkihousut", "wear": "legs", "style": "cargo", "for": "boy", "color": "SAND", "trim": "WOOD", "third": "WOOD", "price": 18},
	"legs_skater": {"name": "Skeittishortsit", "wear": "legs", "style": "skater", "for": "boy", "color": "DARK", "trim": "LIME", "price": 14},
	"legs_skater_checks": {"name": "Ruutushortsit", "wear": "legs", "style": "skater", "for": "boy", "color": "DENIM", "trim": "WHITE", "pattern": "checks", "print": "NAVY", "price": 14},
	"legs_breeches": {"name": "Polvihousut", "wear": "legs", "style": "breeches", "for": "boy", "color": "MUSTARD", "trim": "BERRY", "third": "YELLOW", "price": 16},
	"legs_track": {"name": "Verkkarit", "wear": "legs", "style": "track", "for": "boy", "color": "NAVY", "trim": "RED", "third": "WHITE", "price": 14},
	"legs_cowboy": {"name": "Lännenhousut", "wear": "legs", "style": "trousers", "for": "boy", "color": "COCOA", "trim": "SAND", "price": 14},
	# ---- Jackets ----
	"jacket_college": {"name": "Joukkuetakki", "wear": "jacket", "style": "college", "for": "boy", "color": "RED", "trim": "NAVY", "third": "WHITE", "price": 24},
	"jacket_quilted": {"name": "Toppaliivi", "wear": "jacket", "style": "quilted", "for": "boy", "color": "GINGER", "trim": "NAVY", "third": "WHITE", "price": 18},
	"jacket_pilot": {"name": "Lentäjän takki", "wear": "jacket", "style": "collar", "for": "boy", "color": "COCOA", "trim": "CREAM", "price": 26},
	# ---- Hats ----
	"hat_cowboy": {"name": "Cowboyhattu", "wear": "head", "style": "cowboy", "for": "boy", "color": "WOOD", "trim": "RED", "third": "YELLOW", "price": 18},
	"hat_cap_back": {"name": "Lippis takaperin", "wear": "head", "style": "cap_back", "for": "boy", "color": "BLACK", "trim": "LIME", "pattern": "motifs", "motif": "star", "print": "LIME", "size": 0.060, "price": 10},
	"hat_cap_rocket": {"name": "Rakettilippis", "wear": "head", "style": "cap", "for": "boy", "color": "NAVY", "trim": "WHITE", "third": "RED", "pattern": "picture", "motif": "rocket", "print": "WHITE", "print2": "RED", "size": 0.088, "price": 10},
	"hat_aviator": {"name": "Lentäjän lakki", "wear": "head", "style": "aviator", "for": "boy", "color": "WOOD", "trim": "CREAM", "third": "YELLOW", "price": 20},
	"hat_knight": {"name": "Ritarin kypärä", "wear": "head", "style": "knight", "for": "boy", "color": "STONE", "trim": "RED", "third": "YELLOW", "price": 26},
	"hat_flat_cap": {"name": "Lätsä", "wear": "head", "style": "flat_cap", "for": "boy", "color": "OLIVE", "trim": "WOOD", "pattern": "checks", "print": "WOOD", "size": 0.040, "price": 12},
	"hat_racer": {"name": "Kisakuskin kypärä", "wear": "head", "style": "helmet", "for": "boy", "color": "RED", "trim": "WHITE", "price": 20},
	# ---- Everything else ----
	"mask_hero": {"name": "Sankarin naamio", "wear": "glasses", "style": "mask", "for": "boy", "color": "RED", "trim": "YELLOW", "price": 12},
	"bow_tie_red": {"name": "Juhlarusetti", "wear": "neck", "style": "bow_tie", "for": "boy", "color": "RED", "trim": "BRICK", "price": 6, "photo": [14, 2]},
	"bow_tie_dots": {"name": "Pilkullinen solmuke", "wear": "neck", "style": "bow_tie", "for": "boy", "color": "DENIM", "trim": "DENIM", "pattern": "motifs", "motif": "dot", "print": "WHITE", "size": 0.026, "price": 6, "photo": [14, 2]},
	"bandana_cowboy": {"name": "Cowboyhuivi", "wear": "neck", "style": "bandana", "for": "boy", "color": "RED", "trim": "WHITE", "pattern": "motifs", "motif": "star", "print": "WHITE", "size": 0.044, "price": 8},
	"boots_cowboy": {"name": "Cowboysaappaat", "wear": "feet", "style": "cowboy", "for": "boy", "color": "WOOD", "trim": "CREAM", "third": "YELLOW", "price": 18},
	"shoes_football": {"name": "Nappulakengät", "wear": "feet", "style": "football", "for": "boy", "color": "BLACK", "trim": "YELLOW", "third": "WHITE", "price": 14},
	"shoes_hightop": {"name": "Korkeat tennarit", "wear": "feet", "style": "high_tops", "for": "boy", "color": "RED", "trim": "WHITE", "third": "YELLOW", "price": 16},
	"shoes_hightop_black": {"name": "Mustat korkeat tennarit", "wear": "feet", "style": "high_tops", "for": "boy", "color": "BLACK", "trim": "LIME", "third": "LIME", "price": 16},
	"boots_knight": {"name": "Ritarin saappaat", "wear": "feet", "style": "boots", "for": "boy", "color": "STONE", "trim": "YELLOW", "third": "WOOD", "pattern": "scales", "print": "GREY", "price": 16},
	"gauntlets": {"name": "Ritarin käsineet", "wear": "hands", "style": "gauntlets", "for": "boy", "color": "STONE", "trim": "WOOD", "third": "YELLOW", "price": 12},
	"cape_hero": {"name": "Sankarin viitta", "wear": "pack", "style": "cape", "for": "boy", "color": "RED", "trim": "YELLOW", "third": "YELLOW", "price": 20, "photo": [200, -8]},
	"socks_football": {"name": "Pelisukat", "wear": "socks", "style": "knee", "for": "boy", "color": "RED", "trim": "WHITE", "price": 6},
}
