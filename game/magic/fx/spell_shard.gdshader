shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, shadows_disabled;
// What a cast raises out of the ground (SpellBody): ice that grows and refracts, stone that is thrust up. Each instance
// has its place, lean and length in its transform; this makes it come and go. INSTANCE_CUSTOM: r when it rises (s), gb random.

uniform int kind = 0;                 // 0 ice 1 stone
uniform float t = 0.0;
uniform float life = -1.0;            // when it goes (melts, sinks)
uniform float spent_t = -1.0;
uniform float born = 0.0;
uniform vec3 c0 : source_color = vec3(1.0);
uniform vec3 c1 : source_color = vec3(1.0);
uniform vec3 c2 : source_color = vec3(1.0);
uniform vec3 seam : source_color = vec3(1.0, 0.6, 0.2);
uniform float boost = 1.0;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;

varying vec3 v_at;
varying float v_since;
varying float v_rnd;

float h3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vn(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float age = t - born - r.x;
	float up = kind == 0 ? 1.0 - exp(-max(age, 0.0) * 11.0) : smoothstep(0.0, 0.13, age) * (1.0 + 0.16 * sin(clamp(age / 0.3, 0.0, 1.0) * 3.14159));
	float gone = 0.0;
	if (life >= 0.0) {
		gone = smoothstep(life - 0.8 + r.y * 0.3, life, t);
	}
	if (spent_t >= 0.0) {
		gone = max(gone, smoothstep(0.1 + r.y * 0.3, 0.8, t - spent_t));
	}
	up *= 1.0 - gone;
	float thin = kind == 0 ? 1.0 - 0.7 * gone : 1.0;
	VERTEX = VERTEX * vec3(thin * step(0.001, up), up, thin * step(0.001, up));
	v_at = VERTEX * 2.0 + r.yzw * 9.0;
	v_since = age;
	v_rnd = r.z;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));        // faceted, whatever the mesh's own normals
	NORMAL = dot(n, VIEW) < 0.0 ? -n : n;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	if (kind == 0) {
		vec3 behind = textureLod(screen_tex, SCREEN_UV - NORMAL.xy * 0.06, 0.0).rgb;
		float crack = smoothstep(0.47, 0.5, vn(v_at * 3.1)) - smoothstep(0.5, 0.53, vn(v_at * 3.1));
		float cloud = vn(v_at * 1.3);
		ALBEDO = mix(vec3(0.03), c1, 0.18 + 0.25 * cloud);
		EMISSION = behind * mix(vec3(1.0), c1, 0.6) * (0.75 - 0.35 * cloud) + (c0 * (0.55 * fres + 0.5 * crack) + c1 * 0.10) * boost;
		ROUGHNESS = 0.08;
		SPECULAR = 0.8;
	} else {
		float g = vn(v_at * 2.3) * 0.6 + vn(v_at * 6.1) * 0.4;
		float line = abs(vn(v_at * 1.7 + 4.0) - 0.5);
		float hot = (1.0 - smoothstep(0.012, 0.04, line)) * exp(-max(v_since - 0.1, 0.0) * 1.6);
		ALBEDO = mix(c2, c0, g) * (0.8 + 0.35 * v_rnd);
		EMISSION = seam * hot * 2.2 + c0 * fres * 0.10;               // the heat of its breaking shows in the seams, and dies
		ROUGHNESS = 0.95;
	}
}
