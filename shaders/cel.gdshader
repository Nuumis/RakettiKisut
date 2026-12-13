// Plain two-tone material: one lit colour, one shade colour.
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/cel.gdshaderinc"

uniform vec4 lit_color : source_color = vec4(1.0);
uniform vec4 shade_color : source_color = vec4(0.6, 0.6, 0.6, 1.0);

varying vec3 v_at;
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;

void vertex() {
	v_at = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	vec3 lit = lit_color.rgb;
	vec3 shade = shade_color.rgb;
	v_wobble = paint_over(v_at, length(VERTEX), 3.0, lit, shade);
	v_lit = lit;
	v_shade = shade;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = cel_shade(shade);
}

void light() {
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_lit, v_shade, LIGHT_IS_DIRECTIONAL, v_wobble, 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
}
