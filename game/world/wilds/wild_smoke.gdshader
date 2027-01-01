shader_type spatial;
// The smoke of wet leaves (WildSmoke). Each instance is one puff that leaves the heap at the foot: three in five creep out over the ground
// to the edge of what the smoke hides, the others go up and are carried off by the wind. Dark and thick below, pale and torn above.
// INSTANCE_CUSTOM: phase, whither, how far, its own grain.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, diffuse_lambert_wrap;

uniform float radius_m = 4.2;
uniform float life_s = 5.0;
uniform float age = 0.0;
uniform float stops = 1.0e6;
uniform vec3 low : source_color = vec3(0.30, 0.285, 0.25);
uniform vec3 high : source_color = vec3(0.74, 0.73, 0.70);
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

global uniform vec4 wind;

varying float t;
varying float shown;
varying float up_k;
varying vec2 grain;

void vertex() {
	float turns = age / life_s + INSTANCE_CUSTOM.r;
	t = fract(turns);
	float born = age - t * life_s;
	shown = step(0.0, born) * step(born, stops);
	grain = vec2(INSTANCE_CUSTOM.a * 41.0, INSTANCE_CUSTOM.g * 23.0) + floor(turns) * 3.7;
	float a = INSTANCE_CUSTOM.g * TAU + floor(turns) * 1.9;
	vec3 lee = vec3(wind.x, 0.0, wind.y) * (0.45 + 0.5 * min(wind.z, 1.6));
	float open = 1.0 - pow(1.0 - t, 2.6);
	vec3 at;
	float s;
	if (INSTANCE_CUSTOM.b < 0.6) {
		float d = radius_m * mix(0.35, 0.88, INSTANCE_CUSTOM.b / 0.6) * open;
		at = vec3(cos(a) * d, 0.25 + 1.15 * open * INSTANCE_CUSTOM.a + 0.35 * t, sin(a) * d) + lee * radius_m * 0.22 * t * t;
		s = mix(0.7, 2.7, open);
	} else {
		float h = radius_m * mix(0.62, 1.05, (INSTANCE_CUSTOM.b - 0.6) / 0.4);
		at = vec3(cos(a), 0.0, sin(a)) * 0.9 * t + vec3(0.0, 0.25 + h * (1.0 - (1.0 - t) * (1.0 - t)), 0.0) + lee * radius_m * 1.15 * t * t;
		s = mix(0.55, 2.5, pow(t, 0.75));
	}
	up_k = at.y;
	vec3 world_at = (MODEL_MATRIX * vec4(at, 1.0)).xyz;
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(INV_VIEW_MATRIX[1].xyz);
	up_k += up.y * VERTEX.y * s;
	float r = (INSTANCE_CUSTOM.a - 0.5) * 2.0 + (INSTANCE_CUSTOM.r - 0.5) * t;
	vec2 c = mat2(vec2(cos(r), sin(r)), vec2(-sin(r), cos(r))) * VERTEX.xy;
	vec3 p = world_at + (right * c.x + up * c.y) * s * shown;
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

float fbm(vec2 p) {
	return vnoise(p) * 0.55 + vnoise(p * 2.1 + 7.0) * 0.29 + vnoise(p * 4.6 + 3.0) * 0.16;
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float n = fbm(UV * 3.6 + grain + vec2(0.0, t * 0.8));
	float tear = clamp(up_k / (radius_m * 0.9), 0.0, 1.0);
	float body = (1.0 - d * d) * (0.75 + 0.5 * n);
	float a = mix(smoothstep(0.02, 0.6, body), smoothstep(0.28, 0.72, body * mix(1.0, n * 1.9, tear)), 0.35 + 0.65 * tear);
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float gap = VERTEX.z - behind.z / behind.w;
	ALBEDO = mix(low, high, smoothstep(0.1, radius_m * 0.8, up_k)) * mix(0.72, 1.2, n);
	ALPHA = a * shown * smoothstep(0.0, 0.07, t) * pow(1.0 - t, 0.9) * mix(0.8, 0.5, tear) * clamp(gap / 0.7, 0.0, 1.0);
	ROUGHNESS = 1.0;
}
