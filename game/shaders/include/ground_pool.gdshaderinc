// The black pools a wet land's ground shows in its hollows (fen, taiga, delta, salt marsh, mangrove) are painted on it by
// grammar/voxel_terrain.gdshader; no height and no water level knows of them. What must agree with them asks here, on the
// graphics card, whose own sine makes the pattern: nature_plant.gdshader lets no grass or flower of dry ground stand in one.
// Include after region_look.gdshaderinc. RegionPager._shown_start fills the uniforms.
uniform sampler2D shown_map : filter_nearest, repeat_disable, hint_default_white;    // RegionPager._shown_start: which blocks are shown
uniform sampler2DArray cover_map : filter_nearest, repeat_disable;   // the shown blocks' covers, 4 x 4 bytes a metre; shown_map.g = layer + 1
uniform vec3 shown_rect = vec3(0.0, 0.0, 128.0);                                     // origin x, origin z, metres a texel

const int DRAINED_N = 16;
uniform vec4 drained[DRAINED_N];      // the towns whose people have drained their ground: x, z, how far; 0 = none (RegionDesign.drained)

const float POOL_AT = 0.60;           // the hollow's lowness from which water stands in it

// The covers' own edges are cells of a quarter metre. This looks up the cover (RegionPager._cover_map: a layer of bytes a
// block) a ragged step aside, so that a patch ends like growth and not like tiles: material * 4 + shade, or -1 where the
// block has no layer.
int cover_at(vec2 xz) {
	if (look_home_only) {
		return -1;
	}
	vec2 bl = floor((xz - shown_rect.xy) / shown_rect.z);
	ivec2 n = textureSize(shown_map, 0);
	if (bl.x < 0.0 || bl.y < 0.0 || int(bl.x) >= n.x || int(bl.y) >= n.y) {
		return -1;
	}
	int lay = int(texelFetch(shown_map, ivec2(bl), 0).g * 255.0 + 0.5) - 1;
	if (lay < 0) {
		return -1;
	}
	return int(texelFetch(cover_map, ivec3(ivec2((xz - shown_rect.xy - bl * shown_rect.z) * 4.0), lay), 0).r * 255.0 + 0.5);
}

// How near a way, a yard or a doorstep is, 0..1 (1 = under foot): two rings of looks at the covers, 0.9 and 2.1 m out.
// Covers 4 to 9 are trodden and laid ways, 17 a yard, 19 and 20 paving and its kerb (RegionPageField.Mat).
float by_a_way(vec2 xz, float px) {
	if (px > 0.5) {
		return 0.0;
	}
	float sum = 0.0;
	for (int k = 0; k < 12; k++) {
		float a = float(k) * 0.5236;
		int m = cover_at(xz + vec2(cos(a), sin(a)) * ((k & 1) == 0 ? 2.1 : 0.9));
		int c = m / 4;
		sum += m >= 0 && ((c >= 4 && c <= 9) || c == 17 || c == 19 || c == 20) ? 1.0 : 0.0;
	}
	return min(sum / 6.0, 1.0);
}

// How low the ground's hollow lies there; water stands in it from POOL_AT, where `damp` (look_skin) is 0.3 or more.
float pool_low(vec2 xz, float damp, float steep, float px) {
	float low = lk_n(xz * 0.075 + 80.0) * 0.70 + lk_n(xz * 0.27 + 14.0) * 0.24 + lk_n(xz * 0.83 + 3.0) * 0.06 - 1.6 * max(steep - 0.10, 0.0);
	low -= mix(0.18, 0.0, smoothstep(0.30, 0.95, damp));
	low -= low > 0.48 ? 0.5 * by_a_way(xz, px) : 0.0;
	for (int k = 0; k < DRAINED_N; k++) {
		if (drained[k].z <= 0.0) {
			break;       // they stand at the front
		}
		low -= 0.6 * (1.0 - smoothstep(drained[k].z - 16.0, drained[k].z, distance(xz, drained[k].xy)));
	}
	return low;
}
