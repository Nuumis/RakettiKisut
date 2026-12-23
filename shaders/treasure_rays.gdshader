shader_type spatial;
// Rays of light behind a treasure that has just come up: they turn slowly, and are gone at the edge.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

#include "colors.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0, 0.83, 0.42);
uniform float much = 0.0;

void vertex() {
	// It always faces her who looks.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	// (Behind the treasure, seen from there.)
	MODELVIEW_MATRIX[3].z -= 0.45;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = length(p);
	float a = atan(p.y, p.x);
	float rays = 0.55 + 0.45 * sin(a * 9.0 + TIME * 0.55) + 0.30 * sin(a * 5.0 - TIME * 0.35);
	float fade = pow(clamp(1.0 - far, 0.0, 1.0), 1.5);
	float middle = pow(clamp(1.0 - far * 1.6, 0.0, 1.0), 2.0);
	ALBEDO = color_out(color_in(color) * (clamp(rays, 0.0, 1.0) * fade * 0.75 + middle * 0.8) * much);
}
