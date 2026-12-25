shader_type spatial;
// The V a swimmer draws behind his shoulders (SwimWake): a low swell on either side of him, bright on its back and dark
// before it, that spreads and lies down again. UV.x across the swell (0 outside .. 1 inside), UV.y metres along it, COLOR.a how high.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

global uniform vec3 sky_horizon;

varying vec2 where_at;

float h21(vec2 p) {
	// Whole-number hash. The sine one gave a lattice corner another value from each of its cells (the driver folds `i + 1` into
	// the product, the last bit differs): the ripples broke along every cell, cracked plates under the eye.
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

void vertex() {
	where_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float n = vnoise(where_at * 5.0) * 0.6 + vnoise(where_at * 13.0) * 0.4;
	float x = UV.x + (n - 0.5) * 0.22;
	float back = smoothstep(0.24, 0.58, x) * smoothstep(0.92, 0.60, x);
	back *= back;
	float hollow = smoothstep(0.02, 0.22, x) * smoothstep(0.46, 0.26, x) + 0.6 * smoothstep(0.74, 0.86, x) * smoothstep(1.0, 0.90, x);
	// broken along its length: a swell catches the light here and there, it is no line drawn on the water
	float broken = smoothstep(0.30, 0.72, vnoise(where_at * vec2(2.6, 2.6) + 7.0));
	float white = back * (0.25 + 0.75 * n) * mix(0.30, 1.0, broken);
	float a = COLOR.a * max(white * 0.30, hollow * 0.26);
	if (a < 0.01) {
		discard;
	}
	float up = white * 0.36 / max(white * 0.36 + hollow * 0.26, 0.001);
	ALBEDO = mix(vec3(0.03, 0.08, 0.09), vec3(0.62, 0.72, 0.75), up);
	EMISSION = sky_horizon * 0.14 * up;
	ROUGHNESS = 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALPHA = a;
}
