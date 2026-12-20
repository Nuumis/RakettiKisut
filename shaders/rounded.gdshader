// A picture with round corners, for something that lies on a card.
shader_type canvas_item;

// How big the picture is and how round its corners are, in the same measure.
uniform vec2 size = vec2(100.0, 100.0);
uniform float radius = 9.0;

void fragment() {
	vec2 in_from = abs(UV - 0.5) * size - size * 0.5 + radius;
	float out_by = length(max(in_from, vec2(0.0))) - radius;
	COLOR.a *= clamp(0.5 - out_by / max(fwidth(out_by), 0.0001), 0.0, 1.0);
}
