// Three paints of the playground in one shader, for every shader of its own costs time when the game starts:
//   what 0  the ground (scripts/playground/ground.gd): soft bark with a wavy edge, sandy paths, sand to land in,
//           a round court for hopscotch, and on it chalk drawings and the prints of paws
//   what 1  the mat of the trampoline (scripts/playground/trampoline.gd)
//   what 2  the water of the drinking fountain (scripts/playground/drinking.gd)
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/cel.gdshaderinc"

uniform int what = 0;

// ---- the ground. UV: metres from the middle of the place (x east, y south). COLOR.a tells what a triangle is:
// 0 ground, 0.5 a paw (UV2: -1 to 1 across it), 1 a stroke of chalk (UV2.x: -1 to 1 across it, UV2.y metres along it).
uniform int piece_count = 0;
uniform vec4 pieces[20];      // from (xy) and to (zw)
uniform vec2 pieces_how[20];  // how wide (x), what (y): 0 bark, 1 path, 2 sand
uniform vec3 court = vec3(5.2, -1.5, 2.0);

uniform vec4 bark_lit : source_color = vec4(0.82, 0.65, 0.44, 1.0);
uniform vec4 bark_shade : source_color = vec4(0.62, 0.47, 0.33, 1.0);
uniform vec4 path_lit : source_color = vec4(0.94, 0.89, 0.68, 1.0);
uniform vec4 path_shade : source_color = vec4(0.8, 0.72, 0.53, 1.0);
uniform vec4 sand_lit : source_color = vec4(0.965, 0.91, 0.735, 1.0);
uniform vec4 sand_shade : source_color = vec4(0.83, 0.745, 0.58, 1.0);
uniform vec4 court_lit : source_color = vec4(0.56, 0.655, 0.645, 1.0);
uniform vec4 court_shade : source_color = vec4(0.41, 0.51, 0.51, 1.0);

// ---- the mat: the face of a ginger cat, woven. It sinks where she lands. UV: -1 to 1 across it, +y toward the ears.
// Where (xy, metres from its middle), how deep it is there (z) and how wide the mat is (w).
uniform vec4 dip = vec4(0.0, 0.0, 0.0, 1.27);
// 0: the eyes are open, 1: shut tight.
uniform float squeeze = 0.0;

uniform vec4 fur_lit : source_color = vec4(0.918, 0.604, 0.333, 1.0);
uniform vec4 fur_shade : source_color = vec4(0.753, 0.44, 0.255, 1.0);

// ---- the water: what lies in the bowl, and the jet that a stone cat lets out of its mouth. The jet is thrown here:
// `jet` says how, so one shape does for the thin trickle, for the arc she drinks from and for a squirt in her face.
//   UV2.x  0: the bowl; 1: the jet     UV.x  the jet: round it (0 to 1);  UV.y: from its mouth (0) to its end (1)
uniform vec4 water_lit : source_color = vec4(0.36, 0.72, 0.66, 1.0);
uniform vec4 water_shade : source_color = vec4(0.22, 0.56, 0.54, 1.0);
uniform vec4 bright_lit : source_color = vec4(0.60, 0.86, 0.80, 1.0);
uniform vec4 bright_shade : source_color = vec4(0.40, 0.70, 0.68, 1.0);
uniform vec4 foam_lit : source_color = vec4(0.99, 0.99, 0.91, 1.0);
uniform vec4 foam_shade : source_color = vec4(0.72, 0.87, 0.80, 1.0);
uniform vec3 spout = vec3(0.0, 0.79, 0.03);
// How fast it comes out: up, and ahead (toward -Z), in metres a second; for how many seconds one sees it; how thick it is.
uniform vec4 jet = vec4(0.25, 0.35, 0.26, 0.010);
// The bowl: its middle (z) and how wide the water is, where the jet falls in (z), and how much it is stirred.
uniform vec4 bowl = vec4(-0.10, 0.225, -0.06, 0.5);

varying vec3 v_pos;
varying vec4 v_kind;       // the ground: its colour and what it is; the water: x is 0 in the bowl and 1 in the jet
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;
varying float v_steep;     // the mat: how steep; the water: how far along the jet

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

float waves(vec2 p) {
	return 0.15 * sin(p.x * 1.31 + 0.9 * sin(p.y * 0.83 + 1.0)) + 0.13 * sin(p.y * 1.57 + 1.1 * sin(p.x * 0.71)) + 0.045 * sin(p.x * 3.7 + p.y * 2.9);
}

float melted(float a, float b) {
	float h = max(0.9 - abs(a - b), 0.0) / 0.9;
	return min(a, b) - h * h * 0.225;
}

// One layer of bark: chips that lie every way. x: how dark or pale this one is, y: 1 on a chip.
vec2 chips(vec2 p, float size, float seed) {
	vec2 at = p / size + seed;
	vec2 cell = floor(at);
	vec2 best = vec2(0.0);
	for (int k = 0; k < 4; k++) {
		vec2 c = cell + vec2(float(k & 1), float(k >> 1)) - 0.5;
		c = floor(c + 0.5);
		vec2 dice = vec2(hash2(c + seed), hash2(c.yx + seed * 1.7 + 5.0));
		vec2 off = at - c - 0.2 - 0.6 * dice;
		float a = dice.x * 6.28 + dice.y * 3.0;
		vec2 q = abs(vec2(cos(a) * off.x + sin(a) * off.y, cos(a) * off.y - sin(a) * off.x)) - vec2(0.36 + 0.2 * dice.y, 0.10 + 0.07 * dice.x);
		if (max(q.x + q.y * 0.6, q.y) < 0.0) {
			best = vec2(hash2(c * 1.3 + seed + 2.0), 1.0);
		}
	}
	return best;
}

float sunk(vec2 at) {
	float edge = 1.0 - smoothstep(0.0, 1.0, length(at) / dip.w);
	float far = length(at - dip.xy);
	return dip.z * edge * (0.42 + 0.95 * exp(-far * far * 5.5));
}

float oval(vec2 p, vec2 at, vec2 size) {
	return (length((p - at) / size) - 1.0) * min(size.x, size.y);
}

float line(vec2 p, vec2 a, vec2 b) {
	vec2 along = b - a;
	return length(p - a - along * clamp(dot(p - a, along) / dot(along, along), 0.0, 1.0));
}

// Part of a ring: `open` is the cosine of how far it goes to both sides of `way`.
float bow(vec2 p, vec2 at, float wide, vec2 way, float open) {
	vec2 q = p - at;
	return dot(normalize(q + 0.0001), way) > open ? abs(length(q) - wide) : 1.0;
}

void vertex() {
	v_kind = COLOR;
	if (what == 1) {
		vec2 at = VERTEX.xz;
		float here = sunk(at);
		float e = 0.03;
		NORMAL = normalize(vec3((sunk(at + vec2(e, 0.0)) - here) / e, 1.0, (sunk(at + vec2(0.0, e)) - here) / e));
		v_steep = length(vec2(sunk(at + vec2(e, 0.0)) - here, sunk(at + vec2(0.0, e)) - here)) / e;
		VERTEX.y -= here;
		v_pos = VERTEX;
	} else if (what == 2) {
		v_kind = vec4(UV2.x, 0.0, 0.0, 0.0);
		v_steep = 0.0;
		if (UV2.x > 0.5) {
			float t = UV.y * jet.z;
			vec3 at = spout + vec3(0.0, jet.x * t - 4.9 * t * t, -jet.y * t);
			vec3 way = normalize(vec3(0.0, jet.x - 9.8 * t, -jet.y - 0.0001));
			vec3 side = vec3(1.0, 0.0, 0.0);
			vec3 over = cross(way, side);
			float a = UV.x * 6.28318;
			vec3 out_ = side * cos(a) + over * sin(a);
			float thick = jet.w * (1.0 - 0.30 * UV.y + 0.16 * sin(UV.y * 19.0 - TIME * 26.0));
			VERTEX = at + out_ * thick + side * sin(TIME * 13.0 + UV.y * 7.0) * 0.003 * UV.y;
			NORMAL = out_;
			v_steep = length(vec2(jet.x, jet.y)) * t + 2.0 * t * t;
		} else {
			VERTEX.y += sin(TIME * 3.3 + VERTEX.x * 21.0) * cos(TIME * 2.7 + VERTEX.z * 19.0) * 0.003;
		}
		v_pos = VERTEX;
	} else {
		v_pos = VERTEX;
	}
}

void fragment() {
	float far = length(VERTEX);
	vec2 p = UV;
	vec3 lit;
	vec3 shade;
	if (what == 0) {
		float near = 1.0 - smoothstep(6.0, 17.0, far);
		lit = bark_lit.rgb;
		shade = bark_shade.rgb;
		if (v_kind.a > 0.9) {
			// A stroke of chalk: rough at its edges, thin where the stone is rough.
			float grain = noise2(p * 95.0) * 0.55 + noise2(p * 38.0 + 7.0) * 0.45;
			if (grain + 0.32 * abs(UV2.x) * abs(UV2.x) > mix(0.80, 0.72, near)) {
				discard;
			}
			lit = v_kind.rgb;
			shade = v_kind.rgb * vec3(0.76, 0.79, 0.86);
		} else if (v_kind.a > 0.4) {
			// The print of a paw.
			vec2 q = vec2(abs(UV2.x), UV2.y);
			float d = length((q - vec2(0.0, 0.32)) / vec2(0.52, 0.42)) - 1.0;
			d = min(d, length((q - vec2(0.24, -0.55)) / vec2(0.19, 0.27)) - 1.0);
			d = min(d, length((q - vec2(0.66, -0.20)) / vec2(0.18, 0.25)) - 1.0);
			if (d > 0.0) {
				discard;
			}
			lit = v_kind.rgb;
			shade = v_kind.rgb * vec3(0.80, 0.78, 0.78);
		} else {
			float bark = 50.0;
			float path = 50.0;
			float sand = 50.0;
			for (int i = 0; i < piece_count; i++) {
				vec2 along = pieces[i].zw - pieces[i].xy;
				float t = clamp(dot(p - pieces[i].xy, along) / max(dot(along, along), 0.0001), 0.0, 1.0);
				float d = length(p - pieces[i].xy - along * t) - pieces_how[i].x;
				if (pieces_how[i].y < 0.5) {
					bark = melted(bark, d);
				} else if (pieces_how[i].y < 1.5) {
					path = melted(path, d);
				} else {
					sand = melted(sand, d);
				}
			}
			float wave = waves(p);
			float rough = (noise2(p * 7.0) - 0.5) * 0.13 + (noise2(p * 23.0) - 0.5) * 0.05;
			bark += wave + rough;
			path += wave + rough;
			sand += wave + rough;
			float round_ = length(p - court.xy) - court.z;
			if (min(min(bark, path), min(sand, round_ - 0.13 + rough * 0.3)) > 0.0) {
				discard;
			}
			if (round_ < 0.13) {
				// The court: smooth and cool, with a ring of pale stones round it.
				lit = court_lit.rgb;
				shade = court_shade.rgb;
				float cloud = noise2(p * 1.3);
				lit *= cloud > 0.6 ? 1.045 : 1.0;
				float speck = hash2(floor(p * 34.0));
				lit *= 1.0 + near * (speck > 0.93 ? 0.10 : (speck < 0.06 ? -0.09 : 0.0));
				if (round_ > -0.09) {
					float a = atan(p.y - court.y, p.x - court.x) / 6.2831853 * 36.0;
					float joint = min(fract(a), 1.0 - fract(a));
					float n = hash2(vec2(floor(a), 3.0));
					float side = min(0.13 - round_, round_ + 0.09);
					bool gap = joint < 0.045 || side < 0.014;
					lit = gap ? vec3(0.66, 0.58, 0.46) : mix(vec3(0.86, 0.81, 0.66), vec3(0.95, 0.90, 0.74), n);
					shade = lit * vec3(0.78, 0.75, 0.76);
				}
			} else if (sand < 0.0 || path < 0.0) {
				bool deep = sand < 0.0 && sand < path;
				lit = deep ? sand_lit.rgb : path_lit.rgb;
				shade = deep ? sand_shade.rgb : path_shade.rgb;
				float d = min(sand, path);
				// The wind has drawn soft lines in it, and there are grains.
				float height = noise2(p * vec2(0.9, 1.5)) + 0.35 * noise2(p * 3.1);
				float line = abs(fract(height * 5.0) - 0.5);
				float ink = deep ? 1.0 - smoothstep(0.03, 0.09, line) : 0.0;
				vec2 cell = floor(p * 15.0);
				vec2 off = fract(p * 15.0) - 0.25 - 0.5 * vec2(hash2(cell), hash2(cell + 9.0));
				ink = max(ink * 0.7, hash2(cell * 1.7) > 0.86 && length(off) < 0.14 ? 1.3 : 0.0);
				ink = max(ink, bark < 0.4 ? 0.0 : 0.9 * (1.0 - smoothstep(0.0, 0.05, -d)));
				lit *= 1.0 - 0.10 * ink * mix(0.3, 1.0, near);
				shade *= 1.0 - 0.08 * ink * mix(0.3, 1.0, near);
			} else {
				// Bark: two layers of chips, and the dark cut in the turf round it.
				vec2 low = chips(p, 0.21, 3.0);
				vec2 high = chips(p, 0.17, 11.0);
				vec2 one = high.y > 0.0 ? high : low;
				float tone = one.y > 0.0 ? mix(-0.17, 0.13, one.x) : -0.13;
				tone = mix(-0.02, tone, near);
				tone += noise2(p * 0.8) > 0.58 ? 0.035 : 0.0;
				tone -= 0.30 * (1.0 - smoothstep(0.02, 0.07, -bark));
				lit *= 1.0 + tone;
				shade *= 1.0 + tone * 0.8;
			}
		}
		v_wobble = paint_over(v_pos, far, 0.8, lit, shade) * 0.45;
	} else if (what == 1) {
		float soft = fwidth(p.x) + fwidth(p.y);
		lit = fur_lit.rgb;
		shade = fur_shade.rgb;
		vec2 q = vec2(abs(p.x), p.y);
		// Stripes on the forehead and the cheeks.
		float stripe = min(oval(p, vec2(0.0, 0.80), vec2(0.060, 0.30)), oval(q, vec2(0.20, 0.80), vec2(0.050, 0.22)));
		stripe = min(stripe, oval(q, vec2(0.93, 0.12), vec2(0.24, 0.048)));
		stripe = min(stripe, oval(q, vec2(0.95, -0.06), vec2(0.20, 0.042)));
		vec3 dark_fur = vec3(0.80, 0.44, 0.24);
		lit = mix(lit, dark_fur, 1.0 - smoothstep(-soft, soft, stripe));
		// The pale muzzle.
		float pale = min(oval(q, vec2(0.165, -0.34), vec2(0.255, 0.225)), oval(p, vec2(0.0, -0.53), vec2(0.20, 0.17)));
		lit = mix(lit, vec3(1.0, 0.955, 0.84), 1.0 - smoothstep(-soft, soft, pale));
		lit = mix(lit, vec3(0.965, 0.60, 0.54), 0.75 * (1.0 - smoothstep(-soft, soft, oval(q, vec2(0.64, -0.23), vec2(0.135, 0.10)))));
		// Eyes, nose and mouth.
		vec3 ink = vec3(0.27, 0.16, 0.13);
		float eye = oval(q, vec2(0.40, 0.17), vec2(0.115, 0.165));
		float shut = bow(q, vec2(0.40, 0.08), 0.135, vec2(0.0, 1.0), 0.35) - 0.026;
		float open = 1.0 - squeeze;
		lit = mix(lit, ink, (open > 0.5 ? 1.0 - smoothstep(-soft, soft, eye) : 1.0 - smoothstep(-soft, soft, shut)));
		if (open > 0.5) {
			lit = mix(lit, vec3(1.0, 0.98, 0.92), 1.0 - smoothstep(-soft, soft, oval(p, vec2(p.x > 0.0 ? 0.365 : -0.435, 0.235), vec2(0.038, 0.048))));
		}
		float nose = max(line(vec2(q.x, p.y), vec2(0.0, -0.165), vec2(0.045, -0.145)) - 0.042, -1.0);
		lit = mix(lit, vec3(0.93, 0.48, 0.47), 1.0 - smoothstep(-soft, soft, nose));
		float mouth = bow(q, vec2(0.085, -0.27), 0.085, vec2(0.0, -1.0), 0.05) - 0.017;
		mouth = min(mouth, line(p, vec2(0.0, -0.21), vec2(0.0, -0.27)) - 0.015);
		lit = mix(lit, ink, 1.0 - smoothstep(-soft, soft, mouth));
		float hair = min(line(q, vec2(0.50, -0.34), vec2(0.90, -0.27)), line(q, vec2(0.50, -0.42), vec2(0.86, -0.47)));
		lit = mix(lit, ink, 0.8 * (1.0 - smoothstep(-soft, soft, hair - 0.010)));
		shade = lit * vec3(0.80, 0.74, 0.76);
		// It is woven.
		vec2 thread = abs(fract(p * 24.0) - 0.5);
		float web = (1.0 - smoothstep(0.05, 0.16, min(thread.x, thread.y))) * (1.0 - smoothstep(2.0, 6.0, far));
		lit *= 1.0 - 0.07 * web;
		shade *= 1.0 - 0.07 * web;
		// The hollow she makes: painted, for the light alone hardly shows it.
		float hollow = smoothstep(0.16, 0.20, v_steep) * 0.45 + smoothstep(0.30, 0.34, v_steep) * 0.45;
		lit = mix(lit, shade, hollow);
		float rim = length(p);
		if (rim > 0.955) {
			lit = vec3(0.96, 0.92, 0.74);
			shade = vec3(0.82, 0.74, 0.55);
		}
		v_wobble = paint_over(v_pos, far, 2.0, lit, shade) * 0.6;
	} else {
		lit = water_lit.rgb;
		shade = water_shade.rgb;
		if (v_kind.x > 0.5) {
			float run = v_steep * 14.0 - TIME * 7.0;
			float streak = paint_noise(vec3(UV.x * 3.0, run, 1.0));
			lit = bright_lit.rgb;
			shade = bright_shade.rgb;
			if (streak > 0.52) {
				lit = foam_lit.rgb;
				shade = foam_shade.rgb;
			}
		} else {
			p = v_pos.xz - vec2(0.0, bowl.x);
			if (paint_noise(vec3(p * 9.0 + vec2(TIME * 0.22, -TIME * 0.17), TIME * 0.30)) > 0.60) {
				lit = bright_lit.rgb;
				shade = bright_shade.rgb;
			}
			float d = length(v_pos.xz - vec2(0.0, bowl.z));
			for (int i = 0; i < 3; i++) {
				float ring = fract(TIME * 0.9 + float(i) / 3.0);
				if (abs(d - 0.015 - ring * 0.20) < (0.004 + 0.006 * bowl.w) * (1.0 - ring) + 0.0015 && ring < 0.9) {
					lit = foam_lit.rgb;
					shade = foam_shade.rgb;
				}
			}
			if (d < 0.012 + 0.030 * bowl.w * (0.5 + paint_noise(vec3(p * 40.0, TIME * 6.0)))
					|| length(p) > bowl.y - 0.010 - 0.012 * paint_noise(vec3(p * 16.0, TIME * 0.6))) {
				lit = foam_lit.rgb;
				shade = foam_shade.rgb;
			}
		}
		paint_over(v_pos, far, 6.0, lit, shade);
		v_wobble = 0.0;
	}
	v_lit = lit;
	v_shade = shade;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = cel_shade(shade);
}

void light() {
	// (Water lets the light through: the jet is bright on both its sides.)
	vec3 n = what == 2 && v_kind.x > 0.5 ? normalize(NORMAL + LIGHT * 1.2) : NORMAL;
	DIFFUSE_LIGHT += cel_light(n, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 0.0);
}
