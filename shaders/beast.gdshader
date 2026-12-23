// The skin of the animals sculpted with models/animal_clay.py: the same two tones and the same
// paints as clay.gdshader, and more of what a coat and a face need:
// - the border between two paints is wavy, like the edge of real fur, and smooth from near
// - in the folds (behind a leg, under the chin) the shade begins earlier
// - eyes with an iris, a shine and lids, and thin ink lines (mouth, toes), painted on the skin
// The skin bends with the bones, but the paint must not slide. So the mesh carries along where
// each point was while the animal stood still: `at` below.
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/cel.gdshaderinc"

uniform vec4 lit_colors[8] : source_color;
uniform vec4 shade_colors[8] : source_color;
// How far the edges of the coat wave, and how small the waves are (in metres and waves for each metre).
uniform vec2 fuzz = vec2(0.10, 70.0);
uniform float folds = 0.9;

uniform vec4 ink : source_color = vec4(0.20, 0.12, 0.10, 1.0);
uniform vec4 iris_lit : source_color = vec4(0.55, 0.33, 0.18, 1.0);
uniform vec4 iris_shade : source_color = vec4(0.25, 0.14, 0.10, 1.0);
// The ring of paler (or darker) fur round the eye: its colours, and how wide it is (alpha of ring_lit, in half eyes).
uniform vec4 ring_lit : source_color = vec4(1.0, 0.98, 0.9, 0.0);
uniform vec4 ring_shade : source_color = vec4(0.8, 0.75, 0.65, 1.0);
// The right eye, from the model's marks: where it is and half its width; which way it looks and half its
// height; which way its outer corner is, and 1 if both eyes have their shine on the same side.
uniform vec4 eye_at = vec4(0.0);
uniform vec4 eye_out = vec4(0.0, 0.0, -1.0, 0.0);
uniform vec4 eye_side = vec4(1.0, 0.0, 0.0, 1.0);
uniform vec3 eye_up = vec3(0.0, 1.0, 0.0);
// How much of the eye is pupil, sideways and up, and how strongly the upper lid is drawn.
uniform vec3 pupil = vec3(0.62, 0.70, 1.0);
// Ink lines: pairs of places on the skin, each with its thickness. The first so many are on the face, the
// others up to the second number on the feet, which are lower than the third (in metres).
uniform vec4 lines[40];
uniform vec3 line_count = vec3(0.0);

// Dabs of paint finer than the triangles of the skin: spots, stripes. Pairs of places with how wide the dab is there
// and the number of its paint; in between it is a stroke. Mirrored like all of these.
uniform vec4 dabs[40];
uniform float dab_count = 0.0;

// What this one animal is doing with its face (each has a material of its own for these): the edges of the
// upper and the lower lid (1 wide open ... -1), and where it looks (x to its right, y up).
uniform vec4 face = vec4(1.0, -1.0, 0.0, 0.0);

varying vec4 v_first;
varying vec4 v_second;
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;

void vertex() {
	v_first = COLOR;
	v_second = CUSTOM0;
}

// How much of this pixel something covers that reaches `inside` metres past it.
float cover(float inside, float px) {
	return clamp(inside / px + 0.5, 0.0, 1.0);
}

void fragment() {
	vec3 at = vec3(UV, UV2.x);
	float px = max(length(fwidth(at)) * 0.6, 0.00005);

	// ---- The coat: the strongest paint wins.
	float wave = paint_noise(at * fuzz.y) + 0.5 * paint_noise(at * fuzz.y * 2.3 + 5.0) - 0.75;
	float best = -1.0;
	float next = -1.0;
	int which = 0;
	int other = 0;
	for (int i = 0; i < 7; i++) {
		float much = i < 4 ? v_first[i] : v_second[i - 4];
		if (much > 0.01) {
			much += sin(float(i) * 2.4 + wave * 3.0) * fuzz.x;
			if (much > best) {
				next = best;
				other = which;
				best = much;
				which = i;
			} else if (much > next) {
				next = much;
				other = i;
			}
		}
	}
	vec3 lit = lit_colors[which].rgb;
	vec3 shade = shade_colors[which].rgb;
	if (next > 0.0) {
		float gap = best - next;
		float mixed = 0.5 - 0.5 * clamp(gap / max(length(vec2(dFdx(gap), dFdy(gap))), 0.0001), 0.0, 1.0);
		lit = mix(lit, lit_colors[other].rgb, mixed);
		shade = mix(shade, shade_colors[other].rgb, mixed);
	}

	vec3 q = vec3(abs(at.x), at.yz);
	for (int i = 0; i < int(dab_count); i++) {
		vec4 a = dabs[i * 2];
		vec4 b = dabs[i * 2 + 1];
		vec3 ab = b.xyz - a.xyz;
		float t = clamp(dot(q - a.xyz, ab) / max(dot(ab, ab), 1e-9), 0.0, 1.0);
		float wide = mix(a.w, fract(b.w), t);
		float on = cover(wide * (1.0 + wave * fuzz.x * 2.5) - distance(q, a.xyz + ab * t), px);
		if (on > 0.0) {
			int paint = int(b.w);
			lit = mix(lit, lit_colors[paint].rgb, on);
			shade = mix(shade, shade_colors[paint].rgb, on);
		}
	}

	// ---- An eye. x grows toward its outer corner. The other half of the face is the mirror picture.
	float shines = 0.0;
	if (eye_at.w > 0.0) {
		float side = at.x < 0.0 ? -1.0 : 1.0;
		vec3 p = vec3(abs(at.x), at.yz) - eye_at.xyz;
		vec2 size = vec2(eye_at.w, eye_out.w);
		vec2 e = vec2(dot(p, eye_side.xyz), dot(p, eye_up));
		vec2 u = e / size;
		if (dot(p, eye_out.xyz) > -size.x * 1.6 && abs(u.x) < 1.9 && abs(u.y) < 1.9) {
			float ring = (1.0 + ring_lit.a + 0.10 * wave - length(u * vec2(1.0, 0.94))) * size.x;
			float ringed = cover(ring, px) * step(0.01, ring_lit.a);
			lit = mix(lit, ring_lit.rgb, ringed);
			shade = mix(shade, ring_shade.rgb, ringed);
			// The hole of the eye is an egg; the lids are two bows between its corners.
			float t = clamp(u.x, -0.995, 0.995);
			float bow = sqrt(1.0 - t * t);
			float lean = min(t / bow, 3.0);
			float oval = (1.0 - length(u)) * min(size.x, size.y);
			float top_in = (face.x * bow - u.y) * size.y / sqrt(1.0 + pow(face.x * lean * size.y / size.x, 2.0));
			float low_in = (u.y - face.y * bow) * size.y / sqrt(1.0 + pow(face.y * lean * size.y / size.x, 2.0));
			float open = min(min(top_in, low_in), oval);
			float in_eye = cover(open, px);
			// The skin of the lids is a little darker than the coat round them.
			float lid = cover(oval, px) * (1.0 - in_eye) * 0.05;
			lit *= 1.0 - lid;
			shade *= 1.0 - lid;
			// The ball: dark above, its own colour glowing below, a big pupil.
			vec2 look = u - vec2(face.z * side, face.w) * 0.22;
			float glow = smoothstep(-0.15, -0.75, look.y - 0.25 * look.x * look.x);
			vec3 ball = mix(iris_shade.rgb, iris_lit.rgb, glow);
			float hole = (1.0 - length((look - vec2(0.0, 0.04)) / pupil.xy)) * size.x * pupil.x;
			ball = mix(ball, ink.rgb * 0.55, cover(hole, px));
			ball = mix(ball, ink.rgb * 0.7, cover((length(u) - 0.86) * size.x, px));
			// The light in it.
			vec2 where = vec2(mix(-1.0, side, eye_side.w), 1.0);
			vec2 spark = (u - vec2(0.32, 0.40) * where) * vec2(1.0, 0.86);
			float bright = cover((0.30 - length(spark)) * size.x, px);
			vec2 spark2 = u + vec2(0.34, 0.42) * where;
			bright = max(bright, cover((0.13 - length(spark2)) * size.x, px) * 0.75);
			ball = mix(ball, vec3(1.0, 0.99, 0.95), bright);
			lit = mix(lit, ball, in_eye);
			shade = mix(shade, ball * 0.86, in_eye);
			shines = in_eye * 0.5;
			// The lids' edges: a strong line above, thicker toward the outer corner and when the eye is shut, a fine one below.
			float shut = smoothstep(0.5, 0.1, face.x - face.y);
			float within = cover((1.07 - length(u)) * size.x, px);
			float over = size.x * (0.13 + 0.05 * t + 0.05 * shut) * pupil.z - abs(top_in);
			float below = size.x * 0.06 - abs(low_in);
			float drawn = max(cover(over, px), cover(below, px) * 0.85) * within;
			lit = mix(lit, ink.rgb, drawn);
			shade = mix(shade, ink.rgb, drawn);
			shines *= 1.0 - drawn;
		}
	}

	// ---- Thin lines.
	int from = 0;
	int to = int(line_count.x);
	if (at.y < line_count.z) {
		from = to;
		to = int(line_count.y);
	}
	float drawn = 0.0;
	for (int i = from; i < to; i++) {
		vec4 a = lines[i * 2];
		vec4 b = lines[i * 2 + 1];
		vec3 ab = b.xyz - a.xyz;
		float t = clamp(dot(q - a.xyz, ab) / max(dot(ab, ab), 1e-9), 0.0, 1.0);
		float inside = mix(a.w, b.w, t) - distance(q, a.xyz + ab * t);
		// (From far away a line thinner than the pixels only gets fainter.)
		drawn = max(drawn, clamp((inside + px * 0.5) / px, 0.0, 1.0) * min(1.0, mix(a.w, b.w, t) * 2.2 / px));
	}
	lit = mix(lit, ink.rgb, drawn * 0.92);
	shade = mix(shade, ink.rgb, drawn * 0.92);

	vec3 plain = lit;
	v_wobble = paint_over(at, length(VERTEX), 3.0, lit, shade) - v_second.w * folds;
	v_lit = mix(lit, plain, shines);
	v_shade = mix(shade, plain * 0.92, shines);
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = cel_shade(v_shade);
}

void light() {
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
}
