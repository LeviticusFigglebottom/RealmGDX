shader_type spatial;
// The weather that stands over another land (WeLandCap): fog, a storm's dark, blown sand. Each instance is a box with a puff of thin air
// in it, thick in its middle and nothing at its skin, and a pixel is as thick as the way the eye goes through that, up to the first
// thing that stands in it: so no side of a box is ever a line in the sky, and it lies among the trees, not on them like ice. It has
// the colour of the sky at that hour, a little under it.
// Drawn on the inner faces, so that it is there for an eye that stands in it.
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, blend_mix, shadows_disabled;

global uniform vec3 sky_horizon;
global uniform vec3 sky_zenith;
global uniform vec3 sun_dir;                  // toward the sun

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 tint : source_color = vec4(0.85, 0.87, 0.87, 0.5);      // a = how solid it is now


varying vec3 at;
varying flat vec3 mid;
varying flat vec3 half_m;

const float WIDE = 1.25;                     // the puff fills only the middle of its box: the box is so much larger

float h3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float vnoise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

void vertex() {
	VERTEX *= WIDE;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mid = MODEL_MATRIX[3].xyz;                 // no box is turned: its sides lie along the axes
	half_m = 0.5 * WIDE * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD;
	float far = length(to);
	vec3 rd = to / far;
	vec3 o = (CAMERA_POSITION_WORLD - mid) / half_m;
	vec3 d = rd / half_m;
	float aa = dot(d, d);
	float near_t = -dot(o, d) / aa;              // where the eye's way comes nearest to the middle
	vec3 p = o + d * near_t;
	vec3 wp = CAMERA_POSITION_WORLD + rd * near_t;
	// 1 at the middle, 0 at the skin, by the square of the way out; and torn, or it is a row of eggs.
	float core = 1.0 - dot(p, p) - 0.75 * (vnoise3(wp * 0.11) * 0.65 + vnoise3(wp * 0.31 + 7.0) * 0.35);
	if (core <= 0.0) {
		discard;
	}
	float reach = sqrt(core / aa);
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float thing = abs(seen.w) < 0.0000001 ? 1000000.0 : length(seen.xyz / seen.w);
	float t0 = clamp(max(-reach, -near_t), -reach, reach);
	float t1 = clamp(thing - near_t, -reach, reach);
	float air = core * (t1 - t0) - aa * (t1 * t1 * t1 - t0 * t0 * t0) / 3.0;
	if (air <= 0.0) {
		discard;
	}
	float high = 1.0 + 0.10 * smoothstep(0.05, 0.5, sun_dir.y);      // by day the sun stands in it
	vec3 sky = mix(sky_horizon, sky_zenith, 0.18);
	ALBEDO = tint.rgb * mix(vec3(dot(sky, vec3(0.2126, 0.7152, 0.0722))), sky, 0.85) * high;
	ALPHA = tint.a * (1.0 - exp(-4.0 * air / half_m.x));
}
