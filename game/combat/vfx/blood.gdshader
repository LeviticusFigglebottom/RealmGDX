shader_type spatial;
// Blood on the world and in the air (Blood). COLOR.rgb the colour (sRGB), COLOR.a how wet it stands: only a fresh pool
// shines. Everything else is dull: with a sheen of its own, dark blood mirrors the day's sky and turns pink.

void fragment() {
	vec3 c = COLOR.rgb;
	ALBEDO = c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
	ROUGHNESS = mix(0.95, 0.22, COLOR.a);
	SPECULAR = mix(0.03, 0.35, COLOR.a);
}
