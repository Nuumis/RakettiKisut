// The skin of the hero's body and everything that is worn on it. It bends with the bones, but
// what is painted on it must not slide: the mesh carries along where each point was when it was
// sculpted (UV, UV2.x) and on what part it is (UV2.y: 0 trunk or skirt, 1 a sleeve, -1 a leg, 2 a hat,
// which does not bend at all). The patterns are drawn round each part by that place, in metres.
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/hero.gdshaderinc"
#include "res://shaders/hero_motifs.gdshaderinc"

// What another garment covers is pulled in, so that it never pokes through: how far down the
// arms and the legs, how far up from the soles (metres), and the trunk down to this height.
uniform vec4 covered = vec4(0.0, 0.0, 0.0, 9.0);
uniform float tuck = 0.012;
// Thicker by this much (metres): thin things are seen better on a shelf and in their picture.
uniform float plump = 0.0;
// A hem that is stuffed into a skirt or trousers: from this height down it is pulled in.
uniform float stuffed = 0.0;
// A long skirt that is lifted (it lies over her legs when she sits) falls down again this far from the waist, in metres
// along the cloth. girl.gd reckons with it: FALL_SOFT is there too.
uniform float falls = 0.0;
const float FALL_SOFT = 0.05;
const vec2 SKIRT = vec2(0.085, 0.455);  // SKIRT_WIDE and SKIRT_AT in hero_body.gd

// 0 plain, 1 stripes across, 2 stripes along, 3 many small pictures, 4 checks, 5 one picture on the
// chest or the front of a hat, 6 one broad band, 7 zigzag, 8 knitted, 9 woven of straw,
// 10 a knitted picture going round (snow stars and hearts), 11 scales or chain mail, 12 uneven spots, 13 diamonds.
uniform int pattern = 0;
uniform int motif = 1;
// How big: one stripe and one gap, the cell of a small picture, or the picture on the chest (metres).
uniform float pattern_size = 0.04;
// The second and the third colour of the pattern.
uniform vec4 print_lit : source_color = vec4(1.0);
uniform vec4 print_shade : source_color = vec4(0.9, 0.9, 0.9, 1.0);
uniform vec4 more_lit : source_color = vec4(1.0);
uniform vec4 more_shade : source_color = vec4(0.9, 0.9, 0.9, 1.0);
// Where the picture on the chest is, or the band.
uniform vec2 print_at = vec2(0.0, 0.525);
// How wide the garment is at the height of 0.27 m: a skirt opens like a cone below the waist.
uniform float hem_wide = 0.12;

const float ARM_OUT = 1.01229;  // 58 degrees, LEG_OUT 9 degrees: hero_rig.py
const float LEG_OUT = 0.15708;
const vec2 SHOULDER = vec2(0.12, 0.575);
const vec2 HIP = vec2(0.075, 0.31);
const float WAIST = 0.46;
const float TRUNK_WIDE = 0.105;
// A hat is about as round as this ball round the head; its brim goes on straight outward.
const vec2 HAT_AT = vec2(0.035, 0.035);
const float HAT_WIDE = 0.238;

// A place on an arm or a leg, seen as if it hung straight down from its joint.
vec3 hanging(vec3 at, vec2 joint, float out_turn) {
	float side = at.x < 0.0 ? -1.0 : 1.0;
	vec2 q = vec2(abs(at.x), at.y) - joint;
	float c = cos(out_turn);
	float s = sin(out_turn);
	return vec3((q.x * c + q.y * s) * side, -q.x * s + q.y * c, at.z);
}

void vertex() {
	vec3 at = vec3(UV, UV2.x);
	float in_by = 0.0;
	if (UV2.y > 1.5) {
		in_by = 0.0;
	} else if (UV2.y > 0.5) {
		float down = -hanging(at, SHOULDER, ARM_OUT).y;
		in_by = covered.x <= 0.0 ? 0.0 : 1.0 - smoothstep(covered.x - 0.022, covered.x - 0.004, down);
	} else if (UV2.y < -0.5) {
		float down = -hanging(at, HIP, LEG_OUT).y;
		in_by = covered.y <= 0.0 ? 0.0 : 1.0 - smoothstep(covered.y - 0.022, covered.y - 0.004, down);
		if (covered.z > 0.0) {
			in_by = max(in_by, smoothstep(0.31 - covered.z + 0.004, 0.31 - covered.z + 0.022, down));
		}
	} else {
		in_by = smoothstep(covered.w - 0.006, covered.w + 0.012, at.y) * (1.0 - smoothstep(0.583, 0.606, at.y));
	}
	if (falls > 0.0 && abs(UV2.y) < 0.5 && at.y < SKIRT.y) {
		vec2 out_way = at.xz / max(length(at.xz), 0.001);
		float far = length(vec2(length(at.xz) - SKIRT.x, SKIRT.y - at.y));
		float over = clamp(far - falls + FALL_SOFT, 0.0, 2.0 * FALL_SOFT);
		if (over > 0.0) {
			// It moves as far from its place as the cloth at `falls` does, and no further.
			vec3 lifted = VERTEX - at;
			float moves = min(far, falls + FALL_SOFT) - over * over / (4.0 * FALL_SOFT);
			VERTEX = at + lifted * moves / far;
			float turn = 2.0 * asin(clamp(length(lifted) / (2.0 * far), 0.0, 1.0)) * over / (2.0 * FALL_SOFT);
			turn *= dot(lifted, vec3(out_way.x, 1.0, out_way.y)) > 0.0 ? -1.0 : 1.0;
			vec3 axis = vec3(-out_way.y, 0.0, out_way.x);
			NORMAL = NORMAL * cos(turn) + cross(axis, NORMAL) * sin(turn) + axis * dot(axis, NORMAL) * (1.0 - cos(turn));
		}
	}
	if (in_by > 0.0) {
		VERTEX -= NORMAL * in_by * tuck;
	}
	VERTEX += NORMAL * plump;
	if (stuffed > 0.0 && abs(UV2.y) < 0.5) {
		// (Toward the middle, not along the normal: the underside of a hem faces down.)
		VERTEX.xz -= normalize(at.xz + 0.0001) * 0.036 * smoothstep(stuffed + 0.012, stuffed - 0.018, at.y);
	}
	v_first = COLOR;
	v_second = CUSTOM0;
}

// Round a tube: how far round (metres), how far along, and how many cells fit round it.
void round_it(vec3 at, float part, out float angle, out float along, out float wide) {
	if (part > 1.5) {
		vec2 q = vec2(at.x, at.z - HAT_AT.y);
		angle = atan(q.x, -q.y);
		// How high up over the edge of the ball, measured on it; below zero on a brim.
		float up = (at.y - HAT_AT.x - length(q)) / HAT_WIDE;
		along = up > -1.0 ? HAT_WIDE * (0.785398 + asin(min(up * 0.707107, 1.0))) : HAT_WIDE * (up + 1.0);
		wide = HAT_WIDE;
	} else if (part > 0.5) {
		vec3 q = hanging(at, SHOULDER, ARM_OUT);
		angle = atan(q.x, -q.z);
		along = q.y;
		wide = 0.047;
	} else if (part < -0.5) {
		vec3 q = hanging(at, HIP, LEG_OUT);
		angle = atan(q.x, -q.z);
		along = q.y;
		wide = 0.058;
	} else {
		angle = atan(at.x, -at.z);
		along = at.y - WAIST;
		wide = TRUNK_WIDE;
	}
}

// (area vaatteet) A knitted band, eight stitches wide and going round: stars, a line, hearts, a line. Each row is a number of
// eight bits, the lowest row first; between two bands there is plain cloth.
const int NORSE[22] = int[22](255, 0, 170, 85, 0, 0, 16, 56, 124, 254, 254, 108, 0, 0, 146, 84, 56, 254, 56, 84, 146, 0);

// How wide a hat is, that far along it.
float hat_ring(float along) {
	return along > 0.0 ? HAT_WIDE * max(cos(along / HAT_WIDE), 0.05) : HAT_WIDE - along;
}

void fragment() {
	vec3 at = vec3(UV, UV2.x);
	float px = max(length(fwidth(at)) * 0.6, 0.00004);
	int which = strongest(v_first, v_second);
	vec3 lit = lit_colors[which].rgb;
	vec3 shade = shade_colors[which].rgb;
	if (pattern > 0 && which == 0) {
		float angle;
		float along;
		float wide;
		float part = UV2.y;
		round_it(at, part, angle, along, wide);
		bool on_hat = part > 1.5;
		bool cone = abs(part) < 0.5 && along < 0.0;
		float opens = cone ? (hem_wide - TRUNK_WIDE) / 0.19 : 0.0;  // how much wider for each metre down
		float slope = sqrt(1.0 + opens * opens);
		float here = along * slope;                                   // metres along the cloth
		float first = 0.0;
		float second = 0.0;
		if (pattern == 1) {
			first = cover((0.25 - abs(fract(here / pattern_size) - 0.5)) * pattern_size, px);
		} else if (pattern == 2) {
			float n = floor(6.28318 * wide / pattern_size + 0.5);
			float u = angle / 6.28318 * n;
			float r = on_hat ? hat_ring(along) : wide - along * opens;
			first = cover((0.25 - abs(fract(u) - 0.5)) * 6.28318 * r / n, px);
		} else if (pattern == 3) {
			float row = floor(here / pattern_size);
			float r = on_hat ? hat_ring((row + 0.5) * pattern_size) : wide - (row + 0.5) * pattern_size / slope * opens;
			float n = max(3.0, floor(6.28318 * r / pattern_size + 0.5));
			float u = angle / 6.28318 * n + 0.5 * mod(row, 2.0);
			vec2 cell = vec2((fract(u) - 0.5) * 6.28318 * r / n, (fract(here / pattern_size) - 0.5) * pattern_size);
			vec2 inside = draw_motif(motif, cell / (pattern_size * 0.40)) * pattern_size * 0.40;
			first = cover(inside.x, px);
			second = cover(inside.y, px);
		} else if (pattern == 4) {
			float n = floor(6.28318 * wide / pattern_size + 0.5);
			float r = on_hat ? hat_ring(along) : wide - along * opens;
			float a = cover((0.25 - abs(fract(angle / 6.28318 * n) - 0.5)) * 6.28318 * r / n, px);
			float b = cover((0.25 - abs(fract(here / pattern_size) - 0.5)) * pattern_size, px);
			// Where two bands cross the colour is full, elsewhere half.
			first = 0.5 * a + 0.5 * b;
		} else if (pattern == 5) {
			if (at.z < 0.0 && (abs(part) < 0.5 || on_hat)) {
				vec2 inside = draw_motif(motif, (vec2(at.x, on_hat ? along : at.y) - print_at) * vec2(-1.0, 1.0) / (pattern_size * 0.5)) * pattern_size * 0.5;
				first = cover(inside.x, px);
				second = cover(inside.y, px);
			}
		} else if (pattern == 6) {
			first = abs(part) < 0.5 || on_hat ? cover(pattern_size * 0.5 - abs((on_hat ? along : at.y) - print_at.y), px) : 0.0;
		} else if (pattern == 7) {
			float n = floor(6.28318 * wide / pattern_size + 0.5);
			float zig = abs(fract(angle / 6.28318 * n) - 0.5) * pattern_size;
			first = cover((0.2 - abs(fract((here + zig) / pattern_size) - 0.5)) * pattern_size * 0.8, px);
		} else if (pattern == 8) {
			// Rows of stitches: seen only from near.
			float n = floor(6.28318 * wide / 0.013 + 0.5);
			float u = fract(angle / 6.28318 * n) - 0.5;
			float v = fract(here / 0.011 + abs(u) * 0.9) - 0.5;
			float near = 1.0 - smoothstep(0.0009, 0.0026, px);
			float line = max(cover((0.07 - abs(abs(u) - 0.5)) * 0.013, px), cover((0.09 - abs(v)) * 0.011, px) * 0.55) * near;
			lit = mix(lit, shade, line * 0.55);
			shade = darker(shade, line * 0.35);
		} else if (pattern == 9) {
			// Straw: short strands over and under each other.
			float high = pattern_size;
			float row = floor(here / high);
			float r = on_hat ? hat_ring((row + 0.5) * high) : wide - (row + 0.5) * high / slope * opens;
			float n = max(4.0, floor(6.28318 * r / (high * 2.4) + 0.5));
			vec2 cell = vec2((fract(angle / 6.28318 * n + 0.5 * mod(row, 2.0)) - 0.5) * 6.28318 * r / n, (fract(here / high) - 0.5) * high);
			vec2 half_cell = vec2(3.14159 * r / n, high * 0.5);
			float strand = m_ball(cell, vec2(0.0), half_cell * vec2(1.10, 1.02));
			float near = 1.0 - smoothstep(0.0012, 0.0034, px);
			float line = (1.0 - cover(strand - 0.0006, px)) * near;
			lit = mix(lit, shade, line * 0.62);
			shade = darker(shade, line * 0.40);
		} else if (pattern == 10) {
			float high = pattern_size;
			float n = floor(6.28318 * wide / (high * 8.0) + 0.5) * 8.0;
			float r = on_hat ? hat_ring(along) : wide - along * opens;
			vec2 q = vec2(angle / 6.28318 * n, here / high + 100.0);
			ivec2 at_stitch = ivec2(int(mod(floor(q.x), 8.0)), int(mod(floor(q.y), 30.0)));
			vec2 cell = (fract(q) - 0.5) * vec2(6.28318 * r / n, high);
			float bit = at_stitch.y < 22 && ((NORSE[at_stitch.y] >> at_stitch.x) & 1) == 1 ? 1.0 : 0.0;
			// Far away the stitches run together to an even tone.
			float far = smoothstep(high * 0.35, high * 0.9, px);
			float hearts = at_stitch.y >= 6 && at_stitch.y < 12 ? 1.0 : 0.0;
			float some = at_stitch.y < 22 ? 0.42 : 0.0;
			float stitch = mix(bit, some, far);
			first = stitch * (1.0 - hearts);
			second = stitch * hearts;
			float line = (1.0 - smoothstep(0.0009, 0.0026, px)) * cover(max(abs(cell.x) - high * 0.42, abs(cell.y) - high * 0.42), px);
			lit = mix(lit, shade, line * 0.35);
		} else if (pattern == 11) {
			// Round scales lying one over the other: each has a darker edge below.
			float r = on_hat ? hat_ring(along) : wide - along * opens;
			float n = floor(6.28318 * wide / pattern_size + 0.5);
			float high = pattern_size * 0.62;
			float best = 0.0;
			for (int k = 0; k < 2; k++) {
				float row = floor(here / high) + float(k);
				vec2 q = vec2((fract(angle / 6.28318 * n + 0.5 * mod(row, 2.0)) - 0.5) * 6.28318 * r / n, here - row * high);
				float inside = pattern_size * 0.56 - length(q - vec2(0.0, high * 0.42));
				if (inside > 0.0 || k == 1) {
					best = inside;
					break;
				}
			}
			float near = 1.0 - smoothstep(pattern_size * 0.10, pattern_size * 0.30, px);
			first = (1.0 - cover(best - pattern_size * 0.09, px)) * near + 0.25 * (1.0 - near);
		} else if (pattern == 12) {
			// Spots of many sizes, none quite in its place.
			float row = floor(here / pattern_size);
			float r = on_hat ? hat_ring((row + 0.5) * pattern_size) : wide - (row + 0.5) * pattern_size / slope * opens;
			float n = max(3.0, floor(6.28318 * r / pattern_size + 0.5));
			float u = angle / 6.28318 * n + 0.5 * mod(row, 2.0);
			vec2 who = floor(vec2(mod(floor(u), n), row + floor(part + 0.5) * 7.0) + 0.5);  // (whole numbers, or the dice change from dot to dot)
			vec3 dice = fract(sin(vec3(dot(who, vec2(12.99, 78.23)), dot(who, vec2(39.35, 11.14)), dot(who, vec2(73.16, 52.24)))) * 43758.5);
			vec2 cell = vec2((fract(u) - 0.5) * 6.28318 * r / n, (fract(here / pattern_size) - 0.5) * pattern_size) / pattern_size;
			cell -= (dice.xy - 0.5) * 0.24;
			first = cover(m_ball(cell, vec2(0.0), vec2(0.20 + 0.15 * dice.z, 0.22 + 0.13 * dice.x)) * pattern_size, px);
		} else if (pattern == 13) {
			// Diamonds standing on their points, and thin lines crossing over them.
			float n = floor(6.28318 * wide / pattern_size + 0.5);
			float r = on_hat ? hat_ring(along) : wide - along * opens;
			vec2 q = vec2(fract(angle / 6.28318 * n) - 0.5, fract(here / (pattern_size * 1.4)) - 0.5);
			float size = 6.28318 * r / n;
			first = cover((0.5 - abs(q.x) - abs(q.y)) * size * 0.75, px);
			second = cover(0.0016 - abs(abs(abs(q.x) - 0.5) - abs(q.y)) * size * 0.75, px);
		}
		lit = mix(lit, print_lit.rgb, first);
		shade = mix(shade, print_shade.rgb, first);
		lit = mix(lit, more_lit.rgb, second);
		shade = mix(shade, more_shade.rgb, second);
	}
	float line = groove(v_second.w);
	lit = darker(lit, line);
	shade = darker(shade, line);
	v_wobble = paint_over(at, length(VERTEX), 3.0, lit, shade);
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
