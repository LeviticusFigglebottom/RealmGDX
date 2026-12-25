shader_type spatial;
// On the water where a hand went in or a foot beat it (SwimWake): a soft swell that runs outward and lies down, or a patch of
// white water. Nothing in it is a grid: cells here read as rings of dark squares.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

global uniform vec3 sky_horizon;

varying float age;
varying float white;
varying float off;                       // 0 right before the eye, where a ring is a white hoop; 1 from two metres on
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
	age = INSTANCE_CUSTOM.x;
	white = INSTANCE_CUSTOM.z;
	off = INSTANCE_CUSTOM.w;
	where_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float n = vnoise(where_at * 9.0) * 0.6 + vnoise(where_at * 23.0) * 0.4;
	float r = length(UV * 2.0 - 1.0) + (vnoise(where_at * 4.0) - 0.5) * 0.14;
	float wide = mix(0.20, 0.09, age);
	float crest = smoothstep(wide, 0.0, abs(r - 0.84)) + 0.18 * smoothstep(wide, 0.0, abs(r - 0.52));
	float hollow = smoothstep(wide, 0.0, abs(r - 0.84 + wide * 1.3));
	float gone = (1.0 - age) * (1.0 - age) * mix(0.30, 1.0, off);
	float foam = white * smoothstep(1.0, 0.25, r + (n - 0.5) * 0.7) * smoothstep(0.30 + age * 0.5, 0.62 + age * 0.4, n);     // open from the start: froth, not a patch of paint
	float light = max(crest * smoothstep(0.15, 0.75, n) * 0.20 * (1.0 - white), foam * 0.40 * smoothstep(0.0, 0.16, age)) * gone;     // (white water wells up, it is not there at once)
	float dark = hollow * 0.18 * (1.0 - white) * gone;
	float a = max(light, dark);
	if (a < 0.01) {
		discard;
	}
	float up = light / (light + dark);
	ALBEDO = mix(vec3(0.03, 0.08, 0.09), vec3(0.86, 0.93, 0.96), up);
	EMISSION = sky_horizon * 0.14 * up;
	ROUGHNESS = 0.7;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALPHA = a;
}
