// One step of the glow on the way back up: the wide blur, with the narrower
// one of this size mixed in.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D src : filter_linear, repeat_disable;   // the smaller one
uniform sampler2D same : filter_linear, repeat_disable;  // the one of this size from the way down
uniform vec2 px;
uniform float wide = 0.75;

vec3 get(vec2 uv) {
	vec3 c = textureLod(src, uv, 0.0).rgb;
	return c * c;
}

void fragment() {
	vec2 h = px * 1.25;
	vec3 c = get(UV + vec2(-2.0 * h.x, 0.0)) + get(UV + vec2(2.0 * h.x, 0.0)) + get(UV + vec2(0.0, 2.0 * h.y)) + get(UV - vec2(0.0, 2.0 * h.y));
	c += 2.0 * (get(UV + h) + get(UV - h) + get(UV + vec2(h.x, -h.y)) + get(UV + vec2(-h.x, h.y)));
	c /= 12.0;
	vec3 own = textureLod(same, UV, 0.0).rgb;
	COLOR = vec4(sqrt(mix(own * own, c, wide)), 1.0);
}
