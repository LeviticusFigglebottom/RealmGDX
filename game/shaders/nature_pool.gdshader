shader_type spatial;
// The still pools and small brooks of the woods (world/nature/nature_pieces.gd): a dark mirror with slow faceted
// ripples, clear at its edge. UV.x: 0 at the rim, 1 in the middle; UV.y: 1 where the water runs.
render_mode depth_draw_opaque, specular_schlick_ggx, diffuse_burley;

global uniform vec4 wind;
global uniform vec3 sky_horizon;
global uniform vec3 sky_zenith;
global uniform float sky_night;

varying vec3 wp;

float hp(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hp(i), hp(i + vec2(1, 0)), f.x), mix(hp(i + vec2(0, 1)), hp(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float run = UV.y;
	vec2 q = floor(wp.xz * 9.0) / 9.0;                 // facets the size of a hand, as the river's
	vec2 drift = vec2(TIME * 0.10, -TIME * (0.10 + 0.55 * run));
	float a = vn(q * 1.7 + drift);
	float b = vn(q * 3.9 - drift * 1.4 + 7.0);
	vec2 slope = (vec2(a, b) - 0.5) * (0.05 + 0.12 * run) * (0.6 + 0.4 * wind.z);
	vec3 n = normalize(vec3(slope.x, 1.0, slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - wp);
	float fres = pow(1.0 - clamp(dot(n, eye), 0.0, 1.0), 4.0);
	vec3 deep = mix(vec3(0.050, 0.080, 0.062), vec3(0.012, 0.036, 0.042), smoothstep(0.0, 0.7, UV.x));
	vec3 r = reflect(-eye, n);
	vec3 sky = mix(sky_horizon, sky_zenith, smoothstep(0.0, 0.7, r.y)) * mix(1.0, 0.12, sky_night);
	float glint = smoothstep(0.78, 0.92, b) * (0.10 + 0.35 * run);
	ALBEDO = deep;
	EMISSION = sky * (0.012 + 0.20 * fres) + vec3(0.55, 0.62, 0.62) * glint * 0.07 * mix(1.0, 0.1, sky_night);
	ROUGHNESS = 0.22;
	SPECULAR = 0.28;
	ALPHA = mix(0.55, 0.96, smoothstep(0.0, 0.28, UV.x));
}
