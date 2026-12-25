shader_type spatial;
// The weather that stands over another land (WeLandCap): fog, a storm's dark, blown sand. Each instance is a box of thin air, and
// a pixel is as thick as the way the eye goes through it, up to the first thing that stands in it: so its edges are soft and it lies
// among the trees, not on them like ice. It has the colour of the air at that hour, held under the sky's own: unlit boxes shone
// white as day in a violet dusk.
// Drawn on the inner faces, so that it is there for an eye that stands in it.
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, blend_mix, shadows_disabled;

global uniform vec3 sky_horizon;
global uniform vec3 sun_dir;                  // toward the sun

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 tint : source_color = vec4(0.85, 0.87, 0.87, 0.5);      // a = how solid it is now

uniform float foot = 0.0;                     // a little over the land it stands on (m)

varying vec3 at;
varying flat vec3 mid;
varying flat vec3 half_m;
varying flat float ground;                   // the lowest boxes lie on the land and keep their foot

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mid = MODEL_MATRIX[3].xyz;                 // no box is turned: its sides lie along the axes
	half_m = 0.5 * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	ground = 1.0 - step(foot, mid.y - half_m.y);
}

void fragment() {
	vec3 to = at - CAMERA_POSITION_WORLD;
	float far = length(to);
	vec3 rd = to / far;
	rd += (1.0 - step(0.00001, abs(rd))) * 0.00001;
	vec3 a = (mid - half_m - CAMERA_POSITION_WORLD) / rd;
	vec3 b = (mid + half_m - CAMERA_POSITION_WORLD) / rd;
	vec3 lo = min(a, b);
	float from = max(max(max(lo.x, lo.y), lo.z), 0.0);
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float thing = abs(seen.w) < 0.0000001 ? 1000000.0 : length(seen.xyz / seen.w);
	float through = min(far, thing) - from;
	if (through <= 0.0) {
		discard;
	}
	// Thinner toward its sides, by where the middle of that way lies: a side the eye looks along stood in the sky as a ruled line.
	vec3 out_m = (CAMERA_POSITION_WORLD + rd * (from + 0.5 * through) - mid) / half_m;
	float high_low = 1.0 - (ground > 0.5 ? max(out_m.y, 0.0) : abs(out_m.y));
	float side = smoothstep(0.0, 0.55, 1.0 - max(abs(out_m.x), abs(out_m.z))) * smoothstep(0.0, 0.7, high_low);
	float high = 1.0 + 0.35 * smoothstep(0.05, 0.5, sun_dir.y);      // by day the sun stands in it
	ALBEDO = tint.rgb * mix(vec3(dot(sky_horizon, vec3(0.2126, 0.7152, 0.0722))), sky_horizon, 0.7) * high;
	ALPHA = side * tint.a * (1.0 - exp(-1.8 * through / half_m.x));
}
