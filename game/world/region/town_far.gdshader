shader_type spatial;
// A town's houses from far off (RegionTown, voxels twice the size): shaders/voxel.gdshader for things that do not sway and
// stand in the open country (no simulated wetness there), and in the same surface the lit panes voxel_glow.gdshader draws,
// marked by UV.y = PANE. One material, so a prefab from far is one draw. Keep the light and the grime as that shader has them.
render_mode diffuse_lambert, specular_schlick_ggx;

#include "res://shaders/include/clouds.gdshaderinc"

uniform float sky_floor = 0.28;
uniform float albedo_gain = 1.0;

const float PANE = 100.0;            // RegionSites.PANE_KIND

varying vec3 world_pos;
varying float grime;
varying float pane;
varying flat vec4 corner;             // a corner's colour: at a multisampled edge COLOR runs on past the face's own range

void vertex() {
	grime = INSTANCE_CUSTOM.x * (1.0 - smoothstep(0.15, 1.6, VERTEX.y));
	pane = UV.y > PANE * 0.5 ? 1.0 : 0.0;
	if (pane > 0.5) {
		COLOR.rgb /= max(INSTANCE_CUSTOM.yzw, vec3(0.01));      // the house's tint (RegionSites.instance_buffer) is not its light's
	}
	corner = COLOR;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 col = clamp(COLOR, corner * 0.35, corner * 2.8 + vec4(0.0, 0.0, 0.0, 1.0));
	vec3 alb = col.rgb * albedo_gain;
	if (grime > 0.001) {
		vec3 vx = floor(world_pos * 16.0 + 0.01);
		float streak = fract(sin(dot(vx.xz, vec2(12.9898, 78.233))) * 43758.5453);
		alb *= mix(vec3(1.0), vec3(0.60, 0.55, 0.46), clamp(grime * (0.35 + 0.65 * streak), 0.0, 0.8));
	}
	AO = mix(sky_floor, 1.0, smoothstep(0.0, 0.8, col.a));
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
	ALBEDO = alb;
	if (pane > 0.5) {
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		EMISSION = col.rgb;
	}
}

void light() {
	float shade = 1.0;
	if (LIGHT_IS_DIRECTIONAL) {
		shade = cloud_shadow(world_pos, normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz));
	}
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += ndl * ATTENUATION * LIGHT_COLOR / PI * shade;
	if (pane < 0.5) {
		vec3 h = normalize(VIEW + LIGHT);
		SPECULAR_LIGHT += pow(clamp(dot(NORMAL, h), 0.0, 1.0), 12.48) * 0.25 * 0.35 * ndl * ATTENUATION * LIGHT_COLOR / PI * shade;
	}
}
