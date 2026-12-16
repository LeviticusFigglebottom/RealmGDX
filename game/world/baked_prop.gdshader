shader_type spatial;
// Static props baked by world/prop_baker.gd: many small StandardMaterial3D boxes merged into one mesh.
// Each vertex carries its old material: COLOR = albedo in sRGB (as authored; 8-bit vertex colour keeps it exact),
// UV = (roughness, metallic), CUSTOM0 = (linear emission * energy, specular). Same lighting model as
// StandardMaterial3D's defaults (Burley diffuse, Schlick-GGX specular, back-face culling, opaque depth).
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

varying flat vec4 v_emit_spec;
varying flat vec2 v_rough_metal;

void vertex() {
	v_emit_spec = CUSTOM0;
	v_rough_metal = UV;
}

// Color.srgb_to_linear(), as StandardMaterial3D's source_color albedo uniform gets it.
vec3 srgb_to_linear(vec3 c) {
	return mix(pow((c + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), c * (1.0 / 12.92), lessThan(c, vec3(0.04045)));
}

void fragment() {
	ALBEDO = srgb_to_linear(COLOR.rgb);
	ROUGHNESS = v_rough_metal.x;
	METALLIC = v_rough_metal.y;
	SPECULAR = v_emit_spec.a;
	EMISSION = v_emit_spec.rgb;
}
