shader_type spatial;
// MatterSim gas puffs (MatterSim.build_gas_mesh): one quad per 2x2x2 block, corners in UV (-1..1); UV2.x = puff
// size (m), UV2.y = hash/2550 + mean emission. COLOR = mean material colour, alpha = density of the block.
// Billboarded here. Surface "blend" (smoke, steam, mist) uses this shader; "add" (flames, embers) uses
// matter_gas_add.gdshader.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float softness = 0.85;
varying float v_emit;
varying vec2 v_q;

void vertex() {
	v_q = UV;
	float size = UV2.x;
	v_emit = max(UV2.y - 0.05, 0.0);   // minus the hash part (< 0.1)
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
	world.xyz += (right * UV.x + up * UV.y) * size * 0.5;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * world;
}

void fragment() {
	float d = length(v_q);
	float a = COLOR.a * (1.0 - smoothstep(softness * 0.6, 1.0, d));
	if (a < 0.01) discard;
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = COLOR.rgb * v_emit;
	ALPHA = a;
}
