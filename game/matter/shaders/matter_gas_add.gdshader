shader_type spatial;
// Additive MatterSim gas (build_gas_mesh surface "add": fire, ember motes). See matter_gas.gdshader.
// A burning house was a flat yellow glow: every cell's square added to the ones behind it until all were the same
// yellow. A flame now covers part of what is behind it (premultiplied), so red tips stand before orange before the
// bright foot; one cell in nine throws a tongue as tall as a man (a cell is 10 cm: in its own size it was a sliver) that sways and is torn off at its tip, and one in twelve an ember
// that is carried up over the roof and falls out of the draught.
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

uniform float brightness = 1.15;
uniform float cube = 0.045;         // m: a flame is built of squares this wide, stepped in four heats, as VoxelFlame's are cubes
varying vec2 v_q;
varying float v_hash;
varying float v_half;               // half the billboard, m
uniform float cover = 0.78;        // how much of what is behind it a flame hides
uniform float tongue_h = 1.15;     // m: how tall a tongue stands, give or take a third
uniform float tongue_w = 0.17;     // m: half its width at the foot
varying float v_tall;              // the billboard's height, m
uniform float ember_m = 4.5;       // m an ember is carried
varying flat float v_kind;         // 0 a lick, 1 a tongue, 2 an ember
varying float v_loop;               // 0 let go .. 1 burnt out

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
	v_half = size * 0.5 * grow;
	v_loop = loop_t;
	float h4 = fract(h1 * 71.7 + h3 * 13.3);
	v_kind = h4 < 0.083 ? 2.0 : (h4 < 0.195 ? 1.0 : 0.0);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
	world.xyz += vec3((h1 - 0.5) * 2.0, 0.0, (h2 - 0.5) * 2.0) * jitter * size;
	if (v_kind > 1.5) {
		// an ember: up fast in the draught, slower as it cools, swinging, then down
		loop_t = fract(TIME * (0.16 + 0.12 * h3) + h1);
		v_loop = loop_t;
		v_half = 0.035 + 0.03 * h2;
		float up_m = ember_m * (0.6 + 0.8 * h2) * (1.0 - (1.0 - loop_t) * (1.0 - loop_t)) - 1.8 * loop_t * loop_t * loop_t;
		world.xyz += vec3(sin(TIME * 1.7 + h1 * 40.0) * 0.35 + loop_t * 1.1, 0.0, cos(TIME * 1.3 + h2 * 40.0) * 0.35) * loop_t;
		world.y += up_m;
		world.xyz += (right * UV.x + up * UV.y) * v_half;
	} else if (v_kind > 0.5) {
		// a tongue: it stands on its cell, stretches, leans more the higher it is, and is let go
		float tall = tongue_h * clamp(size * 8.0, 0.5, 1.2) * (0.7 + 0.6 * h2) * (0.55 + 0.45 * sin(loop_t * 3.1416));
		float y = UV.y * 0.5 + 0.5;
		float sway = sin(TIME * 5.0 + h1 * 40.0 + y * 3.0) * 0.16 + sin(TIME * 2.1 + world.x * 0.9) * 0.14;
		v_half = tongue_w * (0.7 + 0.6 * h1);
		v_tall = tall;
		world.y += y * tall - size * 0.3 + loop_t * loop_t * size * 0.5;
		world.xyz += right * (UV.x * v_half + sway * y * y * tall) + up * 0.0;
	} else {
		world.y += (loop_t - 0.3) * rise * size;
		world.xyz += (right * UV.x + up * UV.y) * size * 0.5 * grow;
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * world;
}

void fragment() {
	if (v_kind > 1.5) {
		vec3 e = mix(vec3(1.6, 0.52, 0.06), vec3(0.45, 0.03, 0.003), v_loop) * (1.0 - smoothstep(0.8, 1.0, v_loop));
		ALBEDO = e * brightness;
		ALPHA = 0.6 * (1.0 - smoothstep(0.8, 1.0, v_loop));
	} else {
	// a tongue of squares, not a disc: wide at the foot, drawn to a point, its edge ragged and jumping
	vec2 m = (floor(v_q * v_half / cube) + 0.5) * cube / max(v_half, 0.001);
	float n = fract(sin(dot(floor(v_q * v_half / cube), vec2(12.9898, 78.233)) + v_hash * 91.0 + floor(TIME * 9.0) * 1.7) * 43758.5453);
	vec2 q = vec2(m.x * (1.05 + 0.75 * max(m.y, 0.0)), m.y * 0.82 + 0.1);
	float d = length(q) + (n - 0.5) * 0.28;
	if (v_kind > 0.5) {
		m.y = (floor((v_q.y * 0.5 + 0.5) * v_tall / cube) + 0.5) * cube / max(v_tall, 0.01) * 2.0 - 1.0;      // its squares are square too
		// tall: broad at the foot, drawn to a torn point
		float y = m.y * 0.5 + 0.5;
		float w = mix(0.95, 0.06, pow(clamp(y, 0.0, 1.0), 0.8)) * (0.85 + 0.3 * sin(y * 9.0 - TIME * 9.0 + v_hash * 60.0) * y);
		d = 0.82 * abs(m.x) / max(w, 0.02) + (n - 0.5) * 0.35 * y + (y > 0.72 && n < (y - 0.72) * 2.4 ? 1.0 : 0.0);
	}
	if (d > 0.82) discard;
	float heat = clamp(d * 0.75 + v_loop * 0.6 + max(m.y, 0.0) * 0.25, 0.0, 1.0);     // 0 core .. 1 dying
	if (v_kind > 0.5) {
		// bright at the foot, red at the tip and all along its edge: the edge is what parts one tongue from the next
		heat = clamp(max((m.y * 0.5 + 0.5) * 0.85 + d * 0.35 - 0.12, smoothstep(0.42, 0.74, d) * 1.05), 0.0, 1.0);
	}
	heat = floor(heat * 5.0) / 4.0;
	// The gas's colour is written in sRGB and arrives as it is written; taken for linear light its orange was cream.
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	vec3 core = base * 1.35 + vec3(0.0, 0.24, 0.03);
	vec3 col = heat < 0.5 ? mix(core, base, heat * 2.0) : mix(base, base * vec3(0.42, 0.10, 0.05), heat * 2.0 - 1.0);
	float flick = 0.85 + 0.15 * sin(TIME * 17.0 + v_hash * 60.0);
	float a = clamp(COLOR.a, 0.0, 1.0);
	ALBEDO = col * brightness * flick * (1.0 - 0.55 * clamp(heat, 0.0, 1.0)) * a;
	ALPHA = cover * a * (1.0 - 0.4 * clamp(heat, 0.0, 1.0));
	if (v_kind > 0.5) {
		// The edge covers what is behind it and gives little light of its own: a dark gap between tongues.
		float edge = smoothstep(0.58, 0.78, d);
		ALBEDO *= 1.0 - 0.6 * edge;
		ALPHA = mix(ALPHA, 0.92 * a, edge);
	}
	}
}
