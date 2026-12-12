shader_type spatial;
// A ring spreading over still water where a drop landed: INSTANCE_CUSTOM.r = age 0..1. The ring
// widens and fades; a faint second ring follows the first. Unshaded highlight, additive.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

varying float age;

void vertex() {
	age = INSTANCE_CUSTOM.r;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = age;
	float r1 = mix(0.05, 0.95, sqrt(a));
	float r2 = mix(0.0, 0.6, sqrt(max(a - 0.18, 0.0) / 0.82));
	float w = mix(0.05, 0.1, a);
	float ring = smoothstep(w, 0.0, abs(r - r1)) + 0.5 * smoothstep(w, 0.0, abs(r - r2)) * step(0.18, a);
	float fade = (1.0 - a) * (1.0 - a);
	ALBEDO = vec3(0.55, 0.6, 0.62) * ring * fade * 0.45;
}
