// The one rule for what may be cut out of a tree's crown (game/world/canopy/canopy_fade.gd sets it and keeps the same
// sums in GDScript, tested): a fragment is dropped when it stands between the lens and the hero or a foe he fights,
// in the same dither grain as InteriorView's walls (world/interior_cut.gdshader). Trunks are never cut (no wood
// lower than `canopy_trunk_m` above the tree's foot; a leaf is cut at any height), and shadows are cast by the whole tree.
// A shader that includes this sets canopy_foot_y = canopy_foot(MODEL_MATRIX) in vertex() and canopy_cut_test(world position,
// FRAGCOORD.xy, CAMERA_POSITION_WORLD, IN_SHADOW_PASS) first thing in fragment(), and discards when it answers true.

uniform float canopy_cut = 0.0;                        // 0: whole crowns (and no cost but one test). 1: cut
uniform vec3 canopy_hero = vec3(0.0);                  // his chest
uniform vec4 canopy_foes[4];                           // xyz a foe's chest, w how far the leaves are open for him, 0 (or no foe) .. 1
uniform vec2 canopy_radius = vec2(1.6, 2.2);           // metres from the line of sight: all gone inside x, whole beyond y
uniform float canopy_trunk_m = 2.0;                    // no wood this near the ground is cut

varying float canopy_foot_y;         // the tree's foot: vertex() sets it, canopy_foot_y = canopy_foot(MODEL_MATRIX)

float canopy_foot(mat4 model) {
	return model[3].y;
}

// 1 where p stands between the lens and a body whose chest is at `c` (interior_cut's sum, with the radius given).
float canopy_between(vec3 p, vec3 lens, vec3 c) {
	vec3 d = c - lens;
	float len = length(d);
	d /= max(len, 1e-4);
	float t = dot(p - lens, d);
	float off = length(p - lens - d * t);
	return (1.0 - smoothstep(canopy_radius.x, canopy_radius.y, off)) * (1.0 - smoothstep(len - 0.5, len - 0.3, t)) * step(0.0, t);
}

float canopy_grain(vec2 p) {
	return fract(52.9829189 * fract(dot(floor(p), vec2(0.06711056, 0.00583715))));
}

// How far p gives way, 0 whole .. 1 gone (CanopyFade.amount). `leaf`: it hangs, so it is cut at any height.
float canopy_amount(vec3 p, vec3 lens, bool leaf) {
	if (canopy_cut <= 0.0 || (!leaf && p.y - canopy_foot_y < canopy_trunk_m)) {
		return 0.0;
	}
	float a = canopy_between(p, lens, canopy_hero);
	for (int i = 0; i < 4; i++) {
		if (canopy_foes[i].w > 0.0) {
			a = max(a, canopy_between(p, lens, canopy_foes[i].xyz) * canopy_foes[i].w);
		}
	}
	return a * canopy_cut;
}

bool canopy_cut_test(vec3 p, vec2 frag, vec3 lens, bool shadow_pass) {
	return !shadow_pass && canopy_amount(p, lens, false) > canopy_grain(frag) * 0.98 + 0.01;
}
