// Water: flat colour with slow drifting light patches, little sparkles, a foam
// line wherever it is shallow (the shore), and one expanding ripple ring for
// the fishing float or a swimmer.
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/cel.gdshaderinc"
#include "res://shaders/shapes.gdshaderinc"

uniform vec4 water_lit : source_color = vec4(0.25, 0.63, 0.54, 1.0);
uniform vec4 water_shade : source_color = vec4(0.17, 0.5, 0.43, 1.0);
// Where it is over a metre deep.
uniform vec4 deep_lit : source_color = vec4(0.18, 0.5, 0.52, 1.0);
uniform vec4 deep_shade : source_color = vec4(0.12, 0.38, 0.42, 1.0);
uniform vec4 patch_color : source_color = vec4(0.4, 0.74, 0.62, 1.0);
uniform vec4 sparkle_color : source_color = vec4(0.96, 0.94, 0.73, 1.0);

// Where something last splashed (a point in space) and how long ago.
uniform vec3 ripple_pos = vec3(0.0, 1000.0, 0.0);
uniform float ripple_age = 100.0;

// The full moon of the home planet's night (home_planet.gd): it lies broken in the water. Zero: no moon.
uniform vec3 moon_way = vec3(0.0);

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
	float depth = water_depth(d);
	if (depth + (vnoise(v_pos * 0.7) - 0.5) * 0.35 > 1.05) {
		lit = deep_lit.rgb;
		shade = deep_shade.rgb;
	}

	float drift = vnoise(v_pos * 0.8 + vec3(TIME * 0.12, TIME * 0.07, -TIME * 0.1));
	if (drift > 0.6) {
		lit = depth > 1.05 ? water_lit.rgb : patch_color.rgb;
	}

	float glint = vnoise(v_pos * 3.4 + vec3(-TIME * 0.5, TIME * 0.35, TIME * 0.4));
	if (glint > 0.84) {
		lit = sparkle_color.rgb;
		shade = patch_color.rgb;
	}

	// Foam where the water is only a hand deep: the shoreline, a little wobbly.
	if (depth + (vnoise(v_pos * 1.6 + TIME * 0.2) - 0.5) * 0.12 < 0.13) {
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
	float moon = 0.0;
	if (dot(moon_way, moon_way) > 0.5) {
		// The water's skin leans to and fro in flat waves, so the moon breaks into bands.
		vec3 from = normalize((MODEL_MATRIX * vec4(v_pos, 1.0)).xyz - CAMERA_POSITION_WORLD);
		vec3 ahead = normalize(from - d * dot(from, d));
		float wave = 0.5 * sin(dot(v_pos - (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz, ahead) * 13.0
				+ 7.0 * vnoise(v_pos * 1.4 + vec3(0.0, TIME * 0.3, 0.0)) + TIME * 1.3);
		float side = vnoise(v_pos * 2.1 - vec3(TIME * 0.35)) - 0.5;
		vec3 back = reflect(from, normalize(d + ahead * wave * 0.26 + cross(ahead, d) * side * 0.10));
		float close = dot(back, moon_way);
		// (On the night side only: v_pos is a place on the planet, and the moon hangs over the middle of the night.)
		moon = smoothstep(0.988, 0.992, close) * 0.9 + smoothstep(0.95, 0.96, close) * 0.13;
	}
	v_lit = lit * (1.0 - moon);
	v_shade = shade * (1.0 - moon);
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = mix(cel_shade(shade), color_out(vec3(1.0, 0.80, 0.45)), min(moon, 1.0));
}

void light() {
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, 0.0, 0.0);
}
