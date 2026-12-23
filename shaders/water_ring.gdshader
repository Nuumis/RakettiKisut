// Rings that spread on the water, and bubbles that come up and burst (scripts/water_marks.gd).
// Nobody moves them: each knows when it was born, how long it lives, what it is and a number
// of its own (its custom data), and the rest is worked out here. Kinds:
//   0  a ring, and a smaller one behind it
//   1  a bubble: it swells, bursts and leaves a little ring
//   2  a patch of foam that melts away
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/colors.gdshaderinc"

global uniform vec3 world_tint;
uniform float now = 0.0;
uniform vec4 foam : source_color = vec4(0.96, 0.98, 0.86, 1.0);
uniform vec4 film : source_color = vec4(0.62, 0.86, 0.78, 1.0);

varying flat vec4 v_own;
varying flat float v_age;

void vertex() {
	v_own = INSTANCE_CUSTOM;
	v_age = (now - v_own.x) / max(v_own.y, 0.01);
	if (v_age < 0.0 || v_age > 1.0) {
		VERTEX = vec3(0.0);
	}
}

float band(float r, float at, float wide) {
	return 1.0 - smoothstep(wide * 0.55, wide * 0.55 + max(fwidth(r) * 1.4, 0.004), abs(r - at));
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float r = length(at);
	float a = atan(at.y, at.x);
	float own = v_own.w;
	float wob = 1.0 + 0.045 * sin(a * 3.0 + own * 40.0) + 0.03 * sin(a * 5.0 - own * 23.0);
	r *= wob;
	float age = clamp(v_age, 0.0, 1.0);
	float seen = 0.0;
	vec3 paint = color_in(foam.rgb);
	if (v_own.z < 0.5) {
		float grown = 1.0 - pow(1.0 - age, 2.2);
		float gone = 1.0 - smoothstep(0.45, 1.0, age);
		// The line breaks up into strokes before it goes.
		float strokes = smoothstep(age * 1.5 - 0.75, age * 1.5 - 0.45, 0.5 + 0.5 * sin(a * 4.0 + own * 60.0 + sin(a * 2.0) * 1.5));
		seen = band(r, 0.08 + grown * 0.86, 0.075 * (1.0 - age * 0.6)) * strokes;
		seen = max(seen, band(r, (0.08 + grown * 0.86) * 0.6, 0.05 * (1.0 - age)) * step(0.12, age) * 0.7);
		seen *= gone;
	} else if (v_own.z < 1.5) {
		float up = smoothstep(0.0, 0.5, age);
		if (age < 0.62) {
			float size = 0.12 + up * 0.36;
			float inside = 1.0 - smoothstep(size - 0.03, size, r);
			float shine = 1.0 - smoothstep(0.07, 0.1, length(at - vec2(-0.3, -0.34) * size));
			seen = max(band(r, size, 0.11), inside * 0.34);
			paint = mix(color_in(film.rgb), color_in(foam.rgb), max(band(r, size, 0.11), shine));
			seen = max(seen, shine);
		} else {
			float burst = (age - 0.62) / 0.38;
			seen = band(r, 0.48 + burst * 0.42, 0.08 * (1.0 - burst)) * (1.0 - burst);
			seen *= step(0.35, 0.5 + 0.5 * sin(a * 6.0 + own * 30.0));
		}
	} else {
		float edge = 0.5 + 0.18 * sin(a * 4.0 + own * 50.0) + 0.12 * sin(a * 7.0 - own * 33.0);
		float grown = 0.5 + 0.5 * (1.0 - pow(1.0 - age, 3.0));
		float hole = age * 1.25 - 0.3;
		float body = 1.0 - smoothstep(edge * grown + 0.2, edge * grown + 0.24, r);
		seen = body * smoothstep(hole - 0.02, hole + 0.05, r + 0.12 * sin(a * 5.0 + own * 12.0)) * (1.0 - smoothstep(0.7, 1.0, age)) * 0.92;
	}
	ALBEDO = color_out(paint * mix(vec3(1.0), world_tint, 0.8));
	ALPHA = seen;
}
