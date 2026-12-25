shader_type spatial;
// Crows that turn over a place (PlaceSigns): one MultiMesh, everything in the vertex step. INSTANCE_CUSTOM: phase, radius m, height m, speed.
render_mode cull_disabled, shadows_disabled, specular_disabled;
uniform vec3 coat : source_color = vec3(0.09, 0.09, 0.11);

void vertex() {
	float a = TIME * INSTANCE_CUSTOM.w + INSTANCE_CUSTOM.x * 6.2831853;
	float r = INSTANCE_CUSTOM.y * (1.0 + 0.18 * sin(a * 0.37 + INSTANCE_CUSTOM.x * 40.0));
	float glide = smoothstep(-0.2, 0.5, sin(TIME * 0.7 + INSTANCE_CUSTOM.x * 31.0));   // some strokes, then a glide
	vec3 v = VERTEX;
	v.y += abs(v.x) * mix(0.75 * sin(TIME * 11.0 + INSTANCE_CUSTOM.x * 50.0), 0.22, glide);
	float yaw = -a;                                         // it flies the way it turns
	float c = cos(yaw);
	float s = sin(yaw);
	v = vec3(c * v.x + s * v.z, v.y, -s * v.x + c * v.z);
	VERTEX = v + vec3(cos(a) * r, INSTANCE_CUSTOM.z + sin(a * 1.7 + INSTANCE_CUSTOM.x * 9.0) * 1.4, sin(a) * r);
}

void fragment() {
	ALBEDO = coat;
	ROUGHNESS = 1.0;
}
