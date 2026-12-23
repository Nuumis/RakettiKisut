"""Writes the list of all things of the props kit, with their sizes, into the head of scripts/props.gd.

    gd.sh studio AREA list --make=res://scripts/props.gd:report        (prints them, into kuvat/AREA/list.log)
    python models/props_list.py E:/.../kuvat/AREA/list.log

and joins the pages of the sheet of everything (a page for every 24 things of a group: "@GROUP:PAGE", counted from 0) into one picture:

    gd.sh studio AREA all_0_0 --make=res://scripts/props.gd:sample --with=@0:0 --row --names --across=8 --turn=160 --tip=20
    python models/props_list.py --sheet OUT.png all_0_0.png all_0_1.png all_1_0.png ...
"""
import sys

MODELS = {}  # (make_models.py looks into every file)

# What one should know about a thing besides its size.
NOTES = {
    "bench": "iron and wood", "bench:cat": "red, with three cats for a back", "bench:log": "half a log, mushrooms",
    "picnic_table": "with its benches", "cafe_table": "", "cafe_set": "a table, two chairs, cups on it",
    "cafe_set:cake": "with a cloth, a cake and a teapot", "picnic_table:laid": "cake, juice, cookies, cups, plates", "picnic": "a big blanket with a whole picnic on it",
    "tea": "teapot, cups, cookies: for a table", "breakfast": "bread, cheese, jam, juice: for a table", "crates": "a pile of four", "barrels": "three, one lies on its side", "sacks": "three", "pots": "three pots of flowers",
    "deck_chair": "she leans back in it", "hammock": "between its own posts; she lies in it and it swings", "swing_seat": "a garden swing with a striped roof; it swings",
    "blanket": "red checks", "blanket:small": "red checks", "blanket:big": "red checks", "blanket:striped": "green and red stripes",
    "blanket:striped_small": "", "blanket:striped_big": "", "picnic_basket": "closed", "picnic_basket:open": "with food in it",
    "cushion": "red checks", "cushion:cat": "a sleeping cat's face", "tablecloth": "for a square table: its zero is the top of the table", "tablecloth:long": "zero is the top of the table",
    "tablecloth:round": "for cafe_table; zero is the top of the table", "bread": "on a board, two slices cut", "cheese": "", "buns": "a pile of cinnamon buns", "cake": "on a stand, a piece gone",
    "sausage": "on a stick, for her hand: zero is where she holds it", "marshmallow": "on a stick, for her hand", "ice_cream": "in a glass", "ice_cream_cone": "two in a rack",
    "eggs": "in a basket", "berries": "in a bowl", "barrel:water": "a rubber duck swims in it", "crate": "empty", "crate:fish": "on ice", "sack": "tied up", "sack:flour": "open, with a scoop",
    "sack:grain": "open, with a scoop", "basket": "empty", "market_umbrella": "paints one, two, trim", "market_stall": "paints one, two, trim, front; whoever sells stands behind it (meta \"seller\")",
    "market_stall:fruit": "apples, pears, oranges, bananas", "market_stall:bread": "yellow; loaves, rolls, rings of rye bread", "market_stall:fish": "blue; fish on ice, three on a string",
    "market_stall:flowers": "rose; six buckets of flowers", "wagon": "", "wheelbarrow": "", "bicycle": "with a basket of flowers", "flower_bucket": "tulips", "flower_pot:1": "geraniums", "flower_pot:2": "lavender",
    "flower_pot:3": "a cat's head with daisies", "flower_pot:4": "a little round tree", "planter_box": "a long box of flowers", "planter_round": "a stone ring of flowers, one sits on its rim",
    "fountain": "a cat with a fish on its head; moving water, one sits on its rim", "statue": "a rocket cat", "well": "roof, bucket and crank", "notice_board": "with five papers: a cat, a list, a fish, a heart",
    "notice_board:blank": "empty papers for pictures of your own; meta \"papers\": [[middle, turn round z in degrees, size], ...]",
    "signpost": "only the post: use Props.signpost()", "mailbox": "a cat's face", "clock_post": "it shows the real time", "lamp": "shines when it is dark there", "lantern": "its zero is the hook it hangs from",
    "lantern:wall": "on an arm for a wall: the wall is at z = 0 behind it", "flagpole": "a red flag with a cat, it waves; other colours: {\"flag\": [cloth, cat, edge]}", "flagpole:long": "a long blue and white pennant with two tails; {\"flag\": [above, middle, below]}", "pole": "for bunting and lights: they are tied 2.42 m up",
    "broom": "it stands by itself: lean it with tilt", "ladder": "lean it with tilt",
    "watering_can": "", "spade": "it stands in the ground; a worm looks on", "rake": "it leans back a little: put a wall behind it", "hay_fork": "it leans back a little: put a wall behind it", "tool_rack": "a spade, a rake, a fork, a can, a hat: under a little roof",
    "bucket": "of zinc, empty", "bucket:water": "", "bucket:milk": "", "beehive": "bees fly out of it (without: {\"bees\": false}); paints one, two, three", "beehive:straw": "a skep on a stool, with bees", "beehives": "three in a row, bees at the middle one",
    "birdhouse": "for a wall or a tree: zero is the middle of its back", "birdhouse:post": "", "bird_bath": "two birds bathe in it", "gnome_cat": "the garden gnome's cousin, with a lantern", "sundial": "",
    "rose_arch": "she walks through it along z; 1.24 wide inside", "bean_poles": "", "row": "earth, just sown, 1.5 m long", "row:cabbage": "", "row:carrot": "", "row:pumpkin": "", "row:strawberry": "", "compost": "",
    "hay_bale": "", "hay_bales": "three, and a mouse", "hay_bale:round": "its front is the end where one sees it rolled up", "haystack": "she leans back in it", "hay_pole": "hay that dries on a pole", "scarecrow": "with a straw hat and sparrows",
    "scarecrow:bare": "without a hat: hang one at the meta \"hat\"", "milk_churn": "", "milk_stand": "three churns under a roof beside the road", "trough": "empty", "trough:feed": "", "coop_ladder": "up to a sill at .55, .96 behind its foot",
    "cat_house": "somebody could live there: meta \"inside\"", "line_post": "hooks at z ±.22, 1.42 up for Props.washing()", "wash_basket": "", "clothes_line": "two lines of washing that move in the wind",
    "tent": "closed; for one cat", "tent:open": "one looks in and lies down: a sleeping bag, a lantern, a book", "tent:tipi": "on crossed poles", "sleeping_bag": "she lies on it", "sleeping_bag:rolled": "", "backpack": "",
    "kettle_tripod": "stands over a campfire", "fire_ring": "burnt down; for a fire use campfire.gd", "chopping_block": "split logs, no axe", "net_rack": "a net that dries, and a boot in it", "fish_trap": "", "buoy": "zero is the waterline; a gull sits on it; Props.afloat()",
    "buoys": "for a wall: zero is the nail", "life_ring": "for a wall: zero is the middle of its back", "life_ring:post": "", "oar": "zero is where it lies in the rowlock, its blade toward -Z", "oars": "two that lean on a wall behind them",
    "rowing_boat": "Props.afloat() lays it on the water, .075 deep; metas \"oar0\", \"oar1\": its rowlocks, \"bow\"", "rowing_boat:oars": "with the oars in it", "canoe": "with a paddle; Props.afloat(): .05 deep", "towel": "she lies on it; paints one, two, three", "towel:rolled": "",
    "parasol": "paints one, two, trim", "sand_castle": "", "beach_ball": "", "sand_toys": "a bucket, a spade, a sand pie, a starfish", "beach_spot": "two towels, a parasol, toys and a ball", "surfboards": "two in a rack", "lighthouse_lamp": "for a tower: its lens turns and shines at night",
    "kite": "it flies 3.4 m up toward -Z, on its spool in the ground", "kite:lying": "", "balloons": "six on a stone: a cat, a fish; they nod in the wind", "ball": "{\"rolls\": true}: she can kick it about (beach_ball too)", "toy_boat": "zero is the waterline; Props.afloat()",
    "skittles": "six cats and a ball; {\"rolls\": true}: to play with, and bigger", "hoop": "two, on a stake and on the ground", "easel": "a rocket over the hills", "easel:blank": "for a picture of your own: meta \"picture\"", "telescope": "it looks up toward -Z",
    "treasure_chest": "shut; open() lifts its lid ({\"open\": true}: from the first); the treasure is drawn only then", "map": "an island, a dotted way, a red cross", "map:rolled": "", "globe": "for a table; it turns slowly", "wind_chimes": "zero is the hook; they ring when she runs by", "windmill": "of paper, on a stick; it turns",
    "wind_spinner": "a rocket on a stake; its wheel turns", "weather_house": "for a wall: zero is the middle of its back; two cats come out by turns", "chalk:hopscotch": "on level ground; over bumps: Props.chalk()", "chalk:cat": "", "chalk:sun": "",
    "chalk:rocket": "", "chalk:flower": "", "chalk:fish": "",
    # (herkut) one portion of each thing in treats.gd; how she holds it: treat_models.gd
    "bun": "with an eye of butter", "cinnamon_bun": "korvapuusti", "bread:small": "a small loaf", "sandwich": "salad, cheese, cucumber", "cookie": "", "star_cookie": "it sleeps", "pancake": "folded, with jam, cream and berries",
    "strawberry_cake:slice": "", "blueberry_pie": "a slice", "carrot_cake": "a slice", "pizza": "a slice", "ice_cream:vanilla": "a cone; zero is its tip", "ice_cream_strawberry": "a cone", "ice_cream_blueberry": "a cone",
    "juice:glass": "with a straw", "cocoa": "a mug with cream; its handle is at +X", "milk": "a little bottle with a straw", "sausage:short": "on a short stick, upright", "marshmallow:short": "on a short stick, upright",
    "apple:red": "", "strawberry": "a big one", "blueberry": "a handful", "lingonberry": "a handful", "raspberry": "two", "carrot": "", "pea": "an open pod", "egg": "on some straw", "flour": "a paper bag", "sunflower": "it stands up; for a hand or a vase",
    "wool": "with a ribbon", "bouquet": "in paper",
}


def main(log):
    rows, seen = [], set()
    for line in open(log, encoding="utf-8", errors="replace"):
        if line.startswith("PROP|"):
            word = line.rstrip("\n").split("|")
            if word[2] not in seen:
                seen.add(word[2])
                rows.append(word)
    text, group = [], None
    for _, there, name, wide, deep, high, low, seats, draws, tris, radius, paints in rows:
        if there != group:
            group = there
            text.append("##")
            text.append("## " + group)
        about = []
        if int(seats):
            about.append("%s seat%s" % (seats, "" if seats == "1" else "s"))
        if NOTES.get(name):
            about.append(NOTES[name])
        if float(low) < -.05:      # (it hangs from its zero)
            about.append("reaches %s down" % ("%.2f" % -float(low)).lstrip("0"))
            high = float(high) - float(low)
        size = "%s × %s × %s" % tuple(("%.2f" % float(x)).rstrip("0").rstrip(".") if float(x) >= .995 else ("%.2f" % float(x)).lstrip("0") for x in (wide, deep, high))
        text.append(("##   %-22s %-19s %5s  %s" % (name, size, tris, "; ".join(about))).rstrip())
    path = "scripts/props.gd"
    code = open(path, encoding="utf-8").read()
    a, b = code.index("## [list]") + len("## [list]\n"), code.index("## [end of the list]")
    open(path, "w", encoding="utf-8", newline="\n").write(code[:a] + "\n".join(text) + "\n" + code[b:])
    print(len(rows), "things")


def sheet(out, pages):
    from PIL import Image
    pages = [Image.open(p).convert("RGB") for p in pages]
    wide = max(p.width for p in pages)
    # (a page with fewer things than a row was drawn larger: every page has eight cells in a row)
    whole = Image.new("RGB", (wide, sum(p.height for p in pages)), pages[0].getpixel((4, 4)))
    y = 0
    for p in pages:
        whole.paste(p, (0, y))
        y += p.height
    whole.save(out, optimize=True)
    print(out, whole.size)


if __name__ == "__main__":
    if sys.argv[1] == "--sheet":
        sheet(sys.argv[2], sys.argv[3:])
    else:
        main(sys.argv[1])
