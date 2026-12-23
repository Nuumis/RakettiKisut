shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
// A soap bubble drawn with a brush: a rim of three colours that swim round, and two spots of light.
uniform float wobble = 0.05;

varying vec3 at;
varying float turn;

void vertex() {
	vec3 place = MODEL_MATRIX[3].xyz;
	turn = dot(place, vec3(1.7, 2.3, 1.1));
	float t = TIME * 3.4 + turn * 3.0;
	float wave = sin(VERTEX.y * 5.0 + t) + sin(VERTEX.x * 6.0 - t * 1.3) + sin(VERTEX.z * 5.0 + t * 0.8);
	VERTEX *= 1.0 + wobble * wave * 0.4;
	at = VERTEX;
}

void fragment() {
	float edge = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	vec2 side = normalize(NORMAL.xy + vec2(0.0001));
	float band = atan(side.y, side.x) * 0.955 + TIME * 0.35 + at.y * 2.0;
	float k = fract(band / 3.0) * 3.0;
	vec3 color = k < 1.0 ? vec3(0.95, 0.62, 0.66) : (k < 2.0 ? vec3(0.55, 0.80, 0.86) : vec3(0.96, 0.86, 0.50));
	float rim = smoothstep(0.44, 0.50, edge);
	float line = smoothstep(0.76, 0.80, edge);
	float inner = 0.17 + 0.15 * smoothstep(0.24, 0.28, edge);
	// The window of light, high on the left, and a small one across from it.
	vec2 n = NORMAL.xy;
	float light = step(length((n - vec2(-0.42, 0.45)) * vec2(1.0, 1.7)), 0.20) + step(length(n - vec2(0.45, -0.48)), 0.085);
	light = clamp(light, 0.0, 1.0);
	vec3 paint = mix(vec3(0.90, 0.97, 0.98), color, rim);
	paint = mix(paint, color * 0.62, line);
	paint = mix(paint, vec3(1.0, 1.0, 0.96), light);
	ALBEDO = pow(paint, vec3(2.2));
	ALPHA = max(max(inner, rim * 0.80), max(line * 0.92, light * 0.95));
}
