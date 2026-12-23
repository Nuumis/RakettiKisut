// A whole planet as it is seen from far away (scripts/far_shape.gd): the ground, the water and all the big things on it in
// one mesh and one draw. The ground takes its two colours from a picture wrapped round it; the things have one square
// each in a small table of colours. The light on it is that of every other surface, so nobody sees where it begins.
shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;

#include "res://shaders/cel.gdshaderinc"

uniform samplerCube ground_lit : source_color, filter_linear_mipmap, repeat_disable;
uniform samplerCube ground_shade : source_color, filter_linear_mipmap, repeat_disable;
// Two rows for each colour: lit, and shade (its alpha: does the time of day colour it).
uniform sampler2D table : source_color, filter_nearest, repeat_disable;
// While it gives way to the real planet: how much of it is still there.
uniform float here = 1.0;

varying vec3 v_at;
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;

void vertex() {
	v_at = VERTEX;
}

void fragment() {
	if (here < 1.0 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) >= here) {
		discard;
	}
	vec3 lit;
	vec3 shade;
	float own_light = 0.0;
	if (UV.x < 0.0) {
		vec3 d = normalize(v_at);
		lit = texture(ground_lit, d).rgb;
		shade = texture(ground_shade, d).rgb;
		v_wobble = paint_over(v_at, length(VERTEX), 0.8, lit, shade) * 0.45;
	} else {
		lit = texture(table, UV).rgb;
		vec4 dark = texture(table, UV + vec2(0.0, 0.5));
		shade = dark.rgb;
		if (dark.a < 0.5) {
			own_light = 1.0;
			v_wobble = 0.0;
		} else {
			v_wobble = paint_over(v_at, length(VERTEX), 3.0, lit, shade);
		}
	}
	v_lit = lit;
	v_shade = shade;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = own_light > 0.5 ? lit : cel_shade(shade);
	if (own_light > 0.5) {
		v_lit = vec3(0.0);
		v_shade = vec3(0.0);
	}
}

void light() {
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
}
