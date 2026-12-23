shader_type canvas_item;
// Closed eyes from the inside: two warm lids that meet, and the light that comes through them.
uniform float shut : hint_range(0.0, 1.0) = 0.0;
uniform vec3 dark : source_color = vec3(0.20, 0.10, 0.11);
uniform vec3 warm : source_color = vec3(0.47, 0.22, 0.17);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float bow = 0.34 * (1.0 - p.x * p.x);
	float open = (1.0 - shut) * 1.75;
	float lid = abs(p.y + 0.12 * shut) - open + bow * (0.3 - shut * 0.3);
	float cover = smoothstep(-0.012, 0.012, lid);
	float glow = smoothstep(1.5, 0.0, length(p - vec2(0.25 + 0.05 * sin(TIME * 0.7), -0.25)));
	vec3 color = mix(dark, warm, glow * 0.62);
	// The lashes where the lids meet.
	color *= 1.0 - 0.45 * smoothstep(0.10, 0.0, abs(lid)) * step(shut, 0.98);
	COLOR = vec4(color, cover);
}
