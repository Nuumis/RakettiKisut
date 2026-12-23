// The beams of a lighthouse (scripts/props/beacon.gd). UV.x is across a beam and UV.y along it, both 0 to 1.
// By day it folds up to nothing.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/props.gdshaderinc"

uniform vec4 light_color : source_color = vec4(1.0, 0.86, 0.52, 1.0);
uniform float strength = 0.34;

void vertex() {
	if (how_dark() < 0.02) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	float soft = smoothstep(0.0, 0.75, across) * pow(1.0 - UV.y, 1.3);
	// (seen along its edge a fan would be a hard thin line)
	vec3 flat_way = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	soft *= smoothstep(0.04, 0.42, abs(dot(flat_way, VIEW)));
	ALBEDO = light_color.rgb;
	ALPHA = soft * strength * how_dark();
}
