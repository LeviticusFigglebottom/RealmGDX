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

#include "res://shaders/include/body_marks.gdshaderinc"
#include "res://shaders/include/blood.gdshaderinc"
#include "res://shaders/include/string.gdshaderinc"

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
varying float v_sheen;
varying float v_metal;           // 1 on metal: light() gives it the glint it has on the body

void vertex() {
	v_surface_kind = UV.y;
	v_glow = UV.x;
	v_reach = UV.x;
	v_own = VERTEX;
	if (UV2.x > 0.0) {
		VERTEX = string_corner(VERTEX, NORMAL, UV2.x, MODELVIEW_MATRIX, viewmodel_fov > 1.0 ? 1.0 / tan(radians(viewmodel_fov) * 0.5) : abs(PROJECTION_MATRIX[1][1]), VIEWPORT_SIZE.y);
	}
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

	bool bare_hand = use_voxel_surface_pbr && v_reach > 0.01 && v_reach < 0.5;
	if (bare_hand) {
		base_albedo = marked_skin(base_albedo, v_reach, body_marks.xyz);
	}

	v_metal = 0.0;
	float eff_rough = roughness;
	float eff_metal = metallic;
	float eff_spec = specular;
	if (use_voxel_surface_pbr) {
		int sk = int(v_surface_kind + 0.5);
		if (sk == 4) {
			// VoxelPalette.Surface.METAL: steel blades, iron axe heads, brass pommels/guards. The same numbers as on the body
			// (rig_voxel.gdshader metal_mirror, metal_polish, metal_spec): brighter ones made a white cut-out of it at noon.
			eff_metal = max(eff_metal, 0.58);
			eff_rough = min(eff_rough, 0.36);
			eff_spec = 0.32;
			v_metal = 1.0;
			base_albedo = metal_tone(base_albedo);
		} else if (sk == 5) {
			// VoxelPalette.Surface.GLASS / gem inlays
			eff_rough = min(eff_rough, 0.16);
			eff_spec = max(eff_spec, 0.65);
		} else if (sk == 3) {
			// VoxelPalette.Surface.WOOD: oiled ash hafts & grip shafts
			eff_rough = clamp(eff_rough, 0.62, 0.84);
			eff_spec = max(eff_spec, 0.30);
		}
	}

	if (blood_look.a > 0.0) {
		float steel = step(abs(v_surface_kind - 4.0), 0.5);
		float how = blade_blood(v_own, blood_look.a, wound_a0, steel);
		if (how > 0.0) {
			base_albedo = steel > 0.5 ? bloodied_steel(base_albedo, how, blood_look.rgb) : bloodied(base_albedo, 1.0, blood_look.rgb);
			eff_metal *= max(0.0, 1.0 - how * 2.0);
			eff_rough = 0.6;
			eff_spec = 0.0;       // (any more and the noon sky turns it to rose paper)
		}
	}

	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel_micro = pow(1.0 - ndv, 4.0) * micro_specular * (1.0 - eff_rough * 0.6);

	ALBEDO = base_albedo;
	if (v_metal > 0.5) {
		eff_metal *= metal_aslant(ndv);
		eff_spec *= metal_aslant(ndv);
		fresnel_micro = 0.0;
	}
	METALLIC = clamp(eff_metal, 0.0, 1.0);
	ROUGHNESS = clamp(eff_rough - fresnel_micro * 0.14, 0.04, 1.0);
	SPECULAR = clamp(eff_spec + fresnel_micro * 0.35, 0.0, 1.0);
	v_sheen = eff_spec;
	if (use_voxel_surface_pbr && v_glow > 0.5) {
		ALBEDO = vec3(0.0);
		EMISSION = COLOR.rgb * glow_energy * glow_boost;
	} else if (bare_hand && body_marks.w > 0.0) {
		EMISSION = skin_light(base_albedo, body_marks.w);
	} else if (emission_energy > 0.0001) {
		EMISSION = (use_vertex_color ? COLOR.rgb : vec3(1.0)) * emission_color * emission_energy;
	}
}

// Lambert, and for the sun's glint what rig_voxel.gdshader does: a flat blade before the eye took the whole sun at once and
// went white.
void light() {
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += ndl * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(VIEW + LIGHT);
	float ndh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float s = pow(ndh, mix(8.0, 64.0, 1.0 - ROUGHNESS)) * (v_metal > 0.5 ? 0.11 : v_sheen * 0.35);
	SPECULAR_LIGHT += s * ndl * ATTENUATION * LIGHT_COLOR / PI;
}
