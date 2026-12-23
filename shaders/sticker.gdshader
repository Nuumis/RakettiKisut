// A picture cut out as a sticker: a white edge round whatever is in it (ui_picnics.gd). `shut` 1: only its dark shape.
shader_type canvas_item;

uniform float edge = 0.030;
uniform float shut = 0.0;
uniform vec4 dark : source_color = vec4(0.72, 0.62, 0.42, 1.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float near = c.a;
	for (int k = 0; k < 12; k++) {
		float a = float(k) * 0.5236;
		near = max(near, texture(TEXTURE, UV + vec2(cos(a), sin(a)) * edge).a);
	}
	if (shut > 0.5) {
		COLOR = vec4(dark.rgb, c.a * dark.a) * COLOR.a;
		COLOR.rgb = dark.rgb;
	} else {
		vec3 inside = c.a > 0.01 ? c.rgb / max(c.a, 0.01) : vec3(1.0);
		COLOR = vec4(mix(vec3(1.0, 0.99, 0.94), inside, c.a), near * COLOR.a);
	}
}
