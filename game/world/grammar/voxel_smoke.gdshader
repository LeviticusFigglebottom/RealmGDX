shader_type spatial;
// Chimney smoke for the valley: each MultiMesh instance is one soft puff that leaves its chimney small and close, leans
// with the wind, opens, thins and is gone. The puffs overlap into one rising ribbon. Painted on a coarse grid in four
// steps of cover, so it belongs to the voxels under it; lit by the sky and the sun, so it goes amber at dusk and dim at
// night. One draw call for every chimney in the valley.
// INSTANCE_CUSTOM: r = phase, g = speed, b and a = a fixed drift for this puff.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, diffuse_lambert_wrap;

uniform float rise = 8.0;
uniform vec3 tint : source_color = vec3(0.60, 0.59, 0.60);

global uniform vec4 wind;

varying float life;
varying vec2 seed;

void vertex() {
	float t = fract(TIME * 0.055 * INSTANCE_CUSTOM.g + INSTANCE_CUSTOM.r);
	life = t;
	seed = INSTANCE_CUSTOM.ba * 37.0;
	float s = mix(0.42, 2.3, pow(t, 0.8));
	vec3 at = vec3(0.0, 0.1 + (1.0 - (1.0 - t) * (1.0 - t)) * rise, 0.0);
	at += vec3(wind.x, 0.0, wind.y) * (0.5 + wind.z) * t * t * 4.0;
	at.x += (INSTANCE_CUSTOM.b - 0.5) * 1.1 * t + sin(t * 7.0 + INSTANCE_CUSTOM.b * 6.0) * 0.18 * t;
	at.z += (INSTANCE_CUSTOM.a - 0.5) * 1.1 * t;
	// Faces the lens, upright.
	vec3 world_at = (MODEL_MATRIX * vec4(at, 1.0)).xyz;
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(INV_VIEW_MATRIX[1].xyz);
	vec3 p = world_at + (right * VERTEX.x + up * VERTEX.y) * s;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 g = (floor(UV * 14.0) + 0.5) / 14.0;
	float d = length(g - 0.5) * 2.0;
	float n = vnoise(g * 4.5 + seed + vec2(0.0, life * 2.0));
	float a = clamp(1.15 - d * 1.15 - n * 0.55, 0.0, 1.0);
	a = floor(a * 4.0 + 0.5) / 4.0;
	ALBEDO = tint * mix(0.86, 1.12, n);
	ALPHA = a * smoothstep(0.0, 0.08, life) * pow(1.0 - life, 1.3) * 0.62;
	ROUGHNESS = 1.0;
}
