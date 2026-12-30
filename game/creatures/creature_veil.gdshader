shader_type spatial;
// What one sees through on a creature (a ghost's cloth, an ooze, a river's body, a gust): the second surface of its mesh,
// drawn after what is solid in it. The rest is creature.gdshader's.
render_mode diffuse_lambert, specular_schlick_ggx, cull_back, blend_mix, depth_draw_always;

#define VEIL
#include "res://creatures/creature_body.gdshaderinc"
