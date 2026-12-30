shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled, specular_schlick_ggx;
// A built basin's water (BuiltWaters): a flat sheet over a real bed. The bed is seen through it, bent by the ripples and lit by them;
// rings run out from where the jets land (`land`) and from what touches it; the walls give the light a thin bright line.

global uniform vec3 sky_zenith;
global uniform vec3 sky_horizon;
#include "res://shaders/include/built_water.gdshaderinc"

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec4 land[8];                // where each jet strikes: x, z, strength 0..1, its own beat
uniform int land_n = 0;
uniform vec3 deep_color : source_color = vec3(0.045, 0.150, 0.165);      // the river's own (voxel_water.gdshader)
uniform vec3 shallow_color : source_color = vec3(0.20, 0.38, 0.32);
uniform vec3 foam_color : source_color = vec3(0.86, 0.92, 0.93);
uniform float sky_gain = 0.42;
uniform float unrest = 0.022;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = wpos.xz;
	float rim = UV.x;                                     // metres to the wall
	float dist = length(VERTEX);
	float flow = 1.0 - 0.65 * built_water.z;
	vec2 ice = bw_ice(q, rim, built_water.y);
	float open = 1.0 - ice.x;
	vec2 tilt = bw_unrest(q, unrest);
	float foam = 0.0;
	for (int i = 0; i < land_n; i++) {
		vec2 d = q - land[i].xy;
		float r = max(length(d), 0.001);
		float s = land[i].z * flow;
		float wob = (bw_n(q * 5.0 + TIME * 0.8 + float(i) * 9.0) - 0.5) * 1.6;
		// A train of rings that never stops, closer and steeper at the jet's foot.
		tilt += d / r * s * (exp(-r * 2.6) * (0.20 * sin(r * 44.0 - TIME * 13.0 + land[i].w + wob) + 0.10 * sin(r * 71.0 - TIME * 19.0 + land[i].w * 2.0 - wob))
			+ exp(-r * 0.75) * 0.075 * smoothstep(0.05, 0.25, r) * sin(r * 34.0 - TIME * 10.0 + land[i].w * 3.0));      // the long rings that reach the other jets' and cross them
		float boil = bw_n(q * 26.0 + vec2(TIME * 2.3, -TIME * 1.9) + land[i].w) * 0.6 + bw_n(q * 55.0 - TIME * 3.1) * 0.4;
		foam = max(foam, s * smoothstep(0.30, 0.62, boil * 0.55 + 0.75 * exp(-r * r * 95.0)) * exp(-r * r * 26.0));
		// Bubbles about it that come and burst. (Carried outward by the clock they were drawn out into white hairs.)
		float ride = bw_n(q * 34.0 + vec2(TIME * 0.7, -TIME * 0.5) + land[i].w);
		foam = max(foam, s * 0.55 * smoothstep(0.70, 0.80, ride) * exp(-r * r * 9.0));
	}
	tilt += bw_touched(q) * 0.30;
	tilt *= open * (1.0 - 0.6 * smoothstep(10.0, 40.0, dist));
	vec3 up_v = normalize((VIEW_MATRIX * vec4(normalize(vec3(-tilt.x, 1.0, -tilt.y)), 0.0)).xyz);
	// The bed, through it. The bent ray must not fetch what stands before the water.
	vec2 bend = (VIEW_MATRIX * vec4(tilt.x, 0.0, tilt.y, 0.0)).xy * 0.10 / max(dist, 0.6) * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, -1.0);
	vec2 uv = SCREEN_UV + bend;
	vec4 bp = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0);
	bp.xyz /= bp.w;
	if (bp.z > VERTEX.z) {
		uv = SCREEN_UV;
		bp = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0);
		bp.xyz /= bp.w;
	}
	vec3 bed = (INV_VIEW_MATRIX * vec4(bp.xyz, 1.0)).xyz;
	float way = clamp(length(bp.xyz) - dist, 0.0, 3.0);
	vec3 seen = textureLod(screen_tex, uv, 0.0).rgb;
	float lit = bw_caustic(bed.xz + tilt * 0.4) * smoothstep(0.02, 0.14, wpos.y - bed.y) * smoothstep(0.0, 0.25, dot(seen, vec3(0.33)) * 2.0);
	seen *= 0.86 + 0.75 * lit * (1.0 - smoothstep(12.0, 30.0, dist));
	vec3 left = exp(-way * vec3(2.3, 1.05, 1.15));        // what the water leaves of it, red first
	float ndv = clamp(dot(up_v, VIEW), 0.0, 1.0);
	float fres = 0.02 + 0.98 * pow(1.0 - ndv, 4.5);
	vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, up_v), 0.0)).xyz;
	vec3 sky = mix(sky_horizon, sky_zenith, sqrt(clamp(rd.y, 0.0, 1.0)));
	// Low rays meet the basin's own wall, and past it the houses, not the open sky.
	float over_rim = max(rim, 0.0) / max(length(rd.xz), 0.05) * rd.y;
	sky *= mix(0.50, 1.0, smoothstep(0.04, 0.40, rd.y));
	sky = mix(vec3(0.34, 0.31, 0.27) * dot(sky_horizon, vec3(0.33)), sky, smoothstep(0.10, 0.24, over_rim));
	vec3 body = mix(shallow_color, deep_color, 1.0 - exp(-way * 1.6));
	float line = smoothstep(0.022, 0.004, rim + tilt.x * 0.08) * 0.30;      // where it climbs the wall by a hair
	foam = clamp(foam + line, 0.0, 1.0) * open;
	vec3 plate = mix(vec3(0.60, 0.72, 0.79), vec3(0.24, 0.36, 0.42), ice.y * 0.6) * (0.88 + 0.20 * bw_n(q * 9.0));
	plate = mix(plate, vec3(0.84, 0.88, 0.92), smoothstep(0.50, 0.75, bw_n(q * 3.1 + 8.0)) * 0.7 * built_water.y);
	float thin = 1.0 - 0.30 * (1.0 - built_water.y);
	vec3 col = body * (1.0 - left) * 0.55 * (1.0 - foam);
	col = mix(col, foam_color * 0.75, foam);
	ALBEDO = mix(col, plate * 0.20, ice.x * thin);
	EMISSION = (seen * left * (1.0 - fres) * (1.0 - foam * 0.9) + sky * fres * sky_gain * (1.0 - foam)) * mix(1.0, 0.12, ice.x * thin);
	NORMAL = up_v;
	ROUGHNESS = mix(mix(0.10, 0.75, foam), 0.38, ice.x);
	SPECULAR = mix(0.5, 0.35, ice.x);
	ALPHA = 1.0;
}
