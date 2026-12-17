shader_type spatial;
// The far stand-ins of a page's sites (RegionSites.far_arrays, docs/slice/b1/PADS.md section 9): vertex colour, lit
// like the voxel material (Lambert, cloud shadows), no sway, no wetness.
// UV.x is the index in its page (4 * bz + bx) of the block that owns the site. While that block is live the site's
// own meshes stand there, so its stand-in is folded to a point (zero-area triangles draw nothing): `live_mask` holds
// one bit per live block of the page, and RegionPager sets it in the very step that shows or frees a block.
render_mode diffuse_lambert, specular_schlick_ggx;

#include "res://shaders/include/clouds.gdshaderinc"

uniform float albedo_gain = 1.0;
uniform int live_mask = 0;

varying vec3 world_pos;

void vertex() {
	int b = int(UV.x + 0.5);
	if (((live_mask >> b) & 1) != 0) {
		VERTEX = vec3(0.0);
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = COLOR.rgb * albedo_gain;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
}

void light() {
	float shade = 1.0;
	if (LIGHT_IS_DIRECTIONAL) {
		shade = cloud_shadow(world_pos, normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz));
	}
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += ndl * ATTENUATION * LIGHT_COLOR / PI * shade;
}
