shader_type spatial;
// Dust mote / airborne speck: adds only the direct light that reaches it (sun through gaps in the
// canopy, lamps), so motes sparkle inside light shafts and disappear in shade. Fades near the eye.
render_mode blend_add, ambient_light_disabled, cull_disabled, depth_draw_never;

uniform vec3 tint : source_color = vec3(1.0, 0.92, 0.78);
uniform float brightness = 2.5;

varying float fade;

void vertex() {
	// Particle billboard.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float d = length((MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	fade = smoothstep(0.6, 2.0, d) * (1.0 - smoothstep(9.0, 14.0, d)) * COLOR.a;
}

void fragment() {
	ALBEDO = tint * brightness * fade;
}

void light() {
	// Forward scattering: brighter looking toward the light.
	float fwd = 0.35 + 0.65 * pow(clamp(dot(-VIEW, -LIGHT) * 0.5 + 0.5, 0.0, 1.0), 4.0) * 2.0;
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * fwd / PI;
}
