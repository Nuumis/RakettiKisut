// A ring painted with a brush on the water: where the float will fall, and round a fish on
// the line, where its colour says what to do (scripts/fishing.gd). It lies flat, but is
// drawn a little taller away from the one who looks, so that it stays a ring from the shore.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://shaders/colors.gdshaderinc"

uniform vec4 paint : source_color = vec4(0.66, 0.87, 0.55, 1.0);
uniform vec4 ink : source_color = vec4(0.2, 0.12, 0.09, 1.0);
// Radius and thickness in metres.
uniform float wide = 0.6;
uniform float thick = 0.07;
// 0: a calm round ring; 1: it has teeth, like something that shakes.
uniform float jag = 0.0;
uniform float turn = 0.0;
// How much of the ring is there (1 = all), from the top on, and how clearly.
uniform float full = 1.0;
uniform float seen = 1.0;

varying vec2 v_flat;

void vertex() {
	float half_ = wide + thick * 2.0 + 0.12;
	v_flat = VERTEX.xz * half_;
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 off = mat3(MODEL_MATRIX) * vec3(v_flat.x, 0.0, v_flat.y);
	vec3 up = normalize(middle);
	vec3 look = normalize(CAMERA_POSITION_WORLD - middle);
	float high = dot(look, up);
	vec3 along = look - up * high;
	float flat_long = length(along);
	if (flat_long > 0.05) {
		along /= flat_long;
		off += along * dot(off, along) * (clamp(0.56 / max(high, 0.1), 1.0, 2.3) - 1.0);
	}
	VERTEX = (VIEW_MATRIX * vec4(middle + off, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
}

void fragment() {
	float r = length(v_flat);
	float a = atan(v_flat.y, v_flat.x) + turn;
	float wob = 0.022 * sin(a * 3.0 + 1.3) + 0.014 * sin(a * 7.0 + 0.4);
	float teeth = abs(fract(a * 14.0 / TAU) * 2.0 - 1.0) - 0.5;
	float at = r / max(wide, 0.01) - 1.0 - wob - teeth * jag * 0.2;
	// The brush presses harder here and lighter there.
	float half_ = thick * 0.5 * (0.78 + 0.3 * sin(a * 2.0 + 2.0) + 0.12 * sin(a * 5.0)) / max(wide, 0.01);
	float soft = max(fwidth(r) / max(wide, 0.01), 0.002) * 1.3;
	float d = abs(at);
	float body = 1.0 - smoothstep(half_ - soft, half_ + soft * 0.3, d);
	float line = 0.02 / max(wide, 0.05) + soft * 1.1;
	float edge = 1.0 - smoothstep(half_ + line, half_ + line + soft, d);
	float there = step(fract((a - turn) / TAU + 0.25), full);
	vec3 c = mix(color_in(ink.rgb), color_in(paint.rgb), body);
	ALBEDO = color_out(c);
	ALPHA = max(body, edge * 0.8) * seen * there;
}
