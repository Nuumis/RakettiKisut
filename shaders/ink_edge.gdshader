shader_type canvas_item;
// An ink line round a picture with nothing behind it (the photos in build_bar.gd).

uniform vec4 line : source_color = vec4(0.263, 0.161, 0.122, 1.0);
uniform float wide = 3.0;  // in dots of the picture

void fragment() {
	vec4 seen = texture(TEXTURE, UV);
	float near = seen.a;
	for (int i = 0; i < 12; i++) {
		float turn = float(i) * 0.5236;
		near = max(near, texture(TEXTURE, UV + vec2(cos(turn), sin(turn)) * TEXTURE_PIXEL_SIZE * wide).a);
	}
	COLOR = vec4(mix(line.rgb, seen.rgb, seen.a), near);
}
