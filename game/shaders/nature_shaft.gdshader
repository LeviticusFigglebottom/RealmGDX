shader_type spatial;
// Sunlight falling through a gap in the leaves (GroundCarpet's "shaft"): a long soft blade of light that lies along the sun's
// own direction from the floor of the wood up into the crowns. Added to what is behind it, seen best toward the sun, gone at
// noon glare's end, in rain and at night. INSTANCE_CUSTOM = (width m, length m, strength 0..1, its own number).
// UV.x across (0..1), UV.y along (0 at the ground).
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

global uniform vec3 sun_dir;                  // toward the sun
global uniform vec4 sky_sun;
global uniform float sky_night;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float calm = 1.0;                     // 0 in rain and storm

varying float power;
varying float rnd;

void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	vec3 s = normalize(sun_dir);
	rnd = INSTANCE_CUSTOM.a;
	vec3 mid = home + s * INSTANCE_CUSTOM.g * UV.y;
	vec3 eye = CAMERA_POSITION_WORLD - mid;
	vec3 across = normalize(cross(s, eye) + vec3(0.0001));
	float w = INSTANCE_CUSTOM.r * mix(1.25, 0.75, UV.y);
	vec3 wp = mid + across * (UV.x - 0.5) * w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	float d = length(eye);
	float high = smoothstep(0.10, 0.28, s.y) * (1.0 - smoothstep(0.80, 0.97, s.y));
	float toward = 0.45 + 0.75 * pow(clamp(dot(normalize(-eye), s) * 0.5 + 0.5, 0.0, 1.0), 3.0);
	power = INSTANCE_CUSTOM.b * high * toward * calm * (1.0 - smoothstep(0.2, 0.5, sky_night))
		* smoothstep(5.0, 13.0, d) * (1.0 - smoothstep(44.0, 62.0, d)) * (0.80 + 0.20 * sin(TIME * 0.35 + rnd * 40.0));
}

void fragment() {
	float edge = smoothstep(0.0, 0.34, UV.x) * smoothstep(1.0, 0.66, UV.x);
	float streak = 0.72 + 0.28 * sin(UV.x * (17.0 + 9.0 * rnd) + rnd * 30.0 + TIME * 0.12);
	// Seen against leaves and boles, never against the sky: the light is what the shade of the wood shows.
	float behind = texture(depth_tex, SCREEN_UV).r;
	vec4 vb = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, behind, 1.0);
	float wall = behind < 0.00001 ? 0.0 : 1.0 - smoothstep(60.0, 120.0, -vb.z / vb.w);
	float ends = smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.55, UV.y);
	ALBEDO = sky_sun.rgb * power * edge * streak * ends * wall * 0.17;
}
