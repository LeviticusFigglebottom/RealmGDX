// How every rig and all it holds takes the light, on the body (rig/rig_voxel.gdshader) and in the first person
// (shaders/viewmodel_depth.gdshader): one function, or the same hand is another colour when the view is his own eyes.
// Wants clouds.gdshaderinc, `uniform float bounce` and the varyings world_pos, v_spec, v_rough, v_warm, v_under, v_skin before it.
// v_skin: how much of a strong sun's excess a plane of skin gives up. The back of a hand close before the eye is one plane that faces
// the noon sun, and above the curve's top its colour washed to cream. Only what is over SKIN_FULL: nothing by lamplight, in shade or at night.
const float SKIN_FULL = 0.42;

void light() {
	float shade = 1.0;
	if (LIGHT_IS_DIRECTIONAL) {
		shade = cloud_shadow(world_pos, normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz));
	}
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	// A plane the sun only grazes lies half in its own shadow map: a row of hard notches along a level forearm. There the
	// shadow is let go; what little light such a plane takes shows nothing.
	float hold = LIGHT_IS_DIRECTIONAL ? mix(1.0, ATTENUATION, smoothstep(0.0, 0.14, ndl)) : ATTENUATION;
	float keeps = 1.0;
	if (LIGHT_IS_DIRECTIONAL && v_skin > 0.0) {
		float full = dot(ALBEDO * LIGHT_COLOR, vec3(0.3, 0.59, 0.11)) / PI * ndl;
		float over = max(full - SKIN_FULL, 0.0);
		keeps = mix(1.0, (min(full, SKIN_FULL) + over / (1.0 + 2.2 * over)) / max(full, 0.001), v_skin);
	}
	DIFFUSE_LIGHT += ndl * hold * LIGHT_COLOR / PI * shade * keeps;
	if (v_warm > 0.0) {
		float wrap = clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0) - ndl;      // where the plain sun no longer reaches
		DIFFUSE_LIGHT += v_warm * max(wrap, 0.0) * ATTENUATION * LIGHT_COLOR * vec3(1.0, 0.82, 0.6) / PI * shade;
	}
	// The underside of a raised sleeve sees only brown earth, and blue or green cloth in brown light is black: a hole in the
	// armpit of whoever draws a bow. The sun on the ground, and on his own clothes beside it, gives some of its light back.
	if (LIGHT_IS_DIRECTIONAL && v_under > 0.0) {
		float high = clamp((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).y, 0.0, 1.0);
		DIFFUSE_LIGHT += v_under * high * bounce * LIGHT_COLOR / PI * shade;
	}
	vec3 h = normalize(VIEW + LIGHT);
	float s = pow(clamp(dot(NORMAL, h), 0.0, 1.0), mix(8.0, 64.0, 1.0 - v_rough)) * v_spec * 0.35;
	SPECULAR_LIGHT += s * ndl * ATTENUATION * LIGHT_COLOR / PI * shade;
}
