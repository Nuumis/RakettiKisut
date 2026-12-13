// One step of the glow on the way down: a blurred copy half the size. The
// numbers are stored as square roots, so that the dark end keeps its detail.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D src : filter_linear, repeat_disable;
uniform vec2 px;              // one pixel of the new, smaller picture
uniform int step_kind = 0;    // 0: the picture itself, 1: pick what shines, 2: just shrink
uniform float lamp = 0.6;     // strong bright colours shine this much
uniform float veil = 0.3;     // pale, bright things this much
uniform float lamp_from = 0.55;

vec3 get(vec2 uv) {
	vec3 c = textureLod(src, uv, 0.0).rgb;
	return step_kind == 0 ? pow(c, vec3(2.2)) : c * c;
}

void fragment() {
	vec3 c = get(UV) * 4.0;
	vec2 h = px * 0.5;
	c += get(UV - h) + get(UV + h) + get(UV + vec2(h.x, -h.y)) + get(UV + vec2(-h.x, h.y));
	c /= 8.0;
	if (step_kind == 0) {
		c = c * 0.5;
		h = px * 0.33;
		c += 0.125 * (get(UV - h) + get(UV + h) + get(UV + vec2(h.x, -h.y)) + get(UV + vec2(-h.x, h.y)));
	}
	if (step_kind == 1) {
		float most = max(c.r, max(c.g, c.b));
		float least = min(c.r, min(c.g, c.b));
		float strong = (most - least) / max(most, 1e-4);
		float shine = smoothstep(lamp_from, lamp_from + 0.3, strong) * smoothstep(0.22, 0.7, most) * lamp;
		shine += smoothstep(0.3, 0.95, dot(c, vec3(0.2126, 0.7152, 0.0722))) * veil;
		c *= shine;
	}
	COLOR = vec4(sqrt(max(c, vec3(0.0))), 1.0);
}
