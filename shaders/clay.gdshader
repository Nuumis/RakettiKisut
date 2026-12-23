// The two-tone material for models sculpted from clay (models/, scripts/clay.gd).
// Each has up to eight paints. Every point of the skin knows how much of each paint
// it has, and the strongest one wins, so the borders between two are crisp lines.
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/cel.gdshaderinc"

uniform vec4 lit_colors[8] : source_color;
uniform vec4 shade_colors[8] : source_color;
// How far leaves and grass sway in the wind, in metres, for each metre above the ground.
uniform float sway = 0.0;

varying vec3 v_at;
varying vec4 v_first;
varying vec4 v_second;
varying vec3 v_lit;
varying vec3 v_shade;
varying float v_wobble;

void vertex() {
	v_at = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	v_first = COLOR;
	v_second = CUSTOM0;
	if (sway > 0.0) {
		vec3 place = MODEL_MATRIX[3].xyz;
		float beat = TIME * 1.3 + dot(place, vec3(0.31, 0.17, 0.23));
		VERTEX.xz += vec2(sin(beat) + 0.4 * sin(beat * 2.7 + VERTEX.y * 1.7), 0.6 * cos(beat * 0.83)) * sway * max(VERTEX.y, 0.0);
	}
}

void fragment() {
	float best = 0.0;
	int which = 0;
	for (int i = 0; i < 4; i++) {
		if (v_first[i] > best) {
			best = v_first[i];
			which = i;
		}
	}
	for (int i = 0; i < 4; i++) {
		if (v_second[i] > best) {
			best = v_second[i];
			which = i + 4;
		}
	}
	vec3 lit = lit_colors[which].rgb;
	vec3 shade = shade_colors[which].rgb;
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
