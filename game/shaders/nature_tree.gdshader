shader_type spatial;
// Trees, shrubs and stones as fine shaped meshes (world/nature/fine_flora.gd), with voxel.gdshader's vertex layout:
// COLOR linear shade with openness in .a, UV.x sway, UV.y surface kind, UV2 the leaf's own middle.
//  - every plant of a species differs a little: its own warmth and depth of green, from where it stands;
//  - `year` turns the leaves: each kind to its own colour (`autumn`) at its own time, each tree at its own pace;
//  - `lod_hide` (x from, y to; metres): an instance nearer than x (or, y > 0, beyond y) folds to nothing, because another
//    level of the same plant draws there. The levels are whole-world MultiMeshes, so this is judged tree by tree;
//  - leaves clear the view: what hangs on the line from the lens to a player, or right before the lens, or before a foe who
//    fights him (canopy_cut.gdshaderinc), goes leaf by leaf, each at its own share of the way (`hold`): it narrows to a line, so
//    nothing is cut in the picture and no pixel is dropped (`players`; the shade on the ground stays whole). Where a pixel was
//    dropped, the depth and the colour of a leaf's cut edge did not always agree, and black flecks stood there;
//  - boughs swing as a whole, leaves flutter on them, light comes through the leaves.
render_mode diffuse_lambert, specular_schlick_ggx;

#include "res://shaders/include/clouds.gdshaderinc"
#include "res://shaders/include/corner_shade.gdshaderinc"
#include "res://shaders/include/region_look.gdshaderinc"

global uniform float sky_night;

uniform float albedo_gain = 0.5;
uniform bool snowy = false;                  // a land with snow is laid (RegionPager)
uniform vec2 year = vec2(0.0, 0.0);          // x: how far autumn has come (0 before it, 1 its end, 1.6 in winter), y: how fresh the spring is
uniform vec4 pushers[16];                    // bodies that part the undergrowth (GroundCarpet)
uniform int pusher_count = 0;
uniform vec4 players[4];                     // the players' heads, w 1 when the row is used (GroundCarpet)
uniform vec2 clear_line = vec2(0.7, 1.25);   // metres from the lines of sight to his head and a metre under it: no leaf inside x, all beyond y
uniform vec2 clear_lens = vec2(0.9, 1.7);    // metres from the lens itself, the same
instance uniform vec2 lod_hide = vec2(0.0, 0.0);
instance uniform vec4 autumn = vec4(0.0, 0.0, 0.0, -1.0);   // the kind's autumn colour (linear) and when it comes; -1: it keeps its leaves; -2: INSTANCE_CUSTOM holds it (far trees, many kinds to an outline)
instance uniform float tree_like = 1.0;      // 0: undergrowth, which parts round a body; 2: a block of set pieces (no swing)

varying vec3 world_pos;
varying float openness;
varying float kind;
varying float leafy;
varying flat vec3 corner;              // one corner's COLOR, for corner_shade
varying vec4 snow_on;                        // the snow a face carries: its colour, how much

#include "res://shaders/canopy_cut.gdshaderinc"

// How far a leaf at p gives way to the view (FineFlora.cleared holds the same sums, tested).
float leaf_cleared(vec3 p, vec3 lens) {
	float a = 1.0 - smoothstep(clear_lens.x, clear_lens.y, distance(p, lens));
	for (int i = 0; i < 8; i++) {
		vec3 d = players[i >> 1].xyz + vec3(0.0, (i & 1) == 0 ? 0.0 : -1.0, 0.0) - lens;
		float len = length(d);
		if (players[i >> 1].w < 0.5 || len < 1.0 || len > 12.0) {
			continue;                             // his own eyes, or a lens that is not behind him
		}
		d /= len;
		float t = dot(p - lens, d);
		float off = length(p - lens - d * t);
		a = max(a, step(0.0, t) * (1.0 - smoothstep(clear_line.x, clear_line.y, off)) * (1.0 - smoothstep(len - 0.1, len + 0.1, t)));
	}
	return a;
}

float hash_at(vec2 q) {
	return fract(sin(dot(floor(q * 4.0 + 0.5), vec2(12.9898, 78.233))) * 43758.5453);
}

// The snow that lies at a plant's foot, as the ground there draws it (RegionBiomeLook.snow_at for meadow), and its colour.
vec4 snow_here(vec3 o) {
	vec4 tx = lk_texel(ivec2(floor((o.xz - look_rect.xy) / look_rect.z)));
	vec4 out_c = vec4(1.0, 1.0, 1.0, tree_like > 0.5 ? look_snow_crown(o) : look_snow(o));
	for (int i = 0; i < 2; i++) {
		int slot = int((i == 0 ? tx.r : tx.g) * 255.0 + 0.5);
		if (lk_pal(slot, 0).a > 1.5 && lk_snowed(slot)) {
			out_c.rgb = lk_pal(slot, 145).rgb;
		}
	}
	return out_c;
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
	// How far a leaf holds out against giving way to the view.
	float hold = fract(sin(dot(UV2 * 7.0 + org.xz, vec2(12.9898, 78.233))) * 43758.5453) * 0.90 + 0.05;
	if (!IN_SHADOW_PASS && leafy > 0.5) {
		// Only leaves make way: a bole cut through is a stump with its crown in the air.
		float cleared = far_off < 24.0 ? leaf_cleared(wp, CAMERA_POSITION_WORLD) : 0.0;
		cleared = max(cleared, canopy_amount(wp, CAMERA_POSITION_WORLD, true));
		wp.xz = mix(wp.xz, (MODEL_MATRIX * vec4(UV2.x, 0.0, UV2.y, 1.0)).xz, smoothstep(max(hold - 0.15, 0.0), hold, cleared));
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
		if (kind < 1.1) {
			// The year: fresh in spring, deep in summer, and in autumn each kind to its own colour at its own time, one tree
			// a few days before the next.
			cc *= mix(vec3(1.0), vec3(1.16, 1.20, 0.80), year.y);
			vec4 au = autumn.a < -1.5 ? INSTANCE_CUSTOM : autumn;
			// Leaf by leaf: those in the sun first, the deep and northern ones last, so a turning tree still has its green.
			float shaded = clamp(0.5 - 0.6 * (MODEL_MATRIX * vec4(NORMAL, 0.0)).z, 0.0, 1.0) * 0.7 + (1.0 - openness) * 0.3;
			float late = 0.45 * (dot(UV2, UV2) > 1e-6 ? hold : 0.5) + 0.55 * shaded;
			float from = max(au.a + 0.7 * (late - 0.30), 0.02);
			float turning = au.a < 0.0 ? 0.0 : smoothstep(from, from + 0.25, year.x + (h1 - 0.5) * 0.22 * step(0.001, year.x));
			float l = dot(cc, vec3(0.3, 0.6, 0.1));
			cc = mix(cc, au.rgb * (0.45 + 3.3 * l) * (0.90 + 0.20 * h0) * mix(1.0, 0.72, smoothstep(1.2, 1.6, year.x)), turning);
		}
	} else if (kind > 2.5) {
		cc *= 0.86 + 0.28 * h1;
	}
	snow_on = vec4(0.0);
	if (snowy && region_look) {
		// Snow lies on what looks up, less in under the crown. Every tree takes some of what fell: first the leaves on top and on the side the
		// weather comes from (north and west, where no sun thaws it), at last all but the inner ones, one tree a little more than the next.
		vec4 sn = snow_here(org);
		if (sn.a > 0.01) {
			vec3 nw = normalize(mat3(MODEL_MATRIX) * NORMAL);
			float up_k = smoothstep(0.05, 0.55, nw.y);
			bool own = dot(UV2, UV2) > 1e-6;               // a far crown's mass is no single leaf
			float much = tree_like > 0.5 ? sn.a * (0.85 + 0.30 * h1) : sn.a;
			float held;
			if (leafy > 0.5 && own) {
				vec2 out_xz = (MODEL_MATRIX * vec4(UV2.x, 0.0, UV2.y, 0.0)).xz;
				float lee = 0.5 + 0.5 * dot(out_xz / max(length(out_xz), 0.3), vec2(0.55, 0.83));       // 0 on the weather side, 1 behind the bole
				float last = tree_like > 0.5 ? 0.45 * hold + 0.30 * lee + 0.25 * (1.0 - openness) : hold;
				held = smoothstep(last - 0.15, last + 0.05, much * 0.92) * smoothstep(0.15, 0.65, openness);
			} else {
				float lee = 0.5 + 0.5 * dot(nw.xz, vec2(0.55, 0.83));
				held = own ? much * 0.8 : much * 0.58 * mix(1.25 - 0.5 * lee, 1.0, much);
				if (leafy > 0.5 && kind < 0.9 && tree_like > 0.5) {      // a far fir: a white rim on its topmost boughs, broader the more there is
					held = smoothstep(0.02, 0.15, much) * mix(0.70 - 0.08 * lee, own ? 0.8 : 0.66, much);
				}
			}
			snow_on = vec4(sn.rgb * 0.96, up_k * held);
		}
	}
	COLOR.rgb = cc;
	corner = cc;
}

void fragment() {
	vec3 shade_c = corner_shade(COLOR.rgb, corner, 0.35, 2.8);
	if (abs(snow_on.a) > 0.003) {
		// From below a bough is dark: snow only on the side that looks up.
		vec3 face = normalize(cross(dFdx(world_pos), dFdy(world_pos)));
		face *= sign(dot(face, CAMERA_POSITION_WORLD - world_pos));
		// A far fir's side is many boughs: white at their rim, dark in under them, with an edge between.
		float lies = leafy > 0.5 && kind < 0.9 ? smoothstep(0.50, 0.64, snow_on.a) : snow_on.a;
		shade_c = mix(shade_c, snow_on.rgb, lies * smoothstep(-0.02, 0.22, face.y));
	}
	ALBEDO = shade_c * albedo_gain;
	ROUGHNESS = kind > 1.5 && kind < 2.5 ? 0.82 : 0.92;
	SPECULAR = 0.22;
	AO = mix(0.32, 1.0, smoothstep(0.0, 0.85, openness));
	AO_LIGHT_AFFECT = 0.0;
	if (kind > 2.15 && kind < 2.45) {
		// Gills: a breath of light by day in the shade of the cap, a soft lamp at night that comes and goes slowly.
		EMISSION = shade_c * (0.05 + (0.85 + 0.20 * sin(TIME * 0.7 + world_pos.x + world_pos.z)) * sky_night);
	}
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
