shader_type spatial;
// Trees, shrubs and stones as fine shaped meshes (world/nature/fine_flora.gd), with voxel.gdshader's vertex layout:
// COLOR linear shade with openness in .a, UV.x sway, UV.y surface kind, UV2 the leaf's own middle.
//  - every plant of a species differs a little: its own warmth and depth of green, from where it stands;
//  - `season` leans the leaves of a year's turning (0 none, 1 full autumn), each tree at its own pace;
//  - `lod_hide` (x from, y to; metres): an instance nearer than x (or, y > 0, beyond y) folds to nothing, because another
//    level of the same plant draws there. The levels are whole-world MultiMeshes, so this is judged tree by tree;
//  - boughs swing as a whole, leaves flutter on them, light comes through the leaves.
render_mode diffuse_lambert, specular_schlick_ggx;

#include "res://shaders/include/clouds.gdshaderinc"

uniform float albedo_gain = 0.5;
uniform float season : hint_range(0.0, 1.0) = 0.0;
uniform vec4 pushers[16];                    // bodies that part the undergrowth (GroundCarpet)
uniform int pusher_count = 0;
instance uniform vec2 lod_hide = vec2(0.0, 0.0);
instance uniform float tree_like = 1.0;      // 0: undergrowth, which parts round a body; 2: a block of set pieces (no swing)

varying vec3 world_pos;
varying float openness;
varying float kind;
varying float leafy;

#include "res://shaders/canopy_cut.gdshaderinc"

float hash_at(vec2 q) {
	return fract(sin(dot(floor(q * 4.0 + 0.5), vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	vec3 org = MODEL_MATRIX[3].xyz;
	canopy_foot_y = canopy_foot(MODEL_MATRIX);
	kind = UV.y;
	openness = COLOR.a;
	leafy = step(0.5, kind) * step(kind, 1.5) * step(0.001, UV.x);
	float far_off = distance(org, CAMERA_POSITION_WORLD);
	float gone = 0.0;
	if (lod_hide.x > 0.0 && far_off < lod_hide.x) {
		gone = 1.0;
	}
	if (lod_hide.y > 0.0 && far_off > lod_hide.y) {
		gone = 1.0;
	}
	float h0 = hash_at(org.xz);
	float h1 = hash_at(org.zx + 17.0);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float up = tree_like > 1.5 ? 0.0 : max(wp.y - org.y, 0.0);
	// The voxel shader's gusts, so the crowns and the grass bow to the same wind.
	float str = max(wind.z, 0.15);
	vec2 a_dir = wind.xy;
	vec2 s_dir = vec2(-wind.y, wind.x);
	float along = dot(org.xz, a_dir);
	float side = dot(org.xz, s_dir);
	float band = sin((along - wind.w) * 0.22 + sin(side * 0.11) * 1.8) * 0.6 + sin((along - wind.w * 1.3) * 0.09 + side * 0.05) * 0.4;
	float gust = smoothstep(-0.2, 0.9, band);
	float local = str * (0.5 + 0.9 * gust);
	float ph = h0 * 6.283;
	float swing = up * up * 0.0012 * local * (0.55 + 0.45 * sin(TIME * (0.9 + 0.3 * h1) + ph));
	wp.xz += a_dir * swing;
	if (leafy > 0.5) {
		vec2 lm = (MODEL_MATRIX * vec4(UV2.x, 0.0, UV2.y, 1.0)).xz;
		float lp = lm.x * 2.3 + lm.y * 1.9;
		float flut = sin(TIME * 2.4 + lp + ph) * 0.6 + sin(TIME * 5.3 + lp * 2.1) * 0.4;
		float k = UV.x * local * 0.050;
		wp.xz += (a_dir * (0.35 + 0.65 * flut) + s_dir * 0.6 * sin(TIME * 1.9 + lp * 1.3)) * k;
		wp.y += k * 0.55 * sin(TIME * 3.1 + lp);
	}
	if (tree_like < 0.5 && far_off < 40.0) {
		for (int i = 0; i < min(pusher_count, 16); i++) {
			vec3 d = org - pushers[i].xyz;
			float len = length(d.xz);
			if (len < pushers[i].w + 0.9 && abs(d.y) < 1.6) {
				float f = 1.0 - smoothstep(0.1, pushers[i].w + 0.9, len);
				wp.xz += (len > 0.02 ? d.xz / len : vec2(1.0, 0.0)) * f * min(up, 1.0) * 0.34 * leafy;
			}
		}
	}
	world_pos = wp;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	if (gone > 0.5) {
		VERTEX = vec3(0.0);
	}
	vec3 cc = COLOR.rgb;
	if (leafy > 0.5) {
		// No two trees one green: some warm and light, some cool and deep.
		vec3 warm = cc * vec3(1.30, 1.10, 0.72);
		vec3 cool = cc * vec3(0.78, 0.94, 1.02);
		cc = mix(cool, warm, h0) * (0.84 + 0.32 * h1);
		float turning = clamp(season * 1.7 - h1 * 0.7, 0.0, 1.0) * step(kind, 1.1);
		if (turning > 0.0) {
			float l = dot(cc, vec3(0.3, 0.6, 0.1));
			// From butter through amber to scarlet, a tree one colour, its leaves a little off it.
			vec3 gold = h0 < 0.45 ? mix(vec3(2.05, 1.42, 0.20), vec3(2.25, 1.02, 0.14), h0 / 0.45) : mix(vec3(2.25, 1.02, 0.14), vec3(2.10, 0.36, 0.16), (h0 - 0.45) / 0.55);
			cc = mix(cc, gold * l * 1.55, turning * step(cc.b, cc.g));
		}
	} else if (kind > 2.5) {
		cc *= 0.86 + 0.28 * h1;
	}
	COLOR.rgb = cc;
}

void fragment() {
	if (canopy_cut_test(world_pos, FRAGCOORD.xy, CAMERA_POSITION_WORLD, IN_SHADOW_PASS)) {
		discard;
	}
	ALBEDO = COLOR.rgb * albedo_gain;
	ROUGHNESS = kind > 1.5 && kind < 2.5 ? 0.82 : 0.92;
	SPECULAR = 0.22;
	AO = mix(0.32, 1.0, smoothstep(0.0, 0.85, openness));
	AO_LIGHT_AFFECT = 0.0;
}

void light() {
	float shade = 1.0;
	if (LIGHT_IS_DIRECTIONAL) {
		shade = cloud_shadow(world_pos, normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz));
	}
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	if (leafy > 0.5) {
		// The two sides of a leaf are lit alike in half the sun's strength, and a low sun shines through the rim.
		ndl = mix(ndl, clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0), 0.32);
		float back = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 3.0);
		float wrap = clamp(dot(-NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0);
		vec3 glow = LIGHT_COLOR * shade * vec3(1.05, 1.08, 0.55) * back * wrap * smoothstep(0.25, 0.9, openness) / PI;
		if (LIGHT_IS_DIRECTIONAL) {
			glow *= mix(0.30, 1.1, ATTENUATION);
		} else {
			glow *= ATTENUATION * 0.5;
			float peak = max(glow.r, max(glow.g, glow.b));
			glow *= peak > 0.06 ? 0.06 / peak : 1.0;
		}
		DIFFUSE_LIGHT += glow;
	}
	DIFFUSE_LIGHT += ndl * ATTENUATION * LIGHT_COLOR / PI * shade;
}
