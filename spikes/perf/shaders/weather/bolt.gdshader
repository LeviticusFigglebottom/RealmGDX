shader_type spatial;
// A lightning bolt voxel: unshaded and far over white, so bloom gives it a hot violet-white glow.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform float energy = 0.0;

void fragment() {
	ALBEDO = vec3(0.85, 0.88, 1.0) * (2.0 + 9.0 * energy);
}
