// The picnic blanket (scripts/picnic/cloth.gd): it is shaken out from her hands, sails open, floats down on the
// air under it and settles; and at the end it gathers itself into the basket.
//
// VERTEX: where this point lies in the end, on the ground with its bumps. UV: the same in metres from the middle
// (x to the right, y away from her). UV2.x: 1 at the tips of the fringe. The cloth is worked out here, point by
// point: `flown` is a place in the air, and the slope of it gives the light.
shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;

#include "res://shaders/cel.gdshaderinc"

uniform float unfold = 1.0;   // 0: a bundle in her hands, 1: it lies there
uniform float gather = 0.0;   // 1: all of it is in the basket
uniform vec2 half_size = vec2(1.3, 1.05);
uniform vec3 hands = vec3(0.0, 0.62, 1.5);   // where she holds it
uniform vec3 basket = vec3(-1.0, 0.2, 0.5);
uniform int pattern = 0;
uniform vec4 lit_a : source_color = vec4(1.0);
uniform vec4 shade_a : source_color = vec4(0.6, 0.6, 0.6, 1.0);
uniform vec4 lit_b : source_color = vec4(1.0);
uniform vec4 shade_b : source_color = vec4(0.6, 0.6, 0.6, 1.0);
uniform vec4 lit_c : source_color = vec4(1.0);
uniform vec4 shade_c : source_color = vec4(0.6, 0.6, 0.6, 1.0);

varying vec3 v_lit;
varying vec3 v_shade;
varying vec2 v_on;
varying float v_wobble;
varying vec3 v_at;

// The place of the point that lies at `at` (metres from the middle) while the cloth is on its way; `low`: its height on the ground.
vec3 flown(vec2 at, float low) {
	float u = at.x / half_size.x;                       // -1 left, 1 right
	float v = clamp(at.y / half_size.y * 0.5 + 0.5, 0.0, 1.0);   // 0 at her edge, 1 far away
	float t = unfold;
	float far = smoothstep(0.10 + 0.05 * (1.0 - v), 0.46, t);
	float wide = smoothstep(0.17, 0.52 + 0.05 * abs(u), t);
	float drop = smoothstep(0.44, 0.90, t + 0.035 * abs(u) * abs(u) - 0.02 * v);
	drop = drop * drop * (3.0 - 2.0 * drop);
	float loose = 1.0 - smoothstep(0.86, 1.0, t);

	vec3 p;
	p.x = at.x * mix(0.16, 1.0, wide);
	p.z = mix(hands.z - 0.10 * v, -at.y, far);
	// It is flung up and out: the far edge highest, and a wave runs through it.
	float high = hands.y + (0.30 + 0.75 * v) * sin(3.1416 * clamp((t - 0.08) / 0.62, 0.0, 1.0)) - 0.22 * (1.0 - far) * v;
	high += 0.17 * sin(6.2832 * (1.05 * v - 2.3 * t) + 0.6) * far * (1.0 - drop);
	high += 0.05 * sin(u * 3.4 + t * 11.0) * wide * (1.0 - drop);
	// Falling, it stands on the air under it: a dome, whose edges come down first, and its corners flutter.
	float middle = (1.0 - u * u) * (1.0 - (2.0 * v - 1.0) * (2.0 * v - 1.0));
	float cushion = drop * (1.0 - smoothstep(0.80, 0.985, t));
	p.y = mix(high, low, drop) + 0.36 * middle * cushion * (1.0 + 0.25 * sin(t * 26.0 + at.x * 3.0));
	p.y += 0.10 * abs(u) * abs(2.0 * v - 1.0) * drop * (1.0 - drop) * 4.0;
	// Pleats while it is still narrow, and the last ripples run out under it.
	p.y += (1.0 - wide) * 0.075 * sin(u * 15.0) * smoothstep(0.0, 0.1, t);
	p.y += 0.022 * loose * drop * (sin(at.x * 7.0 + at.y * 2.0 - t * 34.0) + 0.6 * sin(at.y * 9.0 + t * 25.0)) * smoothstep(0.0, 0.5, drop);
	p.y = max(p.y, low);
	return p;
}

vec3 gathered(vec3 p, vec2 at) {
	if (gather <= 0.0) {
		return p;
	}
	vec3 to = basket;
	float off = length(vec2(at.x, -at.y) - to.xz);
	float k = smoothstep(0.0, 1.0, clamp(gather * 1.75 - off * 0.24, 0.0, 1.0));
	vec3 here = mix(p, to, k);
	here.y += sin(k * 3.1416) * (0.34 + 0.10 * sin(at.x * 6.0 + at.y * 5.0));
	return here;
}

void vertex() {
	float fringe = UV2.x;
	vec2 at = UV;
	float low = VERTEX.y;
	vec3 rest = VERTEX;
	bool moves = unfold < 1.0 || gather > 0.0;
	if (moves) {
		vec3 p = gathered(flown(at, low), at);
		vec3 px = gathered(flown(at + vec2(0.03, 0.0), low), at + vec2(0.03, 0.0));
		vec3 pz = gathered(flown(at + vec2(0.0, 0.03), low), at + vec2(0.0, 0.03));
		VERTEX = p;
		vec3 n = cross(px - p, pz - p);
		if (dot(n, n) > 0.0000001) {
			NORMAL = normalize(n);
		}
	}
	VERTEX.y -= fringe * 0.004;
	v_at = rest;
	v_on = UV;
}

float box_line(float x, float every, float part) {
	return step(fract(x / every), part);
}

float star(vec2 p, float r) {
	float a = atan(p.x, p.y);
	float d = length(p);
	float k = abs(fract(a / 6.2832 * 5.0) - 0.5) * 2.0;
	return step(d, r * mix(0.44, 1.0, pow(k, 1.25)));
}

float egg(vec2 p, vec2 r) {
	return step(length(p / r), 1.0);
}

void fragment() {
	vec2 p = v_on;
	vec2 edge = half_size - abs(p);
	float rim = min(edge.x, edge.y);
	float a = 0.0;   // how much of the second colour
	float c = 0.0;   // and of the third
	if (pattern == 0) {
		// Gingham: two sets of bands, darkest where they cross.
		float bx = box_line(p.x + 0.05, 0.20, 0.5);
		float by = box_line(p.y + 0.05, 0.20, 0.5);
		a = max(bx, by) * 0.52 + bx * by * 0.48;
	} else if (pattern == 1) {
		// Rug stripes, wide and narrow.
		float y = fract((p.y + 0.02) / 0.42);
		a = step(0.10, y) * step(y, 0.46);
		c = step(0.62, y) * step(y, 0.70) + step(0.80, y) * step(y, 0.88);
	} else if (pattern == 2) {
		// A night sky: stars in rows that are not quite rows, and small dots.
		vec2 cell = vec2(0.34, 0.30);
		float row = floor(p.y / cell.y);
		vec2 q = vec2(p.x + mod(row, 2.0) * cell.x * 0.5, p.y);
		vec2 id = floor(q / cell);
		vec2 f = (fract(q / cell) - 0.5) * cell;
		float turn = sin(dot(id, vec2(12.9, 78.2))) * 3.0;
		mat2 m = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
		float big = 0.060 + 0.022 * sin(dot(id, vec2(3.1, 7.7)));
		a = star(m * f, big);
		c = step(length(f - vec2(0.12, 0.10)), 0.013);
	} else if (pattern == 3) {
		// Daisies on green, with a leaf by each.
		vec2 cell = vec2(0.36, 0.32);
		float row = floor(p.y / cell.y);
		vec2 q = vec2(p.x + mod(row, 2.0) * cell.x * 0.5, p.y);
		vec2 f = (fract(q / cell) - 0.5) * cell;
		float ang = atan(f.y, f.x) + row;
		float d = length(f);
		a = step(d, 0.082 * (0.70 + 0.30 * abs(cos(ang * 4.0))));
		c = step(d, 0.026);
	} else if (pattern == 5) {
		// The sky, with small round clouds, and here and there a sun.
		vec2 cell = vec2(0.46, 0.30);
		float row = floor(p.y / cell.y);
		vec2 q = vec2(p.x + mod(row, 2.0) * cell.x * 0.5, p.y);
		vec2 id = floor(q / cell);
		vec2 f = (fract(q / cell) - 0.5) * cell;
		if (mod(id.x + id.y * 2.0, 5.0) < 0.5) {
			float ray = 0.5 + 0.5 * cos(atan(f.y, f.x) * 9.0);
			c = step(length(f), 0.044) + step(0.054, length(f)) * step(length(f), 0.076) * step(0.62, ray);
		} else {
			a = max(egg(f - vec2(0.0, -0.014), vec2(0.056)), max(egg(f - vec2(-0.062, 0.014), vec2(0.040)), egg(f - vec2(0.062, 0.010), vec2(0.044))));
			a = max(a, egg(f - vec2(0.0, 0.030), vec2(0.100, 0.026)));
		}
	} else {
		// Paw prints that walk across it.
		vec2 cell = vec2(0.40, 0.34);
		float row = floor(p.y / cell.y);
		vec2 q = vec2(p.x + mod(row, 2.0) * cell.x * 0.5, p.y);
		vec2 f = (fract(q / cell) - 0.5) * cell;
		f = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * f;
		a = egg(f + vec2(0.0, 0.020), vec2(0.052, 0.042));
		a = max(a, egg(f - vec2(-0.058, 0.026), vec2(0.018, 0.024)));
		a = max(a, egg(f - vec2(-0.021, 0.052), vec2(0.018, 0.025)));
		a = max(a, egg(f - vec2(0.021, 0.052), vec2(0.018, 0.025)));
		a = max(a, egg(f - vec2(0.058, 0.026), vec2(0.018, 0.024)));
	}
	// The hem: a plain band with stitches in it.
	if (rim < 0.075) {
		a = pattern == 0 ? 1.0 : 0.0;
		c = 0.0;
		float along = edge.x < edge.y ? p.y : p.x;
		if (rim > 0.030 && rim < 0.040 && fract(along / 0.055) < 0.6) {
			a = 1.0 - a;
		}
	}
	if (rim < 0.0) {
		a = 0.0;
		c = 0.0;
	}
	vec3 lit = mix(mix(lit_a.rgb, lit_b.rgb, a), lit_c.rgb, min(c, 1.0));
	vec3 shade = mix(mix(shade_a.rgb, shade_b.rgb, a), shade_c.rgb, min(c, 1.0));
	if (!FRONT_FACING) {
		// Its underside is plain and a little darker.
		lit = mix(lit_a.rgb, lit_b.rgb, 0.35) * 0.93;
		shade = mix(shade_a.rgb, shade_b.rgb, 0.35) * 0.93;
	}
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
