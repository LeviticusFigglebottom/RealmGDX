shader_type spatial;
// Animals: a clean box model with a painted pixel coat (CreatureMesh, CreaturePainter). The light is the people's
// (rig/rig_voxel.gdshader), with a soft coat sheen along the light on top, so a brushed horse has a bloom to her.
// UV2.x is the vertex's bone, UV2.y its surface kind (CreatureLibrary.KINDS).
//
// One animal: skinned by a skeleton, coat and tint per instance. A herd (`crowd`): one MultiMesh whose every animal
// is posed on its own from `clip_tex`, the species' clips sampled into a texture (rows: samples; three texels a bone).
// INSTANCE_CUSTOM = (phase a, phase b, blend a to b, clip a + 16 * clip b + 256 * coat), COLOR.rgb = the tint. A body of more
// than 16 clips has 2 more in the blend when a is past the 16th, 4 more when b is; 8 for each of 7 steps of blood on its hide.
render_mode diffuse_lambert, specular_schlick_ggx, cull_back;

#include "res://creatures/creature_body.gdshaderinc"
