// The skin of every cat: the same two tones as everything else (cel.gdshader),
// with the coat and the face painted straight onto it.
//
// The skin bends with the bones, but the paint must not slide. So the mesh
// (cat_shape.gd) carries along where each point was while the cat stood still:
// `at` below. All patterns are drawn by that place, in metres. Where two parts
// of the skin meet they get the same paint, as it only depends on the place.
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/cel.gdshaderinc"

const int FUR = 0;
const int BELLY = 1;
const int SOCKS = 2;
const int TIP = 3;
const int EARS = 4;
const int STRIPES = 5;
const int PATCH = 6; // and the two after it
const int PINK = 9;
const int MASK = 10;

const int P_BODY = 0;
const int P_HEAD = 1;
const int P_FORELEG = 2;
const int P_HINDLEG = 3;
const int P_TAIL = 4;
const int P_EAR = 5;
const int P_WHISKER = 6;

// The coat (cat_coat.gd).
uniform vec4 lits[11] : source_color;
uniform vec4 shades[11] : source_color;
uniform vec4 iris_lit : source_color = vec4(0.5, 0.7, 0.3, 1.0);
uniform vec4 iris_shade : source_color = vec4(0.4, 0.5, 0.2, 1.0);
uniform vec4 ink : source_color = vec4(0.26, 0.16, 0.12, 1.0);
uniform float eye_glow = 0.0;       // 1: the eyes shine in the dark
// How far down a leg the sock begins (front, hind), and along the tail its tip.
uniform vec3 from = vec3(2.0);
uniform float tabby = 0.0;          // how strong the stripes are
uniform float freckles = 0.0;       // round spots along the back instead (martians)
uniform float ear_paint = 0.0;
uniform float mask = 0.0;           // a dark face, like a siamese
uniform float bib = 0.0;            // how far up the white of the belly comes
uniform float blaze = 0.0;          // a white stripe up the face
uniform vec4 spots[6];              // patches: where, and how big
uniform int spot_color[6];

// The build (cat_shape.gd).
uniform vec3 head_at;
uniform float head_big = 1.0;
uniform vec4 eye = vec4(0.046, -0.006, 0.025, 0.0275);
uniform float back_y = 0.29;
uniform float belly_y = 0.2;
uniform float chest_z = -0.1;
uniform float tail_z = 0.17;
uniform vec4 haunch;                // the thigh from the side: hip and knee (z, y)
uniform vec2 haunch_wide;
uniform vec4 paws = vec4(0.04, -0.14, 0.043, 0.09);

// What this one cat is doing with its face (every cat has a material of its own for
// these: a browser can only tell the first 16 things with instance uniforms apart): the edges of the upper and the
// lower lid (1 wide open ... -1), how wide the pupils are and the mouth open.
uniform vec4 face = vec4(1.0, -1.0, 0.5, 0.0);
// Where it looks (x to its right), and how near the camera must be for whiskers.
uniform vec2 gaze = vec2(0.0);
// 1 when it sits or lies: then the line of its thigh shows on its side.
uniform float folded = 0.0;

varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;

void vertex() {
	if (UV2.y > 5.5) {
		float far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
		VERTEX += NORMAL * 0.0010 * (1.0 - smoothstep(2.2, 3.6, far));
	}
}

// How much of this pixel something covers that reaches `inside` metres past it.
float cover(float inside, float px) {
	return clamp(inside / px + 0.5, 0.0, 1.0);
}

// How far outside the outline of the thigh a place is, seen from the side, in x;
// y is 0 at the hip and 1 at the knee, z grows toward the tail.
vec3 thigh(vec3 at) {
	vec2 down = haunch.zw - haunch.xy;
	vec2 q = at.zy - haunch.xy;
	float u = clamp(dot(q, down) / dot(down, down), 0.0, 1.0);
	q -= down * u;
	return vec3(length(q) - mix(haunch_wide.x, haunch_wide.y, u), u, q.x);
}

// The pale underside, with muzzle, chin and chest: metres inside its edge.
float pale(vec3 at, vec3 h, float wave) {
	float ahead = smoothstep(chest_z + 0.015, chest_z - 0.045, at.z);
	float size = chest_z / -0.108; // how long the cat is
	float between = smoothstep(chest_z + 0.035, chest_z + 0.07, at.z) * (1.0 - smoothstep(0.062 * size, 0.100 * size, at.z));
	// It rises in a soft bow between the legs.
	float bow = clamp((at.z - chest_z - 0.012) / (0.088 * size - chest_z), 0.0, 1.0);
	bow = 4.0 * bow * (1.0 - bow);
	float line = mix(belly_y - 0.062 + 0.034 * bow, back_y + 0.02, ahead) + bib * 0.035 * (1.0 - ahead) + wave * 0.006;
	// It goes on between the hind legs: a cat that sits up shows all of its belly.
	float seat = smoothstep(0.040 * size, 0.070 * size, at.z) * (1.0 - smoothstep(0.140 * size, 0.165 * size, at.z));
	line = max(line, belly_y - 0.080 + 0.052 * seat + wave * 0.004);
	// Between the front legs it ends in a point.
	float shield = smoothstep(belly_y - 0.045, belly_y + 0.035, at.y);
	float wide = mix(max(mix(0.016, 0.09, between), 0.060 * seat), (0.052 + bib * 0.03) * shield - 0.004, ahead) + wave * 0.005;
	float under = min(line - at.y, wide - abs(at.x));
	// On the outside it stops at the thigh.
	under = min(under, at.y - belly_y * 0.36);
	under = min(under, max(thigh(at).x + 0.004 + wave * 0.003, 0.034 - abs(at.x)));
	// On the head: round the mouth, under the chin, and up the nose if there is a blaze.
	float front = smoothstep(0.02, -0.02, h.z);
	float muzzle = (1.0 - length((h.xy - vec2(0.0, -0.043)) / vec2(0.056 + bib * 0.020, 0.037 + bib * 0.008))) * 0.038;
	float chin = (1.0 - length((h.xy - vec2(0.0, -0.086)) / vec2(0.066 + bib * 0.012, 0.050 + bib * 0.012))) * 0.05;
	float stripe = blaze * 0.021 * (1.0 - smoothstep(0.0, 0.075, h.y)) - abs(h.x) + wave * 0.003 - step(0.075, h.y) - (1.0 - step(0.001, blaze));
	float on_head = max(max(muzzle, chin), stripe);
	on_head = mix(-0.05, on_head, front);
	float is_head = smoothstep(0.155, 0.130, length(h * vec3(0.9, 1.0, 1.0)));
	return mix(under, max(on_head, min(under, -h.y - 0.05)), is_head);
}

// The dark bands of a tabby cat.
float bands(vec3 at, vec3 h, int part, float along, float wave) {
	float f = -0.05;
	if (part == P_HEAD || part == P_EAR) {
		// An M on the forehead, and two lines back from each eye.
		float x = abs(h.x);
		float up = h.y;
		float a = 0.0052 - abs(x - 0.011 - 0.10 * max(up - 0.04, 0.0)) * 1.1 - max(0.0, 0.036 - up) * 0.35 - max(0.0, up - 0.082) * 0.2;
		float b = 0.0048 - abs(x - 0.033 - 0.22 * max(up - 0.05, 0.0)) - max(0.0, 0.046 - up) * 0.4 - max(0.0, up - 0.080) * 0.2;
		f = max(a, b);
		if (h.z < 0.055) {
			float side = smoothstep(0.070, 0.082, x);
			float c = 0.0050 - abs(up + 0.004 - (x - 0.08) * 0.1 + h.z * 0.10);
			float d = 0.0046 - abs(up + 0.030 + h.z * 0.10);
			f = max(f, max(c, d) - (1.0 - side) * 0.02 - max(0.0, h.z - 0.02) * 0.2);
		}
		if (h.z > 0.02) {
			// Down the back of the head.
			f = max(f, 0.005 - abs(x - 0.016) - max(0.0, 0.0 - up) * 0.1);
		}
	} else if (part == P_TAIL && at.z > tail_z + 0.01) {
		float u = (at.z - tail_z) * 19.0;
		f = (0.30 - abs(fract(u) - 0.5)) / 19.0;
	} else {
		float down = clamp((back_y - at.y) / (back_y - belly_y + 0.012), 0.0, 1.6);
		float u = at.z * 21.0 + wave * 0.35 + down * down * 0.45;
		f = (0.31 * (1.0 - down * 0.92) - abs(fract(u) - 0.5)) / 21.0;
		// A dark line along the back joins them.
		f = max(f, 0.0095 - abs(at.x) - max(0.0, 0.016 - (at.y - back_y + 0.03)) * 0.8);
		if (at.z < chest_z - 0.03) {
			f = -0.05;
		}
		if ((part == P_FORELEG || part == P_HINDLEG) && at.y < belly_y - 0.03) {
			f = (0.17 - abs(fract(at.y * 27.0) - 0.5)) / 27.0 - 0.0005;
		}
	}
	return f;
}

void lay(int which, float how, inout vec3 lit, inout vec3 shade) {
	lit = mix(lit, lits[which].rgb, how);
	shade = mix(shade, shades[which].rgb, how);
}

void fragment() {
	vec3 at = vec3(UV, UV2.x);
	int part = int(UV2.y + 0.5);
	float along = COLOR.r;
	float px = max(length(fwidth(at)) * 0.6, 0.00005);
	vec3 h = (at - head_at) / head_big;
	float wave = paint_noise(at * 34.0 + 7.0) * 2.0 - 1.0;

	vec3 lit = lits[FUR].rgb;
	vec3 shade = shades[FUR].rgb;
	for (int i = 0; i < 6; i++) {
		if (spots[i].w > 0.0) {
			lay(spot_color[i], cover(spots[i].w * (1.0 + wave * 0.22) - length(at - spots[i].xyz), px), lit, shade);
		}
	}
	if (ear_paint > 0.0) {
		float near_ear = 0.044 - length((h - vec3(0.066 * sign(h.x), 0.082, 0.010)) * vec3(1.0, 1.0, 0.8));
		lay(EARS, part == P_EAR ? 1.0 : cover(near_ear + wave * 0.004, px) * float(part == P_HEAD), lit, shade);
	}
	if (tabby > 0.0) {
		lay(STRIPES, cover(bands(at, h, part, along, wave), px) * tabby, lit, shade);
	}
	if (freckles > 0.0 && part != P_TAIL && part != P_EAR) {
		vec2 cell = vec2(at.z * 26.0, at.x * 26.0);
		cell.x += 0.5 * mod(floor(cell.y), 2.0);
		float dot_size = (0.30 - length(fract(cell) - 0.5)) / 26.0;
		lay(STRIPES, cover(min(dot_size, at.y - back_y + 0.040 - (part == P_HEAD ? head_at.y + 0.075 * head_big - back_y : 0.0)), px) * freckles, lit, shade);
	}
	if (mask > 0.0 && part == P_HEAD) {
		float dark = (1.0 - length((h.xy - vec2(0.0, -0.016)) / vec2(0.074, 0.060))) * 0.06;
		lay(MASK, cover(min(dark + wave * 0.004, -0.02 - h.z), px) * mask, lit, shade);
	}
	if (part != P_TAIL && part != P_EAR) {
		lay(BELLY, cover(pale(at, h, wave), px) * (1.0 - mask * float(part == P_HEAD && h.z < 0.0)), lit, shade);
	}
	if (part == P_FORELEG) {
		lay(SOCKS, cover((along - from.x) * 0.2 + wave * 0.003, px), lit, shade);
	} else if (part == P_HINDLEG) {
		lay(SOCKS, cover((along - from.y) * 0.2 + wave * 0.003, px), lit, shade);
	} else if (part == P_TAIL) {
		lay(TIP, cover((along - from.z) * 0.35 + wave * 0.004, px), lit, shade);
	} else if (part == P_EAR) {
		lay(PINK, smoothstep(0.42, 0.50, COLOR.g), lit, shade);
	}

	// The lines between the toes.
	if ((part == P_FORELEG || part == P_HINDLEG) && at.y < 0.022) {
		vec2 paw = part == P_FORELEG ? paws.xy : paws.zw;
		float toe = 0.0011 - abs(abs(abs(at.x) - paw.x) - 0.0075);
		toe = min(toe, min(0.0175 - at.y, paw.y - at.z));
		float how = cover(toe, px) * 0.75;
		lit = mix(lit, ink.rgb, how * 0.8);
		shade = mix(shade, ink.rgb, how * 0.8);
	}

	// The pads under its paws: one big and four small ones.
	if ((part == P_FORELEG || part == P_HINDLEG) && at.y < 0.0045) {
		vec2 q = part == P_FORELEG ? vec2(abs(at.x) - paws.x, at.z - paws.y - 0.004) : vec2(abs(at.x) - paws.z, at.z - paws.w - 0.006);
		float pad = (1.0 - length((q - vec2(0.0, 0.0085)) / vec2(0.0125, 0.0090))) * 0.0090;
		pad = max(pad, (1.0 - length((vec2(abs(q.x), q.y) - vec2(0.0058, -0.0130)) / vec2(0.0043, 0.0062))) * 0.0043);
		pad = max(pad, (1.0 - length((vec2(abs(q.x), q.y) - vec2(0.0152, -0.0045)) / vec2(0.0040, 0.0058))) * 0.0040);
		lay(PINK, cover(pad, px), lit, shade);
	}

	if (folded > 0.0 && (part == P_BODY || part == P_HINDLEG)) {
		vec3 edge = thigh(at);
		float thin = 0.0017 * folded * smoothstep(1.0, 0.6, edge.y) - max(0.0, edge.z) * 0.04;
		float how = cover(thin - abs(edge.x), px) * 0.62 * step(0.03, abs(at.x));
		lit = mix(lit, ink.rgb, how);
		shade = mix(shade, ink.rgb, how);
	}

	float shines = 0.0;
	if (part == P_HEAD && h.z < -0.02) {
		float hpx = px / head_big;
		// ---- An eye. x grows outward from the middle of the face.
		float side = h.x < 0.0 ? -1.0 : 1.0;
		vec2 e = vec2(abs(h.x) - eye.x, h.y - eye.y);
		// The outer corner is higher, but droops when the cat is sleepy.
		float tilt = mix(-0.26, 0.14, smoothstep(0.35, 0.95, face.x));
		e = vec2(e.x * 0.985 + e.y * tilt, e.y * 0.985 - e.x * tilt);
		float t = clamp(e.x / eye.z, -0.97, 0.97);
		float bow = sqrt(1.0 - t * t);
		float lean = t / (bow * eye.z);
		float top = face.x * eye.w * bow;
		float low = face.y * eye.w * bow;
		float top_in = (top - e.y) / sqrt(1.0 + pow(face.x * eye.w * lean, 2.0));
		float low_in = (e.y - low) / sqrt(1.0 + pow(face.y * eye.w * lean, 2.0));
		float ends = eye.z - abs(e.x);
		float open = min(min(top_in, low_in), ends);
		float in_eye = cover(open, hpx);
		if (in_eye > 0.0 || ends > -0.012) {
			vec3 ball = iris_lit.rgb;
			vec3 ball_shade = iris_shade.rgb;
			// Darker under the upper lid.
			float under_lid = smoothstep(eye.w * 0.75, 0.0, eye.w * face.x * bow - e.y);
			ball = mix(ball, iris_shade.rgb, under_lid * 0.85);
			vec2 look = e - vec2(gaze.x * side * eye.z * 0.34, gaze.y * eye.w * 0.28);
			float slit = mix(0.40, 0.82, face.z);
			float tall = mix(0.80, 0.84, face.z);
			float pupil = (1.0 - length(look / (eye.zw * vec2(slit, tall)))) * eye.z * slit;
			ball = mix(ball, ink.rgb * 0.55, cover(pupil, hpx));
			ball_shade = mix(ball_shade, ink.rgb * 0.5, cover(pupil, hpx));
			// The sparkle is on the same side in both eyes.
			vec2 spark = vec2(h.x * 0.985 - side * eye.x, e.y) - vec2(0.30, 0.38) * eye.zw;
			float bright = cover(0.0064 * eye.z / 0.025 - length(spark), hpx);
			vec2 spark2 = vec2(h.x * 0.985 - side * eye.x, e.y) - vec2(-0.30, -0.42) * eye.zw;
			bright = max(bright, cover(0.0030 * eye.z / 0.025 - length(spark2), hpx) * 0.8);
			ball = mix(ball, vec3(1.0, 0.99, 0.95), bright);
			ball_shade = mix(ball_shade, vec3(0.93, 0.92, 0.92), bright);
			lit = mix(lit, ball, in_eye);
			shade = mix(shade, ball_shade, in_eye);
			shines = in_eye * eye_glow;
			// The lids: a strong line above, thicker toward the outer corner, and a fine one below.
			float over = 0.0030 + 0.0014 * t - max(0.0, abs(e.y - top) - 0.010);
			float lid = over - abs(top_in);
			float below = 0.0012 - abs(low_in) - max(0.0, abs(e.y - low) - 0.010);
			float within = step(abs(e.x), eye.z * 1.0);
			float line = max(cover(lid, hpx), cover(below, hpx) * 0.8) * within;
			// A little flick at the outer corner.
			vec2 f = e - vec2(eye.z * 0.97, 0.0);
			float flick = 0.0030 - abs(f.y - f.x * 0.55) - max(0.0, f.x - 0.005) * 0.6 - max(0.0, -0.002 - f.x);
			line = max(line, cover(flick, hpx));
			lit = mix(lit, ink.rgb, line);
			shade = mix(shade, ink.rgb, line);
			shines *= 1.0 - line;
		}
		// ---- The mouth: a small w, or an open one.
		vec2 m = vec2(abs(h.x), h.y + 0.0335);
		float w = 0.0017 - abs(length(m - vec2(0.0118, 0.0)) - 0.0118) - max(0.0, m.y) * 2.0;
		w = max(w, min(0.0015 - m.x, min(m.y + 0.002, 0.014 - m.y)));
		if (face.w > 0.02) {
			float gape = (1.0 - length((vec2(h.x, h.y + 0.0480 + 0.002 * face.w)) / vec2(0.0165, 0.0130 * face.w))) * 0.0130;
			// The little w stays as the upper lip, above the open mouth.
			w = min(w, 0.001 - gape);
			float tongue = min(gape - 0.002, 0.0080 - length((vec2(h.x, h.y + 0.0590)) * vec2(0.7, 1.0)));
			vec3 inside = mix(vec3(0.45, 0.16, 0.18), vec3(0.93, 0.52, 0.50), cover(tongue, hpx));
			lit = mix(lit, inside, cover(gape, hpx));
			shade = mix(shade, inside * 0.85, cover(gape, hpx));
			w = max(w, 0.0011 - abs(gape));
		}
		float drawn = cover(w, hpx);
		lit = mix(lit, ink.rgb, drawn);
		shade = mix(shade, ink.rgb, drawn);
		// ---- The nose.
		vec2 n = h.xy - vec2(0.0, -0.0160);
		float nose = min(0.0046 - n.y, (0.0068 - abs(n.x) * 0.80 + n.y * 0.70) * 0.94);
		float rim = cover(nose + 0.0011, hpx);
		lit = mix(lit, ink.rgb, rim * 0.55);
		shade = mix(shade, ink.rgb, rim * 0.55);
		lay(PINK, cover(nose, hpx), lit, shade);
	}
	if (part == P_WHISKER) {
		lit = ink.rgb;
		shade = ink.rgb;
	}

	vec3 plain = lit;
	v_wobble = paint_over(at, length(VERTEX), 3.0, lit, shade);
	v_lit = mix(lit, plain, shines);
	v_shade = mix(shade, plain, shines);
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = mix(cel_shade(v_shade), plain, shines);
}

void light() {
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
}
