// As props.gdshader, for many things melted into one skin (Props.melt()). Their paints are in
// a small picture: each thing has a row of its own there (UV.x), with lit and shade by turns.
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/props.gdshaderinc"

uniform sampler2D paints : source_color, filter_nearest, repeat_disable;

varying flat float v_row;

void vertex() {
	v_at = VERTEX;
	v_first = COLOR;
	v_second = CUSTOM0;
	v_row = UV.x;
	VERTEX += in_the_wind(VERTEX, MODEL_MATRIX[3].xyz, COLOR, CUSTOM0, TIME);
}

void fragment() {
	int which = paint_here(v_first, v_second);
	int row = int(v_row + 0.5);
	vec3 lit = texelFetch(paints, ivec2(which * 2, row), 0).rgb;
	vec4 dark = texelFetch(paints, ivec2(which * 2 + 1, row), 0);
	vec3 shade = dark.rgb;
	v_shine = dark.a < 0.5 ? how_dark() : 0.0;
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
