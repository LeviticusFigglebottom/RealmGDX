shader_type spatial;
// Additive MatterSim gas (build_gas_mesh surface "add": fire, ember motes). See matter_gas.gdshader.
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

uniform float brightness = 2.4;
varying vec2 v_q;
varying float v_hash;

void vertex() {
	v_q = UV;
	v_hash = fract(UV2.y);
	float size = UV2.x;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec4 world = MODEL_MATRIX * vec4(VERTEX, 1.0);
	world.xyz += (right * UV.x + up * UV.y) * size * 0.5;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * world;
}

void fragment() {
	float d = length(v_q);
	float core = 1.0 - smoothstep(0.0, 1.0, d);
	float flick = 0.75 + 0.25 * sin(TIME * 17.0 + v_hash * 60.0);
	vec3 hot = mix(COLOR.rgb, vec3(1.0, 0.95, 0.7), core * core);
	ALBEDO = hot * brightness * flick * core * COLOR.a;
}
