// A kite on its string (scripts/props/kite.gd). Its zero is the hand that holds it.
//   UV.x   how far along the string (0 to 1; the kite and its tail: 1)
//   UV.y   metres along its tail; -1: the string
//   UV2.x  1 for what turns with the kite
shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;

#include "res://shaders/props.gdshaderinc"

uniform vec4 lit_colors[8] : source_color;
uniform vec4 shade_colors[8] : source_color;
// Where the kite is, from the hand.
uniform vec3 middle = vec3(0.45, 3.35, -2.35);

void vertex() {
	v_at = VERTEX;
	v_first = COLOR;
	v_second = CUSTOM0;
	float own = dot(MODEL_MATRIX[3].xyz, vec3(0.31, 0.17, 0.23));
	float t = TIME + own;
	// Its tail runs in waves.
	float s = max(UV.y, 0.0);
	VERTEX += vec3(sin(s * 4.6 - t * 3.9), 0.25 * sin(s * 3.1 - t * 2.7), cos(s * 3.7 - t * 3.1)) * 0.115 * min(s * 1.4, 1.2);
	// It rolls to and fro,
	float roll = (0.30 * sin(t * 0.83) + 0.10 * sin(t * 2.17 + 1.0)) * UV2.x;
	vec3 round_ = normalize(middle);
	vec3 p = VERTEX - middle;
	p = p * cos(roll) + cross(round_, p) * sin(roll) + round_ * dot(round_, p) * (1.0 - cos(roll));
	VERTEX = p + middle;
	NORMAL = NORMAL * cos(roll) + cross(round_, NORMAL) * sin(roll) + round_ * dot(round_, NORMAL) * (1.0 - cos(roll));
	// and wanders about in the wind, with its string.
	vec3 sway = vec3(0.52 * sin(t * 0.83 - 0.5) + 0.12 * sin(t * 1.9), 0.20 * sin(t * 0.61 + 1.0) + 0.05 * sin(t * 2.3), 0.24 * sin(t * 0.43 + 2.0));
	VERTEX += sway * pow(UV.x, 1.5);
	VERTEX += vec3(0.03 * sin(t * 2.4 + UV.x * 7.0), 0.0, 0.02 * cos(t * 2.0 + UV.x * 6.0)) * 4.0 * UV.x * (1.0 - UV.x);
	if (UV.y < -0.5) {
		// From afar the string grows a little thicker, so that it never breaks up into dots.
		VERTEX += NORMAL * max(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz) * 0.0017 - 0.0085, 0.0);
	}
}

void fragment() {
	int which = paint_here(v_first, v_second);
	vec3 lit = lit_colors[which].rgb;
	vec3 shade = shade_colors[which].rgb;
	v_shine = 0.0;
	v_wobble = paint_over(v_at, length(VERTEX), 3.0, lit, shade);
	v_lit = lit;
	v_shade = shade;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = own_light(lit, shade, 0.0);
}

void light() {
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
}
