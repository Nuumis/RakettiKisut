// The shadow of a fish that glides under the water (scripts/fish_shadows.gd): a flat
// shape laid on the water, dark in the middle with a paler rim, that swims with its
// whole body. The custom data of each one says
//   x  where in the beat of its tail it is just now
//   y  how far the tail swings, as a part of how wide the shape is
//   z  how much it bends while it turns, the same way
//   w  how deep it is: 0 just below the surface, 1 far down (paler and softer);
//      2 more for a golden one that shimmers, 4 more for a legend with lights along its
//      sides, whose colour is the colour of the one. The colour's alpha fades it.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://shaders/colors.gdshaderinc"

global uniform vec3 world_tint;
uniform vec4 core : source_color = vec4(0.045, 0.215, 0.27, 1.0);
uniform vec4 rim : source_color = vec4(0.08, 0.33, 0.36, 1.0);

varying float v_deep;
varying float v_golden;
varying float v_legend;
varying float v_along;
varying vec4 v_paint;

void vertex() {
	// VERTEX.z runs from -0.5 at the nose to 0.5 at the end of the tail.
	float back = clamp(VERTEX.z + 0.28, 0.0, 1.0);
	float wave = sin(INSTANCE_CUSTOM.x - VERTEX.z * 6.0) * INSTANCE_CUSTOM.y * (0.12 + back * back * 1.6);
	float bent = INSTANCE_CUSTOM.z * (VERTEX.z * VERTEX.z * 1.7 - 0.12);
	VERTEX.x += wave + bent;
	v_legend = step(3.5, INSTANCE_CUSTOM.w);
	v_golden = step(1.5, INSTANCE_CUSTOM.w) * (1.0 - v_legend);
	v_deep = clamp(INSTANCE_CUSTOM.w - 4.0 * v_legend - 2.0 * v_golden, 0.0, 1.0);
	v_along = VERTEX.z;
	v_paint = COLOR;
	// Seen from the shore a flat shape shrinks to a line. It is drawn a little taller
	// than that, away from the one who looks, so that one can see what swims there.
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 from_middle = mat3(MODEL_MATRIX) * VERTEX;
	vec3 up = normalize(middle);
	vec3 look = normalize(CAMERA_POSITION_WORLD - middle);
	float high = dot(look, up);
	vec3 along = look - up * high;
	float flat_long = length(along);
	if (flat_long > 0.05) {
		along /= flat_long;
		from_middle += along * dot(from_middle, along) * (clamp(0.56 / max(high, 0.1), 1.0, 2.3) - 1.0);
	}
	VERTEX = (VIEW_MATRIX * vec4(middle + from_middle, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
}

void fragment() {
	// UV.x: 0 at the edge of the shape, 1 along the middle.
	float edge = UV.x;
	float thin = max(fwidth(edge), 0.002);
	float soft = mix(thin * 1.5, 0.5, v_deep);
	float here = smoothstep(0.0, soft, edge);
	float inside = smoothstep(0.2, 0.2 + max(thin * 1.5, v_deep * 0.6), edge);
	vec3 paint = mix(color_in(rim.rgb), color_in(core.rgb), inside);
	float seen = mix(0.62, 0.9, inside);
	if (v_golden > 0.5) {
		// Gold, and a gleam that runs along it from the nose to the tail.
		float gleam = smoothstep(0.1, 0.0, abs(fract(v_along * 0.62 - TIME * 0.42) - 0.5) - 0.02);
		paint = mix(color_in(vec3(0.99, 0.80, 0.30)), color_in(vec3(0.86, 0.55, 0.14)), inside);
		paint = mix(paint, color_in(vec3(1.0, 0.96, 0.72)), gleam);
		seen = mix(0.75, 0.95, inside);
	}
	paint *= world_tint;
	if (v_legend > 0.5) {
		// Darker than all others, with a pale edge and a row of lights along each side.
		paint = mix(color_in(v_paint.rgb) * 0.75, color_in(vec3(0.02, 0.135, 0.17)) * world_tint, smoothstep(0.02, 0.3, edge));
		vec2 to_light = vec2((edge - 0.52) * 0.15, (fract(v_along * 9.0) - 0.5) / 9.0);
		float glow = 0.62 + 0.38 * sin(TIME * 2.2 - v_along * 9.0);
		float light = 0.9 * smoothstep(0.019, 0.01, length(to_light)) * step(v_along, 0.2) * step(-0.42, v_along);
		paint = mix(paint, color_in(v_paint.rgb) * (0.5 + 0.5 * glow), light);
		seen = 0.95;
	}
	ALBEDO = color_out(paint);
	ALPHA = here * seen * mix(1.0, mix(0.55, 0.75, v_legend), v_deep) * v_paint.a;
}
