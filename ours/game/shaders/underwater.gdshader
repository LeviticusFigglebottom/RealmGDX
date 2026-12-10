shader_type spatial;
// Underwater view (full-screen quad on the camera, drawn before the water surface). Same water body
// values as the surface shader, so above and below agree:
//   absorption along the view path (Beer-Lambert), light scattered in the water (dimmer with depth),
//   light shafts marched through the caustic pattern under the rippling surface, caustics on
//   everything submerged, a gentle wobble, and a wavy waterline when the camera is half in.
// Pixels whose ray reaches the surface from below are left to the water shader (Snell's window).
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;

#include "res://shaders/include/clouds.gdshaderinc"

global uniform vec3 sun_dir;
global uniform vec3 sky_zenith;
global uniform vec4 sky_sun;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

uniform float water_level = 0.0;                     // world y of the surface over the camera
uniform float submerged = 0.0;                       // 0..1 fade (the node sets it)
uniform vec3 absorption = vec3(1.0, 0.32, 0.2);
uniform vec3 scatter_color : source_color = vec3(0.04, 0.3, 0.36);
uniform float clarity = 1.0;
uniform float shafts = 1.0;
uniform float caustics = 1.0;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float caustic(vec2 p, float t) {
	float c = 1.0;
	for (int i = 0; i < 2; i++) {
		vec2 q = p * (1.6 + float(i) * 0.9) + vec2(t * 0.11, -t * 0.08) * (i == 0 ? 1.0 : -1.3);
		q += 0.35 * vec2(sin(q.y * 1.7 + t * 0.6), cos(q.x * 1.5 - t * 0.5));
		vec2 f = abs(fract(q) - 0.5);
		float edge = 1.0 - smoothstep(0.0, 0.18, min(f.x, f.y) + 0.04 * sin(t + q.x));
		c *= 0.35 + edge;
	}
	return pow(clamp(c - 0.12, 0.0, 1.0), 2.0);
}

void fragment() {
	float t = TIME;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	// Per-pixel ray, and whether this pixel's near-plane point is under the (gently waving) surface.
	vec4 nv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 1.0, 1.0);
	vec3 near_view = nv.xyz / nv.w;
	vec3 ray = normalize((INV_VIEW_MATRIX * vec4(near_view, 0.0)).xyz);
	vec3 near_world = (INV_VIEW_MATRIX * vec4(near_view, 1.0)).xyz;
	float wave = 0.012 * sin(near_world.x * 9.0 + t * 2.1) + 0.008 * sin(near_world.z * 13.0 - t * 2.7);
	float under = step(near_world.y, water_level + wave) * submerged;
	if (under < 0.5) {
		discard;
	}
	// Wobble.
	vec2 uv = SCREEN_UV + vec2(sin(SCREEN_UV.y * 14.0 + t * 1.2), cos(SCREEN_UV.x * 11.0 + t * 0.9)) * 0.0015;
	float d = texture(depth_tex, uv).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, d, 1.0);
	vec3 view_pos = vp.xyz / vp.w;
	float dist = d <= 0.00001 ? 1e4 : length(view_pos);
	// Where the ray meets the surface from below, the water shader takes over.
	float to_surface = ray.y > 0.0 ? (water_level - cam.y) / ray.y : 1e9;
	if (to_surface < dist) {
		discard;
	}
	vec3 world = cam + ray * dist;
	vec3 scene = textureLod(screen_tex, uv, 0.0).rgb;
	vec3 to_sun = normalize(sun_dir);
	float lit = sky_sun.a > 0.0 ? cloud_shadow(world, to_sun) : 0.0;
	// Caustics on whatever is submerged, projected down the sun's slant from the surface.
	float below = max(water_level - world.y, 0.0);
	vec2 cp = world.xz + to_sun.xz / max(to_sun.y, 0.2) * below;
	scene += scene * caustic(cp * 0.7, t) * caustics * sky_sun.rgb * lit * 1.4 * exp(-below * 0.5);
	// Absorption along the path, and light scattered into it (dimmer the deeper the camera).
	vec3 trans = exp(-absorption / clarity * dist);
	float cam_depth = max(water_level - cam.y, 0.0);
	vec3 amb = (sky_sun.rgb * 0.25 + sky_zenith * 0.6) * exp(-cam_depth * 0.3);
	vec3 col = scene * trans + scatter_color * amb * 0.35 * (1.0 - dot(trans, vec3(0.333)));
	// Light shafts: march a few steps and gather the caustic pattern cast down the sun's slant.
	if (shafts > 0.0 && sky_sun.a > 0.0) {
		float acc = 0.0;
		float march = min(dist, 10.0);
		for (int i = 0; i < 12; i++) {
			float s = (float(i) + 0.5) / 12.0 * march;      // fixed steps: smooth, no per-pixel noise
			vec3 p = cam + ray * s;
			float b = max(water_level - p.y, 0.0);
			vec2 q = p.xz + to_sun.xz / max(to_sun.y, 0.2) * b;
			acc += smoothstep(0.0, 0.6, caustic(q * 0.22, t * 0.5)) * exp(-b * 0.35) * exp(-s * 0.25);
		}
		float facing = 0.4 + 0.6 * pow(max(dot(ray, to_sun), 0.0), 3.0);
		col += sky_sun.rgb * scatter_color * acc / 12.0 * march * 0.35 * shafts * facing * lit;
	}
	ALBEDO = col;
}
