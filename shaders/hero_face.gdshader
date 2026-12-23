// The hero's head: smooth skin with the whole face painted on it, so that the eyes can look
// about and blink, and the mouth can laugh. Everything is measured in metres from the middle of
// the head (models/hero.py); the face looks toward -Z and x is to the hero's right.
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/cel.gdshaderinc"

uniform vec4 skin_lit : source_color = vec4(0.973, 0.863, 0.722, 1.0);
uniform vec4 skin_shade : source_color = vec4(0.890, 0.682, 0.553, 1.0);
uniform vec4 blush_lit : source_color = vec4(0.957, 0.690, 0.643, 1.0);
uniform vec4 blush_shade : source_color = vec4(0.851, 0.537, 0.510, 1.0);
uniform vec4 lips : source_color = vec4(0.690, 0.227, 0.271, 1.0);
uniform vec4 brow_lit : source_color = vec4(0.353, 0.227, 0.173, 1.0);
uniform vec4 brow_shade : source_color = vec4(0.263, 0.161, 0.122, 1.0);
uniform vec4 iris : source_color = vec4(0.647, 0.388, 0.227, 1.0);
uniform vec4 iris_low : source_color = vec4(0.859, 0.588, 0.341, 1.0);
uniform vec4 ink : source_color = vec4(0.200, 0.114, 0.086, 1.0);
// The outer eyelashes: 1 long, 0 none. How thick the brows are, and how much they arch.
uniform float lashes = 1.0;
uniform vec3 brow = vec3(0.0052, 0.012, 0.0);
// 0 none, 1 freckles, 2 rosy cheeks, 3 a plaster on the nose, 4 whiskers, 5 a star, 6 a heart.
uniform int extra = 0;
uniform vec4 extra_color : source_color = vec4(0.75, 0.45, 0.33, 1.0);

// What the face is doing just now (girl.gd).
// How far the eyes are shut (left, right), whether they shut into a smile (1) or in sleep (-1), and how big they are.
uniform vec4 lids = vec4(0.0, 0.0, 1.0, 1.0);
// Where they look: x to the hero's right, y up, -1 to 1.
uniform vec2 gaze = vec2(0.0);
// The brows: how far up, and how much the inner ends are raised (a worried or a curious look).
uniform vec2 brows = vec2(0.0);
// The mouth: how far open, how wide the smile is, and how much of an o it is.
uniform vec3 mouth = vec3(0.0, 1.0, 0.0);

varying vec3 v_at;
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;

void vertex() {
	v_at = VERTEX;
}

float cover(float inside, float px) {
	return clamp(inside / px + 0.5, 0.0, 1.0);
}

float line(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return mix(ra, rb, t) - length(p - a - ab * t);
}

float egg(vec2 p, vec2 r) {
	return (1.0 - length(p / r)) * min(r.x, r.y);
}

void lay(vec3 color, float how, inout vec3 lit, inout vec3 shade) {
	lit = mix(lit, color, how);
	shade = mix(shade, color, how);
}

void fragment() {
	vec3 at = v_at;
	float px = max(length(fwidth(at)) * 0.55, 0.00004);
	vec3 lit = skin_lit.rgb;
	vec3 shade = skin_shade.rgb;
	float bright = 0.0;    // what shines by itself: the sparks in the eyes
	if (at.z < -0.06) {
		vec2 p = at.xy;
		float side = p.x < 0.0 ? -1.0 : 1.0;
		vec2 q = vec2(abs(p.x), p.y);

		// ---- Cheeks and nose.
		float rosy = extra == 2 ? 1.0 : 0.0;
		float cheek = egg(q - vec2(0.121, -0.057), mix(vec2(0.0335, 0.0205), vec2(0.0400, 0.0270), rosy));
		float how = cover(cheek, max(px, 0.0025)) * mix(0.88, 1.0, rosy);
		lit = mix(lit, blush_lit.rgb, how);
		shade = mix(shade, blush_shade.rgb, how);
		how = cover(egg(p - vec2(0.0, -0.0285), vec2(0.0130, 0.0088)), px) * 0.95;
		lit = mix(lit, blush_lit.rgb, how);
		shade = mix(shade, blush_shade.rgb, how);

		// ---- What is painted on or stuck to the face.
		if (extra == 1) {
			float dots = max(max(0.0036 - length(q - vec2(0.098, -0.040)), 0.0030 - length(q - vec2(0.117, -0.034))), 0.0034 - length(q - vec2(0.108, -0.055)));
			dots = max(dots, max(0.0030 - length(q - vec2(0.130, -0.050)), 0.0028 - length(q - vec2(0.088, -0.054))));
			dots = max(dots, max(0.0027 - length(q - vec2(0.024, -0.030)), 0.0024 - length(p - vec2(0.013, -0.014))));
			float seen = cover(dots, px);
			lit = mix(lit, extra_color.rgb, seen * 0.85);
			shade = mix(shade, extra_color.rgb * 0.82, seen * 0.85);
		} else if (extra == 3) {
			// A plaster across the bridge of the nose.
			vec2 r = mat2(vec2(0.978, -0.208), vec2(0.208, 0.978)) * (p - vec2(0.002, -0.0235));
			vec2 d = abs(r) - vec2(0.0300, 0.0056);
			float strip = 0.0058 - length(max(d, vec2(0.0))) - min(max(d.x, d.y), 0.0);
			float seen = cover(strip, px);
			lit = mix(lit, vec3(0.956, 0.898, 0.741), seen);
			shade = mix(shade, vec3(0.835, 0.737, 0.561), seen);
			vec2 e = abs(r) - vec2(0.0100, 0.0088);
			float pad = min(-max(e.x, e.y), 0.0060);
			seen = cover(pad, px);
			lit = mix(lit, vec3(0.937, 0.792, 0.631), seen);
			shade = mix(shade, vec3(0.796, 0.624, 0.478), seen);
			vec2 h = vec2(abs(abs(r.x) - 0.0205) - 0.0038, abs(r.y) - 0.0042);
			seen = cover(0.0014 - length(h), px) * 0.8;
			lit = mix(lit, vec3(0.82, 0.64, 0.49), seen);
			shade = mix(shade, vec3(0.68, 0.49, 0.37), seen);
			seen = cover(0.0011 - abs(strip), px) * 0.55;
			lit = mix(lit, vec3(0.72, 0.50, 0.38), seen);
			shade = mix(shade, vec3(0.55, 0.36, 0.28), seen);
		} else if (extra == 4) {
			// Whiskers, as with face paint.
			float hair = max(line(q, vec2(0.088, -0.046), vec2(0.139, -0.036), 0.0026, 0.0010), line(q, vec2(0.089, -0.060), vec2(0.141, -0.060), 0.0026, 0.0010));
			hair = max(hair, line(q, vec2(0.087, -0.074), vec2(0.136, -0.084), 0.0026, 0.0010));
			float seen = cover(hair, px) * 0.92;
			lay(ink.rgb, seen, lit, shade);
			seen = cover(min(0.0085 - abs(p.x) * 0.75 + (p.y + 0.0285) * 0.55, -0.0215 - p.y), px);
			lay(ink.rgb, seen, lit, shade);
		} else if (extra == 5 || extra == 6) {
			// A star or a heart on one cheek.
			vec2 c = (p - vec2(0.119, -0.049)) / 0.0195;
			float shape;
			if (extra == 5) {
				float k = 6.28318 / 5.0;
				float a = abs(mod(atan(c.x, c.y) + 0.35 + 0.5 * k, k) - 0.5 * k);
				vec2 s = length(c) * vec2(sin(a), cos(a));
				vec2 e = 0.52 * vec2(sin(k * 0.5), cos(k * 0.5)) - vec2(0.0, 1.0);
				shape = -dot(s - vec2(0.0, 1.0), normalize(vec2(-e.y, e.x)));
			} else {
				vec2 s = vec2(abs(c.x), c.y);
				shape = max(0.46 - length(s - vec2(0.40, 0.30)), min(min(0.50 - dot(s, normalize(vec2(0.86, -0.80))), 0.36 - s.y), 0.86 - length(s)));
			}
			float seen = cover(shape * 0.0195, px);
			lit = mix(lit, extra_color.rgb, seen);
			shade = mix(shade, extra_color.rgb * 0.80, seen);
		}

		// ---- The eyes. e is measured from the middle of an eye, x growing outward.
		const vec2 EYE = vec2(0.0335, 0.0475);
		vec2 e = vec2(q.x - 0.0725, q.y - 0.001) / lids.w;
		float shut = clamp(side < 0.0 ? lids.x : lids.y, 0.0, 1.0);
		// The outer side of an eye is a little higher. Half shut it is lower instead: the other way round she would look angry.
		float droop = lids.z > 0.0 ? 0.10 : 0.16;
		e.y -= e.x * (mix(0.10, -droop, smoothstep(0.0, 0.40, shut)) + droop * smoothstep(0.72, 1.0, shut));
		float u = clamp(e.x / EYE.x, -0.985, 0.985);
		float bow = sqrt(1.0 - u * u);
		float lean = u / bow * EYE.y / EYE.x;
		// The line the lids meet in.
		float meet = lids.z > 0.0 ? -0.0165 + 0.0235 * (1.0 - u * u) : -0.0085 - 0.0165 * (1.0 - u * u);
		float meet_lean = (lids.z > 0.0 ? -0.0470 : 0.0330) * u / EYE.x;
		// (The upper lid stays round until it is down: a flat one is a cross look.)
		float round_lid = lids.z > 0.0 ? 0.0 : 0.0130 * sin(3.14159 * shut * shut);
		float top = mix(EYE.y * bow, meet, shut) + round_lid * (1.0 - u * u);
		float low = mix(-EYE.y * bow, meet, shut);
		float top_in = (top - e.y) / sqrt(1.0 + pow(mix(-lean, meet_lean, shut) - 2.0 * round_lid * u / EYE.x, 2.0));
		float low_in = (e.y - low) / sqrt(1.0 + pow(mix(lean, meet_lean, shut), 2.0));
		float ends = EYE.x - abs(e.x);
		float open = min(min(top_in, low_in), ends + 0.0006);
		if (shut < 0.96) {
			float in_eye = cover(open, px);
			vec3 ball = ink.rgb;
			vec2 look = e - vec2(gaze.x * side * 0.0050, gaze.y * 0.0055);
			// The iris fills the lower part, with a lighter bow at its foot.
			float ring = egg(look - vec2(0.0, -0.0115), vec2(0.0262, 0.0322));
			ball = mix(ball, iris.rgb, cover(ring, px));
			float bow_low = min(ring - 0.0028, -egg(look - vec2(0.0, 0.0010), vec2(0.0245, 0.0310)) * 1.0);
			ball = mix(ball, iris_low.rgb, cover(bow_low, px));
			ball = mix(ball, ink.rgb, cover(egg(look - vec2(0.0, -0.0040), vec2(0.0142, 0.0195)), px));
			// The sparks are on the same side in both eyes.
			vec2 s = vec2(e.x * side, e.y);
			float spark = max(egg(s - vec2(0.0115, 0.0195), vec2(0.0122, 0.0138)), egg(s - vec2(-0.0120, -0.0215), vec2(0.0062, 0.0066)));
			float shine = cover(spark, px) * in_eye;
			ball = mix(ball, vec3(1.0, 0.985, 0.94), cover(spark, px));
			lay(ball, in_eye, lit, shade);
			bright = shine;
		}
		// The upper lid is a strong line, thicker toward the outer corner.
		float over = mix(0.0030, 0.0062, smoothstep(-1.0, 0.7, u)) * mix(1.0, 0.72, shut);
		float lid = over - abs(top_in + over * 0.55 * (1.0 - shut));
		lid = min(min(lid, EYE.x + 0.0012 - abs(e.x)), over * 1.5 - abs(e.y - top));
		// Wide open it is a soft crescent over the eye, thin at the nose.
		float crescent = min(min(egg(e - vec2(0.0020, 0.0026), EYE + vec2(0.0024, 0.0032)), (e.y - 0.010 + e.x * 0.45) * 0.8), px - open);
		lid = mix(crescent, lid, smoothstep(0.02, 0.25, shut));
		if (lashes > 0.0) {
			// Two lashes at the outer corner. They sink with the lid.
			vec2 sink = vec2(0.0, (lids.z > 0.0 ? -0.034 : -0.043) * shut);
			vec2 l = e - sink;
			lid = max(lid, line(l, vec2(0.0265, 0.0300), vec2(0.0440, 0.0425), 0.0040, 0.0006));
			lid = max(lid, line(l, vec2(0.0320, 0.0170), vec2(0.0480, 0.0245), 0.0036, 0.0006));
		}
		lay(ink.rgb, cover(lid, px), lit, shade);

		// ---- Brows.
		float bx = (q.x - 0.0790) / 0.0345;
		float by = 0.0800 + brows.x * 0.016 - brow.y * bx * bx + (brow.z - brows.y * 0.012) * bx;
		float arch = brow.x * (1.0 - 0.75 * bx * bx) * (1.0 - 0.18 * bx);
		float b = arch - abs(q.y - by) / sqrt(1.0 + pow((-2.0 * brow.y * bx + brow.z) / 0.0345, 2.0)) - max(0.0, abs(bx) - 1.0) * 0.04;
		how = cover(b, px);
		lit = mix(lit, brow_lit.rgb, how);
		shade = mix(shade, brow_shade.rgb, how);

		// ---- The mouth.
		float gape = mouth.x;
		float half_wide = mix(0.0325 * mouth.y, 0.0130, mouth.z);
		vec2 m = p - vec2(0.0, -0.0795);
		if (gape > 0.03 || mouth.z > 0.03) {
			float t = clamp(m.x / half_wide, -0.99, 0.99);
			float upper = mix(0.0125 * t * t + 0.0045, 0.0150 * sqrt(1.0 - t * t), mouth.z);
			float deep = mix(0.0310, 0.0170, mouth.z) * max(gape, mouth.z);
			float lower = upper - (deep + 0.004) * sqrt(1.0 - t * t) - mix(0.0, 0.012 * sqrt(1.0 - t * t), mouth.z);
			float slope = sqrt(1.0 + pow(deep / half_wide * t / sqrt(1.0 - t * t), 2.0));
			float hole = min(min(upper - m.y, (m.y - lower) / slope), half_wide - abs(m.x));
			float inside = cover(hole, px);
			vec3 throat = lips.rgb * vec3(0.62, 0.42, 0.44);
			vec3 color = throat;
			float tongue = egg(m - vec2(0.0, -deep * 0.86), vec2(half_wide * 0.60, deep * 0.44));
			color = mix(color, vec3(0.925, 0.545, 0.525), cover(tongue, px) * (1.0 - step(0.5, mouth.z)));
			// A row of upper teeth in a wide laugh.
			float teeth = min(m.y - (upper - 0.0068 * (1.0 - mouth.z)), half_wide * 0.80 - abs(m.x));
			color = mix(color, vec3(1.0, 0.975, 0.90), cover(teeth, px) * step(0.35, gape) * (1.0 - step(0.5, mouth.z)));
			lay(color, inside, lit, shade);
			lay(ink.rgb, cover(0.0017 - abs(hole), px) * 0.9, lit, shade);
		} else {
			float t = m.x / half_wide;
			float smile = 0.0140 * t * t * mouth.y;
			float d = (m.y - smile) / sqrt(1.0 + pow(0.0280 * t * mouth.y / half_wide, 2.0));
			float thick = 0.0027 - max(0.0, abs(t) - 0.92) * 0.012;
			float s = thick - abs(d) - max(0.0, abs(t) - 1.0) * 0.05;
			// Little dimples end it.
			s = max(s, line(vec2(abs(m.x), m.y), vec2(half_wide * 1.02, 0.0115 * mouth.y), vec2(half_wide * 0.93, 0.0165 * mouth.y), 0.0024, 0.0016));
			lay(lips.rgb, cover(s, px), lit, shade);
		}
	}
	vec3 plain = lit;
	v_wobble = paint_over(at, length(VERTEX), 3.0, lit, shade) * 0.35;
	v_lit = lit;
	v_shade = shade;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = mix(cel_shade(shade), plain, bright * 0.75);
}

void light() {
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
}
