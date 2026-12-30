shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, shadows_disabled, specular_schlick_ggx;
// The drops a jet throws up where it lands (BuiltWaters): small cubes, one set for a whole fountain, their flight worked out here.
// The last lot of each jet are the drops the rope itself tears into: they come down along its way, so that no gap stands over the splash.
// INSTANCE_CUSTOM: z under 0: such a drop; else x its turn 0..1, y the way it flies (0..1 of a circle), z how hard, w its size.

#include "res://shaders/include/built_water.gdshaderinc"
uniform float land_v = 5.2;           // how fast a jet strikes, m/s; `out_v` how fast it goes outward (the instance's own +x)
uniform float out_v = 0.6;
uniform vec3 drop_color : source_color = vec3(0.80, 0.90, 0.92);
varying float gone;

void vertex() {
	if (INSTANCE_CUSTOM.z < 0.0) {
		float whole = 0.150;                       // the last 0.15 s of the fall: 0.67 m
		float t1 = TIME / whole + INSTANCE_CUSTOM.x;
		float left = (1.0 - fract(t1)) * whole;
		float n1 = bw_h(vec2(floor(t1) + 11.0, INSTANCE_CUSTOM.y * 83.0));
		gone = step(0.6, built_water.y) + step(0.88, n1);
		float size = INSTANCE_CUSTOM.w * (0.7 + 0.6 * n1) * smoothstep(whole, whole * 0.7, left);
		VERTEX = VERTEX * vec3(size, size * 1.9, size) * (gone > 0.0 ? 0.0 : 1.0)
			+ vec3(-out_v * left + (n1 - 0.5) * 0.035, land_v * left - 4.9 * left * left, (fract(n1 * 7.3) - 0.5) * 0.035);
	} else {
	float life = 0.42;
	float t0 = TIME / life + INSTANCE_CUSTOM.x;
	float t = fract(t0) * life;
	float turn = floor(t0);
	float a = (INSTANCE_CUSTOM.y + bw_h(vec2(turn, INSTANCE_CUSTOM.x * 97.0))) * 6.2832;
	float hard = INSTANCE_CUSTOM.z * (0.6 + 0.8 * bw_h(vec2(turn + 31.0, INSTANCE_CUSTOM.y * 89.0)));
	vec3 v = vec3(cos(a) * 0.42, 1.55, sin(a) * 0.42) * hard;
	float y = v.y * t - 4.9 * t * t;
	gone = step(y, -0.02) + step(0.6, built_water.y) + step(1.0 - 0.6 * built_water.z, INSTANCE_CUSTOM.x);
	VERTEX = VERTEX * INSTANCE_CUSTOM.w * (1.0 - 0.5 * t / life) * (gone > 0.0 ? 0.0 : 1.0) + vec3(v.x * t, y, v.z * t);
	}
}

void fragment() {
	ALBEDO = drop_color * 0.8;
	ALPHA = 0.85;
	ROUGHNESS = 0.15;
	SPECULAR = 0.6;
}
