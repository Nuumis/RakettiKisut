// The little waves that run up the sand of a beach and slide back (scripts/lake/surf.gd): a lip of foam, a thin film of
// water behind it, and sand that stays wet for a while. UV.y: metres from the edge of the still water, up the beach;
// UV.x: metres along it.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://shaders/colors.gdshaderinc"

global uniform vec3 world_tint;
uniform vec4 foam : source_color = vec4(0.99, 0.99, 0.92, 1.0);
uniform vec4 film : source_color = vec4(0.45, 0.76, 0.68, 1.0);
uniform vec4 wet : source_color = vec4(0.72, 0.60, 0.40, 1.0);

// How far up the beach a wave has run, `t` seconds in; it comes up quickly and goes back slowly.
float reach(float x, float t) {
	float slow = t * 0.21 + sin(x * 0.33) * 0.16 + sin(x * 0.83 + 1.7) * 0.07;
	float p = fract(slow);
	float big = 0.70 + 0.30 * sin(floor(slow) * 2.4 + x * 0.5);
	float run = p < 0.32 ? smoothstep(0.0, 1.0, p / 0.32) : 1.0 - smoothstep(0.0, 1.0, (p - 0.32) / 0.68);
	return run * big;
}

void fragment() {
	float x = UV.x;
	float y = UV.y;
	float wob = 0.035 * sin(x * 5.3 + 0.7) + 0.022 * sin(x * 11.9);
	float up = reach(x, TIME) * 0.52 - 0.10 + wob;
	float lip = 0.045 + 0.035 * (0.5 + 0.5 * sin(x * 7.7 + TIME * 0.6));
	float w = max(fwidth(y), 0.003);
	float on = 1.0 - smoothstep(up - w, up + w, y);
	float lace = on * smoothstep(up - lip - w, up - lip + w, y);
	// A second thin line behind the lip.
	float behind = up - lip * 2.6 - 0.02 * sin(x * 9.0 + 2.0);
	lace = max(lace, (1.0 - smoothstep(0.012, 0.012 + w, abs(y - behind))) * step(0.15, sin(x * 6.0 + TIME * 0.4) * 0.5 + 0.5) * 0.9);
	float damp = 1.0 - smoothstep(0.36 + wob, 0.50 + wob, y);
	float shore = smoothstep(-0.55, -0.15, y);
	vec3 paint = mix(color_in(wet.rgb), color_in(film.rgb), on);
	float seen = mix(damp * 0.42, 0.50 * shore, on);
	paint = mix(paint, color_in(foam.rgb), lace);
	seen = max(seen, lace);
	float ends = smoothstep(0.0, 1.6, UV2.x);
	ALBEDO = color_out(paint * mix(vec3(1.0), world_tint, 0.8));
	ALPHA = seen * ends;
}
