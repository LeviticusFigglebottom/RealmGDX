shader_type fog;
// Realm's air: the medium the volumetric light shafts scatter in. Haze is thinned in the shadows of
// the voxel clouds, so sunbeams break through between clouds, and a low mist pools near the ground
// and drifts with the wind. Pure density field: no ray marching of our own, Godot's froxel fog
// lights it with the sun's shadow map (canopy shafts) and our pooled lights.
// Weather: in rain the air takes the rain's tint and curtains of heavier rain sweep across the land
// with the wind (the far hills fade in and out). After rain, wet sunlit ground steams: wisps rise
// from wherever the world's wetness grid says surfaces are still wet.

#include "res://shaders/include/clouds.gdshaderinc"

global uniform vec3 sun_dir;          // direction toward the sun (or moon)

uniform float haze = 0.009;          // base density of the air
uniform float cloud_contrast = 0.85;  // how much cloud shadow thins the haze (beams between clouds)
uniform float mist = 0.03;            // ground mist density at mist_base
uniform float mist_base = 2.0;        // world y where the mist is thickest
uniform float mist_height = 2.2;      // metres over which the mist fades out upward
uniform vec3 mist_color : source_color = vec3(0.9, 0.92, 1.0);
uniform float rain = 0.0;             // 0..1 from the weather
uniform vec3 rain_tint : source_color = vec3(0.62, 0.74, 0.8);
uniform float curtains = 0.016;       // extra density inside a rain curtain at full rain
uniform vec2 curtain_drift = vec2(0.0);  // world xz offset: curtains travel with the wind
uniform float steam = 0.0;            // 0..1: how hard wet ground is steaming (sun on wet, no rain)
uniform sampler3D wetness_grid : filter_linear, repeat_disable;
uniform vec3 grid_origin;
uniform vec3 grid_extent = vec3(1.0);

void fog() {
	vec3 wp = WORLD_POSITION;
	float lit = (cloud_shadow(wp, normalize(sun_dir)) - 0.38) / 0.62;   // 0 under cloud .. 1 clear
	float d = haze * mix(1.0 - cloud_contrast, 1.0, lit);
	// Wispy mist: two octaves of drifting noise, thick near the ground, gone a few metres up.
	vec3 q = wp * 0.12 + vec3(cloud_offset.x, 0.0, cloud_offset.y) * 0.05;
	float wisp = cl_noise(q) * 0.65 + cl_noise(q * 2.7 + 11.0) * 0.35;
	float low = exp(-max(wp.y - mist_base, 0.0) / mist_height);
	float m = mist * (1.0 + 1.5 * rain) * low * smoothstep(0.35 - 0.15 * rain, 0.8, wisp);
	d += m;
	// Rain curtains: big soft bands, stretched across the wind, moving with it; from the ground up.
	vec2 cq = (wp.xz - curtain_drift) * 0.035;
	float band = cl_noise(vec3(cq.x, wp.y * 0.01, cq.y)) * 0.7 + cl_noise(vec3(cq * 2.3, 3.0)) * 0.3;
	float curtain = rain * (0.35 + 0.65 * smoothstep(0.42, 0.72, band)) * exp(-max(wp.y, 0.0) / 30.0);
	d += curtains * curtain;
	// Steam off wet ground in the sun: thin rising wisps hugging wet surfaces.
	float st = 0.0;
	if (steam > 0.01) {
		float w = texture(wetness_grid, (wp - grid_origin) / grid_extent).r;
		vec3 sq = wp * vec3(1.6, 0.9, 1.6) - vec3(0.0, TIME * 0.35, 0.0) + vec3(cloud_offset.x, 0.0, cloud_offset.y) * 0.08;
		float rise = smoothstep(0.55, 0.85, cl_noise(sq) * 0.6 + cl_noise(sq * 2.1 + 5.0) * 0.4);
		st = steam * smoothstep(0.2, 0.7, w) * rise * 0.07;
		d += st;
	}
	DENSITY = d;
	vec3 alb = mix(vec3(1.0), mist_color, low);
	alb = mix(alb, rain_tint, clamp(rain * 1.3, 0.0, 1.0));
	ALBEDO = mix(alb, vec3(1.0), clamp(st / max(d, 1e-5), 0.0, 1.0));
}
