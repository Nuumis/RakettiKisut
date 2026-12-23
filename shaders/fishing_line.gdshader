// The fishing line, from the tip of the rod to the float (scripts/fishing_tackle.gd): a band
// that always faces the camera and is never thinner than a stroke of a pen, in its own
// colour between two thin lines of ink. It hangs in a bow, and it hums.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://shaders/colors.gdshaderinc"

global uniform vec3 world_tint;
uniform vec3 from_at = vec3(0.0);
uniform vec3 to_at = vec3(0.0, 1.0, 0.0);
// How deep it hangs in the middle, in metres (a minus: it flies in a bow upward).
uniform float sag = 0.0;
// How far it trembles to and fro, in metres.
uniform float tremble = 0.0;
uniform float now = 0.0;
uniform vec4 paint : source_color = vec4(1.0, 0.98, 0.88, 1.0);
uniform vec4 ink : source_color = vec4(0.2, 0.12, 0.09, 1.0);
uniform float thick = 0.011;

vec3 place(float t) {
	vec3 up = normalize(from_at + to_at);
	return mix(from_at, to_at, t) - up * sag * 4.0 * t * (1.0 - t);
}

void vertex() {
	float t = UV.x;
	vec3 at = place(t);
	vec3 up = normalize(at);
	vec3 along = place(min(t + 0.02, 1.0)) - place(max(t - 0.02, 0.0));
	vec3 across = normalize(cross(along, up) + vec3(0.0001));
	float belly = 4.0 * t * (1.0 - t);
	at += (across * sin(t * 21.0 + now * 70.0) + up * sin(t * 13.0 - now * 57.0)) * tremble * belly;
	vec3 seen = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	vec3 way = mat3(VIEW_MATRIX) * along;
	vec3 out_ = normalize(cross(way, seen) + vec3(0.00001));
	float dot_ = length(seen) * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float half_ = max(thick * 0.5, abs(dot_) * 1.7);
	VERTEX = seen + out_ * (UV.y * 2.0 - 1.0) * half_;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float edge = abs(UV.y * 2.0 - 1.0);
	float inner = 1.0 - smoothstep(0.42, 0.62, edge);
	vec3 c = mix(color_in(ink.rgb), color_in(paint.rgb), inner);
	ALBEDO = color_out(c * mix(vec3(1.0), world_tint, 0.7));
	ALPHA = mix(0.75 * (1.0 - smoothstep(0.86, 1.0, edge)), 1.0, inner);
}
