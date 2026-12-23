// The net of a goal: strings on a thin skin that hangs from its poles, gives way where the
// ball flies into it, and trembles afterwards. (scripts/games/goal.gd)
//   UV   metres along the net, for the strings
//   UV2  x: how loose it hangs there (0 at the poles, 1 in the middle)
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, unshaded;

#include "res://shaders/cel.gdshaderinc"

uniform vec4 string_color : source_color = vec4(1.0, 0.985, 0.886, 1.0);
uniform float mesh = 0.125;
// The ball (or she) in the net: where, how thick, and how much of it is there (0 to 1).
uniform vec3 ball = vec3(0.0, -10.0, 0.0);
uniform float ball_size = 0.17;
uniform float inside = 0.0;
// The last hit: where, and how hard; and how long ago it was, in seconds.
uniform vec3 hit = vec3(0.0, -10.0, 0.0);
uniform float hard = 0.0;
uniform float ago = 100.0;

varying float v_far;

void vertex() {
	vec3 out_way = NORMAL;
	vec3 to = ball - VERTEX;
	float past = dot(to, out_way) + ball_size;
	vec3 beside = to - out_way * dot(to, out_way);
	float push = max(past, 0.0) * exp(-dot(beside, beside) / 0.16) * inside;
	float d = distance(VERTEX, hit);
	float shake = hard * 0.16 * exp(-ago * 2.6) * sin(ago * 17.0 - d * 6.0) * exp(-d * 0.8) * step(d * 0.2, ago);
	float wind = 0.012 * sin(TIME * 1.5 + VERTEX.x * 2.3 + VERTEX.y * 1.9);
	VERTEX += out_way * (push + (shake + wind) * UV2.x);
	v_far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	// Two rows of strings that cross, so that the holes stand on their corners.
	vec2 p = vec2(UV.x + UV.y, UV.x - UV.y) * 0.7071 / mesh;
	vec2 away = abs(fract(p) - 0.5);
	vec2 dot_size = fwidth(p);
	float thick = 0.050;
	// (A string thinner than a dot of the screen is drawn a dot wide and paler.)
	vec2 wide = max(vec2(thick), dot_size * 0.55);
	vec2 line = 1.0 - smoothstep(wide - dot_size * 0.5, wide + dot_size * 0.5, 0.5 - away);
	line *= clamp(thick / wide * 1.4, 0.0, 1.0);
	float knot = 1.0 - smoothstep(0.10, 0.10 + max(dot_size.x, dot_size.y), length(0.5 - away));
	float there = max(max(line.x, line.y), knot * clamp(thick / max(wide.x, wide.y) * 1.4, 0.0, 1.0));
	ALBEDO = color_out(color_in(string_color.rgb) * cel_tint());
	ALPHA = there * 0.94;
}
