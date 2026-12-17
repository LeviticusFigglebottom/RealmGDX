shader_type spatial;
// Voxel characters and the gear they hold: ONE material for every rig, weapon and shield, so a person is one
// draw call per pass (VOXEL_GEAR_SPEC G-1). Same lighting model and the same numbers as shaders/voxel.gdshader
// with `conditions` and `sky_occlusion` off (what the valley gave its villagers), plus two things the world
// shader has no room for on a merged character mesh:
//   - glow voxels (staff crystals, lantern cores) live in the same surface: UV.x > 0.5 marks them;
//   - METAL has a dry response, so steel reads as steel and not as grey paint.
// Vertex colour carries the palette shade with baked AO (linear). UV.y is VoxelPalette.Surface.
render_mode diffuse_lambert, specular_schlick_ggx;

#include "res://shaders/include/clouds.gdshaderinc"

uniform float glow_energy = 1.7;
instance uniform float glow_boost = 1.0;   // VoxelGear.StaffRig: the crystal brightens with charge
// 0 = solid .. 1 = gone: an ordered-dither cut (no blending, no sorting, no extra draw), set per character
// by ActorFader when the figure stands between a third-person camera and its hero. Shadows stay whole.
instance uniform float fade = 0.0;
// Wood and leather: a hint of sheen only. At 0.25 the side of a brown boot in a low sun turned as pale as a bare foot.
// No test sees a highlight: after a change look at rig/figure/tools/heads.gd only=leather.
uniform float leather_spec = 0.06;
uniform float metal_rough = 0.62;
uniform float metal_spec = 0.32;
// How much of METAL is the sky and ground it mirrors instead of its own paint: without it a pale blade in the
// sun is a white cut-out. The first-person shader does the same (shaders/viewmodel_depth.gdshader).
uniform float metal_mirror = 0.58;
uniform float metal_polish = 0.36;        // roughness of that reflection

const float KIND_WOOD = 3.0;         // wood and leather: boots, belts, gloves, hafts
const float KIND_METAL = 4.0;
const float KIND_GLASS = 5.0;
const float KIND_CLOTH = 7.0;
const float KIND_SKIN = 8.0;

varying vec3 world_pos;
varying float kind;
varying float glow;
varying float v_spec;
varying float v_rough;

void vertex() {
	kind = UV.y;
	glow = UV.x;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (fade > 0.001 && !IN_SHADOW_PASS) {
		const mat4 bayer = mat4(vec4(0.0, 12.0, 3.0, 15.0), vec4(8.0, 4.0, 11.0, 7.0), vec4(2.0, 14.0, 1.0, 13.0), vec4(10.0, 6.0, 9.0, 5.0));
		ivec2 cell = ivec2(FRAGCOORD.xy) & ivec2(3);
		if (fade > (bayer[cell.x][cell.y] + 0.5) / 16.0) {
			discard;
		}
	}
	float rough = 0.92;
	float spec = 0.25;
	float mirror = 0.0;
	if (abs(kind - KIND_METAL) < 0.5) {
		rough = metal_rough;
		spec = metal_spec;
		mirror = metal_mirror;
	} else if (abs(kind - KIND_GLASS) < 0.5) {
		rough = 0.3;
		spec = 0.7;
	} else if (kind < 0.5 || abs(kind - KIND_CLOTH) < 0.5 || abs(kind - KIND_SKIN) < 0.5) {
		spec = 0.04;        // hair, cloth and skin are matte: a sheen over a whole flat plane washes its colour out
	} else if (abs(kind - KIND_WOOD) < 0.5) {
		spec = leather_spec;
	}
	if (glow > 0.5) {
		ALBEDO = vec3(0.0);
		EMISSION = COLOR.rgb * glow_energy * glow_boost;
		rough = 1.0;
		spec = 0.0;
		mirror = 0.0;
	} else {
		// The sky fills shadows with blue, which turns a pale cheek grey: skin gives some of it back as warmth.
		ALBEDO = abs(kind - KIND_SKIN) < 0.5 ? COLOR.rgb * vec3(1.0, 0.91, 0.80) : COLOR.rgb;
	}
	METALLIC = mirror;
	ROUGHNESS = mirror > 0.0 ? metal_polish : rough;
	SPECULAR = spec;
	v_spec = spec;
	v_rough = rough;
	AO_LIGHT_AFFECT = 0.0;
}

void light() {
	float shade = 1.0;
	if (LIGHT_IS_DIRECTIONAL) {
		shade = cloud_shadow(world_pos, normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz));
	}
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += ndl * ATTENUATION * LIGHT_COLOR / PI * shade;
	vec3 h = normalize(VIEW + LIGHT);
	float s = pow(clamp(dot(NORMAL, h), 0.0, 1.0), mix(8.0, 64.0, 1.0 - v_rough)) * v_spec * 0.35;
	SPECULAR_LIGHT += s * ndl * ATTENUATION * LIGHT_COLOR / PI * shade;
}
