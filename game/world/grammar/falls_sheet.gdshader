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

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float fall = COLOR.r;
	float land = COLOR.g;
	float cover = COLOR.b;
	float veil = COLOR.a;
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
