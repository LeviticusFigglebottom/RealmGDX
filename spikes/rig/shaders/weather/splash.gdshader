shader_type spatial;
// Drawing a splash crown: the mesh is a ring of voxels (COLOR.rg = each voxel's outward direction,
// COLOR.b = how high it jumps). Over its short life the ring opens out, the voxels hop up and fall,
// and they shrink away. INSTANCE_CUSTOM.x = age in seconds.
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, diffuse_lambert;

global uniform vec3 sky_zenith;
global uniform vec3 sky_horizon;

uniform float life = 0.22;
uniform float spread = 0.11;
uniform float hop = 0.07;
uniform float ring = 0.0625;   // radius of the ring at birth (one voxel)

varying float alpha;

void vertex() {
	float t = clamp(INSTANCE_CUSTOM.x / life, 0.0, 1.0);
	vec2 dir = COLOR.rg * 2.0 - 1.0;
	vec3 c = vec3(dir.x * ring, 0.0, dir.y * ring);
	vec3 local = VERTEX - c;
	float s = 1.0 - t * 0.7;
	VERTEX = c + local * s + vec3(dir.x, 0.0, dir.y) * spread * t + vec3(0.0, 4.0 * t * (1.0 - t) * hop * COLOR.b, 0.0);
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	alpha = (1.0 - smoothstep(0.6, 1.0, t)) * smoothstep(1.5, 4.0, d) * (1.0 - smoothstep(9.0, 13.0, d));
}

void fragment() {
	ALBEDO = vec3(0.3, 0.35, 0.4);
	EMISSION = mix(sky_horizon, sky_zenith, 0.4) * 0.08;
	ALPHA = 0.16 * alpha;
}
