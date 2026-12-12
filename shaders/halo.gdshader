// A soft ring of light round something that glows (a mushroom cap, the meteor), in two flat steps. It is
// drawn on a flat square that always faces the camera, and shows best at night.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/colors.gdshaderinc"

uniform vec4 glow_color : source_color = vec4(1.0, 0.4, 0.5, 1.0);
// How strong it is in full night.
uniform float strength = 0.2;

// Where it stands decides when it breathes, so that they do not all do it at once.
varying flat float moment;

global uniform vec3 world_tint;

void vertex() {
	moment = dot(MODEL_MATRIX[3].xyz, vec3(0.31, 0.47, 0.23));
	// Face the camera, keeping the size.
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	float breath = 0.5 + 0.5 * sin(TIME * 0.8 + moment);
	float from_middle = length(UV - 0.5) * 2.0;
	float light = step(from_middle, 0.66 + 0.05 * breath) + step(from_middle, 0.9 + 0.06 * breath);
	// By day it would only wash the colours out.
	float dark = clamp((1.0 - world_tint.r) * 2.0, 0.12, 1.0);
	ALBEDO = color_on_top(color_in(glow_color.rgb) * light * strength * dark, vec3(0.05));
}
