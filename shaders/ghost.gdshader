// The piece she is about to put down on the cube planet: see-through, but with
// its own colours, and breathing a little.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec4 paint : source_color = vec4(1.0);

void fragment() {
	// A little lighter on top than on the sides, so that its shape shows.
	float top = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5, 0.0, 1.0);
	ALBEDO = mix(paint.rgb, vec3(1.0), 0.18) * (0.82 + 0.2 * top);
	ALPHA = 0.62 + 0.12 * sin(TIME * 4.0);
}
