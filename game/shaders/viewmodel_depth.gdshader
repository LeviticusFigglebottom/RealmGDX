shader_type spatial;
// First-person ViewModel depth-slice PBR shader (Zero-SubViewport single-pass rendering).
// Compresses clip-space depth into the near depth slice so 1st-person arms, weapons, and shields
// never clip into world geometry while sharing the main Camera3D's exact lighting, shadows,
// environment reflections, and MSAA — with ZERO second SubViewport or TextureRect composite pass.
//
// Depth convention:
//   - Godot 4.3+–4.8 Forward+ & Mobile (Vulkan Reverse-Z): NDC near = 1.0, far = 0.0
//     (PROJECTION_MATRIX[3][2] > 0.0 -> near_clip_z = +clip_pos.w).
//     mix(clip_pos.w, clip_pos.z, depth_scale) maps [0, 1] into [1.0 - depth_scale, 1.0].
//   - OpenGL Compatibility (Standard-Z): NDC near = -1.0, far = 1.0
//     (PROJECTION_MATRIX[3][2] < 0.0 -> near_clip_z = -clip_pos.w).
//     mix(-clip_pos.w, clip_pos.z, depth_scale) maps [-1, 1] into [-1.0, -1.0 + 2.0 * depth_scale].
render_mode depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

#include "res://shaders/include/clouds.gdshaderinc"
#include "res://shaders/include/body_marks.gdshaderinc"
#include "res://shaders/include/blood.gdshaderinc"

uniform float depth_scale : hint_range(0.02, 1.0) = 0.12;
uniform float viewmodel_fov : hint_range(0.0, 110.0) = 62.0;

uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform bool use_albedo_texture = false;
uniform bool use_vertex_color = true;
uniform bool use_voxel_surface_pbr = false;

uniform float roughness : hint_range(0.0, 1.0) = 0.82;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float specular : hint_range(0.0, 1.0) = 0.35;
uniform float micro_specular : hint_range(0.0, 1.0) = 0.18;

uniform vec3 emission_color : source_color = vec3(0.0, 0.0, 0.0);
uniform float emission_energy : hint_range(0.0, 16.0) = 0.0;

// Merged gear carries its glow voxels in the one surface (UV.x flags them, rig_voxel.gdshader): a staff's
// crystal shines in the hand as it does on the body, and brightens with the charge.
uniform float glow_energy = 1.7;
instance uniform float glow_boost = 1.0;
instance uniform vec4 body_marks = vec4(0.0);   // as rig_voxel.gdshader's
instance uniform vec4 blood_look = vec4(0.0);   // as rig_voxel.gdshader's
instance uniform vec4 wound_a0 = vec4(0.0);     // as there: where a weapon's blade is
varying float v_glow;
varying vec3 v_own;
varying flat float v_reach;
varying float v_surface_kind;
varying vec3 world_pos;
varying float v_spec;
varying float v_rough;
varying float v_warm;
varying float v_skin;
varying float v_under;

// The body's own numbers (rig_voxel.gdshader): a hand, a sleeve and a haft look in his own eyes as they do on him. They had
// one sheen for everything here, and stood burnt white in the noon sun.
uniform float leather_spec = 0.06;
uniform float metal_rough = 0.62;
uniform float metal_spec = 0.32;
uniform float metal_mirror = 0.58;
uniform float metal_polish = 0.36;
uniform float bounce = 0.16;
uniform float skin_sun = 1.0;          // (rig_light.gdshaderinc, v_skin)

void vertex() {
	v_surface_kind = UV.y;
	v_glow = UV.x;
	v_reach = UV.x;
	v_own = VERTEX;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 clip_pos = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (viewmodel_fov > 1.0) {
		float cam_cot_y = abs(PROJECTION_MATRIX[1][1]);
		float vm_cot_y = 1.0 / tan(radians(viewmodel_fov) * 0.5);
		float fov_scale = vm_cot_y / max(cam_cot_y, 0.0001);
		clip_pos.xy *= fov_scale;
	}
	if (clip_pos.w > 0.0001) {
		float near_clip_z = PROJECTION_MATRIX[3][2] >= 0.0 ? clip_pos.w : -clip_pos.w;
		clip_pos.z = mix(near_clip_z, clip_pos.z, clamp(depth_scale, 0.02, 1.0));
	}
	POSITION = clip_pos;
}

void fragment() {
	vec3 base_albedo = albedo_color.rgb;
	if (use_vertex_color) {
		base_albedo *= COLOR.rgb;
	}
	if (use_albedo_texture) {
		base_albedo *= texture(albedo_texture, UV).rgb;
	}

	float eff_rough = roughness;
	float eff_metal = metallic;
	float eff_spec = specular;
	float glint = roughness;
	vec3 own_warmth = vec3(0.0);
	v_warm = 0.0;
	v_skin = 0.0;
	v_under = 0.0;
	if (use_voxel_surface_pbr) {
		int sk = int(v_surface_kind + 0.5);
		eff_rough = 0.92;
		eff_spec = 0.25;
		glint = 0.92;
		if (sk == 4) {             // METAL
			eff_metal = metal_mirror;
			eff_rough = metal_polish;
			glint = metal_rough;
			eff_spec = metal_spec;
		} else if (sk == 5) {      // GLASS
			eff_rough = 0.3;
			glint = 0.3;
			eff_spec = 0.7;
		} else if (sk == 3) {      // WOOD, leather
			eff_spec = leather_spec;
		} else if (sk == 0 || sk == 7 || sk == 8) {      // hair, CLOTH, SKIN
			eff_spec = 0.04;
			if (sk == 8) {
				base_albedo *= vec3(1.0, 0.91, 0.80);
				v_skin = skin_sun;
			} else if (sk == 7) {
				v_under = clamp(-(INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0);
				float hi = max(COLOR.r, max(COLOR.g, COLOR.b));
				float pale = clamp(1.0 - (hi - min(COLOR.r, min(COLOR.g, COLOR.b))) / max(hi, 0.001) / 0.6, 0.0, 1.0) * smoothstep(0.25, 0.6, hi);
				base_albedo *= mix(vec3(1.0), vec3(1.0, 0.94, 0.86), pale);
				own_warmth = base_albedo * vec3(0.115, 0.072, 0.036) * pale;
			}
		}
	}

	bool bare_hand = use_voxel_surface_pbr && v_reach > 0.01 && v_reach < 0.5;
	if (bare_hand) {
		base_albedo = marked_skin(base_albedo, v_reach, body_marks.xyz);
	}

	if (blood_look.a > 0.0 && blade_blood(v_own, blood_look.a, wound_a0, step(abs(v_surface_kind - 4.0), 0.5)) > 0.5) {
		base_albedo = bloodied(base_albedo, 1.0, blood_look.rgb);
		eff_metal = 0.0;
		eff_rough = 0.6;
		glint = 0.6;
		eff_spec = 0.08;
	}

	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel_micro = use_voxel_surface_pbr ? 0.0 : pow(1.0 - ndv, 4.0) * micro_specular * (1.0 - eff_rough * 0.6);

	ALBEDO = base_albedo;
	METALLIC = clamp(eff_metal, 0.0, 1.0);
	ROUGHNESS = clamp(eff_rough - fresnel_micro * 0.14, 0.04, 1.0);
	SPECULAR = clamp(eff_spec + fresnel_micro * 0.35, 0.0, 1.0);
	v_spec = eff_spec;
	v_rough = glint;
	AO_LIGHT_AFFECT = 0.0;
	if (use_voxel_surface_pbr && v_glow > 0.5) {
		ALBEDO = vec3(0.0);
		EMISSION = COLOR.rgb * glow_energy * glow_boost;
	} else if (bare_hand && body_marks.w > 0.0) {
		EMISSION = skin_light(base_albedo, body_marks.w);
	} else if (emission_energy > 0.0001) {
		EMISSION = (use_vertex_color ? COLOR.rgb : vec3(1.0)) * emission_color * emission_energy;
	} else {
		EMISSION = own_warmth;
	}
}

#include "res://shaders/include/rig_light.gdshaderinc"
