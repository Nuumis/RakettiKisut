// A colour kept in the points of a mesh or in a picture of numbers is as the screen shows it.
// This makes it what a uniform with `source_color` would be with this renderer.
vec3 kept_color(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
#endif
}
