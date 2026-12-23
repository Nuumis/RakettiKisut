// All the water of the fountain (scripts/props/fountain.gd) in one skin: the basin, the bowl
// above it, the jet out of the fish, and what runs over the edge of the bowl.
//   UV2.x  what it is: 0 the basin, 1 the bowl, 2 falling water
//   UV.x   falling water: across a stream (0 to 1);  UV.y: metres along it, the way it runs
//   UV2.y  falling water: 0 where it comes out, 1 where it falls in
shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;

#include "res://shaders/cel.gdshaderinc"

uniform vec4 water_lit : source_color = vec4(0.27, 0.65, 0.57, 1.0);
uniform vec4 water_shade : source_color = vec4(0.17, 0.5, 0.45, 1.0);
uniform vec4 bright_lit : source_color = vec4(0.47, 0.79, 0.69, 1.0);
uniform vec4 bright_shade : source_color = vec4(0.27, 0.62, 0.55, 1.0);
uniform vec4 foam_lit : source_color = vec4(0.99, 0.99, 0.91, 1.0);
uniform vec4 foam_shade : source_color = vec4(0.72, 0.87, 0.80, 1.0);
// Basin and bowl: how many streams fall in and how far from the middle, and how wide the water is.
uniform vec3 basin = vec3(12.0, 0.715, 1.19);
uniform vec3 bowl = vec3(9.0, 0.40, 0.55);

varying vec3 v_pos;
varying vec3 v_lit;
varying vec3 v_shade;
varying flat float v_kind;
varying float v_end;

float drops_hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	v_pos = VERTEX;
	v_kind = UV2.x;
	v_end = UV2.y;
	if (UV2.x > 1.5) {
		// It trembles, the more the further it has come.
		float a = TIME * 9.0 + VERTEX.y * 11.0;
		VERTEX.xz += vec2(sin(a + VERTEX.x * 17.0), cos(a * 0.9 + VERTEX.z * 17.0)) * 0.007 * UV2.y;
	} else {
		VERTEX.y += sin(TIME * 3.3 + VERTEX.x * 9.0) * cos(TIME * 2.7 + VERTEX.z * 8.0) * 0.005;
	}
}

void fragment() {
	vec3 lit = water_lit.rgb;
	vec3 shade = water_shade.rgb;
	if (v_kind > 1.5) {
		// Streaks that run down it, and holes where it breaks into drops.
		float id = floor(UV.x);
		float x = fract(UV.x);
		float run = UV.y * 4.2 - TIME * 4.6;
		float streak = paint_noise(vec3(x * 3.0 + id * 7.3, run, id * 3.1));
		float fine = paint_noise(vec3(x * 7.0 + id * 1.9, run * 2.3, id));
		if (streak * 0.7 + fine * 0.3 < (v_end - 0.55) * 0.75) {
			discard;
		}
		lit = bright_lit.rgb;
		shade = bright_shade.rgb;
		if (streak + fine * 0.35 > 0.62) {
			lit = foam_lit.rgb;
			shade = foam_shade.rgb;
		}
	} else {
		vec3 all = v_kind < 0.5 ? basin : bowl;
		vec2 p = v_pos.xz;
		float r = length(p);
		// Patches of light that drift.
		float drift = paint_noise(vec3(p * (v_kind < 0.5 ? 3.1 : 5.0) + vec2(TIME * 0.22, -TIME * 0.17), TIME * 0.30));
		if (drift > 0.60) {
			lit = bright_lit.rgb;
			shade = bright_shade.rgb;
		}
		// Rings round the places where water falls in.
		float turn = 6.28318 / all.x;
		float a = atan(p.x, p.y);
		float k = floor(a / turn + 0.5);
		float own = drops_hash(mod(k, all.x) + 3.0 + v_kind * 40.0);
		vec2 q = vec2(sin(k * turn), cos(k * turn)) * all.y;
		float d = length(p - q);
		float wide = v_kind < 0.5 ? 0.27 : 0.13;
		float age = fract(TIME * (0.85 + own * 0.3) + own);
		for (int i = 0; i < 2; i++) {
			float ring = fract(age + float(i) * 0.5);
			float at = 0.03 + ring * wide;
			if (abs(d - at) < 0.013 * (1.0 - ring) + 0.0025 && ring < 0.93) {
				lit = foam_lit.rgb;
				shade = foam_shade.rgb;
			}
		}
		float bubble = paint_noise(vec3(p * 30.0, TIME * 5.0 + own * 9.0));
		if (d < (v_kind < 0.5 ? 0.046 : 0.028) + 0.028 * bubble) {
			lit = foam_lit.rgb;
			shade = foam_shade.rgb;
		}
		// A bright line where it touches the stone.
		if (r > all.z - 0.030 - 0.026 * paint_noise(vec3(p * 7.0, TIME * 0.6))) {
			lit = foam_lit.rgb;
			shade = foam_shade.rgb;
		}
	}
	paint_over(v_pos, length(VERTEX), 3.0, lit, shade);
	v_lit = lit;
	v_shade = shade;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = cel_shade(shade);
}

void light() {
	// (Water lets the light through: a stream is bright on both its sides.)
	vec3 n = v_kind > 1.5 ? normalize(NORMAL + LIGHT * 1.2) : NORMAL;
	DIFFUSE_LIGHT += cel_light(n, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, 0.0, 0.0);
}
