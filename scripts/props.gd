extends RefCounted
## The props kit: some two hundred small things that make a place feel lived in, all of one family.
##
##     const Props := preload("res://scripts/props.gd")
##
##     world.stand(Props.make("bench:cat"), dir, toward)      one thing: solid, one can sit on it, one draw
##     world.note_thing(dir, Props.radius("bench:cat"))       animals keep off it
##     Props.make("market_umbrella", {"one": Pal.LEAF})       with other paints: Props.paints(NAME) tells their names
##
## **For a whole place** let the kit put them down: what stands near each other is sewn into one or two skins, so
## that a market corner of fifteen things costs two draws. It tells the animals and the horizon about them too.
##
##     var set_out := Props.start(world)
##     var table := set_out.put("picnic_table", dir, toward)                 its front (-Z) toward a place
##     set_out.put("sack:flour", dir, toward, {"turn": 20, "size": 1.1})     see scripts/props/kit.gd for more words
##     set_out.on(table, "cake", Vector2(0.2, -0.1), 30.0)                   on its top: metres right and back, a turn
##     set_out.finish()
##     (a market corner and a square to look at: _corner() and _square() in scripts/tests/tavarat.gd)
##
## **Between places**
##     world.add_child(Props.bunting(a, b, 0.5))              little flags; a, b: points in the world, 0.5 m of slack
##     world.add_child(Props.lights(a, b, 0.6))               paper lanterns, they shine when it is dark
##         a = planet.ground_point(dir) + dir * 2.42          (the hook of a "pole")
##     Props.fence(world, "picket", [dir, dir, ...], [gate])  follows the ground; "picket", "rail", "log", "stone", "woven".
##                                                            Gates open by themselves. She can jump over it. It is .5 to .6 high
##     world.stand(Props.signpost([["Maatila", dir], ...]), at, toward)     up to four arms, each points to its place (up
##                                                            to about nine letters are big enough to read)
##
##     world.add_child(Props.washing(a, b, 0.2))              washing on a line; a, b at 1.42 over the ground hang from the hooks of a "line_post"
##     var jetty = Props.jetty(world, shore, end, 1.4)        planks out over the water with a round end; [dir, dir, ...] for bends.
##         jetty.end(), jetty.spot(along, right, turn)        the middle of its end, and any place on its planks (a Transform3D): for a lamp, a chair
##         jetty.posts, jetty.post_near(point)                where a rope is tied to each post
##     Props.afloat(world, "rowing_boat", dir, toward, {"tie": jetty})     it lies on the water, rolls and nods, dips when she steps in; a rope goes from
##                                                            its bow to the nearest post ("tie": or to a point). Also "canoe", "buoy", "toy_boat", "beach_ball"
##     Props.chalk(world, "hopscotch", dir, toward)           chalk on the real ground with its bumps; also "cat", "sun", "rocket", "flower", "fish"
##
## **What does something**, without a button or a word:
##     make("ball", {}, {"rolls": true})                      she kicks it about when she runs into it; "beach_ball" too, also in a "beach_spot". It swims
##     make("skittles", {}, {"rolls": true})                  a game: the ball knocks the six cats over, she cheers when all lie, they hop up again and the
##                                                            ball comes back. Half as high as she is; leave 2 m free round it. Signal `all_down`
##     make("treasure_chest").open(), .close()                signals `opened`, `closed`; {"open": true}: from the first; {"full": false} or .full = false: it is empty
##     make("kite", {}, {"peg": false})                       zero is the hand that holds it
##     make("weather_house").get_node("Cats").tell(true)      it rains
##     make("easel:blank").get_meta("picture")                [Transform3D for a quad, its size]
##     Windmills, bees, kites, balloons and washing move by themselves. Windmills and the globe whirl when she runs past them, wind chimes ring when
##     she runs under them (hang them 1.4 to 2.4 m up), and now and then a soft note while she is near.
##
## **Sitting**: every bench, chair, blanket, hammock and rim has its button already (□ "Istu", "Lepää", "Keinu").
##     Props.rest(node, "sit", [[Vector3(0, .3, 0), 0.0]])    the same for a thing of your own (what the poses are: at rest())
##     (node.get_node("Rest")).taken[0] = true                a cat has seat number 0
##
## **Light**: lamps and lanterns shine by themselves where it is dark (the night side, the magic forest) and cost nothing by day.
##     Props.shine(node, Vector3(0, 1.5, 0), 3.2)             the same light for a thing of your own
##     In the browser every pool of light is painted on the ground, for real lights are dear there; it looks the same.
##
## **More**: Props.clay(NAME) gives [mesh, material] for planting.gd; Props.melt(node) sews all things of the kit under a node
## into one draw (a shelf, a laid table); Props.list(GROUP) gives the names; set_meta "top" of a table is the middle of its top.
## New things: models/props_*.py (tools in models/prop_kit.py), a line in GROUPS below, and `python models/props_list.py`.
##
## All things stand on the ground at zero with their front toward -Z. Metres: wide × deep × high; then triangles.
## [list]
##
## Sitting and eating
##   bench                  1.51 × .65 × .67     1270  3 seats; iron and wood
##   bench:cat              1.52 × .53 × .73     2090  3 seats; red, with three cats for a back
##   bench:log              1.53 × .51 × .36     1930  3 seats; half a log, mushrooms
##   picnic_table           1.54 × 1.48 × .52     866  6 seats; with its benches
##   picnic_table:cloth     1.53 × 1.48 × .53    1508  6 seats
##   picnic_table:laid      1.53 × 1.48 × .72    6629  6 seats; cake, juice, cookies, cups, plates
##   cafe_table             .69 × .69 × .52       864
##   cafe_table:cloth       .80 × .84 × .53      1180
##   cafe_chair             .34 × .37 × .62       778  1 seat
##   cafe_set               1.54 × .69 × .65     3128  2 seats; a table, two chairs, cups on it
##   cafe_set:cake          1.55 × .84 × .77     5448  2 seats; with a cloth, a cake and a teapot
##   stool                  .36 × .37 × .31       668  1 seat
##   deck_chair             .62 × .87 × .80       964  1 seat; she leans back in it
##   hammock                2.81 × .72 × 1.27    3172  1 seat; between its own posts; she lies in it and it swings
##   swing_seat             2.21 × 1.19 × 1.82   3468  2 seats; a garden swing with a striped roof; it swings
##   blanket                1.63 × 1.2 × .07      466  2 seats; red checks
##   blanket:small          1.22 × .90 × .07      273  1 seat; red checks
##   blanket:big            2.23 × 1.7 × .07      868  4 seats; red checks
##   blanket:striped        1.63 × 1.3 × .08      506  2 seats; green and red stripes
##   blanket:striped_small  1.23 × .90 × .07      273  1 seat
##   blanket:striped_big    2.23 × 1.7 × .07      868  4 seats
##   picnic                 2.23 × 1.7 × .45     7392  4 seats; a big blanket with a whole picnic on it
##   picnic_basket          .49 × .36 × .43      1240  closed
##   picnic_basket:open     .49 × .34 × .43      1977  with food in it
##   thermos                .14 × .10 × .23       523
##   cup                    .12 × .08 × .07       272
##   cups                   .22 × .11 × .13       708
##   plate                  .23 × .23 × .02       243
##   plates                 .23 × .24 × .08      1068
##   cushion                .44 × .44 × .11       384  1 seat; red checks
##   cushion:cat            .39 × .37 × .12       554  1 seat; a sleeping cat's face
##   tablecloth             .82 × .81 × .13       606  for a square table: its zero is the top of the table; reaches .12 down
##   tablecloth:long        1.33 × .87 × .15      928  zero is the top of the table; reaches .14 down
##   tablecloth:round       .83 × .87 × .20       680  for cafe_table; zero is the top of the table; reaches .20 down
##
## Food
##   bread                  .54 × .24 × .15      1084  on a board, two slices cut
##   cheese                 .32 × .33 × .17       557
##   buns                   .32 × .33 × .17      1308  a pile of cinnamon buns
##   cake                   .33 × .33 × .24      1560  on a stand, a piece gone
##   strawberry_cake        .36 × .37 × .15      1574
##   pie                    .30 × .31 × .07      1210
##   pancakes               .30 × .30 × .16      1463
##   cookies                .30 × .30 × .04      1130
##   sandwiches             .32 × .33 × .13       926
##   jam                    .14 × .14 × .10       541
##   juice                  .22 × .18 × .19       641
##   teapot                 .20 × .35 × .20       880
##   honey                  .19 × .16 × .24       766
##   apple                  .09 × .09 × .10       146
##   apples                 .25 × .19 × .16       732
##   pear                   .08 × .08 × .13       172
##   pears                  .16 × .22 × .12       436
##   berries                .27 × .22 × .15      1712  in a bowl
##   watermelon             .43 × .37 × .23       816
##   ice_cream              .13 × .12 × .23       764  in a glass
##   ice_cream_cone         .21 × .11 × .22       850  two in a rack
##   sausage                .05 × .65 × .04       392  on a stick, for her hand: zero is where she holds it
##   marshmallow            .06 × .61 × .03       312  on a stick, for her hand
##   eggs                   .32 × .32 × .25      1184  in a basket
##   carrots                .33 × .42 × .14      1260
##   pumpkin                .38 × .37 × .29       712
##   pumpkins               .67 × .56 × .32      2226
##   cabbage                .31 × .31 × .18       538
##   cabbages               .51 × .47 × .18      1446
##   tea                    .58 × .43 × .20      2718  teapot, cups, cookies: for a table
##   breakfast              .83 × .56 × .19      2823  bread, cheese, jam, juice: for a table
##
## One portion
##   bun                    .13 × .13 × .07       691  with an eye of butter
##   cinnamon_bun           .14 × .11 × .09       686  korvapuusti
##   bread:small            .18 × .11 × .09       750  a small loaf
##   sandwich               .14 × .13 × .05      1128  salad, cheese, cucumber
##   cookie                 .13 × .13 × .03       841
##   star_cookie            .14 × .13 × .02       920  it sleeps
##   pancake                .18 × .13 × .06      1221  folded, with jam, cream and berries
##   strawberry_cake:slice  .12 × .14 × .15       934
##   blueberry_pie          .13 × .15 × .07      1251  a slice
##   carrot_cake            .11 × .09 × .11       848  a slice
##   pizza                  .16 × .18 × .03      1057  a slice
##   ice_cream:vanilla      .12 × .12 × .21       952  a cone; zero is its tip
##   ice_cream_strawberry   .10 × .10 × .25      1316  a cone
##   ice_cream_blueberry    .11 × .11 × .23      1012  a cone
##   juice:glass            .10 × .08 × .18       572  with a straw
##   cocoa                  .12 × .09 × .11      1299  a mug with cream; its handle is at +X
##   milk                   .07 × .08 × .18       756  a little bottle with a straw
##   sausage:short          .06 × .06 × .25       562  on a short stick, upright
##   marshmallow:short      .08 × .08 × .21       774  on a short stick, upright
##   apple:red              .11 × .11 × .11       546
##   strawberry             .09 × .08 × .10       358  a big one
##   blueberry              .14 × .11 × .12       958  a handful
##   lingonberry            .14 × .10 × .12       900  a handful
##   raspberry              .19 × .12 × .09      1254  two
##   carrot                 .18 × .29 × .11       552
##   pea                    .22 × .04 × .08      1143  an open pod
##   egg                    .12 × .17 × .09       816  on some straw
##   flour                  .14 × .10 × .15      1032  a paper bag
##   sunflower              .15 × .05 × .21       500  it stands up; for a hand or a vase
##   wool                   .14 × .11 × .12      1190  with a ribbon
##   bouquet                .16 × .14 × .20      1968  in paper
##
## Market and village
##   barrel                 .53 × .53 × .63      1020
##   barrel:apples          .53 × .53 × .67      1914
##   barrel:water           .53 × .53 × .67      1118  a rubber duck swims in it
##   barrels                1.12 × 1.08 × .67    3954  three, one lies on its side
##   crate                  .47 × .34 × .23       387  empty
##   crate:apples           .47 × .34 × .27      1221
##   crate:fish             .47 × .36 × .29      1359  on ice
##   crate:cabbages         .47 × .34 × .27      1539
##   crate:bottles          .47 × .34 × .33      1423
##   crates                 1.39 × .49 × .50     3418  a pile of four
##   sack                   .34 × .28 × .44       856  tied up
##   sack:flour             .41 × .37 × .35       900  open, with a scoop
##   sack:grain             .37 × .37 × .35       977  open, with a scoop
##   sacks                  .69 × .71 × .44      2689  three
##   basket                 .42 × .35 × .24       776  empty
##   basket:apples          .41 × .35 × .27      1572
##   basket:berries         .37 × .32 × .20      1838
##   basket:bread           .41 × .37 × .37      1484
##   market_umbrella        2.27 × 2.27 × 2.32   1517  paints one, two, trim
##   market_stall           1.94 × 1.15 × 1.87   1792  paints one, two, trim, front; whoever sells stands behind it (meta "seller")
##   market_stall:fruit     1.94 × 1.15 × 1.87   4482  apples, pears, oranges, bananas
##   market_stall:bread     1.94 × 1.15 × 1.87   5023  yellow; loaves, rolls, rings of rye bread
##   market_stall:fish      1.94 × 1.15 × 1.87   3789  blue; fish on ice, three on a string
##   market_stall:flowers   1.94 × 1.3 × 1.87    6066  rose; six buckets of flowers
##   handcart               .73 × 1.49 × .59     1748
##   wheelbarrow            .49 × 1.22 × .47      828
##   wheelbarrow:flowers    .50 × 1.22 × .64     1663
##   wagon                  .89 × 2.14 × .73     2422
##   wagon:hay              .89 × 2.15 × 1.05    2942
##   bicycle                .46 × 1.28 × .78     2582  with a basket of flowers
##   flower_bucket          .34 × .32 × .49      1565  tulips
##   flower_pot:1           .26 × .25 × .41      1674  geraniums
##   flower_pot:2           .35 × .33 × .52      1220  lavender
##   flower_pot:3           .25 × .29 × .32      1052  a cat's head with daisies
##   flower_pot:4           .33 × .32 × .69       984  a little round tree
##   pots                   .73 × .53 × .69      3256  three pots of flowers
##   planter_box            1 × .37 × .41        2096  a long box of flowers
##   planter_round          1.61 × 1.59 × 1.21   4297  8 seats; a stone ring of flowers, one sits on its rim
##   fountain               3.13 × 3.14 × 1.71   6243  10 seats; a cat with a fish on its head; moving water, one sits on its rim
##   statue                 1.18 × .92 × 1.56    3698  a rocket cat
##   well                   1.4 × 1.09 × 1.72    4086  roof, bucket and crank
##   notice_board           1.42 × .39 × 1.49     849  with five papers: a cat, a list, a fish, a heart
##   notice_board:blank     1.42 × .39 × 1.49     773  empty papers for pictures of your own; meta "papers": [[middle, turn round z in degrees, size], ...]
##   signpost               .40 × .40 × 1.86      722  only the post: use Props.signpost()
##   mailbox                .28 × .41 × .94       379  a cat's face
##   clock_post             .45 × .35 × 2.23     1172  it shows the real time
##   lamp                   .38 × .37 × 2.68     1016  shines when it is dark there
##   lantern                .16 × .16 × .31       532  its zero is the hook it hangs from; reaches .31 down
##   lantern:wall           .16 × .25 × .33       688  on an arm for a wall: the wall is at z = 0 behind it; reaches .22 down
##   flagpole               1.03 × .36 × 2.85    1469  a red flag with a cat, it waves; other colours: {"flag": [cloth, cat, edge]}
##   flagpole:long          1.74 × .36 × 2.85     917  a long blue and white pennant with two tails; {"flag": [above, middle, below]}
##   pole                   .58 × .58 × 2.66      848  for bunting and lights: they are tied 2.42 m up
##   broom                  .20 × .28 × 1         354  it stands by itself: lean it with tilt
##   ladder                 .40 × .47 × 1.73      830  lean it with tilt
##
## Garden and farm
##   watering_can           .23 × .52 × .36       714
##   spade                  .35 × .32 × .86       486  it stands in the ground; a worm looks on; reaches .09 down
##   rake                   .43 × .26 × 1.14      286  it leans back a little: put a wall behind it
##   hay_fork               .20 × .20 × 1.16      274  it leans back a little: put a wall behind it
##   tool_rack              1.54 × .28 × 1.33    1652  a spade, a rake, a fork, a can, a hat: under a little roof
##   bucket                 .30 × .32 × .25       597  of zinc, empty
##   bucket:water           .30 × .32 × .25       585
##   bucket:milk            .30 × .32 × .25       585
##   beehive                .53 × .56 × .85      1116  bees fly out of it (without: {"bees": false}); paints one, two, three
##   beehive:straw          .44 × .52 × .80      1620  a skep on a stool, with bees
##   beehives               1.93 × .69 × .85     2324  three in a row, bees at the middle one
##   birdhouse              .25 × .25 × .40       538  for a wall or a tree: zero is the middle of its back; reaches .19 down
##   birdhouse:post         .26 × .24 × 1.82      888
##   bird_bath              .53 × .55 × .72       988  two birds bathe in it
##   gnome_cat              .29 × .25 × .59       978  the garden gnome's cousin, with a lantern
##   sundial                .43 × .43 × .81       882
##   rose_arch              1.75 × .77 × 2.27    2256  she walks through it along z; 1.24 wide inside; reaches .07 down
##   bean_poles             1.04 × 1.04 × 1.85   1544
##   row                    1.51 × .51 × .32      524  earth, just sown, 1.5 m long
##   row:cabbage            1.56 × .51 × .26      832
##   row:carrot             1.56 × .51 × .31     1292
##   row:pumpkin            1.51 × .50 × .32     1532
##   row:strawberry         1.54 × .55 × .27     1432
##   compost                1.07 × .94 × .83     1422
##   hay_bale               .88 × .55 × .41       428  2 seats
##   hay_bales              1.73 × .68 × .74     1469  2 seats; three, and a mouse
##   hay_bale:round         1.14 × .92 × 1.03     840  its front is the end where one sees it rolled up
##   haystack               2.2 × 2.48 × 1.68    1046  1 seat; she leans back in it
##   hay_pole               .87 × .77 × 1.86      468  hay that dries on a pole
##   scarecrow              1.2 × .52 × 1.28     1830  with a straw hat and sparrows
##   scarecrow:bare         1.2 × .32 × 1.24     1559  without a hat: hang one at the meta "hat"
##   milk_churn             .35 × .27 × .51       734
##   milk_stand             1.26 × .81 × 1.33    1349  three churns under a roof beside the road
##   trough                 1.25 × .48 × .36      256  empty
##   trough:feed            1.29 × .48 × .53      576
##   coop_ladder            .27 × .99 × .57       360  up to a sill at .55, .96 behind its foot
##   cat_house              1.08 × 1.25 × .93    1452  somebody could live there: meta "inside"
##   line_post              .24 × .54 × 1.59      236  hooks at z ±.22, 1.42 up for Props.washing()
##   wash_basket            .51 × .35 × .23       776
##   clothes_line           2.92 × 1.13 × 1.59   2174  two lines of washing that move in the wind
##
## Camp and shore
##   tent                   1.38 × 2.56 × 1.13    646  closed; for one cat
##   tent:open              1.9 × 3.18 × 1.47    1630  1 seat; one looks in and lies down: a sleeping bag, a lantern, a book
##   tent:tipi              1.64 × 1.65 × 2.03    520  on crossed poles
##   sleeping_bag           .58 × 1.36 × .14      475  1 seat; she lies on it
##   sleeping_bag:rolled    .42 × .23 × .22       552
##   backpack               .47 × .32 × .50      1261
##   kettle_tripod          .97 × 1.1 × 1.36      816  stands over a campfire
##   fire_ring              1.07 × 1.1 × .23      694  burnt down; for a fire use campfire.gd; reaches .06 down
##   chopping_block         1.09 × .77 × .43      540  split logs, no axe
##   net_rack               2.06 × .60 × 1.23    1582  a net that dries, and a boot in it
##   fish_trap              .88 × .55 × .36       888
##   buoy                   .61 × .61 × 1.19      775  zero is the waterline; a gull sits on it; Props.afloat(); reaches .24 down
##   buoys                  .40 × .21 × .79       718  for a wall: zero is the nail; reaches .78 down
##   life_ring              .62 × .10 × .62       496  for a wall: zero is the middle of its back; reaches .31 down
##   life_ring:post         .62 × .22 × 1.47      942
##   oar                    .13 × 1.38 × .02      210  zero is where it lies in the rowlock, its blade toward -Z
##   oars                   .43 × .32 × 1.33      420  two that lean on a wall behind them
##   rowing_boat            1.16 × 2.61 × .60    1350  2 seats; Props.afloat() lays it on the water, .075 deep; metas "oar0", "oar1": its rowlocks, "bow"
##   rowing_boat:oars       1.16 × 2.61 × .60    1770  2 seats; with the oars in it
##   canoe                  .77 × 3.06 × .61     1078  2 seats; with a paddle; Props.afloat(): .05 deep
##   towel                  .67 × 1.45 × .03      212  1 seat; she lies on it; paints one, two, three
##   towel:rolled           .37 × .15 × .15       284
##   parasol                2.22 × 2.22 × 1.84    708  paints one, two, trim
##   sand_castle            1.24 × 1.2 × .74     1339
##   beach_ball             .35 × .36 × .36       252
##   sand_toys              .53 × .43 × .18       477  a bucket, a spade, a sand pie, a starfish
##   beach_spot             2.56 × 2.46 × 1.84   1861  2 seats; two towels, a parasol, toys and a ball
##   surfboards             1.24 × .49 × 1.44     602  two in a rack
##   lighthouse_lamp        .96 × .96 × 1.41     1376  for a tower: its lens turns and shines at night
##
## Play and wonder
##   kite                   .88 × 3.41 × 3.99     464  it flies 3.4 m up toward -Z, on its spool in the ground
##   kite:lying             .70 × 1.44 × .08      316
##   balloons               .78 × .44 × 2.17     1227  six on a stone: a cat, a fish; they nod in the wind
##   ball                   .28 × .28 × .28       354  {"rolls": true}: she can kick it about (beach_ball too)
##   toy_boat               .16 × .42 × .49       232  zero is the waterline; Props.afloat()
##   skittles               .68 × 1.16 × .34     1142  six cats and a ball; {"rolls": true}: to play with, and bigger
##   hoop                   .86 × .58 × .76       504  two, on a stake and on the ground
##   easel                  .62 × .53 × 1.11      470  a rocket over the hills
##   easel:blank            .62 × .54 × 1.11      361  for a picture of your own: meta "picture"
##   telescope              .60 × .63 × 1.05      826  it looks up toward -Z
##   treasure_chest         .70 × .44 × .42      1018  shut; open() lifts its lid ({"open": true}: from the first); the treasure is drawn only then
##   map                    .64 × .48 × .06       264  an island, a dotted way, a red cross
##   map:rolled             .48 × .10 × .12       224
##   globe                  .30 × .39 × .44      1156  for a table; it turns slowly
##   wind_chimes            .21 × .21 × .52       434  zero is the hook; they ring when she runs by; reaches .52 down
##   windmill               .40 × .09 × 1.02      104  of paper, on a stick; it turns; reaches .06 down
##   wind_spinner           .40 × .56 × 1.35      777  a rocket on a stake; its wheel turns; reaches .06 down
##   weather_house          .48 × .24 × .39       954  for a wall: zero is the middle of its back; two cats come out by turns; reaches .16 down
##   chalk:hopscotch        1.12 × 2.77 × .02     400  on level ground; over bumps: Props.chalk()
##   chalk:cat              1.16 × .89 × .02      194
##   chalk:sun              1.11 × 1.11 × .02     184
##   chalk:rocket           1 × 1.15 × .02        168
##   chalk:flower           .91 × .97 × .02       228
##   chalk:fish             1.24 × .64 × .02      194
## [end of the list]

const Clay := preload("res://scripts/clay.gd")
const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Paint := preload("res://scripts/props/paint.gd")
const Melt := preload("res://scripts/props/melt.gd")
const Kit := preload("res://scripts/props/kit.gd")
const Rest := preload("res://scripts/props/rest.gd")
const Swing := preload("res://scripts/props/swing.gd")
const Lit := preload("res://scripts/props/lit.gd")
const Clock := preload("res://scripts/props/clock.gd")
const Fountain := preload("res://scripts/props/fountain.gd")
const Signpost := preload("res://scripts/props/signpost.gd")
const Fence := preload("res://scripts/props/fence.gd")
const Jetty := preload("res://scripts/props/jetty.gd")
const Afloat := preload("res://scripts/props/afloat.gd")
const Skittles := preload("res://scripts/props/skittles.gd")
const Chimes := preload("res://scripts/props/chimes.gd")
const Washing := preload("res://scripts/props/washing.gd")
const Bees := preload("res://scripts/props/bees.gd")
const Beacon := preload("res://scripts/props/beacon.gd")
const Kite := preload("res://scripts/props/kite.gd")
const Chalk := preload("res://scripts/props/chalk.gd")
const Chest := preload("res://scripts/props/chest.gd")
const Turning := preload("res://scripts/props/turning.gd")
const Weather := preload("res://scripts/props/weather.gd")
const Rolling := preload("res://scripts/props/rolling.gd")
const Cloth := preload("res://scripts/cloth.gd")

## All the names, in groups.
const GROUPS := {
	"Sitting and eating": ["bench", "bench:cat", "bench:log", "picnic_table", "picnic_table:cloth", "picnic_table:laid", "cafe_table", "cafe_table:cloth", "cafe_chair", "cafe_set", "cafe_set:cake",
			"stool", "deck_chair", "hammock", "swing_seat", "blanket", "blanket:small", "blanket:big", "blanket:striped", "blanket:striped_small", "blanket:striped_big", "picnic",
			"picnic_basket", "picnic_basket:open", "thermos", "cup", "cups", "plate", "plates", "cushion", "cushion:cat", "tablecloth", "tablecloth:long", "tablecloth:round"],
	"Food": ["bread", "cheese", "buns", "cake", "strawberry_cake", "pie", "pancakes", "cookies", "sandwiches", "jam", "juice", "teapot", "honey", "apple", "apples",
			"pear", "pears", "berries", "watermelon", "ice_cream", "ice_cream_cone", "sausage", "marshmallow", "eggs", "carrots", "pumpkin", "pumpkins", "cabbage", "cabbages", "tea", "breakfast"],
	# (herkut) One portion of every good thing in treats.gd; treat_models.gd says how she holds each.
	"One portion": ["bun", "cinnamon_bun", "bread:small", "sandwich", "cookie", "star_cookie", "pancake", "strawberry_cake:slice", "blueberry_pie", "carrot_cake", "pizza", "ice_cream:vanilla",
			"ice_cream_strawberry", "ice_cream_blueberry", "juice:glass", "cocoa", "milk", "sausage:short", "marshmallow:short", "apple:red", "strawberry", "blueberry", "lingonberry", "raspberry", "carrot", "pea",
			"egg", "flour", "sunflower", "wool", "bouquet"],
	"Market and village": ["barrel", "barrel:apples", "barrel:water", "barrels", "crate", "crate:apples", "crate:fish", "crate:cabbages", "crate:bottles", "crates", "sack", "sack:flour",
			"sack:grain", "sacks", "basket", "basket:apples", "basket:berries", "basket:bread", "market_umbrella", "market_stall", "market_stall:fruit", "market_stall:bread", "market_stall:fish", "market_stall:flowers", "handcart", "wheelbarrow",
			"wheelbarrow:flowers", "wagon", "wagon:hay", "bicycle", "flower_bucket", "flower_pot:1", "flower_pot:2", "flower_pot:3", "flower_pot:4", "pots", "planter_box",
			"planter_round", "fountain", "statue", "well", "notice_board", "notice_board:blank", "signpost", "mailbox", "clock_post", "lamp", "lantern", "lantern:wall", "flagpole", "flagpole:long",
			"pole", "broom", "ladder"],
	"Garden and farm": ["watering_can", "spade", "rake", "hay_fork", "tool_rack", "bucket", "bucket:water", "bucket:milk", "beehive", "beehive:straw", "beehives", "birdhouse", "birdhouse:post", "bird_bath",
			"gnome_cat", "sundial", "rose_arch", "bean_poles", "row", "row:cabbage", "row:carrot", "row:pumpkin", "row:strawberry", "compost", "hay_bale", "hay_bales", "hay_bale:round", "haystack", "hay_pole",
			"scarecrow", "scarecrow:bare", "milk_churn", "milk_stand", "trough", "trough:feed", "coop_ladder", "cat_house", "line_post", "wash_basket", "clothes_line"],
	"Camp and shore": ["tent", "tent:open", "tent:tipi", "sleeping_bag", "sleeping_bag:rolled", "backpack", "kettle_tripod", "fire_ring", "chopping_block", "net_rack", "fish_trap", "buoy", "buoys",
			"life_ring", "life_ring:post", "oar", "oars", "rowing_boat", "rowing_boat:oars", "canoe", "towel", "towel:rolled", "parasol", "sand_castle", "beach_ball", "sand_toys", "beach_spot", "surfboards", "lighthouse_lamp"],
	"Play and wonder": ["kite", "kite:lying", "balloons", "ball", "toy_boat", "skittles", "hoop", "easel", "easel:blank", "telescope", "treasure_chest", "map", "map:rolled", "globe", "wind_chimes", "windmill",
			"wind_spinner", "weather_house", "chalk:hopscotch", "chalk:cat", "chalk:sun", "chalk:rocket", "chalk:flower", "chalk:fish"],
}

## Things that are made of others, sewn into one: [name, where, turn in degrees, colours, words of kit.gd such as "tilt"].
## (Names that are not in GROUPS, "stall_sign:fish" for instance, are models that only serve here.)
const SETS := {
	"cafe_set": [["cafe_table", Vector3.ZERO, 0.0], ["cafe_chair", Vector3(-0.56, 0.0, 0.10), -82.0], ["cafe_chair", Vector3(0.54, 0.0, -0.16), 72.0],
			["cups", Vector3(0.02, 0.521, 0.02), 40.0]],
	"cafe_set:cake": [["cafe_table:cloth", Vector3.ZERO, 0.0], ["cafe_chair", Vector3(-0.57, 0.0, 0.06), -96.0], ["cafe_chair", Vector3(0.55, 0.0, 0.14), 104.0],
			["cake", Vector3(0.03, 0.527, 0.09), 8.0], ["teapot", Vector3(-0.13, 0.527, -0.14), 120.0], ["cup", Vector3(0.16, 0.527, -0.17), -30.0]],
	"picnic_table:laid": [["picnic_table:cloth", Vector3.ZERO, 0.0], ["strawberry_cake", Vector3(-0.05, 0.531, 0.02), -10.0], ["juice", Vector3(-0.42, 0.531, 0.06), 150.0],
			["cookies", Vector3(0.40, 0.531, 0.06), 0.0], ["cups", Vector3(0.36, 0.531, -0.20), 70.0], ["plates", Vector3(-0.42, 0.531, -0.17), 0.0]],
	"picnic": [["blanket:striped_big", Vector3.ZERO, 0.0], ["strawberry_cake", Vector3(-0.08, 0.022, 0.03), 0.0], ["picnic_basket:open", Vector3(0.83, 0.018, 0.02), 64.0],
			["thermos", Vector3(-0.90, 0.016, 0.10), 40.0], ["cups", Vector3(-0.86, 0.018, -0.12), 80.0], ["sandwiches", Vector3(-0.10, 0.026, -0.42), 20.0],
			["watermelon", Vector3(-0.06, 0.018, 0.52), 170.0]],
	"tea": [["teapot", Vector3(-0.09, 0.0, 0.03), 118.0], ["cups", Vector3(-0.02, 0.0, -0.17), 10.0], ["cookies", Vector3(0.18, 0.0, 0.05), 0.0]],
	"breakfast": [["bread", Vector3(-0.02, 0.0, 0.10), 12.0], ["cheese", Vector3(0.28, 0.0, -0.12), -30.0], ["jam", Vector3(0.02, 0.0, -0.17), 15.0], ["juice", Vector3(-0.26, 0.0, -0.13), 160.0]],
	"crates": [["crate", Vector3(0.0, 0.0, 0.06), 5.0], ["crate:apples", Vector3(0.02, 0.233, 0.05), -8.0], ["crate:bottles", Vector3(0.53, 0.0, 0.0), 21.0], ["crate", Vector3(-0.295, 0.230, -0.01), 6.0, {}, {"tilt": Vector3(0.0, 0.0, 78.0)}]],
	"barrels": [["barrel", Vector3(-0.31, 0.0, 0.14), 20.0], ["barrel:apples", Vector3(0.27, 0.0, 0.10), -15.0], ["barrel", Vector3(0.36, 0.262, -0.45), 14.0, {}, {"tilt": Vector3(0.0, 0.0, 90.0)}]],
	"sacks": [["sack", Vector3(-0.18, 0.0, 0.09), 15.0], ["sack", Vector3(0.18, 0.0, 0.12), -50.0, {}, {"tilt": Vector3(0.0, 0.0, 7.0), "size": 0.93}], ["sack:grain", Vector3(0.03, 0.0, -0.25), 10.0]],
	"pots": [["flower_pot:4", Vector3(0.02, 0.0, 0.13), 0.0], ["flower_pot:2", Vector3(-0.24, 0.0, -0.06), 30.0], ["flower_pot:3", Vector3(0.21, 0.0, -0.11), 8.0]],
	"bucket:water": [["bucket:full", Vector3.ZERO, 0.0, {"in": [Color("5cb5a6"), Color("37897f")], "shine": [Color("cdeedd"), Color("8fcbbb")]}]],
	"bucket:milk": [["bucket:full", Vector3.ZERO, 0.0, {"in": Pal.WHITE, "shine": [Color("ffffff"), Color("f4efd2")]}]],
	"beehives": [["beehive", Vector3(-0.66, 0.0, 0.05), 9.0, {}, {"how": {"bees": false}}], ["beehive", Vector3(0.0, 0.0, -0.03), -3.0, {"one": Pal.ROSE, "two": Pal.WHITE, "three": Pal.LEAF}],
			["beehive", Vector3(0.66, 0.0, 0.07), -11.0, {"one": Pal.DENIM, "two": Pal.YELLOW, "three": Pal.WHITE}, {"how": {"bees": false}}]],
	"clothes_line": [["line_post", Vector3(-1.34, 0.0, 0.0), 0.0], ["line_post", Vector3(1.34, 0.0, 0.0), 180.0], ["wash_basket", Vector3(0.52, 0.0, -0.66), -24.0]],
	"rowing_boat:oars": [["rowing_boat", Vector3.ZERO, 0.0], ["oar", Vector3(0.17, 0.335, -0.30), 4.0, {}, {"tilt": Vector3(-2.0, 0.0, 0.0)}], ["oar", Vector3(-0.17, 0.335, -0.28), -5.0, {}, {"tilt": Vector3(-2.0, 0.0, 0.0)}]],
	"beach_spot": [["towel", Vector3(-0.52, 0.0, 0.05), 5.0], ["towel", Vector3(0.50, 0.0, -0.02), -8.0, {"one": Pal.ROSE, "three": Pal.LEAF}], ["parasol", Vector3(0.02, 0.0, 0.52), 20.0],
			["sand_toys", Vector3(-0.02, 0.0, -0.72), 10.0], ["beach_ball", Vector3(1.10, 0.0, -0.55), 0.0]],
	"market_stall": [["stall:bare", Vector3.ZERO, 0.0], ["stall_sign:heart", Vector3.ZERO, 0.0]],
	"market_stall:fruit": [["stall:bare", Vector3.ZERO, 0.0, {"trim": Pal.YELLOW}], ["stall_sign:apple", Vector3.ZERO, 0.0], ["stall_load:fruit", Vector3.ZERO, 0.0]],
	"market_stall:bread": [["stall:bare", Vector3.ZERO, 0.0, {"one": Pal.YELLOW, "trim": Pal.RED, "front": Pal.WOOD}], ["stall_sign:bread", Vector3.ZERO, 0.0],
			["stall_load:bread", Vector3.ZERO, 0.0]],
	"market_stall:fish": [["stall:bare", Vector3.ZERO, 0.0, {"one": Pal.DENIM, "trim": Pal.RED, "front": Pal.CREAM}], ["stall_sign:fish", Vector3.ZERO, 0.0],
			["stall_load:fish", Vector3.ZERO, 0.0]],
	"market_stall:flowers": [["stall:bare", Vector3.ZERO, 0.0, {"one": Pal.ROSE, "trim": Pal.LEAF, "front": Pal.GRASS}], ["stall_sign:flower", Vector3.ZERO, 0.0],
			["stall_load:flowers", Vector3.ZERO, 0.0]],
}

## How the sets and what is made of more than one model are called in models/.
const SAME := {"hammock": "prop_hammock", "swing_seat": "prop_swing_seat", "lantern:wall": "prop_lantern_wall", "flagpole:long": "prop_flagpole", "signpost": "prop_signpost", "kite": "prop_kite_peg",
		"chalk:hopscotch": "prop_chalk", "chalk:cat": "prop_chalk", "chalk:sun": "prop_chalk", "chalk:rocket": "prop_chalk", "chalk:flower": "prop_chalk", "chalk:fish": "prop_chalk"}

## The poses of those one does not sit on (what has the mark "floor" is for sitting on the ground).
const POSES := {"deck_chair": "recline", "haystack": "recline", "tent:open": "lie", "sleeping_bag": "lie", "towel": "lie"}
## Places of a thing that its node tells as metas (a Vector3 in its frame).
const PLACES := ["top", "seller", "hat", "inside", "oar0", "oar1", "bow", "eye"]


## The names of all things, or of those of one group.
static func list(group := "") -> PackedStringArray:
	var all := PackedStringArray()
	for called: String in GROUPS:
		if group == "" or called == group:
			all.append_array(PackedStringArray(GROUPS[called]))
	return all


# ------------------------------------------------------------ making

## A thing, ready to stand on the ground. `colors`: other paints for it, by name (see paints()).
## `how`: "rests": false (nobody can sit on it), "solid": false (she walks through it), "rolls": true (a ball or skittles to play with),
## "lit": true or false (lamps: always, never; else they look whether it is dark), or "painted" (no real light, its pool is
## painted on the ground: for a place with many lamps; the browser does so anyway).
static func make(what: String, colors := {}, how := {}) -> Node3D:
	if what == "skittles" and how.get("rolls", false):
		var game := Skittles.new()
		game.name = "Skittles"
		game.set_up(colors)
		return game
	var node: Node3D = Chest.new() if what == "treasure_chest" else (Rolling.new() if what in ["ball", "beach_ball"] and how.get("rolls", false) else Node3D.new())
	node.name = what.replace(":", "_").to_pascal_case()
	if SETS.has(what):
		for part: Array in SETS[what]:
			var more: Dictionary = part[4] if part.size() > 4 else {}
			var one := make(part[0], _of_part(part, colors), how.merged(more.get("how", {}), true))
			one.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(part[2])) * Kit.tilted(more) * Basis.from_scale(Vector3.ONE * float(more.get("size", 1.0))), part[1])
			node.add_child(one)
			for word: String in PLACES:
				if one.has_meta(word) and not node.has_meta(word):
					node.set_meta(word, one.transform * (one.get_meta(word) as Vector3))
		Melt.melt(node)
		for child in node.get_children():
			if child is MeshInstance3D:
				_seen(child)
		if what == "clothes_line":
			node.add_child(Washing.hang(Vector3(-1.34, 1.415, -0.22), Vector3(1.34, 1.415, -0.22), 0.13, ["shirt", "sheet", "socks", "trousers"]))
			node.add_child(Washing.hang(Vector3(-1.34, 1.415, 0.22), Vector3(1.34, 1.415, 0.22), 0.13, ["towel", "dress", "cloth", "shirt", "socks"]))
		return node
	var called := model(what)
	var marks: Dictionary = Clay.mesh(called).get_meta("marks")
	if what == "kite" and not how.get("peg", true):
		node.add_child(Kite.fly(Vector3.ZERO, colors.get("cloth", [])))
		return node
	var skin := _skin(node, called, colors)
	for word: String in PLACES:
		if marks.has(word):
			node.set_meta(word, _spot(marks[word]))
	if marks.has("paper0"):
		node.set_meta("papers", range(12).filter(func(k: int) -> bool: return marks.has("paper%d" % k)).map(
				func(k: int) -> Array: return [_spot(marks["paper%d" % k]), marks["paper%d" % k][3], Vector2(marks["paper%d" % k][4], marks["paper%d" % k][5])]))
	if how.get("solid", true):
		_solids(node, marks)
	match what:
		"hammock":
			_swing(node, "prop_hammock_net", _spot(marks["net"]), Vector3.RIGHT, 0.17, 3.1, "hammock", colors, how)
		"swing_seat":
			_swing(node, "prop_swing_bench", _spot(marks["bench"]), Vector3.RIGHT, 0.24, 2.6, "swing", colors, how)
		"lamp", "lantern":
			_light(node, _spot(marks["light"]), how, 3.9 if what == "lamp" else 3.2, what == "lamp")
		"lantern:wall":
			var hook := _spot(marks["hook"])
			_skin(node, "prop_lantern", colors).position = hook
			_light(node, hook + _spot(Clay.mesh("prop_lantern").get_meta("marks")["light"]), how, 3.2)
			Melt.melt(node)
		"flagpole", "flagpole:long":
			var flag := Cloth.flag("long" if what == "flagpole:long" else "cat", colors.get("flag", []))
			flag.position = _spot(marks["flag"])
			node.add_child(flag)
		"clock_post":
			var hands := Clock.new()
			hands.face = marks["clock"]
			node.add_child(hands)
		"fountain":
			node.add_child(Fountain.new())
		"beehive", "beehive:straw":
			if how.get("bees", true):
				node.add_child(Bees.swarm(_spot(marks["bees"])))
		"lighthouse_lamp":
			var lens := Beacon.new()
			lens.name = "Lens"
			lens.position = _spot(marks["lens"])
			lens.colors = _glassy("prop_beacon_lens", {})
			node.add_child(lens)
			_light(node, _spot(marks["light"]), how, 4.2)
		"kite":
			node.add_child(Kite.fly(Vector3(0.0, 0.20, -0.03), colors.get("cloth", [])))
		"treasure_chest":
			var lid := Node3D.new()
			lid.name = "Lid"
			lid.position = _spot(marks["hinge"])
			lid.set_meta("keep", true)
			_skin(lid, "prop_treasure_chest_lid", colors)
			node.add_child(lid)
			node.lid = lid
			node.treasure = _skin(node, "prop_treasure", {})
			node.treasure.set_meta("keep", true)
			node.full = how.get("full", true)
			if how.get("open", false):
				node.open(true)
		"globe":
			var ball := _turning(node, "prop_globe_ball", _spot(marks["ball"]), Vector3.UP, 0.22, 0.0, colors)
			ball.rotation_degrees.x = marks["ball"][3]
		"windmill":
			_turning(node, "prop_windmill_wheel", _spot(marks["axle"]), Vector3.BACK, 2.7, 1.0, colors)
		"wind_spinner":
			_turning(node, "prop_spinner_wheel", _spot(marks["axle"]), Vector3.BACK, 3.4, 1.0, colors)
		"wind_chimes":
			node.add_child(Chimes.of(skin))
		"weather_house":
			var cats := Weather.new()
			cats.name = "Cats"
			cats.position = _spot(marks["turn"])
			_skin(cats, "prop_weather_cats", colors)
			node.add_child(cats)
		"easel", "easel:blank":
			var m: Array = marks["picture"]
			node.set_meta("picture", [Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, deg_to_rad(-m[3])), _spot(m)), Vector2(m[4], m[5])])
		"ball", "beach_ball":
			if how.get("rolls", false):
				var core := Node3D.new()
				core.position.y = marks["ball"][0]
				core.set_meta("keep", true)
				node.add_child(core)
				skin.reparent(core, false)
				skin.position.y = -core.position.y
				node.shape = core
				node.wide = marks["ball"][0]
	if what.begins_with("chalk:"):
		var name_ := what.get_slice(":", 1)
		skin.position = Vector3(Chalk.reach(name_) * (0.42 if name_ == "hopscotch" else 0.85), 0.0, 0.28)
		node.add_child(Chalk.draw(name_))
	if how.get("rests", true):
		var places := seats_of(called)
		if not places.is_empty():
			var pose := "sit"
			if marks.has("floor"):
				pose = "floor"
			elif POSES.has(what):
				pose = POSES[what]
			rest(node, pose, places)
	return node


## The name of its (main) model in models/.
static func model(what: String) -> String:
	return SAME.get(what, "prop_" + what.replace(":", "_"))


## The names of its paints, for `colors`.
static func paints(what: String) -> PackedStringArray:
	var names := PackedStringArray()
	for part: Array in SETS.get(what, [[what]]):
		for slot: Array in Clay.mesh(model(part[0])).get_meta("paints"):
			if not names.has(slot[0]):
				names.append(slot[0])
	return names


## [mesh, material] for planting many with planting.gd.
static func clay(what: String, colors := {}) -> Array:
	if SETS.has(what):
		var whole := make(what, colors, {"rests": false, "solid": false, "lit": false})
		var skin: MeshInstance3D = whole.find_children("*", "MeshInstance3D", true, false)[0]
		var both := [skin.mesh, skin.material_override]
		whole.free()
		return both
	return [Clay.mesh(model(what)), Paint.of(model(what), _glassy(model(what), colors))]


## How far it reaches from its middle, in metres: for world.note_thing(), and to keep things apart.
static func radius(what: String) -> float:
	if what.begins_with("chalk:"):
		return Chalk.reach(what.get_slice(":", 1))
	if SETS.has(what):
		var far := 0.0
		for part: Array in SETS[what]:
			var off := Vector2(part[1].x, part[1].z).length()
			far = maxf(far, off + radius(part[0]) * (0.8 if off > 0.05 else 1.0))
		return far
	var shape := Clay.mesh(model(what))
	var marks: Dictionary = shape.get_meta("marks")
	if marks.has("radius"):
		return marks["radius"][0]
	var size := shape.get_aabb().size
	return maxf(size.x, size.z) * 0.5


## Gives a node of your own a place to sit or lie, as the benches of the kit have. `pose`: "sit", "floor" (on
## the ground, legs ahead), "recline" (a deck chair), "lie" (on her back), "hammock", "swing". `seats`: [[place, turn
## in degrees], ...] in the node's frame: the middle of the surface she sits on, and she looks along -Z of it, turned.
## For lying she looks along her own feet. Gives the interactable: its `taken`
## tells which seats a cat has, `sat` and `rose` tell when she comes and goes, get_up() ends it.
static func rest(node: Node3D, pose := "sit", seats := []) -> Rest:
	var place := Rest.new()
	place.name = "Rest"
	place.pose = pose
	place.seats = seats if not seats.is_empty() else [[Vector3.ZERO, 0.0]]
	node.add_child(place)
	return place


## Gives a node of your own the light of a lamp where it is dark: a glow round `at` (a place in its frame) and a pool of light
## on the ground, for what is within `reach` metres. `how`: "lit" as in make(). The pool is made for the place where the node
## is when it comes into the world, so this is for things that stand still.
static func shine(node: Node3D, at: Vector3, reach := 3.2, how := {}) -> void:
	_light(node, at, how, reach)


## Sews all still things of the kit under `node` into one: a shelf full of things for one draw.
static func melt(node: Node3D) -> void:
	Melt.melt(node)


## For furnishing a whole place: see scripts/props/kit.gd.
static func start(world: Node3D) -> Kit:
	return Kit.new(world, make, radius)


# ------------------------------------------------------------ strings, fences, signs

## Little flags on a rope between two points, see cloth.gd. `colors`: up to six [lit, shade] pairs.
static func bunting(from: Vector3, to: Vector3, sag := 0.4, colors := []) -> Node3D:
	return Cloth.bunting(from, to, sag, colors)


## Paper lanterns on a rope between two points. They shine when it is dark. `how`: "lit" as in make().
static func lights(from: Vector3, to: Vector3, sag := 0.5, colors := [], how := {}) -> Node3D:
	return Cloth.lights(from, to, sag, colors, Vector3.ZERO, how)


## A signpost with one to four arms: [["Maatila", dir], ...]. Each points to its place.
static func signpost(places: Array) -> Node3D:
	var post := Signpost.new()
	post.name = "Signpost"
	post.places = places.slice(0, 4)
	_solids(post, Clay.mesh("prop_signpost").get_meta("marks"))
	return post


## Lays a fence along a chain of places and adds it to the world. `kind`: "picket", "rail", "log", "stone" or
## "woven". `gates`: places (dirs) near the fence, or the numbers of its legs, where there shall be a gate.
static func fence(world: Node3D, kind: String, dirs: Array, gates := [], colors := {}) -> Node3D:
	return Fence.lay(world, kind, dirs, gates, colors)


## Washing on a line between two points: a sheet, shirts, socks, trousers with a hole for the tail ... as much as goes there.
## It moves in the wind. `what`: some of "sheet", "shirt", "socks", "trousers", "towel", "dress", "cloth", in their order.
static func washing(from: Vector3, to: Vector3, sag := 0.22, what := []) -> Node3D:
	return Washing.hang(from, to, sag, what)


## A jetty: planks on posts from the shore out over the water, and it is added to the world. It follows the bank down, stands
## .32 m over the water, and she can leap out of the water onto it. `from`: a place on land, or several for a jetty with bends;
## `to`: the middle of its round end, or a place on another shore, and it is a footbridge. `how`: "head": radius of the round end (0: none),
## "ropes": false, "ladder": false or true, "rests": false (no seats at its edge), "high", "colors" (paints of "jetty:1").
## It gives a node with spot(metres from the shore, metres to the right, turn) and end(): places for things on its planks.
static func jetty(world: Node3D, from: Variant, to: Vector3, width := 1.4, how := {}) -> Node3D:
	return Jetty.lay(world, from, to, width, how)


## Lays a boat, a buoy or a toy on the water at `dir` (.3 m deep or more), its front toward `toward`: it rolls and nods there, dips when she steps in,
## and is added to the world. `how`: the words of make(), and "tie": a rope from its bow to this point of the world, or to the nearest post
## of this jetty. "colors": other paints. It gives a node; the boat itself is its `thing`.
static func afloat(world: Node3D, what: String, dir: Vector3, toward: Vector3, how := {}) -> Node3D:
	var node := Afloat.new()
	node.name = "Afloat"
	var thing := make(what, how.get("colors", {}), how)
	var tie: Variant = how.get("tie")
	var post := Vector3.INF
	if tie is Vector3:
		post = tie
	elif tie is Node3D:
		post = tie.post_near(dir.normalized() * float(world.planet.water_level))
	world.add_child(node)
	node.lay(world, thing, what, dir.normalized(), toward, post)
	var horizon: Node = world.get("horizon")
	if horizon != null:
		horizon.watch(node, dir.normalized(), maxf(radius(what), 0.5), 1.3, true)
	if world.has_method("note_thing"):
		world.note_thing(dir, radius(what) + 0.3)
	return node


## A drawing of chalk on the ground, over all its bumps, added to the world: "hopscotch" (2.8 m long, away from whoever looks `toward`),
## "cat", "sun", "rocket", "flower", "fish" (about a metre).
static func chalk(world: Node3D, what: String, dir: Vector3, toward: Vector3, size := 1.0) -> Node3D:
	var drawing := Chalk.on_ground(world, what, dir, toward, size)
	world.add_child(drawing)
	return drawing


# ------------------------------------------------------------ parts

static func _spot(at: Array) -> Vector3:
	return Vector3(at[0], at[1], at[2])


## Glass shines by itself when it is dark.
static func _glassy(called: String, colors: Dictionary) -> Dictionary:
	var out := colors
	for slot: Array in Clay.mesh(called).get_meta("paints"):
		if slot[0] in ["glass", "flame"]:
			if out == colors:
				out = colors.duplicate()
			var pair: Array = colors.get(slot[0], [Color(String(slot[1])), Color(String(slot[2]))])
			out[slot[0]] = Paint.glass(pair[0], pair[1])
	return out


## The colours for one part of a set: its own, changed by those that were asked for (by the name of a paint for
## all parts, or {"cafe_chair": {...}} for one of them).
static func _of_part(part: Array, colors: Dictionary) -> Dictionary:
	var own: Dictionary = (part[3] as Dictionary).duplicate() if part.size() > 3 else {}
	for word: String in colors:
		if colors[word] is Array:
			own[word] = colors[word]
	own.merge(colors.get(part[0], {}), true)
	return own


static func _skin(node: Node3D, called: String, colors: Dictionary) -> MeshInstance3D:
	var shape := MeshInstance3D.new()
	shape.mesh = Clay.mesh(called)
	shape.material_override = Paint.of(called, _glassy(called, colors))
	_seen(shape)
	node.add_child(shape)
	return shape


## Small things are not drawn from far away, and very small ones throw no shadow.
static func _seen(shape: MeshInstance3D) -> void:
	var size := shape.mesh.get_aabb().size
	var most := maxf(size.x, maxf(size.y, size.z))
	shape.visibility_range_end = 26.0 if most < 0.35 else (42.0 if most < 1.0 else (70.0 if most < 2.2 else 130.0))
	if most < 0.2:
		shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## What she walks into. Low and thin things stop her but not the camera.
static func _solids(node: Node3D, marks: Dictionary) -> void:
	var body: StaticBody3D
	var high := 0.0
	var wide := 0.0
	for word: String in marks:
		var m: Array = marks[word]
		var solid := CollisionShape3D.new()
		if word.begins_with("box") and m.size() == 7:
			var box := BoxShape3D.new()
			box.size = Vector3(m[3], m[4], m[5])
			solid.shape = box
			solid.position = _spot(m)
			solid.rotation_degrees.y = m[6]
			high = maxf(high, float(m[1]) + float(m[4]) * 0.5)
			wide = maxf(wide, maxf(m[3], m[5]))
		elif word.begins_with("post") and m.size() == 5:
			var post := CylinderShape3D.new()
			post.radius = m[3]
			post.height = m[4]
			solid.shape = post
			solid.position = _spot(m) + Vector3(0.0, float(m[4]) * 0.5, 0.0)
			high = maxf(high, float(m[1]) + float(m[4]))
			wide = maxf(wide, float(m[3]) * 2.0)
		else:
			solid.free()
			continue
		if body == null:
			body = StaticBody3D.new()
			body.name = "Solid"
		body.add_child(solid)
	if body == null:
		return
	body.collision_layer = 1 if high > 1.15 and wide > 0.9 and not marks.has("tall") else 4
	body.collision_mask = 0
	node.add_child(body)


## Where one sits on a model: [[place, turn], ...].
static func seats_of(called: String) -> Array:
	var places := []
	var marks: Dictionary = Clay.mesh(called).get_meta("marks")
	for k in 12:
		if marks.has("seat%d" % k):
			var m: Array = marks["seat%d" % k]
			places.append([_spot(m), float(m[3])])
	return places


static func _swing(node: Node3D, called: String, at: Vector3, axis: Vector3, far: float, seconds: float, pose: String, colors: Dictionary, how: Dictionary) -> void:
	var swing := Swing.new()
	swing.name = "Swing"
	swing.position = at
	swing.axis = axis
	swing.far = far
	swing.seconds = seconds
	_skin(swing, called, colors)
	if how.get("rests", true):
		swing.rest = rest(swing, pose, seats_of(called))
	else:
		swing.set_script(null)
	node.add_child(swing)


## A part that turns by itself.
static func _turning(node: Node3D, called: String, at: Vector3, axis: Vector3, pace: float, gusts: float, colors: Dictionary) -> Node3D:
	var wheel := Turning.new()
	wheel.name = "Turning"
	wheel.position = at
	wheel.axis = axis
	wheel.pace = pace
	wheel.gusts = gusts
	_skin(wheel, called, colors)
	node.add_child(wheel)
	return wheel


static func _light(node: Node3D, at: Vector3, how: Dictionary, reach: float, stands := false) -> void:
	var light := Lit.new()
	light.name = "Light"
	if how.get("lit") is String:
		light.paints = true
	elif how.has("lit"):
		light.when = "on" if how["lit"] else "off"
	light.lamps = [at] as Array[Vector3]
	light.halos = [at] as Array[Vector3]
	light.reach = reach
	if stands:
		light.foot = 0.0
	node.add_child(light)


# ------------------------------------------------------------ for the studio

## How big a thing is, as it is made.
static func size(what: String) -> AABB:
	var thing := make(what, {}, {"rests": false})
	var box := _room(thing, Transform3D.IDENTITY)
	thing.free()
	return box


## Prints all things with their sizes: the list at the top of this file is made from it.
##   gd.sh studio AREA list --make=res://scripts/props.gd:report
static func report() -> Dictionary:
	for group: String in GROUPS:
		for what: String in GROUPS[group]:
			var box := size(what)
			var draws := [0, 0]
			var thing := make(what)
			_count(thing, draws)
			var places := 0
			for place: Node in thing.find_children("*", "", true, false):
				if place is Rest:
					places += (place as Rest).seats.size()
			print("PROP|%s|%s|%.2f|%.2f|%.2f|%.2f|%d|%d|%d|%.2f|%s" % [group, what, box.size.x, box.size.z, box.end.y, box.position.y, places,
					draws[0], draws[1], radius(what), ",".join(paints(what))])
			thing.free()
	return {"nothing": Node3D.new()}


## Adds up what is drawn now: [draws, triangles].
static func _count(node: Node, sum: Array) -> void:
	if node is Node3D and not (node as Node3D).visible:
		return
	if node is MeshInstance3D and node.mesh != null:
		for k in node.mesh.get_surface_count():
			sum[0] += 1
			sum[1] += node.mesh.surface_get_array_index_len(k) / 3
	for child in node.get_children():
		_count(child, sum)


## For the studio: each thing on a little lawn of its own, seen a little from above.
##   gd.sh studio AREA NAME --make=res://scripts/props.gd:sample --with=bench,barrel --row [--tip=20] [--turn=145]
## "@1:0" stands for the first 24 things of the second group, "@between" for the fences and strings, "girl" for herself, to compare; --names gives every thing the same room, whatever its size, with its name
## and its measures under it (the sheet of everything: see models/props_list.py), --fit the same without words. --child: she stands beside each of them.
static func sample(a := "", b := "", c := "", d := "", e := "", f := "", g := "", h := "", i := "", j := "", k := "", l := "",
		m := "", n := "", o := "", p := "", q := "", r := "", s := "", t := "", u := "", v := "", w := "", x := "") -> Dictionary:
	var words := {}
	for arg in OS.get_cmdline_user_args():
		var parts := String(arg).trim_prefix("--").split("=", true, 1)
		words[parts[0]] = parts[1] if parts.size() > 1 else ""
	var made := {}
	var wanted: Array = [a, b, c, d, e, f, g, h, i, j, k, l, m, n, o, p, q, r, s, t, u, v, w, x]
	if a == "@between":
		wanted = []
		for kind: String in Fence.KINDS:
			wanted.append("fence:" + kind)
		wanted.append_array(["bunting", "lights"])
	elif a.begins_with("@"):
		var page := a.trim_prefix("@").split(":")
		var from := int(page[1]) * 24 if page.size() > 1 else 0
		wanted = (GROUPS.values()[int(page[0])] as Array).slice(from, from + 24)
	for what: String in wanted:
		if what == "":
			continue
		var thing: Node3D
		if what == "signpost":
			thing = signpost([["Kylä", Vector3(0.9, 0.0, -1.0)], ["Maatila", Vector3(-1.0, 0.0, 0.35)], ["Kalaranta", Vector3(1.0, 0.0, 0.25)]])
		elif what == "girl":
			thing = load("res://scripts/girl.gd").new()
		elif what.begins_with("fence:"):
			thing = Fence.sample(what.trim_prefix("fence:"))
		elif what in ["bunting", "lights"]:
			thing = Node3D.new()
			for side: float in [-1.0, 1.0]:
				var pole := make("pole")
				pole.position.x = side * 1.5
				thing.add_child(pole)
			var ends := [Vector3(-1.5, 2.42, 0.0), Vector3(1.5, 2.42, 0.0)]
			thing.add_child(bunting(ends[0], ends[1], 0.4) if what == "bunting" else lights(ends[0], ends[1], 0.4))
		elif what.begins_with("fence_") or what.begins_with("paper_lantern") or what in ["paper_boat", "signpost_arm"]:
			thing = Node3D.new()
			_skin(thing, "prop_" + what, {})
		else:
			thing = make(what)
			for part in thing.find_children("*", "Node3D", true, false):
				if part is Beacon:
					part.beams = false
		if not words.has("row"):
			made[what] = thing
			continue
		var turn := deg_to_rad(float(words.get("turn", "145")))
		var holder := Node3D.new()
		var tipped := Node3D.new()
		tipped.basis = Basis(Vector3.UP, -turn) * Basis(Vector3.RIGHT, deg_to_rad(float(words.get("tip", "22")))) * Basis(Vector3.UP, turn)
		holder.add_child(tipped)
		tipped.add_child(thing)
		var box := _room(thing, Transform3D.IDENTITY)
		if box.size == Vector3.ZERO:
			box = AABB(Vector3(-0.55, 0.0, -0.55), Vector3(1.1, 1.45, 1.1))      # (a signpost: it gets its arms when it stands in the world)
		if words.has("names") or words.has("fit"):
			thing.position -= Vector3(box.get_center().x, 0.0, box.get_center().z)
			box.position -= Vector3(box.get_center().x, 0.0, box.get_center().z)
		var child: Node3D
		if words.has("child"):
			# The child beside it, a step to the left in the picture and turned a little toward the thing.
			child = load("res://scripts/girl.gd").new()
			var left := Basis(Vector3.UP, -turn) * Vector3.LEFT
			var room := absf(left.x) * box.size.x * 0.5 + absf(left.z) * box.size.z * 0.5 + 0.34
			child.transform = Transform3D(Basis(Vector3.UP, PI - turn - 0.5), left * room)
			tipped.add_child(child)
			thing.position -= left * room * 0.4
			child.position -= left * room * 0.4
			box = box.merge(AABB(child.position - Vector3(0.24, 0.0, 0.24), Vector3(0.48, 1.16, 0.48)))
		var wide := maxf(maxf(absf(box.position.x), absf(box.end.x)), maxf(absf(box.position.z), absf(box.end.z)))
		thing.position.y = maxf(-box.position.y, 0.0) if box.position.y < -0.05 else 0.0
		tipped.position.y = wide * 0.4
		if not words.has("shade"):
			var lawn := MeshInstance3D.new()
			var disc := CylinderMesh.new()
			disc.top_radius = wide * 1.15
			disc.bottom_radius = wide * 1.12
			disc.height = wide * 0.06
			disc.radial_segments = 40
			lawn.mesh = disc
			lawn.material_override = Mat.pair(Pal.GRASS)
			lawn.position.y = -wide * 0.03
			tipped.add_child(lawn)
		if words.has("names") or words.has("fit"):
			# (the studio measures inside of what it gets: the small scale sits on a node of its own)
			var room := maxf(wide * 2.35, box.size.y * 1.15)
			var fitted := Node3D.new()
			fitted.scale = Vector3.ONE / room
			tipped.reparent(fitted, false)
			holder.add_child(fitted)
			tipped.position.y += room * (0.33 if words.has("names") else 0.12)
			if words.has("names"):
				var front := Node3D.new()
				front.basis = Basis(Vector3.UP, -turn)
				fitted.add_child(front)
				front.add_child(_label(what, 0.260 * room, 0.092 * room, room))
				front.add_child(_label(("%.2f × %.2f × %.2f" % [box.size.x, box.size.z, box.size.y]), 0.170 * room, 0.066 * room, room))
		made[what] = holder
	while (words.has("names") or words.has("fit")) and made.size() < 8:
		made["~%d" % made.size()] = Node3D.new()      # (a page is always eight things wide)
	return made


static func _label(text: String, y: float, high: float, room: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = load("res://fonts/read.tres")
	label.font_size = 64
	label.pixel_size = high / 64.0
	label.outline_size = 0
	label.modulate = Pal.DARK[1]
	label.no_depth_test = true
	label.position = Vector3(0.0, y, room * 0.3)
	return label


static func _room(node: Node, to: Transform3D) -> AABB:
	var box := AABB()
	var here := to * (node as Node3D).transform if node is Node3D else to
	if node is MeshInstance3D and node.mesh != null:
		box = here * node.mesh.get_aabb()
	for child in node.get_children():
		var other := _room(child, here)
		if other.size != Vector3.ZERO:
			box = other if box.size == Vector3.ZERO else box.merge(other)
	return box
