shader_type spatial;
// The vault's lit parts (flames, embers, lamp glass): shaders/voxel_glow.gdshader's look exactly, plus InteriorView's
// cut through CanopyFade's test (shaders/canopy_cut.gdshaderinc). canopy_cut is 0 unless the hero's interior view is in
// (scenes/dungeon/dungeon.gd _sync_interior_cut), and then a fire prop between the lens and the fight drops out.
render_mode unshaded;

uniform vec3 tint = vec3(1.0);
uniform float energy = 1.0;

#include "res://shaders/canopy_cut.gdshaderinc"

varying vec3 world_pos;

void vertex() {
	canopy_foot_y = canopy_foot(MODEL_MATRIX);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (canopy_cut_test(world_pos, FRAGCOORD.xy, CAMERA_POSITION_WORLD, IN_SHADOW_PASS)) {
		discard;
	}
	ALBEDO = COLOR.rgb * tint * energy;
}
