extends RefCounted
## Where the pieces of the logo are in pieces.png, and where they go.
## Written by make_logo.py: do not change by hand.

## Dots of the picture to one unit of the logo, for the pieces and for their paper.
const SCALE := 3.0
const PAPER_SCALE := 1.5

## name: [place in the picture, place of its paper, upper left corner in the logo].
## The middle of the window is at (0, 0). In the order they lie on one another.
const PIECES := {
	"ear_left": [Rect2(1294, 8, 630, 846), Rect2(914, 2699, 315, 423), Vector2(5, -288)],
	"ear_right": [Rect2(8, 1306, 630, 846), Rect2(1237, 2699, 315, 423), Vector2(-211, -288)],
	"window": [Rect2(8, 8, 1278, 1290), Rect2(646, 1306, 639, 645), Vector2(-211, -211)],
	"raketti_0": [Rect2(8, 3139, 336, 375), Rect2(305, 3522, 168, 188), Vector2(-261, -114)],
	"raketti_1": [Rect2(8, 2699, 330, 432), Rect2(1659, 3139, 165, 216), Vector2(-181, -128)],
	"raketti_2": [Rect2(1414, 2160, 342, 444), Rect2(1480, 3139, 171, 222), Vector2(-94, -136)],
	"raketti_3": [Rect2(346, 2699, 270, 432), Rect2(1832, 3139, 135, 216), Vector2(-11, -133)],
	"raketti_4": [Rect2(624, 2699, 282, 426), Rect2(8, 3522, 141, 213), Vector2(58, -130)],
	"raketti_5": [Rect2(1560, 2699, 279, 405), Rect2(157, 3522, 140, 202), Vector2(134, -123)],
	"raketti_6": [Rect2(352, 3139, 162, 354), Rect2(481, 3522, 81, 177), Vector2(209, -108)],
	"kisut_0": [Rect2(1293, 1306, 459, 540), Rect2(522, 3139, 230, 270), Vector2(-256, -18)],
	"kisut_1": [Rect2(819, 2160, 207, 519), Rect2(1174, 3139, 104, 260), Vector2(-135, -8)],
	"kisut_2": [Rect2(8, 2160, 396, 531), Rect2(760, 3139, 198, 266), Vector2(-92, -8)],
	"kisut_3": [Rect2(412, 2160, 399, 522), Rect2(966, 3139, 200, 261), Vector2(15, -10)],
	"kisut_4": [Rect2(1034, 2160, 372, 513), Rect2(1286, 3139, 186, 256), Vector2(135, -16)],
}
