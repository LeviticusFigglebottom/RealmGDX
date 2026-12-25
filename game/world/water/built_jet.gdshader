shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled, specular_schlick_ggx;
// A falling rope of water (BuiltWaters.jet_mesh). UV.x round it, UV.y the way down 0..1; UV2 the way it falls (x, z at its lip) as a
// side for the wobble; COLOR.r its beat. It leaves the lip as a glassy tongue, necks, twists and tears into drops. In frost it hangs.

global uniform vec3 sky_zenith;
global uniform vec3 sky_horizon;
#include "res://shaders/include/built_water.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.20, 0.38, 0.36);
uniform vec3 foam_color : source_color = vec3(0.90, 0.95, 0.96);
uniform float tall = 1.4;              // metres it falls
varying float down;
varying float beat;

void vertex() {
	down = UV.y;
	beat = COLOR.r * 40.0;
	float froze = step(0.6, built_water.y);
	// Falling faster and faster: the pattern goes with the square root of the way.
	float ride = sqrt(max(down, 0.0001)) * 6.0 - TIME * 5.2 * (1.0 - froze);
	float neck = bw_n(vec2(ride * 2.2, beat)) - 0.5;
	float twist = bw_n(vec2(ride * 3.1 + UV.x * 2.0, beat + 7.0)) - 0.5;
	float fat = neck * mix(0.004, 0.028, down) + twist * mix(0.002, 0.014, down);
	fat -= 0.010 * built_water.z;
	fat = mix(fat, 0.026 * (1.0 - down) - 0.012 * down + (bw_n(vec2(UV.x * 6.0, down * 9.0 + beat)) - 0.5) * 0.024 + (bw_n(vec2(UV.x * 3.0 + 9.0, down * 26.0 - beat)) - 0.5) * 0.016, froze);   // knuckled, thinner toward the foot
	VERTEX += NORMAL * fat;
	VERTEX.xz += UV2 * sin(ride * 1.7 + beat) * 0.012 * down * (1.0 - froze);
}

void fragment() {
	float froze = step(0.6, built_water.y);
	float ride = sqrt(max(down, 0.0001)) * 6.0 - TIME * 5.2 * (1.0 - froze);
	float around = UV.x * 6.0;
	float st = bw_n(vec2(around * 1.0, ride * 1.6 + beat)) * 0.6 + bw_n(vec2(around * 2.0 + 5.0, ride * 4.0 + beat)) * 0.4;
	float tear = smoothstep(0.35, 1.0, down) * 0.58 + 0.25 * built_water.z;      // how much of it has come apart
	float whole = smoothstep(tear - 0.10, tear + 0.10, st + 0.12);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - ndv, 2.2);
	vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	vec3 sky = mix(sky_horizon, sky_zenith, sqrt(clamp(rd.y, 0.0, 1.0)));
	float white = smoothstep(0.52, 0.78, st) * mix(0.35, 0.95, down);
	vec3 col = mix(deep_color, foam_color, clamp(white + edge * 0.35, 0.0, 1.0));
	float a = mix(0.30, 0.50, down) + white * 0.40 + edge * 0.35;
	vec3 cold = mix(vec3(0.58, 0.72, 0.80), vec3(0.86, 0.92, 0.95), clamp(st * 0.8 + edge * 0.5, 0.0, 1.0));
	ALBEDO = mix(col * 0.72, cold * 0.36, froze);
	EMISSION = sky * (0.10 + 0.32 * edge) * mix(1.0, 0.45, froze);
	ALPHA = mix(clamp(a, 0.0, 0.94) * whole, 0.92, froze);
	ROUGHNESS = mix(0.12, 0.28, froze);
	SPECULAR = 0.55;
}
