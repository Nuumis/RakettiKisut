// Fish on the pages of the fish book: an ink line round everything that has been drawn by
// their own little camera (they have no outline there), thinner round what is only a shape.
shader_type canvas_item;

uniform vec4 ink : source_color = vec4(0.263, 0.161, 0.122, 1.0);
uniform vec4 hollow : source_color = vec4(0.8, 0.72, 0.56, 1.0);
uniform float wide = 2.0;          // dots of the picture

varying vec4 tone;                 // (in fragment() COLOR has the picture in it already)

void vertex() {
	tone = COLOR;
}

void fragment() {
	vec4 here = texture(TEXTURE, UV);
	float most = 0.0;
	float known = 0.0;
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 0.5236;
		vec4 near = texture(TEXTURE, UV + vec2(cos(a), sin(a)) * wide * TEXTURE_PIXEL_SIZE);
		most = max(most, near.a);
		vec3 paint = near.rgb / max(near.a, 0.01);
		known = max(known, near.a * smoothstep(0.05, 0.16, distance(paint, hollow.rgb)));
	}
	vec3 inside = here.rgb / max(here.a, 0.01);
	float line = most * mix(0.38, 1.0, known);
	float all = here.a + line * (1.0 - here.a);
	COLOR = vec4(mix(ink.rgb, inside, here.a / max(all, 0.001)), all) * tone;
}
