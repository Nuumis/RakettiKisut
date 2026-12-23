// What all surfaces of her home have in common (scripts/home/room.gd): a bunch of things, or
// a whole room, can be taken away softly, like paint in water, when it would stand between
// her and the camera. Only the _open shaders do it: `discard` makes drawing slower.

#include "res://shaders/home_wash_color.gdshaderinc"
float wash_noise(vec3 at) {
	return paint_noise(at * 1.9 + 3.1) * 0.6 + paint_noise(at * 6.7 + 7.7) * 0.4;
}

// True where the paint at the place `at` is gone, when `much` (0 to 1) of it is.
bool washed(vec3 at, float much) {
	return much > 0.0 && wash_noise(at) < much * 1.1 - 0.05;
}

vec3 darker(vec3 c, float k) {
	return color_out(color_in(c) * k);
}
