shader_type spatial;
// The lake that is not there (bodies/sk/mirage_lake.gd): sky lying on hot air, in half-metre cells as the land is. It is torn into
// streaks at its shores, trembles, and is only seen across: from above there is nothing but sand.
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

global uniform vec3 sky_zenith;
global uniform vec3 sky_horizon;

uniform float key = 0.0;

varying vec3 wp;

float h1(vec2 p) { return fract(sin(dot(p + key, vec2(127.1, 311.7))) * 43758.5453); }
float n1(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	VERTEX.y += (sin(TIME * 2.6 + VERTEX.x * 0.9) + sin(TIME * 3.7 + VERTEX.z * 1.7)) * 0.03;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	vec2 cell = floor(UV * vec2(52.0, 22.0)) / vec2(52.0, 22.0) * 2.0 - 1.0;
	float r = length(cell) / (0.88 + 0.10 * sin(atan(cell.y, cell.x) * 3.0 + key));
	float streak = n1(vec2(cell.x * 3.0 + TIME * 0.12, cell.y * 11.0));
	float shore = 1.0 - smoothstep(0.55, 1.0, r + (streak - 0.5) * 0.5);
	float across = 1.0 - abs(normalize(CAMERA_POSITION_WORLD - wp).y);
	float band = n1(vec2(cell.x * 2.0, cell.y * 7.0 - TIME * 0.35));
	ALBEDO = mix(sky_horizon, sky_zenith, 0.25 + 0.5 * floor(band * 4.0) / 4.0);
	ALPHA = clamp(shore, 0.0, 1.0) * mix(0.30, 0.92, smoothstep(0.70, 0.985, across)) * step(length(q), 1.2);
}
