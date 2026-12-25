shader_type spatial;
// Stream spike voxel surface: the VoxelWorld / LOD / far vertex layout (COLOR.rgb = palette shade with baked AO,
// linear; COLOR.a = sky openness; UV.x = sway weight; UV.y = surface kind; UV2 = voxel centre xz).
// A cut-down voxel.gdshader: same colour path, sky openness as ambient occlusion, gentle sway, no wetness/clouds.
render_mode diffuse_lambert, specular_schlick_ggx;

uniform float sky_floor = 0.28;
uniform float sway_scale = 1.0;
varying float openness;

void vertex() {
	openness = COLOR.a;
	float sway = UV.x;
	if (sway > 0.0) {
		vec3 wp = (MODEL_MATRIX * vec4(UV2.x, 0.0, UV2.y, 1.0)).xyz;
		float ph = wp.x * 0.35 + wp.z * 0.27;
		VERTEX.x += sin(TIME * 1.3 + ph) * 0.012 * sway * sway_scale;
		VERTEX.z += sin(TIME * 1.1 + ph * 1.3) * 0.010 * sway * sway_scale;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	AO = mix(sky_floor, 1.0, openness);
	AO_LIGHT_AFFECT = 0.25;
}
