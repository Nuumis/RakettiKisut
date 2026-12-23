// The fishing rod in her hand and the float (scripts/fishing_tackle.gd). The two colours of
// every point come with the shape itself (lit in COLOR, shade in CUSTOM0), so a whole rod
// is one thing to draw; and it can bend, and the handle of its reel can turn.
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/cel.gdshaderinc"

// How far the tip is bent, and which way, across the rod (x and z), in radians.
uniform vec2 bend = vec2(0.0);
// Where the bending part begins, and how long it is, in metres.
uniform float bend_from = 0.24;
uniform float bend_long = 0.835;
// How far the handle has turned (what turns has CUSTOM0.a at 1), and round which point.
uniform float crank = 0.0;
uniform vec3 crank_at = vec3(0.0, 0.085, -0.054);

varying vec3 v_at;
varying vec3 v_a;
varying vec3 v_b;
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;

// Colours on the points of a shape come as they are written, like in a browser.
vec3 given(vec3 raw) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return raw;
#else
	return pow((raw + 0.055) / 1.055, vec3(2.4));
#endif
}

void vertex() {
	v_at = VERTEX;
	v_a = given(COLOR.rgb);
	v_b = given(CUSTOM0.rgb);
	if (CUSTOM0.a > 0.5) {
		vec3 off = VERTEX - crank_at;
		float s = sin(crank);
		float c = cos(crank);
		VERTEX = crank_at + vec3(off.x, off.y * c - off.z * s, off.y * s + off.z * c);
		NORMAL = vec3(NORMAL.x, NORMAL.y * c - NORMAL.z * s, NORMAL.y * s + NORMAL.z * c);
	}
	float much = length(bend);
	if (much > 0.001 && VERTEX.y > bend_from) {
		// The thinner it is, the more it bends: the slope grows with the square of the way
		// along. (fishing_tackle.gd works out the place of the tip the same way.)
		vec2 way = bend / much;
		float t = (VERTEX.y - bend_from) / bend_long;
		float slope = much * t * t;
		float b2 = much * much;
		float t2 = t * t;
		float t4 = t2 * t2;
		float out_ = much * t * t2 * (1.0 / 3.0 - b2 * t4 / 42.0 + b2 * b2 * t4 * t4 / 1320.0);
		float along = t * (1.0 - b2 * t4 / 10.0 + b2 * b2 * t4 * t4 / 216.0);
		float s = sin(slope);
		float c = cos(slope);
		float side = dot(VERTEX.xz, way);
		vec2 rest = VERTEX.xz - way * side;
		VERTEX = vec3(rest.x + way.x * (out_ * bend_long + side * c), bend_from + along * bend_long - side * s, rest.y + way.y * (out_ * bend_long + side * c));
		float n_side = dot(NORMAL.xz, way);
		vec2 n_rest = NORMAL.xz - way * n_side;
		float n_up = NORMAL.y;
		float n_out = n_side * c + n_up * s;
		NORMAL = vec3(n_rest.x + way.x * n_out, n_up * c - n_side * s, n_rest.y + way.y * n_out);
	}
}

void fragment() {
	vec3 lit = v_a;
	vec3 shade = v_b;
	v_wobble = paint_over(v_at, length(VERTEX), 3.0, lit, shade);
	v_lit = lit;
	v_shade = shade;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = cel_shade(shade);
}

void light() {
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
}
