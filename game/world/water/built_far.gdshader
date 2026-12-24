shader_type spatial;
render_mode depth_draw_opaque, cull_disabled, shadows_disabled, specular_schlick_ggx;
// A built basin from afar (BuiltWaters.FAR_M and on): a still, bright sheet with the sky on it, opaque and cheap. Ice is pale.

global uniform vec3 sky_zenith;
global uniform vec3 sky_horizon;
global uniform vec4 built_water;

void fragment() {
	vec3 up_v = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float fres = 0.02 + 0.98 * pow(1.0 - clamp(dot(up_v, VIEW), 0.0, 1.0), 4.5);
	float ice = smoothstep(0.5, 0.9, built_water.y);
	ALBEDO = mix(vec3(0.035, 0.085, 0.085), vec3(0.24, 0.28, 0.31), ice);
	EMISSION = mix(sky_horizon, sky_zenith, 0.35) * fres * 0.36 * (1.0 - 0.85 * ice);
	NORMAL = up_v;
	ROUGHNESS = mix(0.22, 0.6, ice);
	SPECULAR = 0.5;
}
