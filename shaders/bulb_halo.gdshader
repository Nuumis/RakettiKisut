// The soft light round the bulbs of the Christmas lights (fairy_lights.gd):
// flat squares that always face the camera, all of a string in one batch. They
// come on together with the bulbs, see bulb.gdshader.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/colors.gdshaderinc"

uniform float wave = -5.0;
uniform float run = 0.0;
uniform int mode = 0;
uniform float strength = 0.13;

global uniform vec3 world_tint;

varying flat vec3 v_color;

vec3 rainbow(float k) {
	return clamp(abs(fract(k + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

void vertex() {
	float delay = INSTANCE_CUSTOM.x;
	float own = INSTANCE_CUSTOM.y;
	vec3 c = COLOR.rgb;
	if (mode == 1) {
		c = vec3(1.0, 0.72, 0.32);
	} else if (mode == 2) {
		c = own < 0.5 ? vec3(0.32, 0.62, 1.0) : vec3(0.85, 0.95, 1.0);
	} else if (mode == 3) {
		c = rainbow(delay * 0.035 - TIME * 0.12) * 0.9 + 0.08;
	}
	float lit = step(delay, wave);
	float beat = 0.86 + 0.14 * sin(TIME * (1.6 + own * 1.7) + own * 40.0);
	if (run > 0.0) {
		beat = 0.3 + 0.9 * smoothstep(0.4, 1.0, sin(delay * 0.45 - TIME * 4.5));
	}
	float flash = lit * exp(-max(wave - delay, 0.0) * 0.35);
	v_color = c * lit * (beat + flash);
	// Face the camera, keeping the size. One that is off is folded away.
	float size = length(MODEL_MATRIX[0].xyz) * (1.0 + flash) * lit;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	float from_middle = length(UV - 0.5) * 2.0;
	float light = step(from_middle, 0.4) * 0.8 + step(from_middle, 0.68) * 0.6 + step(from_middle, 0.96) * 0.5;
	float dark = clamp((1.0 - world_tint.r) * 1.6, 0.45, 1.0);
	ALBEDO = color_on_top(v_color * light * strength * dark, vec3(0.05));
}
