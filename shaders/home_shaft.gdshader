// A soft shaft of light from a window in the roof, with dust that floats in it (room.gd: shaft()).
// UV.y goes from the floor (0) to the window (1). The corners with UV2.x > 0 belong to the dust.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/colors.gdshaderinc"

uniform vec3 light : source_color = vec3(1.0, 0.86, 0.58);
uniform float strong = 0.2;

varying float v_dust;
varying vec2 v_corner;
varying float v_near;

void vertex() {
	v_dust = UV2.x;
	v_near = 1.0;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (UV2.x > 0.0) {
		// Each speck floats round by itself and always shows us its face.
		float own = UV2.x;
		v_corner = NORMAL.xy * 1.4142;
		vec3 at = VERTEX;
		at.y += 0.35 * sin(TIME * 0.11 + own * 40.0) + 0.1 * sin(TIME * 0.31 + own * 90.0);
		at.x += 0.22 * sin(TIME * 0.13 + own * 70.0);
		at.z += 0.22 * cos(TIME * 0.09 + own * 55.0);
		vec4 seen = MODELVIEW_MATRIX * vec4(at, 1.0);
		seen.xy += v_corner * (0.004 + 0.005 * fract(own * 17.0));
		v_near = smoothstep(1.2, 2.4, -seen.z);
		POSITION = PROJECTION_MATRIX * seen;
	}
}

void fragment() {
	float much;
	if (v_dust > 0.0) {
		much = (1.0 - smoothstep(0.4, 1.0, length(v_corner))) * (0.55 + 0.45 * sin(TIME * 0.7 + v_dust * 60.0)) * 7.0 * v_near;
	} else {
		float edge = abs(dot(normalize(NORMAL), normalize(VIEW)));
		much = smoothstep(0.05, 0.95, edge) * smoothstep(0.0, 0.30, UV.y) * mix(0.75, 1.0, UV.y);
		much *= 0.82 + 0.18 * sin(UV.x * 37.0 + sin(TIME * 0.2) * 1.5) * sin(UV.x * 11.0 - TIME * 0.05);
	}
	ALBEDO = color_out(light) * much * strong;
}
