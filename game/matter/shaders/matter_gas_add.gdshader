shader_type spatial;
// Additive MatterSim gas (build_gas_mesh surface "add": fire, ember motes). See matter_gas.gdshader.
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

uniform float brightness = 2.4;
varying vec2 v_q;
varying float v_hash;

// One billboard sits at each burning cell's centre, so a sheet of fire drew as a regular lattice of discs.
// Each billboard is now jittered off its cell (a stable per-cell hash), rises and loops like a tongue of
// flame, and varies in size, so the cells read as one moving fire. Presentation only.
uniform float jitter = 0.55;       // x cell size, sideways
uniform float rise = 0.9;          // x cell size, upward travel over one loop

void vertex() {
	v_q = UV;
	v_hash = fract(UV2.y);
	float size = UV2.x;
	// a stable hash of the cell (the four corners share VERTEX)
	float h1 = fract(sin(dot(VERTEX, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	float h2 = fract(sin(dot(VERTEX, vec3(39.346, 11.135, 83.155))) * 43758.5453);
	float h3 = fract(sin(dot(VERTEX, vec3(73.156, 52.235, 9.151))) * 43758.5453);
	float loop_t = fract(TIME * (0.9 + 0.8 * h3) + h1);
	float grow = (0.75 + 0.6 * h2) * (1.0 - 0.45 * loop_t);       // shrinks as it rises
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
	world.xyz += vec3((h1 - 0.5) * 2.0, 0.0, (h2 - 0.5) * 2.0) * jitter * size;
	world.y += (loop_t - 0.3) * rise * size;
	world.xyz += (right * UV.x + up * UV.y) * size * 0.5 * grow;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * world;
}

void fragment() {
	// a tongue, not a disc: narrower toward the top, soft everywhere
	vec2 q = v_q * vec2(1.0 + 0.35 * max(v_q.y, 0.0), 0.8);
	float d = length(q);
	float core = 1.0 - smoothstep(0.0, 1.0, d);
	core *= core;
	float flick = 0.75 + 0.25 * sin(TIME * 17.0 + v_hash * 60.0);
	vec3 hot = mix(COLOR.rgb, vec3(1.0, 0.95, 0.7), core * core);
	ALBEDO = hot * brightness * flick * core * COLOR.a;
}
