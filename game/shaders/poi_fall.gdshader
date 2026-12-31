shader_type spatial;
// A stream falling at a place (PoiWater.fall). UV.x metres along the lip, 0 its middle; UV.y how far it has come, 0 the lip .. 1 the pool;
// UV2.x half its width there. It leaves the lip whole and clear, breaks into threads on the way down and is white where it strikes; one sees
// the hollow behind between them.
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

global uniform vec3 sky_zenith;
global uniform vec3 sky_horizon;
global uniform vec4 sky_sun;

uniform float high = 5.0;
uniform vec3 water_color : source_color = vec3(0.17, 0.40, 0.45);
uniform vec3 foam_color : source_color = vec3(0.93, 0.96, 0.97);

float h1(vec2 p) {
	uvec2 u = uvec2(ivec2(p) + 4096);
	uint n = u.x * 1597334673u ^ u.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	return float((n ^ (n >> 13u)) >> 8u) / 16777216.0;
}

float n1(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	float sway = sin(TIME * 1.9 + UV.x * 2.3) + 0.6 * sin(TIME * 3.1 - UV.x * 4.1);
	VERTEX.z += sway * 0.025 * UV.y;
}

void fragment() {
	float down = UV.y * high;
	// What falls draws out: in the root of the way fallen the threads move evenly.
	float s = sqrt(max(down, 0.0) + 0.05) * 2.6 - TIME * 3.6;
	float wander = (n1(vec2(UV.x * 1.4, s * 0.35)) - 0.5) * 0.25 * UV.y;
	float x = UV.x + wander;
	float broad = n1(vec2(x * 5.0, s * 0.9));
	float thread = n1(vec2(x * 15.0 + 40.0, s * 1.5));
	float hair = n1(vec2(x * 38.0 - 9.0, s * 2.6));
	float body = broad * 0.45 + thread * 0.35 + hair * 0.20;
	float air = smoothstep(0.02, 0.75, UV.y);
	float white = smoothstep(0.62 - 0.17 * air, 0.90 - 0.14 * air, body) * 0.9;
	white = max(white, smoothstep(0.86, 1.02, UV.y + (broad - 0.5) * 0.25) * 0.8);
	vec3 sky = mix(sky_horizon, sky_zenith, 0.4);
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	vec3 clear = water_color * (0.25 + 0.75 * sky) + sky * (0.10 + 0.35 * rim);
	vec3 lit = foam_color * (sky * 0.55 + sky_sun.rgb * 0.26);
	ALBEDO = mix(clear, lit, white);
	// Whole at the lip, open between its threads farther down; its sides fray.
	float whole = mix(0.80, smoothstep(0.26, 0.56, body) * 0.72, air);
	float side = UV2.x - abs(UV.x) - (n1(vec2(UV.x > 0.0 ? 7.0 : 3.0, s * 1.3)) * 0.30 + hair * 0.10) * (0.25 + UV.y);
	ALPHA = clamp(max(whole, white * 0.95), 0.0, 0.96) * smoothstep(0.0, 0.10, side);
}
