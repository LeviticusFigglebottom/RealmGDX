shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled, diffuse_lambert_wrap;
// The northern falls (VoxelOverworld._falls_task): one curved sheet of water poured over three drops, and a thinner veil
// hung a hand's width in front of it. The water is painted on a 1/8 m grid that travels with the flow, so its texels
// match the voxels of the rock beside it while the sheet itself bends.
// UV = (metres across, metres along the flow). COLOR.r = how steeply it falls (0 running, 1 sheer), COLOR.g = how near the
// place it lands (1 at the landing), COLOR.b = cover (0 at the sheet's ragged sides), COLOR.a = 1 on the veil.

uniform vec3 deep_color : source_color = vec3(0.17, 0.36, 0.42);
uniform vec3 body_color : source_color = vec3(0.50, 0.71, 0.76);
uniform vec3 foam_color : source_color = vec3(0.80, 0.88, 0.90);
uniform float gain = 0.72;
uniform float threads = 0.0;           // 1: fine strands that tear apart on their way down (UV2.x, 0 at a lip, 1 where it lands); 0: as painted on the grid

// Whole numbers, as the water's (voxel_water.gdshader): the sine made the noise jump along its lattice.
float h21(vec2 p) {
	uvec2 u = uvec2(ivec2(round(p * 10.0)));
	uint n = u.x * 1597334673u ^ u.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n = (n ^ (n >> 13u)) * 3266489917u;
	return float((n ^ (n >> 16u)) >> 8u) / 16777216.0;
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

// The falling water in strands: whole where it bends over the lip, parting into threads, at last into clots and drops with the wet rock
// between them.
void strands(vec4 how, vec2 at, float down, float px, out vec3 col, out float alpha, out float white, out float still) {
	float veil = how.a;
	float s = at.y - mod(TIME, 512.0) * mix(5.2, 6.8, veil);
	// They waver, more the farther they have fallen.
	float x = at.x + (vnoise(vec2(at.x * 0.9, s * 0.22)) - 0.5) * (0.10 + 0.55 * down) + (vnoise(vec2(at.x * 3.0 + 9.0, s * 0.6)) - 0.5) * 0.16 * down;
	float a = mix(vnoise(vec2(x * 1.7, s * 0.10)), 0.5, smoothstep(0.25, 0.80, px));
	float b = mix(vnoise(vec2(x * 6.0 + 17.0, s * 0.20)), 0.5, smoothstep(0.07, 0.22, px));
	float c = mix(vnoise(vec2(x * 19.0 - 5.0, s * 0.55)), 0.5, smoothstep(0.020, 0.065, px));
	float strand = a * 0.40 + b * 0.36 + c * 0.24;
	float boil = mix(vnoise(vec2(x * 1.9, s * 1.1) + vec2(0.0, TIME * 0.7)) * 0.6 + vnoise(vec2(x * 5.3, s * 3.1)) * 0.4, 0.5, smoothstep(0.20, 0.55, px));
	float clots = mix(vnoise(vec2(x * 7.0 + 3.0, s * 1.5)) * 0.6 + vnoise(vec2(x * 17.0, s * 4.0)) * 0.4, 0.5, smoothstep(0.05, 0.18, px));
	white = smoothstep(0.40, 0.68, strand + 0.10 * down) * mix(0.40, 0.92, how.r);
	float foam = smoothstep(0.80 - how.g * 0.50, 1.05 - how.g * 0.45, boil + how.g * 0.25) * (1.0 - how.r * 0.5);
	col = mix(deep_color, body_color, smoothstep(0.28, 0.58, strand));
	col = mix(col, foam_color * mix(0.74, 1.04, c), white);
	col = mix(col, foam_color * mix(0.62, 1.04, smoothstep(0.30, 0.72, boil)), foam * 0.92);
	white = max(white, foam);
	still = 1.0 - smoothstep(0.10, 0.75, how.r + (strand - 0.5) * 0.5);
	still *= 1.0 - smoothstep(4.0, 5.2, at.y);
	col = mix(col, mix(vec3(0.040, 0.105, 0.100), body_color * 0.6, smoothstep(0.62, 0.9, b) * 0.35) * (0.72 + 0.56 * boil), still);
	white *= 1.0 - still;
	alpha = smoothstep(0.0, 0.18, how.b * 1.5 - (1.0 - strand) * 0.9);
	// Where the strands part one sees deeper water, and only where a step's rock stands out of the wall the rock itself: these places stay
	// where they are while the water runs by. Torn everywhere, the sheet was full of dark holes.
	float juts = smoothstep(0.64, 0.76, vnoise(vec2(at.x * 0.55 + 3.0, at.y * 0.30 - 7.0))) * smoothstep(0.30, 0.60, down) * (1.0 - smoothstep(0.86, 1.0, down));
	float open = smoothstep(0.15, 1.0, down) * 0.46;
	float torn = smoothstep(open - 0.03, open + 0.10, mix(strand, strand * 0.55 + clots * 0.45, smoothstep(0.4, 0.95, down)));
	if (veil > 0.5) {
		alpha *= smoothstep(0.55, 0.66, mix(strand, clots, 0.35 + 0.4 * down)) * 0.8 * smoothstep(0.05, 0.4, how.r);
		col = mix(col, foam_color, 0.7);
	} else {
		alpha *= mix(0.93, 1.0, max(white, how.g)) * mix(1.0, torn, juts);
		col = mix(col, deep_color * 1.15, (1.0 - torn) * (1.0 - juts) * step(0.001, down) * 0.45);
	}
}

void fragment() {
	// From below one sees the under side of the water where it runs out to a lip: lit from behind it stood there as a row of dark triangles.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float fall = COLOR.r;
	float land = COLOR.g;
	float cover = COLOR.b;
	float veil = COLOR.a;
	if (threads > 0.5) {
		vec3 t_col;
		float t_alpha;
		float t_white;
		float t_still;
		strands(COLOR, UV, UV2.x, max(length(dFdx(UV)), length(dFdy(UV))), t_col, t_alpha, t_white, t_still);
		ALBEDO = t_col * gain;
		ALPHA = t_alpha;
		ROUGHNESS = mix(0.35, 0.8, t_white);
		SPECULAR = mix(0.35, 0.15, t_still);
		BACKLIGHT = vec3(0.10, 0.14, 0.15) * (1.0 - t_still);
	} else {
	float speed = mix(5.2, 6.8, veil);
	// What is finer than a pixel (`px` metres of water) is its own mean: from afar the squares flickered like a chequerboard.
	float px = max(length(dFdx(UV)), length(dFdy(UV)));
	float flat_grid = smoothstep(0.06, 0.14, px);
	float x = mix(floor(UV.x * 8.0) / 8.0, UV.x, flat_grid);
	float s = UV.y - mod(TIME, 512.0) * speed;
	s = mix(floor(s * 8.0) / 8.0, s, flat_grid);
	// Long strands in the flow, broad ones carrying fine ones.
	float broad = mix(vnoise(vec2(x * 1.3, s * 0.16)), 0.5, smoothstep(0.30, 0.90, px));
	float fine = mix(vnoise(vec2(x * 4.3 + 17.0, s * 0.42)), 0.5, smoothstep(0.08, 0.24, px));
	float strand = broad * 0.6 + fine * 0.4;
	// Boiling water where it lands and along each ledge.
	float boil = mix(vnoise(vec2(x * 1.9, s * 1.1) + vec2(0.0, TIME * 0.7)), 0.5, smoothstep(0.20, 0.55, px));
	float white = smoothstep(0.42, 0.78, strand) * mix(0.45, 0.85, fall);
	float foam = smoothstep(0.92 - land * 0.55, 1.12 - land * 0.45, boil + land * 0.25);
	vec3 col = mix(deep_color, body_color, smoothstep(0.15, 0.62, strand));
	col = mix(col, foam_color * mix(0.78, 1.0, fine), clamp(white, 0.0, 1.0));
	// The boil keeps its lumps: lit crowns over blue-grey hollows, never one white sheet.
	col = mix(col, foam_color * mix(0.66, 1.04, smoothstep(0.30, 0.75, boil)), foam * 0.92);
	white = max(white, foam);
	// Before the lip it is still the river, dark and smooth, a few pale lines drawn toward the fall; it breaks into white as it bends.
	float still = 1.0 - smoothstep(0.10, 0.75, fall + (strand - 0.5) * 0.5);
	still *= 1.0 - smoothstep(4.0, 5.2, UV.y);
	col = mix(col, mix(vec3(0.040, 0.105, 0.100), body_color * 0.6, smoothstep(0.62, 0.9, fine) * 0.35) * (0.72 + 0.56 * boil), still);
	white *= 1.0 - still;
	float edge = cover * 1.5 - (1.0 - strand) * 0.9;
	float alpha = smoothstep(0.0, 0.18, edge);
	if (veil > 0.5) {
		alpha *= smoothstep(0.56, 0.70, strand) * 0.75 * smoothstep(0.05, 0.4, fall);
		col = mix(col, foam_color, 0.75);
	} else {
		alpha *= mix(0.93, 1.0, max(white, land));
	}
	ALBEDO = col * gain;
	ALPHA = alpha;
	ROUGHNESS = mix(0.35, 0.8, white);
	SPECULAR = mix(0.35, 0.15, still);
	BACKLIGHT = vec3(0.10, 0.14, 0.15) * (1.0 - still);
	}
}
