// What all shaders for things of the props kit share (props.gdshader, props_melted.gdshader,
// cloth.gdshader): eight paints in one skin as in clay.gdshader, and two things more.
//
//  - A paint whose shade colour has no alpha is glass or paper with a light behind it: by day
//    it looks like any other paint, and when it gets dark it shines by itself.
//  - A point whose paints add up to less than one is loose (prop_kit.py: Prop.wind()): the hem
//    of an awning, a flower. It moves in the wind.

#include "res://shaders/cel.gdshaderinc"

varying vec3 v_at;
varying vec4 v_first;
varying vec4 v_second;
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;
varying float v_shine;

// The strongest of the eight paints here.
int paint_here(vec4 first, vec4 second) {
	float best = 0.0;
	int which = 0;
	for (int i = 0; i < 4; i++) {
		if (first[i] > best) {
			best = first[i];
			which = i;
		}
	}
	for (int i = 0; i < 4; i++) {
		if (second[i] > best) {
			best = second[i];
			which = i + 4;
		}
	}
	return which;
}

// 0 by day, about a half at sunset, 1 at night.
float how_dark() {
	return smoothstep(0.97, 0.76, dot(world_tint, vec3(0.3, 0.5, 0.2)));
}

// How far the wind moves a loose point `at` of a thing that stands at `place`.
vec3 in_the_wind(vec3 at, vec3 place, vec4 first, vec4 second, float time) {
	float loose = max(1.0 - dot(first + second, vec4(1.0)) - 0.04, 0.0) * 2.0;
	if (loose <= 0.0) {
		return vec3(0.0);
	}
	float own = dot(place, vec3(0.31, 0.17, 0.23));
	float gust = 0.55 + 0.45 * sin(time * 0.43 + own);
	float a = time * 2.1 + own + at.x * 4.1 + at.z * 2.7;
	return vec3(sin(a) + 0.5 * sin(a * 2.3 + at.y * 6.0), 0.0, cos(a * 0.87 + 1.3) + 0.4 * sin(a * 1.9)) * loose * gust * 0.022;
}

// The skin's own light: its shade colour, or all of its lit colour when it shines.
vec3 own_light(vec3 lit, vec3 shade, float shine) {
	return mix(cel_shade(shade), color_out(color_in(lit) * 1.12), shine);
}
