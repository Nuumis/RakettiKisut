// Plain two-tone material: one lit colour, one shade colour.
shader_type spatial;
render_mode ambient_light_disabled;

#include "res://shaders/cel.gdshaderinc"

uniform vec4 lit_color : source_color = vec4(1.0);
uniform vec4 shade_color : source_color = vec4(0.6, 0.6, 0.6, 1.0);

// Set per object, not per material: 1 makes that one object shine in its
// sunlit colour whatever the light and the time of day (the lollipop glow).
instance uniform float glow : hint_range(0.0, 1.0) = 0.0;
// The colour of that shine: white keeps the object's own colours.
instance uniform vec4 glow_tint : source_color = vec4(1.0);

void fragment() {
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	vec3 shine = mix(lit_color.rgb, lit_color.rgb * glow_tint.rgb + glow_tint.rgb * 0.25, step(glow_tint.r + glow_tint.g + glow_tint.b, 2.99));
	EMISSION = mix(shade_color.rgb * cel_tint(), shine, glow);
}

void light() {
	DIFFUSE_LIGHT += cel_light(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, lit_color.rgb, shade_color.rgb) * (1.0 - glow);
}
