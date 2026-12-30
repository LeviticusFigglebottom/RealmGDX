shader_type spatial;
// Animals: a clean box model with a painted pixel coat (CreatureMesh, CreaturePainter). The light is the people's
// (rig/rig_voxel.gdshader), with a soft coat sheen along the light on top, so a brushed horse has a bloom to her.
// UV2.x is the vertex's bone, UV2.y its surface kind (CreatureLibrary.KINDS).
//
// One animal: skinned by a skeleton, coat and tint per instance. A herd (`crowd`): one MultiMesh whose every animal
// is posed on its own from `clip_tex`, the species' clips sampled into a texture (rows: samples; three texels a bone).
// INSTANCE_CUSTOM = (phase a, phase b, blend a to b, clip a + 16 * clip b + 256 * coat), COLOR.rgb = the tint,
// COLOR.a = 1 less how far this one is faded for the lens (ActorFader).
render_mode diffuse_lambert, specular_schlick_ggx, cull_back;

#include "res://shaders/include/clouds.gdshaderinc"
#include "res://shaders/include/blood.gdshaderinc"

uniform sampler2DArray coats : source_color, filter_nearest_mipmap, repeat_disable;
uniform sampler2D clip_tex : filter_nearest, repeat_disable;
uniform bool crowd = false;
uniform int samples = 32;
uniform int loop_mask = 0;
uniform float glow_energy = 1.7;
uniform float rim = 0.0;         // how far the sky pales the edges that face it: a share of the light there is, never a glow
uniform bool crisp_cut = false;  // looks share a mesh: what a coat cuts is cut in the full picture, not only in its far mipmaps
uniform vec3 blood : source_color = vec3(0.36, 0.05, 0.035);   // what this kind bleeds (Blood.colour_of)
uniform float eye_shine = 0.0;   // eyes give a little light back to whoever they look at
instance uniform float coat_layer = 0.0;
instance uniform vec3 tint = vec3(1.0);
instance uniform float fade = 0.0;

varying vec3 world_pos;
varying flat float kind;
varying flat float layer;
varying flat vec3 tinted;
varying flat float ghost;
varying float v_sheen;
varying flat float bloody;     // 0..1: how much of its hide is bloody (INSTANCE_CUSTOM.z, the whole twos)
varying vec3 bind_pos;         // the hide before any pose: the stains do not swim
varying float v_spec;
varying float v_rough;

mat4 bone_row(int bone, int row) {
	vec4 a = texelFetch(clip_tex, ivec2(bone * 3, row), 0);
	vec4 b = texelFetch(clip_tex, ivec2(bone * 3 + 1, row), 0);
	vec4 c = texelFetch(clip_tex, ivec2(bone * 3 + 2, row), 0);
	return transpose(mat4(a, b, c, vec4(0.0, 0.0, 0.0, 1.0)));
}

mat4 bone_at(int bone, int clip, float phase) {
	bool loops = ((loop_mask >> clip) & 1) == 1;
	float f = loops ? fract(phase) * float(samples) : clamp(phase, 0.0, 1.0) * float(samples - 1);
	int i = int(floor(f));
	int j = loops ? (i + 1) % samples : min(i + 1, samples - 1);
	i = min(i, samples - 1);
	float t = fract(f);
	return bone_row(bone, clip * samples + i) * (1.0 - t) + bone_row(bone, clip * samples + j) * t;
}

void vertex() {
	kind = UV2.y;
	layer = coat_layer;
	tinted = tint;
	ghost = fade;
	bloody = 0.0;
	bind_pos = VERTEX;
	if (crowd) {
		int code = int(INSTANCE_CUSTOM.w + 0.5);
		int bone = int(UV2.x + 0.5);
		mat4 m = bone_at(bone, code & 15, INSTANCE_CUSTOM.x);
		float twos = floor(INSTANCE_CUSTOM.z * 0.5);
		float over = INSTANCE_CUSTOM.z - twos * 2.0;
		bloody = twos / 7.0;
		if (over > 0.002) {
			m = m * (1.0 - over) + bone_at(bone, (code >> 4) & 15, INSTANCE_CUSTOM.y) * over;
		}
		VERTEX = (m * vec4(VERTEX, 1.0)).xyz;
		NORMAL = normalize(mat3(m) * NORMAL);
		layer = float(code >> 8);
		tinted = COLOR.rgb;
		ghost = max(fade, 1.0 - COLOR.a);
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (ghost > 0.001 && !IN_SHADOW_PASS) {
		const mat4 bayer = mat4(vec4(0.0, 12.0, 3.0, 15.0), vec4(8.0, 4.0, 11.0, 7.0), vec4(2.0, 14.0, 1.0, 13.0), vec4(10.0, 6.0, 9.0, 5.0));
		ivec2 cell = ivec2(FRAGCOORD.xy) & ivec2(3);
		if (ghost > (bayer[cell.x][cell.y] + 0.5) / 16.0) {
			discard;
		}
	}
	vec4 c = texture(coats, vec3(UV, layer));
	if (c.a < 0.5 || (crisp_cut && textureLod(coats, vec3(UV, layer), 0.0).a < 0.5)) {
		discard;
	}
	int k = int(kind + 0.5);
	float rough = 0.92;
	float spec = 0.25;
	v_sheen = 0.0;
	if (k == 1) {            // coat
		v_sheen = 0.10;
		rough = 0.8;
	} else if (k == 2) {     // hair
		v_sheen = 0.16;
		rough = 0.75;
	} else if (k == 3) {     // leather
		rough = 0.7;
		spec = 0.35;
	} else if (k == 4) {     // metal
		rough = 0.5;
		spec = 0.5;
	} else if (k == 5) {     // eye
		rough = 0.55;            // the glint is painted: a mirror would show the pale sky
		spec = 0.3;
	}
	if (k == 6) {            // glow
		ALBEDO = vec3(0.0);
		EMISSION = c.rgb * glow_energy;
		spec = 0.0;
	} else {
		ALBEDO = k == 5 ? c.rgb : c.rgb * tinted;
		float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		if (k == 5) {
			EMISSION = c.rgb * eye_shine * facing * facing;
		} else if (rim > 0.0) {
			float up = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.7 + 0.5, 0.0, 1.0);
			ALBEDO = mix(ALBEDO, vec3(0.62, 0.65, 0.67), rim * up * pow(1.0 - facing, 1.6));
		}
	}
	if (bloody > 0.0 && k != 5 && k != 6) {
		vec3 cell = floor(bind_pos / 0.035);
		vec3 patch_of = floor(bind_pos / 0.16);
		float big = blood_hash(patch_of.xy + patch_of.z * 5.3);
		float small = blood_hash(cell.xy + cell.z * 2.9);
		if (big < bloody * 0.75 && small < 0.25 + 0.6 * bloody) {
			ALBEDO = bloodied(ALBEDO, 1.0, blood);
			v_sheen = 0.0;
			rough = 0.6;
			spec = 0.08;
		}
	}
	ROUGHNESS = rough;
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
	vec3 lit = ATTENUATION * LIGHT_COLOR / PI * shade;
	DIFFUSE_LIGHT += ndl * lit;
	vec3 h = normalize(VIEW + LIGHT);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float s = pow(nh, mix(8.0, 64.0, 1.0 - v_rough)) * v_spec * 0.35;
	SPECULAR_LIGHT += (s + pow(nh, 6.0) * v_sheen * ALBEDO) * ndl * lit;
}
