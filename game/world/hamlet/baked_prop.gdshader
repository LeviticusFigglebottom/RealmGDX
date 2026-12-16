shader_type spatial;
// Static props baked by world/hamlet/prop_baker.gd: many small StandardMaterial3D boxes merged into one mesh.
// Each vertex carries its old material: COLOR = linear albedo, UV = (roughness, metallic),
// CUSTOM0 = linear emission * energy. Same lighting model as StandardMaterial3D's defaults.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

varying vec3 v_emit;

void vertex() {
	v_emit = CUSTOM0.rgb;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = UV.x;
	METALLIC = UV.y;
	EMISSION = v_emit;
}
