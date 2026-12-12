shader_type spatial;
// M4 Structures spike voxel surface shader: vertex color (linear palette + baked face AO),
// COLOR.a = baked sky openness AO, warm diffuse + gentle specular.
render_mode diffuse_lambert, specular_schlick_ggx;

uniform float sky_floor = 0.34;
varying float openness;

void vertex() {
	openness = COLOR.a;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
	AO = mix(sky_floor, 1.0, smoothstep(0.0, 0.8, openness));
	AO_LIGHT_AFFECT = 0.0;
}
