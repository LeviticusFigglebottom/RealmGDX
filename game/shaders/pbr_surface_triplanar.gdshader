shader_type spatial;
// Hybrid painterly stylized medieval PBR triplanar surface shader for RealmGDX.
// Supports 8 tactile procedural material kinds (stone/cobble, timber/bark, wattle-and-daub plaster,
// thatch/straw, roof slate/tile, forged metal, cloth/leather, carved wood) with tangent-free
// analytical triplanar bump normals, vertex-color tinting for merged building ArrayMeshes,
// upward-facing moss/lichen accumulation, and water-level dampness darkening.
render_mode diffuse_burley, specular_schlick_ggx;

// Material kind:
//   0 = stone / cobble
//   1 = timber / bark
//   2 = plaster / daub
//   3 = thatch / straw
//   4 = slate / roof tile
//   5 = forged metal (iron / steel / brass / bronze / gold)
//   6 = cloth / leather
//   7 = carved wood
uniform int material_kind = 0;

group_uniforms surface;
uniform vec3 albedo_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float vertex_color_blend : hint_range(0.0, 1.0) = 1.0;
uniform float use_vertex_ao : hint_range(0.0, 1.0) = 0.65;
uniform float roughness_base : hint_range(0.05, 1.0) = 0.80;
uniform float metallic_base : hint_range(0.0, 1.0) = 0.0;
uniform float specular_base : hint_range(0.0, 1.0) = 0.45;
uniform float detail_scale : hint_range(0.1, 20.0) = 1.0;
uniform float bump_strength : hint_range(0.0, 2.5) = 0.70;
uniform float ao_strength : hint_range(0.0, 1.0) = 0.42;
uniform float wear_strength : hint_range(0.0, 1.0) = 0.25;

group_uniforms environment;
uniform float moss_strength : hint_range(0.0, 1.0) = 0.30;
uniform vec3 moss_color : source_color = vec3(0.20, 0.33, 0.14);
uniform float water_level = -100.0;
uniform float wetness_height : hint_range(0.0, 4.0) = 0.85;
uniform float sheen_strength : hint_range(0.0, 1.0) = 0.22;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec4 v_vert_color;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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

// Two-octave fBM with analytical 2D gradient.
vec3 fbm2_grad(vec2 p) {
	vec3 n0 = noise2d_grad(p);
	vec3 n1 = noise2d_grad(p * 2.07 + vec2(17.3, 9.1));
	return vec3(
		n0.x * 0.67 + n1.x * 0.33,
		n0.yz * 0.67 + n1.yz * (0.33 * 2.07)
	);
}

// Running-bond ashlar / weathered cobblestone field on 2D coordinates.
// Returns vec4(height, grad_x, grad_y, mortar_mask) and sets stone_tint via out param.
vec4 sample_stone_2d(vec2 uv, out float stone_tone) {
	vec2 sc = vec2(1.85, 3.15);
	vec2 p = uv * sc;
	float row = floor(p.y);
	float row_shift = mod(row, 2.0) * 0.5 + (hash21(vec2(row, 11.7)) - 0.5) * 0.28;
	vec2 cell = vec2(floor(p.x + row_shift), row);
	vec2 local = fract(vec2(p.x + row_shift, p.y));

	// Organic edge wobble so courses feel hand-dressed rather than machine-ruled.
	vec3 wobble = noise2d_grad(uv * 2.6 + vec2(4.1, 8.3));
	vec2 jitter = (wobble.x - 0.5) * vec2(0.06, 0.05);
	vec2 lp = clamp(local + jitter, vec2(0.0), vec2(1.0));

	float mortar_x = 0.065;
	float mortar_y = 0.085;
	float ex = smoothstep(0.0, mortar_x, lp.x) * (1.0 - smoothstep(1.0 - mortar_x, 1.0, lp.x));
	float ey = smoothstep(0.0, mortar_y, lp.y) * (1.0 - smoothstep(1.0 - mortar_y, 1.0, lp.y));
	float block = ex * ey;
	float mortar = 1.0 - block;

	// Analytical bevel slope at stone edges.
	float dx = 0.0;
	if (lp.x < mortar_x) {
		dx = 1.0 / mortar_x;
	} else if (lp.x > 1.0 - mortar_x) {
		dx = -1.0 / mortar_x;
	}
	float dy = 0.0;
	if (lp.y < mortar_y) {
		dy = 1.0 / mortar_y;
	} else if (lp.y > 1.0 - mortar_y) {
		dy = -1.0 / mortar_y;
	}
	vec2 bevel_grad = vec2(dx * ey, dy * ex) * sc * 0.14;

	// Granite surface micro-grain.
	vec3 grain = fbm2_grad(uv * 9.5 + hash21(cell) * 19.0);
	float height = block * (0.68 + 0.32 * grain.x) + mortar * (0.14 * grain.x);
	vec2 grad = bevel_grad + grain.yz * (9.5 * mix(0.18, 0.07, mortar));

	stone_tone = hash21(cell + vec2(3.7, 9.2));
	return vec4(height, grad.x, grad.y, mortar);
}

// Timber planks / rough tree bark fibers.
vec4 sample_timber_2d(vec2 uv, out float plank_tone) {
	vec2 p = uv * vec2(2.6, 0.85);
	float plank_id = floor(p.x);
	float px = fract(p.x);
	float groove = 1.0 - smoothstep(0.0, 0.055, px) * (1.0 - smoothstep(0.945, 1.0, px));

	float g_dx = 0.0;
	if (px < 0.055) {
		g_dx = 1.0 / 0.055;
	} else if (px > 0.945) {
		g_dx = -1.0 / 0.055;
	}

	// Elongated directional woodgrain fibers with gentle organic warp + knot swirls.
	vec3 warp = noise2d_grad(uv * vec2(1.8, 0.7) + vec2(plank_id * 5.3, 1.7));
	vec2 gp = uv * vec2(18.0, 2.2) + vec2(warp.x * 2.4, plank_id * 7.1);
	vec3 fiber = fbm2_grad(gp);
	float rings = 0.5 + 0.5 * sin(gp.x * 1.6 + fiber.x * 4.2);
	float ring_grad_x = 0.5 * cos(gp.x * 1.6 + fiber.x * 4.2) * (1.6 * 18.0);

	float height = (1.0 - groove * 0.65) * (0.48 + 0.34 * fiber.x + 0.18 * rings);
	vec2 grad = vec2(g_dx * 0.14 * 2.6 + ring_grad_x * 0.012, 0.0) + fiber.yz * vec2(18.0, 2.2) * 0.06;

	plank_tone = hash21(vec2(plank_id, 4.3));
	return vec4(height, grad.x, grad.y, groove);
}

// Wattle-and-daub troweled stucco plaster.
vec4 sample_plaster_2d(vec2 uv) {
	vec3 trowel = fbm2_grad(uv * 2.3 + vec2(1.7, 3.1));
	vec3 grit = noise2d_grad(uv * 22.0);
	float h = trowel.x * 0.72 + grit.x * 0.28;
	vec2 g = trowel.yz * (2.3 * 0.18) + grit.yz * (22.0 * 0.018);
	float crevice = smoothstep(0.42, 0.12, trowel.x);
	return vec4(h, g.x, g.y, crevice);
}

// Layered bundled thatch / straw reed courses.
vec4 sample_thatch_2d(vec2 uv) {
	float courses = uv.y * 3.6;
	float course_f = fract(courses);
	float course_id = floor(courses);
	vec3 reed_fine = fbm2_grad(vec2(uv.x * 26.0 + course_id * 3.7, uv.y * 4.8));
	float overlap_shadow = smoothstep(0.0, 0.24, course_f);
	float ridge_gy = (course_f < 0.24 ? (1.0 / 0.24) : -0.35) * 3.6 * 0.14;

	float h = overlap_shadow * (0.45 + 0.55 * reed_fine.x);
	vec2 g = vec2(reed_fine.y * 26.0 * 0.045, ridge_gy + reed_fine.z * 4.8 * 0.05);
	float crevice = 1.0 - overlap_shadow;
	return vec4(h, g.x, g.y, crevice);
}

// Overlapping roof slate / terracotta shingle courses.
vec4 sample_slate_2d(vec2 uv, out float tile_tone) {
	vec2 sc = vec2(3.4, 3.8);
	vec2 p = uv * sc;
	float row = floor(p.y);
	float sx = p.x + mod(row, 2.0) * 0.5;
	vec2 cell = vec2(floor(sx), row);
	vec2 lp = fract(vec2(sx, p.y));

	float seam_x = 1.0 - smoothstep(0.0, 0.055, lp.x) * (1.0 - smoothstep(0.945, 1.0, lp.x));
	float step_y = smoothstep(0.0, 0.16, lp.y);
	vec3 grain = fbm2_grad(uv * 8.5 + hash21(cell) * 13.0);

	float h = (0.35 + 0.50 * (1.0 - lp.y) * step_y + 0.15 * grain.x) * (1.0 - seam_x * 0.45);
	float gy = (lp.y < 0.16 ? 2.2 : -0.55) * sc.y * 0.12;
	float gx = (lp.x < 0.055 ? 1.5 : (lp.x > 0.945 ? -1.5 : 0.0)) * sc.x * 0.08;
	vec2 g = vec2(gx, gy) + grain.yz * (8.5 * 0.05);

	tile_tone = hash21(cell + vec2(7.1, 2.9));
	float crevice = clamp(seam_x * 0.75 + (1.0 - step_y) * 0.85, 0.0, 1.0);
	return vec4(h, g.x, g.y, crevice);
}

// Hammered / brushed forged metal (iron, steel, brass, bronze).
vec4 sample_metal_2d(vec2 uv) {
	vec3 brush = fbm2_grad(vec2(uv.x * 32.0, uv.y * 5.0));
	vec3 hammer = noise2d_grad(uv * 6.5 + vec2(2.3, 5.7));
	float h = hammer.x * 0.55 + brush.x * 0.45;
	vec2 g = hammer.yz * (6.5 * 0.065) + brush.yz * vec2(32.0, 5.0) * 0.015;
	float patina = smoothstep(0.55, 0.15, hammer.x);
	return vec4(h, g.x, g.y, patina);
}

// Woven medieval linen / supple leather grain.
vec4 sample_cloth_2d(vec2 uv) {
	vec2 w = uv * 38.0;
	float warp = 0.5 + 0.5 * sin(w.x);
	float weft = 0.5 + 0.5 * sin(w.y);
	float weave = mix(warp, weft, 0.5);
	vec2 weave_g = vec2(cos(w.x), cos(w.y)) * (38.0 * 0.008);
	vec3 fold = fbm2_grad(uv * 3.4);
	float h = fold.x * 0.65 + weave * 0.35;
	vec2 g = fold.yz * (3.4 * 0.12) + weave_g;
	float crevice = smoothstep(0.45, 0.12, fold.x);
	return vec4(h, g.x, g.y, crevice);
}

// Finely carved & oiled joinery wood.
vec4 sample_carved_wood_2d(vec2 uv, out float panel_tone) {
	vec3 grain = fbm2_grad(uv * vec2(14.0, 3.2));
	float flute = 0.5 + 0.5 * sin(uv.x * 16.0);
	float flute_gx = 0.5 * cos(uv.x * 16.0) * 16.0 * 0.018;
	float h = 0.55 * grain.x + 0.45 * flute;
	vec2 g = vec2(flute_gx, 0.0) + grain.yz * vec2(14.0, 3.2) * 0.045;
	panel_tone = hash21(floor(uv * 1.5));
	float crevice = smoothstep(0.35, 0.05, flute) * 0.65;
	return vec4(h, g.x, g.y, crevice);
}

vec4 eval_kind_2d(vec2 uv, out float tone) {
	tone = 0.5;
	if (material_kind == 0) {
		return sample_stone_2d(uv, tone);
	} else if (material_kind == 1) {
		return sample_timber_2d(uv, tone);
	} else if (material_kind == 2) {
		return sample_plaster_2d(uv);
	} else if (material_kind == 3) {
		return sample_thatch_2d(uv);
	} else if (material_kind == 4) {
		return sample_slate_2d(uv, tone);
	} else if (material_kind == 5) {
		return sample_metal_2d(uv);
	} else if (material_kind == 6) {
		return sample_cloth_2d(uv);
	}
	return sample_carved_wood_2d(uv, tone);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	v_vert_color = COLOR;
}

void fragment() {
	vec3 n_w = normalize(v_world_normal);
	if (!FRONT_FACING) {
		n_w = -n_w;
	}

	// Triplanar blend weights (sharp enough to prevent mushy cross-bleed on architectural corners).
	vec3 w = pow(abs(n_w), vec3(4.5));
	w /= max(w.x + w.y + w.z, 0.0001);

	vec3 p = v_world_pos * detail_scale;
	float tone_x = 0.5;
	float tone_y = 0.5;
	float tone_z = 0.5;
	vec4 sx = eval_kind_2d(vec2(p.z, p.y), tone_x);
	vec4 sy = eval_kind_2d(vec2(p.x, p.z), tone_y);
	vec4 sz = eval_kind_2d(vec2(p.x, p.y), tone_z);

	float height = sx.x * w.x + sy.x * w.y + sz.x * w.z;
	float crevice = sx.w * w.x + sy.w * w.y + sz.w * w.z;
	float tone = tone_x * w.x + tone_y * w.y + tone_z * w.z;

	// Combine tangent-free triplanar height gradients into world-space normal perturbation.
	vec3 grad_x = vec3(0.0, sx.z, sx.y);
	vec3 grad_y = vec3(sy.y, 0.0, sy.z);
	vec3 grad_z = vec3(sz.y, sz.z, 0.0);
	vec3 grad_w = (grad_x * w.x + grad_y * w.y + grad_z * w.z) * detail_scale;
	grad_w -= n_w * dot(grad_w, n_w);
	vec3 perturbed_w = normalize(n_w - grad_w * (bump_strength * 0.45));

	// Macro painterly tonal breakup across multi-metre spans so large walls never look flat.
	float macro = fbm2_grad(v_world_pos.xz * 0.14 + vec2(v_world_pos.y * 0.19, 3.7)).x;
	vec3 base_tint = albedo_color * mix(vec3(1.0), v_vert_color.rgb, vertex_color_blend);
	vec3 col = base_tint * mix(0.90, 1.10, macro);

	float rough = roughness_base;
	float metal = metallic_base;
	float spec = specular_base;

	if (material_kind == 0) {
		// Stone / cobble: per-block warm/cool ashlar variation, pale dusty mortar, subtle granite roughness.
		vec3 warm_shift = mix(vec3(0.92, 0.93, 0.97), vec3(1.07, 1.03, 0.96), tone);
		col *= warm_shift;
		vec3 mortar_col = base_tint * vec3(0.68, 0.66, 0.60);
		col = mix(col, mortar_col, crevice * 0.85);
		rough = clamp(roughness_base + (0.5 - height) * 0.22 + crevice * 0.12, 0.42, 0.98);
	} else if (material_kind == 1) {
		// Timber / bark: warm plank variation & recessed fiber pores.
		col *= mix(0.86, 1.12, tone) * mix(0.84, 1.08, height);
		col *= mix(1.0, 0.62, crevice * 0.8);
		rough = clamp(mix(0.72, 0.90, 1.0 - height * 0.45) * (roughness_base / 0.80), 0.58, 0.96);
	} else if (material_kind == 2) {
		// Wattle-and-daub plaster: subtle warm parchment relief & soft trowel variation.
		col *= mix(0.92, 1.05, height);
		col *= mix(1.0, 0.85, crevice * wear_strength);
		rough = clamp(roughness_base + (0.5 - height) * 0.10, 0.72, 0.98);
	} else if (material_kind == 3) {
		// Thatch / straw: sunlit golden ridge tips and shadowed tucked reed bases.
		col *= mix(0.72, 1.12, height);
		col *= mix(1.0, 0.68, crevice * 0.75);
		rough = clamp(roughness_base + crevice * 0.08, 0.75, 0.98);
	} else if (material_kind == 4) {
		// Slate / tile: distinct cool/warm tile variation and crisp overlap shadows.
		col *= mix(0.88, 1.10, tone) * mix(0.86, 1.06, height);
		col *= mix(1.0, 0.58, crevice * 0.82);
		rough = clamp(roughness_base + (0.5 - height) * 0.16, 0.35, 0.92);
	} else if (material_kind == 5) {
		// Forged metal: genuine PBR metallic sheen, brushed specular streaks & forge patina.
		metal = clamp(max(metallic_base, 0.80), 0.0, 0.96);
		float edge_polish = smoothstep(0.45, 0.88, height);
		col *= mix(0.82, 1.14, edge_polish);
		col = mix(col, col * vec3(0.70, 0.72, 0.68), crevice * wear_strength * 0.65);
		rough = clamp(mix(roughness_base + 0.10, roughness_base - 0.08, edge_polish), 0.18, 0.56);
		spec = 0.65;
	} else if (material_kind == 6) {
		// Cloth / leather: fine weave/grain depth + soft grazing-angle sheen.
		col *= mix(0.88, 1.08, height);
		col *= mix(1.0, 0.82, crevice * 0.55);
		rough = clamp(roughness_base + (0.5 - height) * 0.12, 0.50, 0.96);
	} else {
		// Carved wood: rich warm oil-rubbed joinery.
		col *= mix(0.90, 1.10, tone) * mix(0.85, 1.08, height);
		col *= mix(1.0, 0.72, crevice * 0.65);
		rough = clamp(roughness_base + (0.5 - height) * 0.14, 0.42, 0.88);
	}

	// Upward-facing moss / lichen patches on stone, thatch, slate, and weathered timber.
	if (moss_strength > 0.001 && material_kind != 5 && material_kind != 6) {
		float moss_noise = fbm2_grad(v_world_pos.xz * 0.42 + vec2(v_world_pos.y * 0.25, 5.2)).x;
		float up_mask = smoothstep(0.66, 0.90, perturbed_w.y);
		float moss_amt = clamp(up_mask * smoothstep(0.32, 0.74, moss_noise + crevice * 0.22) * moss_strength, 0.0, 1.0);
		col = mix(col, moss_color * mix(0.82, 1.14, moss_noise), moss_amt);
		rough = mix(rough, 0.92, moss_amt);
		metal = mix(metal, 0.0, moss_amt);
	}

	// Damp darkening and subtle water-film sheen near river / pond level.
	if (wetness_height > 0.001) {
		float wet_noise = fbm2_grad(v_world_pos.xz * 0.9).x * 0.18;
		float wet_band = 1.0 - smoothstep(water_level - 0.18, water_level + wetness_height, v_world_pos.y + wet_noise);
		col *= mix(1.0, 0.56, wet_band * 0.85);
		float luma = dot(col, vec3(0.299, 0.587, 0.114));
		col = max(mix(vec3(luma), col, 1.0 + 0.18 * wet_band), vec3(0.0));
		rough = mix(rough, min(rough, 0.24), wet_band * 0.72);
		spec = mix(spec, 0.62, wet_band * 0.6);
	}

	vec3 n_view = normalize((VIEW_MATRIX * vec4(perturbed_w, 0.0)).xyz);
	NORMAL = n_view;

	// Grazing velvet/cloth lift for banners, tunics, and supple leather.
	if (material_kind == 6 && sheen_strength > 0.001) {
		float fres_rim = pow(1.0 - clamp(dot(n_view, VIEW), 0.0, 1.0), 3.0);
		col += col * fres_rim * sheen_strength;
	}

	float vert_ao = mix(1.0, clamp(v_vert_color.a, 0.0, 1.0), use_vertex_ao);
	float micro_ao = mix(1.0, 1.0 - crevice * 0.55, ao_strength);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.5));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = clamp(metal, 0.0, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	AO = clamp(vert_ao * micro_ao, 0.2, 1.0);
}
