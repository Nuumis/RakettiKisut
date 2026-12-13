// Water: flat colour with slow drifting light patches, little sparkles, a foam
// line wherever it is shallow (the shore), and one expanding ripple ring for
// the fishing float or a swimmer.
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/cel.gdshaderinc"
#include "res://shaders/shapes.gdshaderinc"

uniform vec4 water_lit : source_color = vec4(0.25, 0.63, 0.54, 1.0);
uniform vec4 water_shade : source_color = vec4(0.17, 0.5, 0.43, 1.0);
uniform vec4 patch_color : source_color = vec4(0.4, 0.74, 0.62, 1.0);
uniform vec4 sparkle_color : source_color = vec4(0.96, 0.94, 0.73, 1.0);

// Where something last splashed (a point in space) and how long ago.
uniform vec3 ripple_pos = vec3(0.0, 1000.0, 0.0);
uniform float ripple_age = 100.0;

varying vec3 v_pos;
varying vec3 v_lit;
varying vec3 v_shade;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y),
		f.z);
}

void vertex() {
	v_pos = VERTEX;
}

void fragment() {
	vec3 d = normalize(v_pos);

	vec3 lit = water_lit.rgb;
	vec3 shade = water_shade.rgb;

	float drift = vnoise(v_pos * 0.8 + vec3(TIME * 0.12, TIME * 0.07, -TIME * 0.1));
	if (drift > 0.6) {
		lit = patch_color.rgb;
	}

	float glint = vnoise(v_pos * 3.4 + vec3(-TIME * 0.5, TIME * 0.35, TIME * 0.4));
	if (glint > 0.84) {
		lit = sparkle_color.rgb;
		shade = patch_color.rgb;
	}

	// Foam where the water is only a hand deep: the shoreline, a little wobbly.
	float depth = water_depth(d) + (vnoise(v_pos * 1.6 + TIME * 0.2) - 0.5) * 0.12;
	if (depth < 0.13) {
		lit = sparkle_color.rgb;
		shade = patch_color.rgb;
	}

	if (ripple_age < 2.5) {
		float ring = abs(length(v_pos - ripple_pos) - (0.15 + ripple_age * 0.9));
		if (ring < 0.07 * (1.0 - ripple_age / 2.5) + 0.02) {
			lit = sparkle_color.rgb;
			shade = sparkle_color.rgb;
		}
	}

	paint_over(v_pos, length(VERTEX), 0.6, lit, shade);
	v_lit = lit;
	v_shade = shade;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = cel_shade(shade);
}

void light() {
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, 0.0, 0.0);
}
