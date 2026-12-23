// Years on a treasure map: it is laid over the drawings and multiplies them. The paper is
// brown toward its edges, folded in four, a mug has stood on it, there are spots on it, and
// its edges have been burnt away (there the picture becomes see-through).
shader_type canvas_item;
render_mode blend_mul;

uniform vec2 dots = vec2(900.0, 640.0);
uniform float number = 1.0;
uniform vec2 ring_at = vec2(-1000.0, 0.0);
// Torn in two: 1 only the left half is there, 2 only the right one, 3 both with tape over the tear.
uniform int tear = 0;
// 1: no brown on it, only its folds and its burnt edge (the map of the night side).
uniform float fresh = 0.0;
uniform sampler2D grain : repeat_enable, filter_linear;

float hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

float cloudy(vec2 p) {
	return soft(p) * 0.5 + soft(p * 2.03 + 17.1) * 0.27 + soft(p * 4.1 + 5.3) * 0.15 + soft(p * 8.3 + 41.7) * 0.08;
}

void fragment() {
	vec2 at = UV * dots;
	vec2 from = at + number * 71.3;
	vec3 col = vec3(1.0);
	// Brown clouds, darker toward the edges.
	vec2 border = min(at, dots - at);
	float edge = min(border.x, border.y);
	float corner = length(max(vec2(120.0) - border, vec2(0.0)));
	float blot = cloudy(from * 0.011);
	float brown = smoothstep(0.4, 0.75, blot) * 0.3 + 0.55 * exp(-edge / 42.0) + 0.3 * smoothstep(40.0, 170.0, corner);
	col *= mix(vec3(1.0), vec3(0.83, 0.66, 0.44), clamp(brown, 0.0, 1.0));
	// The edge of a stain that dried long ago.
	float dried = cloudy(from * 0.007 + 60.0);
	col *= mix(vec3(1.0), vec3(0.86, 0.72, 0.52), exp(-abs(dried - 0.52) * 130.0) * 0.6 + smoothstep(0.52, 0.525, dried) * 0.16);
	// Spots.
	vec2 cell = floor(from / 46.0);
	vec2 spot = (cell + 0.2 + 0.6 * vec2(hash2(cell), hash2(cell + 9.0))) * 46.0;
	float big = hash2(cell + 31.0);
	col *= mix(vec3(1.0), vec3(0.72, 0.52, 0.34), smoothstep(1.2, -0.6, length(from - spot) - 2.2 * big) * step(0.72, hash2(cell + 5.0)) * 0.7);
	col = mix(col, vec3(1.0), fresh * 0.86);
	// Folded once across and twice along: a light ridge beside a dark one.
	for (int k = 0; k < 3; k++) {
		float line = k == 0 ? dots.y * 0.49 : dots.x * (k == 1 ? 0.335 : 0.665);
		float along = k == 0 ? at.x : at.y;
		float off = (k == 0 ? at.y : at.x) - line - (soft(vec2(along * 0.02, float(k) * 9.0)) - 0.5) * 5.0;
		float worn = 0.5 + 0.5 * soft(vec2(along * 0.09, float(k) * 5.0 + number));
		col *= mix(vec3(1.0), vec3(0.76, 0.62, 0.46), exp(-abs(off) * 0.75) * 0.55 * worn + smoothstep(16.0, 0.0, off) * step(0.0, off) * 0.14);
	}
	// A mug has stood here.
	vec2 mug = at - ring_at;
	float turn = atan(mug.y, mug.x);
	float out_of = length(mug * vec2(1.0, 1.04)) - 47.0 - (soft(vec2(turn * 2.0 + 9.0, number)) - 0.5) * 3.0;
	float wet = 0.35 + 0.65 * soft(vec2(turn * 1.7, 4.0 + number));
	float coffee = (smoothstep(3.4, 1.0, abs(out_of)) * 0.5 + smoothstep(1.5, 0.0, abs(out_of - 2.6)) * 0.5) * wet + smoothstep(0.0, -3.0, out_of) * 0.07;
	vec2 drop = at - ring_at - vec2(66.0, 38.0);
	coffee = max(coffee, smoothstep(5.0, 3.6, length(drop)) * 0.55 + smoothstep(2.6, 1.5, length(drop - vec2(13.0, 9.0))) * 0.6);
	col *= mix(vec3(1.0), vec3(0.55, 0.36, 0.22), clamp(coffee, 0.0, 1.0) * 0.8);
	col = mix(col, vec3(dot(col, vec3(0.333))), fresh);
	// The burnt edge.
	float bite = cloudy(from * 0.016 + 200.0);
	float left = edge - 5.0 - 30.0 * bite * bite - 5.0 * soft(from * 0.11);
	// A few deeper bites out of the edge.
	for (int k = 0; k < 4; k++) {
		float t = hash2(vec2(float(k) * 7.0, number + 3.0));
		vec2 where = k == 0 ? vec2(t * dots.x, 0.0) : k == 1 ? vec2(dots.x, t * dots.y) : k == 2 ? vec2(t * dots.x, dots.y) : vec2(0.0, t * dots.y);
		left = min(left, length((at - where) * vec2(0.9, 1.0)) - 24.0 - 20.0 * hash2(vec2(float(k), number)) - 9.0 * soft(from * 0.07));
	}
	col *= mix(vec3(1.0), vec3(0.6, 0.38, 0.22), smoothstep(26.0, 0.0, left) * 0.8);
	col *= mix(vec3(1.0), vec3(0.2, 0.12, 0.09), smoothstep(7.0, 1.0, left) * 0.92);
	if (tear > 0) {
		// (The tear wanders down the sheet; white fibres stand out of it.)
		float way = dots.x * 0.5 + (soft(vec2(at.y * 0.013, number + 8.0)) - 0.5) * 90.0 + (soft(vec2(at.y * 0.06, number)) - 0.5) * 24.0 + (soft(vec2(at.y * 0.4, 3.0)) - 0.5) * 5.0;
		float off = at.x - way;
		if (tear == 3) {
			col *= mix(vec3(1.0), vec3(0.45, 0.28, 0.18), smoothstep(1.9, 0.6, abs(off)) * 0.8);
			vec2 strip = vec2(off * 0.94 + (fract(at.y / 190.0) - 0.5) * 30.0, (fract(at.y / 190.0) - 0.5) * 190.0);
			float tape = smoothstep(1.2, 0.0, max(abs(strip.x) - 48.0 - 2.5 * step(0.5, fract(strip.y * 0.16)), abs(strip.y) - 17.0));
			col = mix(col, col * vec3(1.0, 0.93, 0.74), tape * 0.85);
			col *= mix(vec3(1.0), vec3(0.72, 0.6, 0.42), tape * smoothstep(3.0, 0.0, min(48.0 - abs(strip.x), 17.0 - abs(strip.y))) * 0.6);
		} else {
			float inside = tear == 1 ? -off : off;
			col = mix(col, vec3(1.0, 0.97, 0.9), smoothstep(7.0 + 5.0 * soft(at * 0.3), 3.0, inside) * 0.85);
			left = min(left, inside);
		}
	}
	COLOR = vec4(col, smoothstep(-0.4, 0.7, left));
}
