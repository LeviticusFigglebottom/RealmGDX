shader_type spatial;
// Water that goes up (the upward falls, bodies/sk/live.gd). UV.x round the rope, UV.y how far up, 0 at the pool .. 1 at the isle.
// Glassy where it leaves the pool, broken by air towards the top; its streaks climb, faster the higher.
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

global uniform vec3 sky_zenith;
global uniform vec3 sky_horizon;
global uniform vec4 sky_sun;

uniform float high = 10.0;
uniform vec3 water_color : source_color = vec3(0.30, 0.62, 0.70);
uniform vec3 foam_color : source_color = vec3(0.93, 0.96, 0.97);

float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n1(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	float t = TIME * 1.7 + VERTEX.y * 1.3;
	VERTEX.xz += vec2(sin(t), cos(t * 0.8)) * 0.07 * UV.y * (1.0 - UV.y) * 4.0;
}

void fragment() {
	float up = UV.y * high;
	float turn = abs(fract(UV.x) * 2.0 - 1.0) * 7.0;           // both halves alike: no seam
	float run = up * 1.1 - TIME * 3.4;
	float streak = n1(vec2(turn * 1.3 + up * 0.5, floor(run * 4.0) / 4.0 * 0.8));
	float fine = n1(vec2(turn * 3.1 + 4.0, floor(run * 8.0) / 8.0 * 1.9));
	float air = smoothstep(0.05, 0.9, UV.y);
	float white = floor(clamp((streak * 0.7 + fine * 0.3) * (0.75 + 1.0 * air) - 0.36 + air * 0.30, 0.0, 1.0) * 4.0 + 0.5) / 4.0;
	vec3 sky = mix(sky_horizon, sky_zenith, 0.4);
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	vec3 clear = water_color * (0.30 + 0.70 * sky) + sky * 0.35 * rim;
	ALBEDO = mix(clear, foam_color * (sky * 0.75 + sky_sun.rgb * 0.45), white);
	ALPHA = clamp(0.40 + 0.55 * white + 0.25 * rim, 0.0, 0.95) * smoothstep(0.0, 0.04, UV.y) * (1.0 - smoothstep(0.985, 1.0, UV.y));
}
