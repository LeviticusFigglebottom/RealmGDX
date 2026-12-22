shader_type spatial;
// MatterSim gas puffs (MatterSim.build_gas_mesh): one quad per 2x2x2 block, corners in UV (-1..1); UV2.x = puff
// size (m), UV2.y = hash/2550 + mean emission. COLOR = mean material colour, alpha = density of the block.
// Billboarded here. Surface "blend" (smoke, steam, mist) uses this shader; "add" (flames, embers) uses
// matter_gas_add.gdshader.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float softness = 0.85;
uniform float jitter = 0.5;        // x puff size: each puff sits off its block centre (a stable hash of the block)
uniform float drift = 0.35;        // x puff size: slow rise and sway, so a column of smoke is not a bead curtain
varying float v_emit;
varying vec2 v_q;
varying float v_half;
uniform float cube = 0.0625;       // m: smoke and steam in squares of a voxel, three weights of grey, like the rest of the world

float cell_hash(vec3 p, float k) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719)) * (1.0 + k)) * 43758.5453);
}

void vertex() {
	v_q = UV;
	float size = UV2.x;
	v_emit = max(UV2.y - 0.05, 0.0);   // minus the hash part (< 0.1)
	float h1 = cell_hash(VERTEX, 0.0);
	float h2 = cell_hash(VERTEX, 1.7);
	float h3 = cell_hash(VERTEX, 3.1);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
	world.xyz += vec3(h1 - 0.5, h3 - 0.5, h2 - 0.5) * 2.0 * jitter * size;
	world.xyz += vec3(sin(TIME * 0.7 + h1 * 6.28), 0.0, cos(TIME * 0.6 + h2 * 6.28)) * drift * 0.3 * size;
	world.y += fract(TIME * 0.25 + h3) * drift * size;
	float grow = 0.8 + 0.5 * h2;
	v_half = size * 0.5 * grow;
	world.xyz += (right * UV.x + up * UV.y) * v_half;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * world;
}

void fragment() {
	vec2 cell = floor(v_q * v_half / cube);
	vec2 m = (cell + 0.5) * cube / max(v_half, 0.001);
	float n = fract(sin(dot(cell, vec2(12.9898, 78.233)) + v_half * 317.0) * 43758.5453);
	float d = length(m) + (n - 0.5) * 0.30;
	float a = COLOR.a * (1.0 - smoothstep(0.35, 0.95, d));
	a *= smoothstep(0.7, 3.2, length(VERTEX));        // thin at the lens: a square a hand off is a grey pane, not smoke
	a = floor(a * 6.0 + 0.5) / 6.0;
	if (a < 0.01) discard;
	ALBEDO = COLOR.rgb * (0.50 + 0.10 * step(0.5, n) + 0.08 * m.y);     // (darker than its gas: firelight on it read as cream confetti)
	ROUGHNESS = 1.0;
	EMISSION = COLOR.rgb * v_emit;
	ALPHA = a;
}
