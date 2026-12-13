// Watercolour: the colours gather along the edges. The picture's alpha says how far from
// the girl each spot is (mask.gdshader): 0 right by her, 1 far away.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D src : filter_linear, repeat_disable;
uniform vec2 px;
uniform float pool = 0.0;        // colour gathers along edges, as in watercolour

void fragment() {
	vec2 uv = UV;
	vec4 here = textureLod(src, uv, 0.0);
	float far = here.a;
	vec3 c = here.rgb;
	if (pool > 0.0) {
		vec3 near = vec3(0.0);
		for (int i = 0; i < 12; i++) {
			float turn = float(i) * 0.5235988;
			near += textureLod(src, uv + vec2(cos(turn), sin(turn)) * px * (i % 2 == 0 ? 1.6 : 3.2), 0.0).rgb;
		}
		vec3 gap = near / 12.0 - here.rgb;
		float e = smoothstep(0.015, 0.2, max(gap.r, max(gap.g, gap.b)));
		c = pow(max(c, vec3(0.0)), vec3(1.0 + pool * e * mix(0.5, 1.0, far)));
	}
	COLOR = vec4(c, 1.0);
}
