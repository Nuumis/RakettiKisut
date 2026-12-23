shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The string of the kite she flies, and its tail with the bows (scripts/meadow/kite_flight.gd): plain colours of their own.
#include "res://shaders/colors.gdshaderinc"

varying vec3 v_own;

void vertex() {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	v_own = COLOR.rgb;
#else
	v_own = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
#endif
}

void fragment() {
	ALBEDO = color_out(color_in(v_own));
}
