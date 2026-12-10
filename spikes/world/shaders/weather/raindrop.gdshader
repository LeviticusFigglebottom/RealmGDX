shader_type spatial;
// Drawing a raindrop (and a drip): a pale, half-clear voxel. Lit by the scene, so drops pick up lamp
// and window light at night, and glint when backlit by the sun or a lamp.
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, diffuse_lambert;

global uniform vec3 sky_zenith;
global uniform vec3 sky_horizon;

uniform float opacity = 0.09;
uniform float glint = 1.5;

varying float fade;

void vertex() {
	vec3 vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = length(vp);
	fade = smoothstep(2.5, 6.0, d) * (1.0 - smoothstep(9.0, 17.0, d));   // no fat drops right in the lens
}

void fragment() {
	ALBEDO = vec3(0.4, 0.46, 0.52);
	EMISSION = mix(sky_horizon, sky_zenith, 0.4) * 0.06;   // a hint of the sky's tint, never a glow
	ALPHA = opacity * COLOR.a * fade;
	ROUGHNESS = 0.3;
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	float back = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 6.0);
	SPECULAR_LIGHT += back * ATTENUATION * LIGHT_COLOR * glint;
}
