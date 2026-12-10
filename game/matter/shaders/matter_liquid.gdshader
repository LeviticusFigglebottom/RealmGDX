shader_type spatial;
// MatterSim liquid surfaces (MatterSim.build_liquid_mesh, surface "liquid"; SPEC MatterSim "Meshes"):
// COLOR = material colour, UV = (emission, heat 0..1 over ambient), UV2 = (style, charge/255).
// Glossy and a little see-through like the game's water; hot liquids (lava) glow; charged water flickers blue-white.
render_mode blend_mix, depth_draw_always, cull_back;

uniform float opacity = 0.72;
uniform float time_scale = 1.0;

varying vec2 v_uv;
varying vec2 v_uv2;

void vertex() {
	v_uv = UV;
	v_uv2 = UV2;
}

void fragment() {
	vec3 base = COLOR.rgb;
	float heat = clamp(v_uv.y, 0.0, 1.0);
	float glow = max(v_uv.x * 0.6, heat * heat * 3.0);
	float charge = clamp(v_uv2.y, 0.0, 1.0);
	float flick = 0.6 + 0.4 * sin(TIME * 47.0 * time_scale + FRAGCOORD.x * 0.31 + FRAGCOORD.y * 0.17);
	ALBEDO = base;
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	EMISSION = base * glow + vec3(0.55, 0.75, 1.0) * charge * flick * 2.5;
	ALPHA = clamp(opacity + heat * 0.4, 0.0, 1.0);
}
