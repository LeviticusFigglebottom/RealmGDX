shader_type spatial;
// Smooth sculpted valley heightfield terrain splat shader for RealmGDX.
// Vertex COLOR channels encode biome/surface blend weights:
//   COLOR.r = Cobbled Highroad weight
//   COLOR.g = Worn Dirt Footpath / Farmland Soil weight
//   COLOR.b = Riverbed Gravel / Sand / Bank weight
//   COLOR.a = Clover / Deep Forest Moss / Wheat Meadow weight
//   Remainder (1 - (r + g + b + a)) = Lush Sunlit Meadow Grass
// Automatic steep-slope triplanar granite cliff rock blends smoothly when world_normal.y < 0.76.
// Features height-based micro-blending (crisp cobble verges), 18m + 65m macro painterly breakup,
// subtle drifting cloud-shadow sunlight modulation, and wet shoreline darkening near water_level.
render_mode diffuse_burley, specular_schlick_ggx;

group_uniforms palette;
uniform vec3 meadow_sunlit_color : source_color = vec3(0.36, 0.52, 0.19);
uniform vec3 meadow_deep_color : source_color = vec3(0.19, 0.36, 0.14);
uniform vec3 clover_moss_color : source_color = vec3(0.16, 0.33, 0.13);
uniform vec3 wheat_meadow_tint : source_color = vec3(0.62, 0.53, 0.22);
uniform vec3 dirt_path_color : source_color = vec3(0.46, 0.34, 0.21);
uniform vec3 soil_dark_color : source_color = vec3(0.30, 0.22, 0.14);
uniform vec3 cobble_warm_color : source_color = vec3(0.54, 0.49, 0.42);
uniform vec3 cobble_cool_color : source_color = vec3(0.40, 0.41, 0.41);
uniform vec3 cobble_mortar_color : source_color = vec3(0.25, 0.23, 0.18);
uniform vec3 gravel_color : source_color = vec3(0.49, 0.45, 0.39);
uniform vec3 river_sand_color : source_color = vec3(0.56, 0.49, 0.37);
uniform vec3 cliff_rock_color : source_color = vec3(0.36, 0.37, 0.39);
uniform vec3 cliff_strata_color : source_color = vec3(0.23, 0.24, 0.27);

group_uniforms blending;
uniform float height_blend_contrast : hint_range(0.05, 0.85) = 0.42;
uniform float height_blend_depth : hint_range(0.04, 0.45) = 0.16;
uniform float cliff_slope_start : hint_range(0.40, 0.85) = 0.56;
uniform float cliff_slope_end : hint_range(0.60, 0.95) = 0.78;
uniform float bump_strength : hint_range(0.0, 2.0) = 0.75;

group_uniforms atmosphere;
uniform float water_level = 0.0;
uniform float wet_shore_height : hint_range(0.0, 3.0) = 0.90;
uniform float cloud_shadow_strength : hint_range(0.0, 1.0) = 1.0;
uniform float cloud_speed : hint_range(0.0, 8.0) = 1.65;
uniform vec2 cloud_wind_dir = vec2(0.82, 0.57);

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec4 v_splat;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
	return fract(p.x * p.y);
}

// Quintic C2 value noise returning vec3(value, d/dx, d/dy).
vec3 noise2d_grad(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	vec2 du = 30.0 * f * f * (f * (f - 2.0) + 1.0);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	float k1 = b - a;
	float k2 = c - a;
	float k3 = a - b - c + d;
	float val = a + k1 * u.x + k2 * u.y + k3 * u.x * u.y;
	vec2 grad = du * vec2(k1 + k3 * u.y, k2 + k3 * u.x);
	return vec3(val, grad);
}

vec3 fbm2_grad(vec2 p) {
	vec3 n0 = noise2d_grad(p);
	vec3 n1 = noise2d_grad(p * 2.09 + vec2(13.7, 29.3));
	return vec3(
		n0.x * 0.66 + n1.x * 0.34,
		n0.yz * 0.66 + n1.yz * (0.34 * 2.09)
	);
}

// Hand-laid irregular rectangular/trapezoidal medieval flagstones & weathered setts.
void sample_cobble(vec2 xz, out vec3 col, out float h, out vec2 grad, out float rough) {
	// Subtle hand-laid domain warp so courses feel organic rather than machine-stamped.
	vec3 warp_x = noise2d_grad(xz * 1.40 + vec2(4.2, 9.7));
	vec3 warp_y = noise2d_grad(xz * 1.40 + vec2(17.3, 2.8));
	vec2 wp = xz + vec2(warp_x.x - 0.5, warp_y.x - 0.5) * 0.11;

	// Running-bond staggered stone courses with per-row width variation (wider flagstones + narrower setts).
	float py = wp.y * 2.35;
	float row = floor(py);
	float ly = fract(py);
	float row_w = mix(0.74, 1.38, hash21(vec2(row, 11.7)));
	float shift = mod(row, 2.0) * 0.48 + (hash21(vec2(row, 5.1)) - 0.5) * 0.34;
	float px = wp.x * (1.72 * row_w) + shift;
	float col_i = floor(px);
	float fx = fract(px);

	// Per-joint jitter & subtle trapezoidal slant shared cleanly across adjacent stones.
	float j_left = (hash21(vec2(col_i, row * 3.7 + 1.3)) - 0.5) * 0.22
		+ (hash21(vec2(col_i, row * 5.3 + 2.9)) - 0.5) * 0.11 * (ly - 0.5);
	float j_right = 1.0 + (hash21(vec2(col_i + 1.0, row * 3.7 + 1.3)) - 0.5) * 0.22
		+ (hash21(vec2(col_i + 1.0, row * 5.3 + 2.9)) - 0.5) * 0.11 * (ly - 0.5);
	if (fx < j_left) {
		col_i -= 1.0;
		j_right = j_left + 1.0;
		j_left = (hash21(vec2(col_i, row * 3.7 + 1.3)) - 0.5) * 0.22
			+ (hash21(vec2(col_i, row * 5.3 + 2.9)) - 0.5) * 0.11 * (ly - 0.5);
		fx += 1.0;
	} else if (fx > j_right) {
		col_i += 1.0;
		j_left = j_right - 1.0;
		j_right = 1.0 + (hash21(vec2(col_i + 1.0, row * 3.7 + 1.3)) - 0.5) * 0.22
			+ (hash21(vec2(col_i + 1.0, row * 5.3 + 2.9)) - 0.5) * 0.11 * (ly - 0.5);
		fx -= 1.0;
	}

	vec2 cell = vec2(col_i, row);
	float stone_w = max(j_right - j_left, 0.35);
	vec2 q = vec2(((fx - j_left) / stone_w) - 0.5, ly - 0.5) * 2.0;

	// Crisp organic beveled rectangular flagstone SDF (zero circular polka-dot discs!).
	vec3 edge_n = fbm2_grad(xz * 6.2 + vec2(3.7, 11.2));
	float half_w = 0.89 - hash21(cell + vec2(9.4, 2.1)) * 0.04;
	float half_h = 0.87 - hash21(cell + vec2(4.8, 13.6)) * 0.04;
	vec2 q_abs = abs(q) + (edge_n.x - 0.5) * 0.065;
	float corner_r = 0.13;
	vec2 box_b = vec2(half_w - corner_r, half_h - corner_r);
	vec2 dq = max(q_abs - box_b, vec2(0.0));
	float rect_sdf = max(q_abs.x / half_w, q_abs.y / half_h) - 1.0;
	float rounded_sdf = length(dq) + min(max(q_abs.x - box_b.x, q_abs.y - box_b.y), 0.0) - corner_r;
	float stone_sdf = mix(rect_sdf, rounded_sdf, 0.72);

	float stone_mask = 1.0 - smoothstep(-0.06, 0.035, stone_sdf);
	float bevel = smoothstep(0.03, -0.20, stone_sdf);

	// Outward beveled flagstone slope normal + fine mineral granite surface grain.
	float gx_e = smoothstep(half_w - 0.22, half_w + 0.02, q_abs.x) * sign(q.x);
	float gy_e = smoothstep(half_h - 0.22, half_h + 0.02, q_abs.y) * sign(q.y);
	vec2 bevel_grad = -vec2(gx_e * (1.72 * row_w), gy_e * 2.35) * stone_mask * 0.13;

	float tone = hash21(cell + vec2(2.3, 8.9));
	float warm_v = hash21(cell + vec2(14.7, 3.2));
	float height_var = (hash21(cell + vec2(7.1, 19.5)) - 0.5) * 0.14;
	vec3 micro = fbm2_grad(xz * 9.4 + tone * 13.0);
	vec3 grain = noise2d_grad(xz * 22.0 + warm_v * 7.0);

	// Varied weathered stone hues: warm buff limestone, cool slate & weathered granite.
	vec3 stone_base = mix(cobble_cool_color, cobble_warm_color, tone);
	vec3 granite_tint = mix(vec3(0.92, 0.93, 0.96), vec3(1.08, 1.01, 0.89), warm_v);
	vec3 stone_c = stone_base * granite_tint * mix(0.84, 1.14, micro.x * 0.70 + grain.x * 0.30);
	stone_c *= mix(0.84, 1.04, bevel);

	// Natural earth-and-moss seams tucked between sheltered stone joints.
	float seam_moss = smoothstep(0.46, 0.78, noise2d_grad(xz * 0.95 + vec2(5.2, 8.1)).x);
	vec3 seam_col = mix(cobble_mortar_color, clover_moss_color * 0.82, seam_moss * 0.55);

	col = mix(seam_col, stone_c, stone_mask);
	h = mix(0.12 + 0.06 * seam_moss, clamp(0.64 + 0.22 * bevel + height_var + 0.08 * micro.x, 0.25, 0.98), stone_mask);
	grad = bevel_grad + micro.yz * (9.4 * 0.055) + grain.yz * (22.0 * 0.015);
	rough = mix(0.95, clamp(0.68 + (0.5 - micro.x) * 0.16 + (1.0 - bevel) * 0.10, 0.54, 0.92), stone_mask);
}

// Worn dirt footpath / tilled farmland soil.
void sample_dirt(vec2 xz, out vec3 col, out float h, out vec2 grad, out float rough) {
	vec3 broad = fbm2_grad(xz * 0.85 + vec2(3.4, 7.1));
	vec3 peb = fbm2_grad(xz * 5.6 + vec2(11.2, 1.9));
	col = mix(soil_dark_color, dirt_path_color, clamp(broad.x * 0.72 + peb.x * 0.36, 0.0, 1.0));
	h = 0.28 + 0.34 * broad.x + 0.22 * peb.x;
	grad = broad.yz * (0.85 * 0.16) + peb.yz * (5.6 * 0.08);
	rough = clamp(0.86 + (0.5 - peb.x) * 0.14, 0.74, 0.98);
}

// Riverbed rounded pebbles & damp bank sand.
void sample_gravel(vec2 xz, out vec3 col, out float h, out vec2 grad, out float rough) {
	vec3 sand_n = fbm2_grad(xz * 1.4 + vec2(9.1, 4.7));
	vec3 peb = fbm2_grad(xz * 7.2 + vec2(2.8, 15.4));
	float pebble_mask = smoothstep(0.38, 0.74, peb.x);
	col = mix(river_sand_color, gravel_color * mix(0.82, 1.14, sand_n.x), pebble_mask);
	h = 0.22 + 0.26 * sand_n.x + 0.42 * pebble_mask;
	grad = sand_n.yz * (1.4 * 0.12) + peb.yz * (7.2 * 0.11);
	rough = mix(0.88, 0.74, pebble_mask);
}

// Lush sunlit meadow grass.
void sample_grass(vec2 xz, float macro_warm, out vec3 col, out float h, out vec2 grad, out float rough) {
	vec3 tuft = fbm2_grad(xz * 2.4 + vec2(6.3, 2.1));
	vec3 blade = noise2d_grad(xz * 11.5);
	vec3 base_g = mix(meadow_deep_color, meadow_sunlit_color, clamp(macro_warm * 0.65 + tuft.x * 0.45, 0.0, 1.0));
	col = base_g * mix(0.88, 1.12, blade.x);
	h = 0.30 + 0.36 * tuft.x + 0.18 * blade.x;
	grad = tuft.yz * (2.4 * 0.12) + blade.yz * (11.5 * 0.035);
	rough = clamp(0.84 + (0.5 - blade.x) * 0.12, 0.72, 0.96);
}

// Clover / deep forest moss / golden wheat-meadow layer.
void sample_clover_moss(vec2 xz, float macro_warm, out vec3 col, out float h, out vec2 grad, out float rough) {
	vec3 cushion = fbm2_grad(xz * 1.9 + vec2(14.5, 8.2));
	vec3 fine = noise2d_grad(xz * 9.8);
	// Warm sunny uplands tilt gently toward wheat-meadow gold; deeper patches hold rich clover/moss.
	float wheat_mix = smoothstep(0.58, 0.88, macro_warm) * 0.45;
	vec3 base_c = mix(clover_moss_color, wheat_meadow_tint, wheat_mix);
	col = base_c * mix(0.84, 1.14, cushion.x * 0.65 + fine.x * 0.35);
	h = 0.34 + 0.38 * cushion.x + 0.16 * fine.x;
	grad = cushion.yz * (1.9 * 0.14) + fine.yz * (9.8 * 0.04);
	rough = clamp(0.88 + (0.5 - cushion.x) * 0.10, 0.76, 0.98);
}

// Triplanar steep granite / slate strata rock with horizontal bedding and vertical fissures.
void sample_cliff_triplanar(vec3 wp, vec3 n_w, out vec3 col, out float h, out vec3 grad_w, out float rough) {
	vec3 w = pow(abs(n_w), vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);

	vec2 px = vec2(wp.z, wp.y);
	vec2 py = vec2(wp.x, wp.z);
	vec2 pz = vec2(wp.x, wp.y);

	vec3 sx = fbm2_grad(px * vec2(0.45, 1.35) + vec2(1.2, 3.4));
	vec3 sy = fbm2_grad(py * 0.65 + vec2(5.1, 2.3));
	vec3 sz = fbm2_grad(pz * vec2(0.45, 1.35) + vec2(7.8, 0.9));

	vec3 cx = noise2d_grad(px * vec2(2.6, 0.95));
	vec3 cy = noise2d_grad(py * 2.2);
	vec3 cz = noise2d_grad(pz * vec2(2.6, 0.95));

	float strata_x = 0.5 + 0.5 * sin(px.y * 2.8 + sx.x * 3.4);
	float strata_z = 0.5 + 0.5 * sin(pz.y * 2.8 + sz.x * 3.4);
	float strata = strata_x * w.x + sy.x * w.y + strata_z * w.z;

	float crack_x = abs(cx.x - 0.5) * 2.0;
	float crack_y = abs(cy.x - 0.5) * 2.0;
	float crack_z = abs(cz.x - 0.5) * 2.0;
	float crack = smoothstep(0.06, 0.34, crack_x * w.x + crack_y * w.y + crack_z * w.z);

	h = (0.35 + 0.45 * strata + 0.20 * (sx.x * w.x + sy.x * w.y + sz.x * w.z)) * mix(0.45, 1.0, crack);

	vec3 gx = vec3(0.0, sx.z * 1.35 + cos(px.y * 2.8 + sx.x * 3.4) * 0.42, sx.y * 0.45 + cx.y * 0.38);
	vec3 gy = vec3(sy.y * 0.65 + cy.y * 0.32, 0.0, sy.z * 0.65 + cy.z * 0.32);
	vec3 gz = vec3(sz.y * 0.45 + cz.y * 0.38, sz.z * 1.35 + cos(pz.y * 2.8 + sz.x * 3.4) * 0.42, 0.0);
	grad_w = (gx * w.x + gy * w.y + gz * w.z) * 0.32;

	col = mix(cliff_strata_color, cliff_rock_color, clamp(strata * 0.65 + 0.35 * crack, 0.0, 1.0));
	col *= mix(0.68, 1.08, crack);
	rough = clamp(mix(0.92, 0.72, crack * strata), 0.62, 0.96);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	v_splat = COLOR;
}

void fragment() {
	vec3 n_w = normalize(v_world_normal);
	vec2 xz = v_world_pos.xz;

	// Painterly macro albedo breakup at 18 m and 65 m scales (zero tiling repetition).
	float macro_18 = fbm2_grad(xz / 18.0 + vec2(3.1, 7.4)).x;
	float macro_65 = fbm2_grad(xz / 65.0 + vec2(19.2, 5.8)).x;
	float macro_warm = clamp(macro_18 * 0.55 + macro_65 * 0.45, 0.0, 1.0);

	// Decode 5 surface weights from vertex COLOR.
	float w_cobble = clamp(v_splat.r, 0.0, 1.0);
	float w_dirt = clamp(v_splat.g, 0.0, 1.0);
	float w_gravel = clamp(v_splat.b, 0.0, 1.0);
	float w_clover = clamp(v_splat.a, 0.0, 1.0);
	float w_sum_explicit = w_cobble + w_dirt + w_gravel + w_clover;
	float w_grass = max(0.0, 1.0 - w_sum_explicit);
	float inv_total = 1.0 / max(w_sum_explicit + w_grass, 0.0001);
	w_cobble *= inv_total;
	w_dirt *= inv_total;
	w_gravel *= inv_total;
	w_clover *= inv_total;
	w_grass *= inv_total;

	// Sample procedural terrain layers.
	vec3 c_cobble; float h_cobble; vec2 g_cobble; float r_cobble;
	sample_cobble(xz, c_cobble, h_cobble, g_cobble, r_cobble);

	vec3 c_dirt; float h_dirt; vec2 g_dirt; float r_dirt;
	sample_dirt(xz, c_dirt, h_dirt, g_dirt, r_dirt);

	vec3 c_gravel; float h_gravel; vec2 g_gravel; float r_gravel;
	sample_gravel(xz, c_gravel, h_gravel, g_gravel, r_gravel);

	vec3 c_grass; float h_grass; vec2 g_grass; float r_grass;
	sample_grass(xz, macro_warm, c_grass, h_grass, g_grass, r_grass);

	vec3 c_clover; float h_clover; vec2 g_clover; float r_clover;
	sample_clover_moss(xz, macro_warm, c_clover, h_clover, g_clover, r_clover);

	// Height-based micro-blending so cobblestones poke crisply through dirt/grass verges.
	float k = height_blend_contrast;
	float s_cobble = w_cobble > 0.001 ? (w_cobble + h_cobble * k * smoothstep(0.0, 0.14, w_cobble)) : -1.0;
	float s_dirt   = w_dirt   > 0.001 ? (w_dirt   + h_dirt   * k * smoothstep(0.0, 0.14, w_dirt))   : -1.0;
	float s_gravel = w_gravel > 0.001 ? (w_gravel + h_gravel * k * smoothstep(0.0, 0.14, w_gravel)) : -1.0;
	float s_clover = w_clover > 0.001 ? (w_clover + h_clover * k * smoothstep(0.0, 0.14, w_clover)) : -1.0;
	float s_grass  = w_grass  > 0.001 ? (w_grass  + h_grass  * k * smoothstep(0.0, 0.14, w_grass))  : -1.0;

	float max_s = max(max(max(s_cobble, s_dirt), max(s_gravel, s_clover)), s_grass);
	float floor_s = max_s - height_blend_depth;

	float b_cobble = max(s_cobble - floor_s, 0.0);
	float b_dirt   = max(s_dirt   - floor_s, 0.0);
	float b_gravel = max(s_gravel - floor_s, 0.0);
	float b_clover = max(s_clover - floor_s, 0.0);
	float b_grass  = max(s_grass  - floor_s, 0.0);
	float b_inv = 1.0 / max(b_cobble + b_dirt + b_gravel + b_clover + b_grass, 0.0001);
	b_cobble *= b_inv;
	b_dirt   *= b_inv;
	b_gravel *= b_inv;
	b_clover *= b_inv;
	b_grass  *= b_inv;

	vec3 col = c_cobble * b_cobble + c_dirt * b_dirt + c_gravel * b_gravel + c_clover * b_clover + c_grass * b_grass;
	float surf_h = h_cobble * b_cobble + h_dirt * b_dirt + h_gravel * b_gravel + h_clover * b_clover + h_grass * b_grass;
	vec2 surf_g2 = g_cobble * b_cobble + g_dirt * b_dirt + g_gravel * b_gravel + g_clover * b_clover + g_grass * b_grass;
	float rough = r_cobble * b_cobble + r_dirt * b_dirt + r_gravel * b_gravel + r_clover * b_clover + r_grass * b_grass;
	vec3 surf_grad_w = vec3(surf_g2.x, 0.0, surf_g2.y);

	// Automatic steep-slope triplanar granite cliff rock (world_normal.y < 0.76).
	vec3 cliff_col; float cliff_h; vec3 cliff_grad_w; float cliff_rough;
	sample_cliff_triplanar(v_world_pos, n_w, cliff_col, cliff_h, cliff_grad_w, cliff_rough);
	float slope_bias = (cliff_h - 0.5) * 0.14;
	float cliff_mask = 1.0 - smoothstep(cliff_slope_start, cliff_slope_end, n_w.y + slope_bias);
	col = mix(col, cliff_col, cliff_mask);
	rough = mix(rough, cliff_rough, cliff_mask);
	vec3 grad_w = mix(surf_grad_w, cliff_grad_w, cliff_mask);

	// Apply subtle 18m + 65m painterly macro value/warmth modulation across the landscape.
	vec3 macro_tint = mix(vec3(0.92, 0.95, 0.93), vec3(1.07, 1.04, 0.94), macro_warm);
	col *= macro_tint;

	// Subtle drifting cloud shadow modulation (0.90..1.04) sweeping gently over the valley.
	if (cloud_shadow_strength > 0.001) {
		vec2 cloud_uv = (xz - normalize(cloud_wind_dir) * (TIME * cloud_speed)) / 58.0;
		float cloud_n = fbm2_grad(cloud_uv).x;
		float cloud_mod = mix(0.90, 1.04, smoothstep(0.24, 0.78, cloud_n));
		col *= mix(1.0, cloud_mod, cloud_shadow_strength);
	}

	// Wet shoreline darkening & low-roughness pebble sheen near water_level.
	float spec = 0.35;
	if (wet_shore_height > 0.001) {
		float shore_rip = fbm2_grad(xz * 0.55).x * 0.22;
		float wet = 1.0 - smoothstep(water_level - 0.15, water_level + wet_shore_height, v_world_pos.y + shore_rip);
		col *= mix(1.0, 0.52, wet * 0.88);
		float luma = dot(col, vec3(0.299, 0.587, 0.114));
		col = max(mix(vec3(luma), col, 1.0 + 0.20 * wet), vec3(0.0));
		rough = mix(rough, 0.20, wet * 0.78);
		spec = mix(spec, 0.65, wet * 0.70);
	}

	// Tangent-free world-space normal perturbation projected onto tangent plane.
	grad_w -= n_w * dot(grad_w, n_w);
	vec3 perturbed_w = normalize(n_w - grad_w * (bump_strength * 0.55));
	NORMAL = normalize((VIEW_MATRIX * vec4(perturbed_w, 0.0)).xyz);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.5));
	ROUGHNESS = clamp(rough, 0.08, 1.0);
	METALLIC = 0.0;
	SPECULAR = spec;
	AO = clamp(0.76 + 0.24 * mix(surf_h, cliff_h, cliff_mask), 0.35, 1.0);
}
