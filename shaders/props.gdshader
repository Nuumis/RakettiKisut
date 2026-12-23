// The two-tone material of the props kit (scripts/props.gd): eight paints in one skin,
// loose parts that move in the wind, and glass that shines when it gets dark.
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/props.gdshaderinc"

uniform vec4 lit_colors[8] : source_color;
uniform vec4 shade_colors[8] : source_color;

void vertex() {
	v_at = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	v_first = COLOR;
	v_second = CUSTOM0;
	VERTEX += in_the_wind(VERTEX, MODEL_MATRIX[3].xyz, COLOR, CUSTOM0, TIME);
}

void fragment() {
	int which = paint_here(v_first, v_second);
	vec3 lit = lit_colors[which].rgb;
	vec3 shade = shade_colors[which].rgb;
	v_shine = shade_colors[which].a < 0.5 ? how_dark() : 0.0;
	v_wobble = paint_over(v_at, length(VERTEX), 3.0, lit, shade);
	v_lit = lit;
	v_shade = shade;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = own_light(lit, shade, v_shine);
}

void light() {
	DIFFUSE_LIGHT += (1.0 - v_shine) * cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
}
