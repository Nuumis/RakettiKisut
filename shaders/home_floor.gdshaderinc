// The floors at home (scripts/home/room.gd): planks, tiles or flat stones, painted here.
//
//   UV       metres across the room (x to the right, y to the back)
//   COLOR.r  how dark it is there: in the corners and under the furniture

#include "res://shaders/cel.gdshaderinc"
#include "res://shaders/home_wash.gdshaderinc"

uniform vec4 lit_color : source_color = vec4(1.0);
uniform vec4 shade_color : source_color = vec4(0.7, 0.7, 0.7, 1.0);
uniform vec4 lit_a : source_color = vec4(1.0);
uniform vec4 shade_a : source_color = vec4(0.7, 0.7, 0.7, 1.0);
// 0 planks, 1 tiles in two colours, 2 flat stones, 3 short boards zigzag
uniform int kind = 0;
// How wide a plank or a tile is.
uniform float cell = 0.24;
// How far the planks are turned, in radians.
uniform float turned = 0.0;

varying vec3 v_at;
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;
varying float v_dark;

#ifdef OPENS
uniform float all_gone = 0.0;
#endif

void vertex() {
	v_at = VERTEX;
	v_dark = COLOR.r;
}

float hash2(vec2 p) {
	return paint_hash(vec3(p, 2.3));
}

// One board: `at` from its middle, `half_size` long and wide. Gives how light it is.
float board(vec2 at, vec2 half_size, float own, float thin) {
	float line = max(0.006, thin * 0.8);
	vec2 edge = half_size - abs(at);
	float gap = (1.0 - smoothstep(line * 0.5, line, min(edge.x, edge.y))) * min(1.0, 0.006 / line);
	float near = 1.0 - smoothstep(0.004, 0.013, thin);
	float stroke = paint_noise(vec3(at.x * 1.1 + own * 37.0, at.y * 34.0 + own * 91.0, 3.7));
	float fine = paint_noise(vec3(at.x * 2.7 + own * 19.0, at.y * 80.0, 8.3));
	float grain = smoothstep(0.57, 0.65, stroke) * -0.13 + (1.0 - smoothstep(0.2, 0.27, stroke)) * 0.07 - smoothstep(0.64, 0.7, fine) * 0.06;
	float k = 1.0 + grain * near;
	// A knot in some of them.
	if (own > 0.62 && half_size.x > 0.5) {
		vec2 q = at - vec2((fract(own * 57.0) - 0.5) * half_size.x * 1.4, (fract(own * 91.0) - 0.5) * half_size.y * 0.8);
		float r = length(q * vec2(0.55, 1.0)) / half_size.y;
		k *= 1.0 - near * (0.2 * (1.0 - smoothstep(0.1, 0.19, r)) + 0.08 * (1.0 - smoothstep(0.03, 0.08, abs(r - 0.32))));
	}
	// The light catches one of its edges; a nail at each end.
	float shine = smoothstep(line, line * 2.0, half_size.y - at.y) * (1.0 - smoothstep(line * 2.0, line * 3.4, half_size.y - at.y)) * min(1.0, 0.006 / line);
	k *= 1.0 + 0.13 * shine;
	vec2 nail = vec2(half_size.x - 0.05 - abs(at.x), half_size.y * 0.55 - abs(at.y));
	k *= 1.0 - 0.35 * near * (1.0 - smoothstep(0.006, 0.010, length(nail)));
	return k * (1.0 - gap * 0.55);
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
	vec2 at = mat2(vec2(cos(turned), sin(turned)), vec2(-sin(turned), cos(turned))) * UV;
	float thin = max(length(dFdx(UV)), length(dFdy(UV)));
	float k = 1.0;
	float other = 0.0;
	if (kind == 0) {
		float row = floor(at.y / cell);
		float own_row = hash2(vec2(row, 3.0));
		float length_of = 1.7 + own_row * 1.1;
		float along = at.x + own_row * 7.3;
		float number = floor(along / length_of);
		float own = hash2(vec2(row, number));
		k = board(vec2((fract(along / length_of) - 0.5) * length_of, (fract(at.y / cell) - 0.5) * cell), vec2(length_of, cell) * 0.5, own, thin);
		k *= 1.0 + (own - 0.5) * 0.12;
		other = smoothstep(0.25, 0.95, hash2(vec2(number, row + 0.5)));
	} else if (kind == 1) {
		vec2 which = floor(at / cell);
		vec2 p = (fract(at / cell) - 0.5) * cell;
		vec2 edge = abs(p) - (cell * 0.5 - 0.022);
		float d = length(max(edge, 0.0)) + min(max(edge.x, edge.y), 0.0) - 0.014;
		float soft = max(thin * 0.8, 0.0005);
		float tile = 1.0 - smoothstep(-soft, soft, d);
		other = mod(which.x + which.y, 2.0);
		float own = hash2(which);
		k = mix(0.72, 1.0 + (own - 0.5) * 0.1, tile);
		other = mix(0.5, other, tile);
		// Worn a little at the corners.
		k *= 1.0 - 0.06 * smoothstep(0.55, 0.7, paint_noise(vec3(at * 3.1, 4.0)));
	} else if (kind == 2) {
		// Flat stones of every shape, fitted together.
		vec2 g = at / cell;
		vec2 base = floor(g);
		vec2 nearest = vec2(0.0);
		float first = 9.0;
		for (int x = -1; x <= 1; x++) {
			for (int y = -1; y <= 1; y++) {
				vec2 c = base + vec2(float(x), float(y));
				vec2 p = c + 0.5 + (vec2(hash2(c), hash2(c + 31.7)) - 0.5) * 0.62;
				float d = distance(g, p);
				if (d < first) {
					first = d;
					nearest = p;
				}
			}
		}
		float edge = 9.0;
		for (int x = -2; x <= 2; x++) {
			for (int y = -2; y <= 2; y++) {
				vec2 c = base + vec2(float(x), float(y));
				vec2 p = c + 0.5 + (vec2(hash2(c), hash2(c + 31.7)) - 0.5) * 0.62;
				if (distance(p, nearest) > 0.01) {
					edge = min(edge, dot(0.5 * (p + nearest) - g, normalize(p - nearest)));
				}
			}
		}
		edge *= cell;
		float own = hash2(floor(nearest * 7.0));
		float line = max(0.016, thin);
		k = mix(0.66, 1.0 + (own - 0.5) * 0.16, smoothstep(line * 0.6, line * 1.2, edge));
		k *= 1.0 + 0.06 * (1.0 - smoothstep(line * 1.4, line * 2.6, edge)) * step(line * 1.2, edge);
		other = smoothstep(0.3, 1.0, fract(own * 13.0)) * 0.7;
	} else {
		// Short boards, zigzag: each is six times as long as it is wide.
		vec2 g = at / cell;
		vec2 c = floor(g);
		float turn = mod(c.x - c.y, 12.0);
		vec2 p;
		vec2 who;
		if (turn < 6.0) {
			p = vec2(turn + fract(g.x) - 3.0, fract(g.y) - 0.5);
			who = vec2(c.x - turn, c.y);
		} else {
			float up = mod(c.y - c.x - 1.0 + 12.0, 12.0);
			up = 11.0 - turn;
			p = vec2(up + fract(g.y) - 3.0, fract(g.x) - 0.5);
			who = vec2(c.x + 0.5, c.y - up);
		}
		float own = hash2(who);
		k = board(p * cell, vec2(3.0, 0.5) * cell, own * 0.6, thin);
		k *= 1.0 + (own - 0.5) * 0.14;
		other = own;
	}
	lit = mix(lit, lit_a.rgb, other);
	shade = mix(shade, shade_a.rgb, other);
	float uneven = (paint_noise(vec3(UV * 2.2, 1.0)) - 0.5) * 0.3;
	k *= 1.0 - 0.42 * clamp(v_dark + uneven * v_dark, 0.0, 1.0);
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
