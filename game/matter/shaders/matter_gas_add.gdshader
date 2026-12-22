shader_type spatial;
// MatterSim gas that glows (build_gas_mesh surface "add": fire, ember motes). See matter_gas.gdshader.
// One quad comes per 2x2x2 block of fire cells, wherever the gas has drifted. Drawn as such a burning house was a cloud of
// loose flakes. Now only FRESH fire stands as flame: a block's alpha over its count of cells tells how much life its gas
// has left, and what has much of it is still at the foot, at the wood it came from. There one block in four throws a tongue,
// the rest fill the foot. What has drifted away is not drawn, but for one block in thirty: a spark.
// Every quad cuts its shape out of ONE pattern on ONE grid of voxels (the view's right and the world's up), so tongues side
// by side are one body of joined voxels. They are solid (cut out, not blended): nothing adds up to white, nothing sorts.
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded, shadows_disabled;

uniform float brightness = 1.0;
uniform float cube = 0.0625;       // m: the squares a flame is built of, the world's own voxel
uniform float cell_m = 0.0625;     // m: MatterSim's cell (decodes UV2.x)
uniform float tongue_h = 2.1;      // m: the tallest tongue; most are half that
uniform float tongue_w = 0.30;     // m: half its width at the foot
uniform float ember_m = 4.5;       // m a spark is carried
varying flat float v_kind;         // 0 fill at the foot, 1 a tongue, 2 a spark
varying float v_loop;
varying flat vec3 v_foot;          // x: along the view's right, y: height, z: phase
varying flat vec2 v_size;          // half width, height
varying vec2 v_at;                 // this point: along the view's right, height

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	// a stable hash of the block (the four corners share VERTEX)
	float h1 = fract(sin(dot(VERTEX, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	float h2 = fract(sin(dot(VERTEX, vec3(39.346, 11.135, 83.155))) * 43758.5453);
	float h3 = fract(sin(dot(VERTEX, vec3(73.156, 52.235, 9.151))) * 43758.5453);
	float h4 = fract(h1 * 71.7 + h3 * 13.3);
	float cells = clamp((UV2.x / (cell_m * 1.5) - 0.9) * 8.0, 1.0, 8.0);
	float life = clamp(COLOR.a * 4.0 / cells, 0.0, 1.0);
	bool fresh = life > 0.9 || COLOR.a > 0.95;
	v_kind = !fresh ? (h4 < 0.033 ? 2.0 : -1.0) : (h4 < 0.26 ? 1.0 : 0.0);
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
	vec3 to_eye = INV_VIEW_MATRIX[3].xyz - world.xyz;
	v_loop = 0.0;
	if (v_kind > 1.5) {
		// a spark: up fast in the draught, slower as it cools, swinging, then down
		float t = fract(TIME * (0.16 + 0.12 * h3) + h1);
		v_loop = t;
		float half_m = 0.016 + 0.014 * h2;
		world.y += ember_m * (0.6 + 0.8 * h2) * (1.0 - (1.0 - t) * (1.0 - t)) - 1.8 * t * t * t;
		world.xyz += vec3(sin(TIME * 1.7 + h1 * 40.0) * 0.35 + t * 1.1, 0.0, cos(TIME * 1.3 + h2 * 40.0) * 0.35) * t;
		world.xyz += (INV_VIEW_MATRIX[0].xyz * UV.x + INV_VIEW_MATRIX[1].xyz * UV.y) * half_m;
	} else if (v_kind > -0.5) {
		world.xyz += to_eye / max(length(to_eye), 0.01) * 0.12;       // before the wall it stands on, not half inside it
		bool tongue = v_kind > 0.5;
		float tall = tongue ? tongue_h * (0.30 + 0.70 * h2 * h2) * (0.85 + 0.15 * sin(TIME * 3.1 + h1 * 40.0)) : 0.34 + 0.2 * h2;
		float half_w = tongue ? tongue_w * (0.55 + 0.6 * h1) : 0.20;
		v_size = vec2(half_w, tall);
		v_foot = vec3(dot(world.xyz, right), world.y - 0.12, h3 * 6.28);
		float reach = half_w * 1.3 + (tongue ? tall * 0.22 : 0.0);
		world.xyz += right * UV.x * reach;
		world.y += -0.18 + (UV.y * 0.5 + 0.5) * (tall + 0.12);
		v_at = vec2(dot(world.xyz, right), world.y);
	}
	POSITION = v_kind < -0.5 ? vec4(2.0, 2.0, 2.0, 1.0) : PROJECTION_MATRIX * VIEW_MATRIX * world;
}

void fragment() {
	// The gas's colour is written in sRGB and arrives as it is written; taken for linear light its orange was cream.
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float top = max(base.r, max(base.g, base.b));
	vec3 hot = vec3(top, top * 0.80, top * 0.34);          // white gold (of a green fire: pale green)
	if (v_kind > 1.5) {
		ALBEDO = mix(mix(base, hot, 0.4) * 1.5, base * vec3(0.5, 0.12, 0.06), v_loop) * brightness;
		if (v_loop > 0.94) discard;
	} else {
		vec2 g = floor(v_at / cube);
		vec2 s = (g + 0.5) * cube;
		float y = clamp((s.y - v_foot.y) / v_size.y, 0.0, 1.0);
		// one pattern for all: it runs upward, drawn long, and its fine part tears the tips
		float n = 0.68 * vnoise(vec2(s.x * 3.4, s.y * 1.3 - TIME * 2.7)) + 0.32 * vnoise(vec2(s.x * 8.0 + 9.0, s.y * 3.2 - TIME * 4.6));
		float sway = (sin(TIME * 2.3 + s.x * 0.8 + s.y * 1.6) * 0.13 + sin(TIME * 4.9 + v_foot.z + y * 3.0) * 0.07) * y * y * v_size.y;
		float x = abs(s.x - v_foot.x - sway) / v_size.x;
		float w = 1.0 - pow(y, 1.25);
		if (x > w + (n - 0.5) * (0.35 + 1.1 * y)) discard;
		// (many feet stand before one another: without the slow masses that roll up through them the core was one pale sheet)
		float roll = vnoise(vec2(s.x * 1.15 + 3.0, s.y * 0.75 - TIME * 1.5));
		float heat = y * 1.12 + (0.5 - n) * 0.75 + (roll - 0.36) * 0.62 + x * 0.16 * y;       // 0 the foot .. 1 the tip
		vec3 col = mix(base, hot, 0.62) * 1.12;
		if (heat > 0.08) col = mix(base, hot, 0.30) * 1.10;
		if (heat > 0.24) col = mix(base, hot, 0.08) * 1.05;
		if (heat > 0.50) col = base * vec3(1.0, 0.72, 0.6);
		if (heat > 0.80) col = base * vec3(0.72, 0.36, 0.3);
		ALBEDO = col * brightness;
	}
}
