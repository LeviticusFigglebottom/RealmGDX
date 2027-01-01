shader_type spatial;
// Chimney smoke for the valley: each MultiMesh instance is one soft puff that leaves its chimney small and close, leans
// with the wind, opens, thins and is gone. The puffs overlap into one rising ribbon that starts in the hole itself: a puff is
// born under its rim. Soft at every distance (the lead, 24 December: a coarse grid of squares showed close by); lit by the sky and the sun, so it goes amber at dusk and dim at
// night. One draw call for every chimney in the valley.
// INSTANCE_CUSTOM: r = phase, b and a = a fixed drift for this puff.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, diffuse_lambert_wrap;

uniform float rise = 7.0;
uniform vec3 tint : source_color = vec3(0.74, 0.73, 0.74);

global uniform vec4 wind;

varying float life;
varying vec2 seed;

void vertex() {
	float t = fract(TIME * 0.055 + INSTANCE_CUSTOM.r);
	life = t;
	seed = INSTANCE_CUSTOM.ba * 37.0;
	float s = mix(0.6, 2.6, pow(t, 0.75));
	vec3 at = vec3(0.0, -0.12 + (0.1 * t + 0.9 * pow(t, 1.6)) * rise, 0.0);      // slow at first, while the puffs are small: they touch from the hole up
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
	float d = length(UV - 0.5) * 2.0;
	float n = vnoise(UV * 4.5 + seed + vec2(0.0, life * 2.0)) * 0.7 + vnoise(UV * 10.0 - seed + vec2(0.0, life * 3.0)) * 0.3;
	float a = smoothstep(0.0, 1.0, clamp(1.2 - d * 1.2 - n * 0.5, 0.0, 1.0));      // nothing left at the card's edge
	ALBEDO = tint * mix(0.86, 1.12, n) * mix(0.8, 1.0, smoothstep(0.0, 0.35, life));      // thick and a little darker in the hole
	ALPHA = a * smoothstep(0.0, 0.012, life) * pow(1.0 - life, 1.2) * mix(0.62, 0.42, smoothstep(0.0, 0.3, life));
	ROUGHNESS = 1.0;
}
