shader_type spatial;
// Mist off the northern falls (VoxelOverworld._build_falls_mist): each MultiMesh instance is one wide, thin card that
// rises from where the water lands, drifts downstream and thins to nothing. Its cover is two layers of moving noise
// inside a soft edge, with a half-step of grain so a faint slope of cover never shows as rings. Lit by the sun and sky.
// INSTANCE_CUSTOM: r = phase, g = size, b and a = this card's own drift.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, diffuse_lambert_wrap;

uniform vec3 tint : source_color = vec3(0.80, 0.86, 0.90);
uniform float cover = 0.30;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

global uniform vec4 wind;

varying float life;
varying vec2 seed;

void vertex() {
	float t = fract(TIME * 0.085 * (0.8 + 0.4 * INSTANCE_CUSTOM.a) + INSTANCE_CUSTOM.r);
	life = t;
	seed = INSTANCE_CUSTOM.ba * 41.0;
	vec3 at = vec3((INSTANCE_CUSTOM.b - 0.5) * 1.6 * t, 0.35 + t * (0.9 + 1.5 * INSTANCE_CUSTOM.a), 0.3 + t * (1.4 + 1.6 * INSTANCE_CUSTOM.b));
	at += vec3(wind.x, 0.0, wind.y) * wind.z * t * 1.5;
	vec2 s = vec2(1.35, 0.85) * INSTANCE_CUSTOM.g * mix(2.6, 6.4, t);
	vec3 world_at = (MODEL_MATRIX * vec4(at, 1.0)).xyz;
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 p = world_at + right * VERTEX.x * s.x + vec3(0.0, 1.0, 0.0) * VERTEX.y * s.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

// Whole numbers, as the water's (voxel_water.gdshader): the sine made the noise jump along its lattice.
float h21(vec2 p) {
	uvec2 u = uvec2(ivec2(round(p * 10.0)));
	uint n = u.x * 1597334673u ^ u.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n = (n ^ (n >> 13u)) * 3266489917u;
	return float((n ^ (n >> 16u)) >> 8u) / 16777216.0;
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float soft = clamp(1.0 - dot(q, q), 0.0, 1.0);
	float n = vnoise(UV * vec2(3.2, 2.4) + seed + vec2(0.0, TIME * 0.10)) * 0.65
			+ vnoise(UV * vec2(7.5, 6.0) - seed.yx + vec2(TIME * 0.07, TIME * 0.16)) * 0.35;
	float a = soft * soft * smoothstep(0.22, 0.80, n);
	// Thins out where it meets the rock, the water and the lens.
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depth_tex, SCREEN_UV, 0.0).r, 1.0);
	a *= clamp((VERTEX.z - behind.z / behind.w) / 3.2, 0.0, 1.0) * smoothstep(1.0, 4.0, -VERTEX.z);
	a *= smoothstep(0.0, 0.22, life) * (1.0 - smoothstep(0.45, 1.0, life)) * cover;
	float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
	ALBEDO = tint;
	ALPHA = clamp(a + grain * 0.008 * step(0.002, a), 0.0, 1.0);
	ROUGHNESS = 1.0;
}
