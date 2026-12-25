shader_type spatial;
// Wisps of mist about the player in fog, storm and blizzard (AtmosphereRig "MistWisps"): soft cards that face the lens. They are lit
// by the sky, the sun and the lamps like everything they drift before, so at dusk they are as dim as the air is and warm only beside a
// flame; and they thin out where they meet the ground, a wall or a man. (Unlit and hard against the ground they were half discs of
// yellow light with a straight lower edge.)
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, diffuse_lambert_wrap;

uniform vec4 tint : source_color = vec4(0.95, 0.78, 0.48, 0.14);
uniform float soft_m = 1.4;                   // metres before a surface over which the card thins to nothing
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * length(MODEL_MATRIX[2].xyz), 0.0),
		MODEL_MATRIX[3]);
}

void fragment() {
	vec2 d = (UV - vec2(0.5)) * 2.0;
	float a = tint.a * pow(clamp(1.0 - dot(d, d), 0.0, 1.0), 2.4);
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depth_tex, SCREEN_UV, 0.0).r, 1.0);
	a *= smoothstep(0.0, soft_m, VERTEX.z - behind.z / behind.w) * smoothstep(0.8, 3.0, -VERTEX.z);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = tint.rgb;
	ALPHA = a;
	ROUGHNESS = 1.0;
}
