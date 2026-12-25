shader_type spatial;
// Lit the way the hero is (game/rig/rig_voxel.gdshader): Lambert diffuse, a small matte sheen, the same light()
// and no ambient-occlusion darkening of the light, so bone and the hero's cloth answer a fire the same way.
render_mode diffuse_lambert, specular_schlick_ggx;

#include "res://shaders/include/clouds.gdshaderinc"
// P3 combat-feel: the barrow's occupants, one multimesh per species, whose parts move about their own joints.
// CUSTOM0 = (joint of the part in rig space, part code: 0 trunk, 1 head, 2 arm_l, 3 arm_r, 4 leg_l, 5 leg_r,
// 6 a spider's abdomen, 11..18 its legs). INSTANCE_CUSTOM = (weapon arm rad, trunk twist rad, leg swing rad, fall 0..1;
// below 0 it stands and -1 - w is how far the weapon arm is lifted out from the body, rad).
// Baked by occupant_body.gd, which also computes the pose.

uniform int plan = 1;            // 0 bones (they come apart), 1 flesh on two legs, 2 spider
const float HEAP_SCALE = 1.35;    // the vault's heaps of old bones, larger than the risen figure's parts

mat3 rx(float a) { float c = cos(a), s = sin(a); return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c)); }
mat3 ry(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c)); }
mat3 rz(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, s, 0), vec3(-s, c, 0), vec3(0, 0, 1)); }

varying vec3 world_pos;
varying float heap;              // 1 on a heap of old bones (paler: dry bone, not the risen figure's)

void vertex() {
	heap = 0.0;
	vec3 j = CUSTOM0.xyz;
	int part = int(CUSTOM0.w + 0.5);
	float arm = INSTANCE_CUSTOM.x;
	float twist = INSTANCE_CUSTOM.y;
	float swing = INSTANCE_CUSTOM.z;
	float arm_out = INSTANCE_CUSTOM.w < 0.0 ? -1.0 - INSTANCE_CUSTOM.w : 0.0;
	float fall = max(INSTANCE_CUSTOM.w, 0.0);
	mat3 r = mat3(1.0);
	mat3 trunk = ry(twist);
	if (plan == 2) {
		trunk = mat3(1.0);
		if (part >= 11) {
			int i = part - 11;
			float side = i < 4 ? -1.0 : 1.0;
			int row = i % 4;
			float beat = ((row % 2 == 0) == (side > 0.0)) ? 1.0 : -1.0;
			r = ry(swing * beat) * rz(side * max(0.0, swing * beat) * 0.35);
			if (row == 0) r = rx(arm) * r;                  // the forelegs rear up and stab
			r = rz(-side * fall * 1.15) * r;                 // dead: the legs curl under
		} else if (part == 6) {
			r = rx(arm * 0.18);
		}
	} else {
		if (part == 4) { r = rx(swing); trunk = mat3(1.0); }
		else if (part == 5) { r = rx(-swing); trunk = mat3(1.0); }
		else if (part == 3) r = rx(arm) * rz(-0.10 * arm + arm_out);
		else if (part == 2) r = rx(arm * 0.22 + swing * 0.6);
		else if (part == 1) r = ry(-twist * 0.75);
		if (plan == 1) {
			if (part == 3) r = rz(0.9 * fall) * r;
			if (part == 2) r = rz(-0.9 * fall) * r;
			if (part == 4) r = rz(-0.22 * fall) * r;
			if (part == 5) r = rz(0.22 * fall) * r;
		}
	}
	mat3 m = trunk * r;
	vec3 at = trunk * j + m * (VERTEX - j);
	if (plan == 0 && fall > 1.5) {
		// A heap (bones that have lain a long while: the vault's, INSTANCE_CUSTOM.w = 2): the ribs flat on their back,
		// the legs and the left arm crossed over them, the skull sitting upright on top, the weapon arm laid beside.
		int p = clamp(part, 0, 5);
		mat3 f = mat3(1.0);
		vec3 home = vec3(0.0, 0.14, 0.0);
		if (p == 0) { f = rx(-1.40); home = vec3(0.0, 0.12, 0.12); }
		else if (p == 1) { f = ry(0.45) * rx(-0.12); home = vec3(0.02, 0.30, -0.16); }
		else if (p == 2) { f = ry(1.05) * rz(-1.50); home = vec3(0.16, 0.24, -0.30); }
		else if (p == 3) { f = ry(-0.25) * rz(1.52); home = vec3(0.30, 0.05, -0.10); }
		else if (p == 4) { f = ry(0.55) * rz(-1.48); home = vec3(0.20, 0.17, 0.02); }
		else if (p == 5) { f = ry(-0.60) * rz(1.50); home = vec3(-0.22, 0.19, -0.06); }
		m = f;
		at = (home + f * (VERTEX - j)) * HEAP_SCALE;     // a heap reads at a glance: the skull as big as a head
		at.y = max(at.y, 0.012);
		heap = 1.0;
	} else if (plan == 0 && fall > 0.0) {
		// The bones let go of one another: each drops from its joint, turns flat and rests where it rolled.
		float late[6] = float[](0.16, 0.0, 0.10, 0.04, 0.26, 0.22);
		vec2 roll[6] = vec2[](vec2(0.02, -0.10), vec2(-0.34, 0.30), vec2(-0.36, 0.10), vec2(0.30, 0.16), vec2(-0.16, -0.06), vec2(0.20, 0.02));
		float turn[6] = float[](0.0, 0.0, -1.5, 1.5, -1.45, 1.5);
		int p = clamp(part, 0, 5);
		float u = clamp((fall - late[p]) / (1.0 - late[p]) * 1.45, 0.0, 1.45);
		float drop = min(u * u, 1.0);
		float hop = u > 1.0 ? sin((u - 1.0) / 0.45 * PI) * 0.05 : 0.0;
		float go = min(u, 1.0);
		mat3 f = rz(turn[p] * drop);
		if (p == 0) f = rx(-1.40 * drop);
		if (p == 1) f = rx(2.2 * min(u / 1.45, 1.0)) * rz(0.5 * go);
		vec3 tj = trunk * j;
		float rest = p == 1 ? 0.02 : (p == 0 ? 0.14 : 0.07);
		vec3 home = vec3(tj.x + roll[p].x * go, mix(tj.y, rest, drop) + hop, tj.z + roll[p].y * go);
		m = f * m;
		at = home + f * (at - tj);
		at.y = max(at.y, 0.012);
	}
	VERTEX = at;
	world_pos = (MODEL_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = normalize(m * NORMAL);
}

void fragment() {
	// A body against the lens breaks up instead of filling the frame.
	float near = length(VERTEX);
	if (near < 0.95) {
		const float bayer[16] = float[](0.03, 0.53, 0.16, 0.66, 0.78, 0.28, 0.91, 0.41, 0.22, 0.72, 0.09, 0.59, 0.97, 0.47, 0.84, 0.34);
		ivec2 px = ivec2(FRAGCOORD.xy) % 4;
		if (smoothstep(0.35, 0.95, near) < bayer[px.y * 4 + px.x]) discard;
	}
	ALBEDO = mix(COLOR.rgb, vec3(0.88, 0.85, 0.76), 0.5 * heap);
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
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
	float s = pow(clamp(dot(NORMAL, h), 0.0, 1.0), mix(8.0, 64.0, 0.08)) * 0.25 * 0.35;
	SPECULAR_LIGHT += s * ndl * ATTENUATION * LIGHT_COLOR / PI * shade;
}
