// The walls and the ceiling of a room at home (scripts/home/room.gd), in one shape: the paper
// on the walls, the wooden panel below it and the boards of the ceiling are all painted here,
// so another wallpaper is only other numbers.
//
//   UV    metres along the wall (from its middle) and up from the floor; on the ceiling metres
//         across and along the boards
//   UV2   metres to the nearest corner, and to the ceiling
//   COLOR.r  0 the wall, 0.5 bare plaster (round windows), 1 the ceiling

#include "res://shaders/cel.gdshaderinc"
#include "res://shaders/home_wash.gdshaderinc"

uniform vec4 lit_color : source_color = vec4(1.0);
uniform vec4 shade_color : source_color = vec4(0.7, 0.7, 0.7, 1.0);
// The figures on it, in two colours.
uniform vec4 lit_a : source_color = vec4(1.0);
uniform vec4 shade_a : source_color = vec4(0.7, 0.7, 0.7, 1.0);
uniform vec4 lit_b : source_color = vec4(1.0);
uniform vec4 shade_b : source_color = vec4(0.7, 0.7, 0.7, 1.0);
// 0 bare plaster, 1 stripes, 2 little figures, 3 tiles, 4 boards, 5 twining twigs
uniform int kind = 0;
// 0 a dot, 1 a heart, 2 a star, 3 a sprig, 4 a paw, 5 a flower, 6 a moon, 7 a mushroom
uniform int figure = 0;
// Metres from one to the next.
uniform float cell = 0.4;
// The panel on the lower part of the wall: how high it is.
uniform float dado = 0.0;
uniform vec4 lit_panel : source_color = vec4(1.0);
uniform vec4 shade_panel : source_color = vec4(0.7, 0.7, 0.7, 1.0);
uniform float dado_board = 0.17;
uniform vec4 lit_ceiling : source_color = vec4(1.0);
uniform vec4 shade_ceiling : source_color = vec4(0.7, 0.7, 0.7, 1.0);
uniform float ceiling_board = 0.24;

varying vec3 v_at;
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;
varying float v_part;

#ifdef OPENS
uniform float all_gone = 0.0;
#endif

void vertex() {
	v_at = VERTEX;
	v_part = COLOR.r;
}

float hash2(vec2 p) {
	return paint_hash(vec3(p, 1.7));
}

float egg(vec2 p, vec2 r) {
	return (length(p / r) - 1.0) * min(r.x, r.y);
}

// How far the point p is from the edge of a figure about 1 across (less than 0 inside).
// `second`: the parts of it that have the other colour.
float figure_at(vec2 p, int which, out float second) {
	second = 1.0;
	if (which == 1) {
		p.x = abs(p.x);
		p.y += 0.46;
		if (p.y + p.x > 1.0) {
			return length(p - vec2(0.25, 0.75)) - 0.3536;
		}
		vec2 a = p - vec2(0.0, 1.0);
		vec2 b = p - 0.5 * max(p.x + p.y, 0.0);
		return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
	}
	if (which == 2) {
		float turn = atan(p.x, p.y);
		float part = 6.2831853 / 5.0;
		turn = mod(turn + part * 0.5, part) - part * 0.5;
		vec2 q = length(p) * vec2(cos(turn), abs(sin(turn)));
		vec2 tip = vec2(0.52, 0.0);
		vec2 dent = 0.25 * vec2(cos(part * 0.5), sin(part * 0.5));
		vec2 e = dent - tip;
		return dot(q - tip, normalize(vec2(e.y, -e.x)));
	}
	if (which == 3) {
		// A stalk with five leaves.
		float d = max(abs(p.x - 0.05 * sin(p.y * 4.0)) - 0.018, abs(p.y + 0.05) - 0.5);
		for (int i = 0; i < 5; i++) {
			float up = -0.28 + 0.17 * float(i);
			float side = (i % 2 == 0) ? 1.0 : -1.0;
			vec2 q = p - vec2(0.05 * sin(up * 4.0), up);
			float a = (i == 4) ? 0.0 : side * 0.95;
			q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q;
			d = min(d, egg(q - vec2(0.0, 0.16), vec2(0.066, 0.15)));
		}
		second = length(p - vec2(0.16, -0.36)) - 0.055;
		second = min(second, length(p - vec2(-0.14, -0.2)) - 0.045);
		return d;
	}
	if (which == 4) {
		float d = egg(p + vec2(0.0, 0.16), vec2(0.27, 0.21));
		p.x = abs(p.x);
		d = min(d, egg(p - vec2(0.12, 0.27), vec2(0.085, 0.125)));
		return min(d, egg(p - vec2(0.32, 0.09), vec2(0.08, 0.115)));
	}
	if (which == 5) {
		float turn = atan(p.y, p.x);
		second = length(p) - 0.13;
		return length(p) - (0.33 + 0.13 * cos(turn * 5.0));
	}
	if (which == 6) {
		return max(length(p) - 0.42, 0.34 - length(p - vec2(0.2, 0.1)));
	}
	if (which == 7) {
		float cap = max(egg(p - vec2(0.0, 0.0), vec2(0.42, 0.42)), -p.y);
		second = min(length(p - vec2(-0.17, 0.17)) - 0.06, length(p - vec2(0.12, 0.23)) - 0.075);
		return min(cap, max(egg(p + vec2(0.0, 0.18), vec2(0.13, 0.26)), p.y - 0.02));
	}
	return length(p) - 0.3;
}

float cover(float d) {
	float soft = max(fwidth(d), 0.0001) * 0.8;
	return 1.0 - smoothstep(-soft, soft, d);
}

// Boards side by side: how light each is, and the dark lines between them. x across, y along.
float boards(vec2 at, float wide, float seed) {
	float n = at.x / wide;
	float row = floor(n);
	float across = (fract(n) - 0.5) * wide;
	float own = paint_hash(vec3(row, seed, 4.1));
	float thin = fwidth(at.x);
	float line = max(0.007, thin * 0.8);
	float gap = (1.0 - smoothstep(line * 0.5, line, wide * 0.5 - abs(across))) * min(1.0, 0.007 / line);
	float light = smoothstep(line, line * 2.2, wide * 0.5 - across) * (1.0 - smoothstep(line * 2.2, line * 3.6, wide * 0.5 - across)) * min(1.0, 0.007 / line);
	float stroke = paint_noise(vec3(at.y * 1.15 + own * 17.0, across * 34.0 + own * 31.0, 3.7 + seed));
	float near = 1.0 - smoothstep(0.004, 0.012, thin);
	float grain = (smoothstep(0.58, 0.66, stroke) * -0.13 + (1.0 - smoothstep(0.2, 0.27, stroke)) * 0.08) * near;
	return (1.0 + (own - 0.5) * 0.13 + grain + light * 0.16) * (1.0 - gap * 0.55);
}

void fragment() {
#ifdef OPENS
	if (washed(v_at, all_gone)) {
		discard;
	}
#endif
	vec3 lit = lit_color.rgb;
	vec3 shade = shade_color.rgb;
	float far = length(VERTEX);
	float k = 1.0;
	if (v_part > 0.75) {
		lit = lit_ceiling.rgb;
		shade = shade_ceiling.rgb;
		k = boards(UV, ceiling_board, 9.0);
	} else if (UV.y < dado && v_part < 0.25) {
		lit = lit_panel.rgb;
		shade = shade_panel.rgb;
		k = boards(UV, dado_board, 2.0);
	} else if (kind == 4 && v_part < 0.25) {
		k = boards(UV, cell, 5.0);
	} else if (kind == 1 && v_part < 0.25) {
		float n = UV.x / cell;
		float across = abs(fract(n) - 0.5) * cell;
		float wide = cover(across - cell * 0.23);
		float thin = cover(abs(across - cell * 0.31) - 0.006);
		lit = mix(mix(lit, lit_a.rgb, wide), lit_b.rgb, thin);
		shade = mix(mix(shade, shade_a.rgb, wide), shade_b.rgb, thin);
	} else if ((kind == 2 || kind == 5) && v_part < 0.25) {
		vec2 grid = UV / cell;
		float row = floor(grid.y);
		grid.x += mod(row, 2.0) * 0.5;
		vec2 which = vec2(floor(grid.x), row);
		vec2 p = fract(grid) - 0.5;
		// Printed by hand: each a little askew.
		float own = hash2(which);
		float a = (own - 0.5) * 0.5;
		p -= (vec2(hash2(which + 7.0), hash2(which + 13.0)) - 0.5) * 0.09;
		p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
		float second;
		float d = figure_at(p * 1.9, figure, second) * cell / 1.9;
		float ink = 0.86 + 0.14 * smoothstep(0.3, 0.5, paint_noise(vec3(UV * 14.0, own * 9.0)));
		float one = cover(d) * ink;
		float two = cover(second * cell / 1.9) * ink;
		lit = mix(mix(lit, lit_a.rgb, one), lit_b.rgb, two);
		shade = mix(mix(shade, shade_a.rgb, one), shade_b.rgb, two);
	} else if (kind == 3 && v_part < 0.25) {
		vec2 grid = UV / cell;
		vec2 which = floor(grid);
		vec2 p = (fract(grid) - 0.5) * cell;
		float own = hash2(which);
		vec2 edge = abs(p) - (cell * 0.5 - 0.016);
		float d = length(max(edge, 0.0)) + min(max(edge.x, edge.y), 0.0) - 0.008;
		float tile = cover(d);
		k = mix(0.84, 1.0 + (own - 0.5) * 0.1, tile);
		// Here and there one is painted, and light glances off the corner of each.
		float second;
		if (own > 0.84) {
			float f = cover(figure_at(p / cell * 1.75, figure, second) * cell / 1.75);
			lit = mix(lit, lit_a.rgb, f);
			shade = mix(shade, shade_a.rgb, f);
			f = cover(second * cell / 1.75);
			lit = mix(lit, lit_b.rgb, f);
			shade = mix(shade, shade_b.rgb, f);
		} else if (own > 0.7) {
			lit = mix(lit, lit_a.rgb, 0.16);
			shade = mix(shade, shade_a.rgb, 0.16);
		}
		float glance = cover(abs(p.x + p.y * 0.8 + cell * 0.38) - 0.008) * step(-cell * 0.4, p.x) * step(p.x, -cell * 0.02) * tile;
		k *= 1.0 + 0.1 * glance;
	}
	if (v_part < 0.25 && kind == 0 && UV.y >= dado) {
		// Plaster put on with a broad brush.
		float swipe = paint_noise(vec3(UV.x * 1.6 + UV.y * 0.5, UV.y * 7.0 - UV.x * 1.3, 2.0));
		k *= 1.0 + (smoothstep(0.35, 0.65, swipe) - 0.5) * 0.05;
	}
	// Deeper colour gathers in the corners, under the ceiling and down by the floor.
	if (v_part < 0.75) {
		float uneven = paint_noise(vec3(UV * 1.3, 5.0)) * 0.35;
		float corner = 1.0 - smoothstep(0.0, 0.75, UV2.x + uneven - 0.15);
		float top = 1.0 - smoothstep(0.0, 0.7, UV2.y + uneven - 0.15);
		k *= 1.0 - 0.17 * corner - 0.13 * top * (1.0 - corner * 0.5);
	} else {
		k *= 0.93;
	}
	lit = darker(lit, k);
	shade = darker(shade, k);
	v_wobble = paint_over(v_at, far, 3.0, lit, shade);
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
