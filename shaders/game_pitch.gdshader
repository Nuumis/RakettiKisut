// The mown grass of the football field with its chalk lines, drawn on a thin sheet that
// follows the ground (scripts/games/field.gd). UV is metres from the middle: x toward the
// second goal, y toward those who watch.
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/cel.gdshaderinc"

uniform vec2 size = vec2(6.0, 3.75);   // from the middle to its edges
uniform float edge = 0.62;             // how far outside the lines the grass is mown
uniform bool chalked = true;           // false: only the mown grass (or raked sand)
uniform vec4 grass_lit : source_color;
uniform vec4 grass_shade : source_color;
uniform vec4 strip_lit : source_color;
uniform vec4 strip_shade : source_color;
uniform vec4 chalk_lit : source_color;
uniform vec4 chalk_shade : source_color;

varying vec3 v_at;
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;

void vertex() {
	v_at = VERTEX;
}

float box(vec2 p, vec2 half_size) {
	vec2 q = abs(p) - half_size;
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
}

float egg(vec2 p, vec2 r) {
	return (length(p / r) - 1.0) * min(r.x, r.y);
}

void fragment() {
	vec2 p = UV;
	// Nothing here is ruled: the one who mows and chalks is a cat.
	vec3 q = vec3(p, 0.0);
	vec2 sway = vec2(paint_noise(q * 0.7 + 3.0), paint_noise(q * 0.7 + 17.0)) - 0.5;
	vec2 rough = vec2(paint_noise(q * 5.0 + 5.0), paint_noise(q * 5.0 + 31.0)) - 0.5;
	float out_there = box(p + sway * 0.34 + rough * 0.16, size + edge - 0.25) - 0.25;
	if (out_there > 0.0) {
		discard;
	}
	float strips = fract((p.x + sway.x * 0.22) / 3.0 + 0.25);
	bool light_strip = strips < 0.5;
	vec3 lit = light_strip ? strip_lit.rgb : grass_lit.rgb;
	vec3 shade = light_strip ? strip_shade.rgb : grass_shade.rgb;

	vec2 w = p + sway * 0.07 + rough * 0.012;
	float line = abs(box(w, size));
	line = min(line, max(abs(w.x), abs(w.y) - size.y));
	line = min(line, abs(length(w) - 1.15));
	vec2 end = vec2(size.x - abs(w.x), w.y);
	line = min(line, max(abs(box(vec2(end.x, end.y), vec2(1.55, 1.95))), -end.x));
	// A cat's paw in the very middle.
	vec2 m = w - vec2(0.0, 0.06);
	float paw = egg(m - vec2(0.0, 0.10), vec2(0.27, 0.215));
	paw = min(paw, egg(m - vec2(-0.30, -0.13), vec2(0.095, 0.13)));
	paw = min(paw, egg(m - vec2(-0.11, -0.27), vec2(0.105, 0.145)));
	paw = min(paw, egg(m - vec2(0.11, -0.27), vec2(0.105, 0.145)));
	paw = min(paw, egg(m - vec2(0.30, -0.13), vec2(0.095, 0.13)));
	paw = max(paw, -0.42 + length(m));
	// The half-way line stops at the paw.
	bool chalk = paw < 0.0;
	if (length(m) > 0.52 && line < 0.036) {
		chalk = true;
	}
	// Chalk on grass: worn away here and there.
	float worn = paint_noise(q * 9.0 + 2.0) * 0.6 + paint_noise(q * 2.3 + 40.0) * 0.55;
	if (chalked && chalk && worn > 0.30) {
		lit = chalk_lit.rgb;
		shade = chalk_shade.rgb;
	}
	v_wobble = paint_over(v_at, length(VERTEX), 0.8, lit, shade) * 0.45;
	v_lit = lit;
	v_shade = shade;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = cel_shade(shade);
}

void light() {
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 0.0);
}
