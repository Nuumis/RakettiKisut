// Specks of stardust between the planets. Each one has its own place in a box
// round the camera (its custom data). "drift" is how far the rocket has flown;
// a speck that leaves the box behind comes back in at the front, so the dust
// never ends. "streak" stretches them along the way she is flying.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform float box = 60.0;
uniform vec3 drift = vec3(0.0);
uniform vec3 streak = vec3(0.0);
uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform vec4 color : source_color = vec4(0.98, 0.95, 0.78, 1.0);

void vertex() {
	vec3 place = mod(INSTANCE_CUSTOM.xyz * box - drift, box) - box * 0.5;
	// Small near the edge of the box, so none of them blinks in or out.
	vec3 from_edge = box * 0.5 - abs(place);
	float fade = smoothstep(0.0, 8.0, min(from_edge.x, min(from_edge.y, from_edge.z)));
	// And none right in front of the camera.
	fade *= smoothstep(3.0, 8.0, length(place));
	vec3 corner = VERTEX * (0.5 + INSTANCE_CUSTOM.w) * fade * amount;
	corner += streak * sign(dot(VERTEX, streak)) * fade * amount;
	VERTEX = place + corner;
}

void fragment() {
	ALBEDO = color.rgb;
}
