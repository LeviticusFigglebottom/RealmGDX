shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// InteriorView: the third-person camera of a built place. The lens stands behind the hero and inside the room he is in;
// this drops only the post or beam that stands between the lens and the hero or his foe. Shadows are cast by the whole
// room.

uniform float cut = 0.0;                 // 0: whole walls. 1: cut away
uniform vec3 hero = vec3(0.0);           // the hero's feet
uniform vec3 foe = vec3(0.0);            // the chest of whoever he is locked on (or his own)
uniform float glow = 0.0;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// 1 where p stands between the lens and a body whose chest is at `c`.
float between(vec3 p, vec3 lens, vec3 c) {
	vec3 d = c - lens;
	float len = length(d);
	d /= len;
	float t = dot(p - lens, d);
	float off = length(p - lens - d * t);
	// Near the lens the tube widens (round eight): a post, a torch or a pillar a stride from the lens and a little off the
	// line still fills a third of the frame. Most of these have no collider, so the arm never pulls in for them.
	float near = 1.0 - smoothstep(0.3, 1.6, t);
	float r0 = mix(0.45, 0.80, near);
	float r1 = mix(0.75, 1.10, near);
	// (and nothing at all while the lens is at his eye, his own view: there the stone a stride off is simply in front of him)
	return (1.0 - smoothstep(r0, r1, off)) * (1.0 - smoothstep(len - 0.5, len - 0.3, t)) * smoothstep(0.7, 1.1, len);
}

float grain(vec2 p) {
	return fract(52.9829189 * fract(dot(floor(p), vec2(0.06711056, 0.00583715))));
}

void fragment() {
	if (cut > 0.0 && !IN_SHADOW_PASS) {
		vec3 lens = CAMERA_POSITION_WORLD;
		float up = wp.y - hero.y;
		float a = 0.0;
		if (up > 0.15) {
			a = max(a, max(between(wp, lens, hero + vec3(0.0, 1.0, 0.0)), between(wp, lens, foe)));
		}
		if (a * cut > grain(FRAGCOORD.xy) * 0.98 + 0.01) {
			discard;
		}
	}
	ALBEDO = COLOR.rgb * (1.0 - glow);
	EMISSION = COLOR.rgb * glow;
	ROUGHNESS = 0.94;
}
