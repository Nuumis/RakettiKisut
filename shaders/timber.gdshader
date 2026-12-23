// Boards, turned posts, ropes and brass: what models/timber.py makes (scripts/playground/timber.gd).
// Every point knows its paint, the wood under that paint, and where on its own board it is. The
// grain, the joints between the boards, the knots and the worn paint are painted here from that.
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/cel.gdshaderinc"

uniform vec4 lit_colors[24] : source_color;
uniform vec4 shade_colors[24] : source_color;
// Where she is while she stands inside something, and how wide a hole is torn in what is
// between her and the camera, in metres (scripts/playground/tower.gd); w = 0: no hole.
uniform vec4 peek = vec4(0.0);
// Something that hangs on ropes from its zero (scripts/playground/swinger.gd): how far they bend
// in the middle (x, metres), and how long they are (y).
uniform vec2 limp = vec2(0.0, 1.0);

// The numbers of some paints, in the order of PAINTS in models/timber.py.
const int LAST_WOOD = 3;
const int DARK = 12;
const int BRASS = 13;
const int ENAMEL = 14;
const int ROPE = 17;
const int GLOW = 18;

varying vec3 v_at;
varying flat ivec3 v_who;    // its paint, what is under the paint, a number of its own
varying vec4 v_board;        // metres along the grain, -1 to 1 across it, how wide that side is, how worn
varying float v_light;       // less than 1 in corners where little light comes
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;
varying float v_gloss;

float hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	v_at = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	v_who = ivec3(round(COLOR.rgb * 255.0));
	v_light = COLOR.a;
	float down = clamp(-VERTEX.y / limp.y, 0.0, 1.0);
	VERTEX.z += limp.x * 4.0 * down * (1.0 - down);
	v_board = vec4(CUSTOM0.x * 10.2, CUSTOM0.y * 2.0 - 1.0, CUSTOM0.z * 4.08, CUSTOM0.w);
}

void fragment() {
	float far = length(VERTEX);
	float torn = 1.0;
	if (peek.w > 0.0 && !IN_SHADOW_PASS) {
		vec3 her = (VIEW_MATRIX * vec4(peek.xyz, 1.0)).xyz;
		vec3 here = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		// (Not what she stands on.)
		if (VERTEX.z > her.z + 0.3 && dot(here - peek.xyz, normalize(peek.xyz)) > -0.58) {
			vec2 off = VERTEX.xy - her.xy * (VERTEX.z / her.z);
			float a = atan(off.y, off.x);
			torn = length(off) - peek.w * (1.0 + 0.035 * sin(a * 7.0) + 0.025 * sin(a * 17.0 + 1.0) + 0.012 * sin(a * 41.0));
			if (torn < 0.0) {
				discard;
			}
		}
	}
	int paint = v_who.x;
	float seed = float(v_who.z);
	float along = v_board.x;
	float across = v_board.y * 0.11;
	float edge = 1.0;    // metres to the edge of its board
	float line = 0.0;
	if (v_board.z > 0.02) {
		// A wide side is joined from several boards.
		float boards = max(1.0, round(v_board.z / 0.24));
		float place = clamp(v_board.y * 0.5 + 0.5, 0.0, 0.9999) * boards;
		float one = v_board.z / boards;
		seed += floor(place) * 37.0;
		place = fract(place);
		across = (place - 0.5) * one;
		edge = min(place, 1.0 - place) * one;
		float pixel = max(fwidth(v_board.y) * 0.5 * v_board.z, 0.0005);
		line = (1.0 - smoothstep(0.004, 0.004 + pixel * 1.5, edge)) * min(1.0, 0.007 / pixel);
	}
	float near = 1.0 - smoothstep(7.0, 20.0, far);
	vec2 shift = vec2(seed * 3.17, seed * 7.73);

	if (paint > LAST_WOOD && paint != DARK && v_board.w > 0.0) {
		// Worn paint: first along the edges, then here and there.
		float chips = noise2(vec2(along * 7.0, across * 24.0) + shift) * 0.62 + noise2(vec2(along * 21.0, across * 55.0) + shift) * 0.38;
		float rim = v_board.z > 0.02 ? exp(-edge / (0.008 + 0.05 * v_board.w)) : 0.3;
		if (chips < v_board.w * (0.26 + 0.62 * rim)) {
			paint = v_who.y;
		}
	}
	vec3 lit = lit_colors[paint].rgb;
	vec3 shade = shade_colors[paint].rgb;
	bool wood = paint <= LAST_WOOD || paint == DARK;
	float ink = 0.0;
	if (paint == ROPE) {
		float turn = fract(along * 11.0 + v_board.y);
		ink = (1.0 - smoothstep(0.10, 0.26, min(turn, 1.0 - turn))) * 1.9 * (1.0 - smoothstep(5.0, 14.0, far));
	} else if (paint < BRASS && near > 0.0) {
		float sway = noise2(vec2(along * 1.7, seed)) * 0.045 + noise2(vec2(along * 5.0, seed + 3.0)) * 0.012;
		// Now and then a knot, and the grain goes round it.
		float cell = floor(along / 0.8);
		vec2 dice = vec2(hash2(vec2(cell, seed)), hash2(vec2(seed, cell + 7.0)));
		vec2 to = vec2((along / 0.8 - cell - 0.2 - 0.6 * dice.x) * 0.8 * 0.5, across - (dice.y - 0.5) * 0.09);
		float knot = wood && dice.x * dice.y > 0.25 ? length(to) : 1.0;
		sway += sign(to.y) * 0.022 * exp(-knot * knot * 1400.0);
		float streak = noise2(vec2(along * 1.3, (across + sway) * 52.0) + shift);
		ink = smoothstep(0.60, 0.68, streak) + 0.45 * smoothstep(0.62, 0.7, noise2(vec2(along * 3.1, (across + sway) * 120.0) - shift)) * (1.0 - smoothstep(3.0, 8.0, far));
		ink = max(ink, 1.6 * (1.0 - smoothstep(0.009, 0.0125, knot)));
		ink = max(ink, 1.0 - smoothstep(0.0025, 0.005, abs(knot - 0.018)));
		ink *= near * (wood ? 1.0 : 0.38);
	}
	// No two boards are quite the same.
	float own = (hash2(vec2(seed, 1.7)) - 0.5) * (wood ? 0.17 : 0.07);
	float dark = (1.0 - 0.15 * ink) * (1.0 - 0.45 * line * (0.35 + 0.65 * near)) * (1.0 + own);
	vec3 corner = mix(vec3(0.50, 0.44, 0.50), vec3(1.0), clamp(v_light, 0.0, 1.0));
	if (paint != GLOW) {
		lit *= dark * corner;
		shade *= dark * corner;
	}
	if (torn < 0.03) {
		// The torn edge of the page.
		lit = vec3(0.98, 0.95, 0.84);
		shade = lit;
	}
	v_gloss = paint == ENAMEL ? 1.0 : (paint == BRASS ? 0.85 : 0.0);
	v_wobble = paint_over(v_at + seed * 0.13, far, 3.0, lit, shade);
	v_lit = lit;
	v_shade = shade;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = cel_shade(shade);
}

void light() {
	vec3 lit = v_lit;
	if (v_gloss > 0.0 && LIGHT_IS_DIRECTIONAL) {
		// Polished: a white streak where the sun is mirrored, and a paler band beside it.
		float mirrored = dot(NORMAL, normalize(LIGHT + VIEW));
		lit = mix(lit, vec3(1.0), v_gloss * (0.35 * smoothstep(0.90, 0.92, mirrored) + 0.65 * smoothstep(0.972, 0.982, mirrored)));
	}
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
}
