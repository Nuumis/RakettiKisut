// A pool of lamplight painted on the ground, for the browser: a real light is dear there, and one piece of the
// ground takes no more than eight of them. It looks as the real light does (cel_light() in cel.gdshaderinc), but
// it shines on nothing else. The round piece of ground it is on is made in scripts/props/lit.gd: CUSTOM0 is how the
// ground looks there when it is not lit, and CUSTOM1 what it gains when it is, both as plain amounts of light.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, skip_vertex_transform;

#include "res://shaders/colors.gdshaderinc"

global uniform vec3 world_tint;
global uniform vec4 look_edge;

// The light's colour times its strength, as plain amounts of light, and how many metres it shines.
uniform vec3 light = vec3(1.7, 0.8, 0.22);
uniform float reach = 3.9;
// So much of what is below it covers: where two pools meet it gets no brighter than with two real lamps.
const float COVER = 0.25;

varying vec3 under;
varying vec3 gain;

void vertex() {
	under = CUSTOM0.rgb;
	gain = CUSTOM1.rgb;
	// A little nearer to the eye than the ground itself: it lies on small bumps, and on the toes of her shoes.
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 0.975;
}

void fragment() {
	// UV: where the lamp is, in metres along the ground; UV2: how high it is, and how high above the slope just here.
	float far = length(vec3(UV, UV2.x));
	float fall = min(far / reach, 1.0);
	fall *= fall;
	float left = 1.0 - fall * fall;
	float soft = min(0.15 + look_edge.x * 1.5, 0.48);
	float band = 0.015 + look_edge.x;
	float here = smoothstep(0.5 - soft, 0.5 + soft, left * left * sqrt(far)) * smoothstep(0.08 - band, 0.08 + band, UV2.y / max(far, 0.01));
	vec3 dark = color_out(under * world_tint);
	vec3 bright = color_out((under + gain * light) * world_tint);
	ALBEDO = max(bright - dark * (1.0 - COVER), vec3(0.0)) * here;
	ALPHA = COVER * here;
}
