shader_type spatial;
render_mode skip_vertex_transform, unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// The soft matter of a cast (SpellBody): tongues of flame, smoke, frost mist, stone dust, foul haze, the glow of light.
// One MultiMesh of quads turned to the camera; `mode` says where the form lets them go, `kind` what they are.
// INSTANCE_CUSTOM: four random numbers. Nothing is posed on the CPU.

uniform int kind = 0;                 // 0 flame 1 smoke 2 mist 3 dust 4 haze 5 light 6 a standing shaft of light 7 a ring running out over the ground
uniform int mode = 0;                 // 0 burst at aim 1 along the flight 2 cone 3 wave 4 ring 5 wall 6 column
uniform float t = 0.0;
uniform float life = -1.0;
uniform float spent_t = -1.0;
uniform vec3 aim = vec3(0.0, 0.0, 1.0);
uniform vec3 seen_from = vec3(0.0);     // where the staff's head stands, from the shot's true start: drawn from there, on the true line within JOIN metres
uniform vec3 up_n = vec3(0.0, 1.0, 0.0);
uniform float flight = 0.01;
uniform float radius = 1.0;
uniform vec3 c0 : source_color = vec3(1.0);
uniform vec3 c1 : source_color = vec3(1.0);
uniform vec3 c2 : source_color = vec3(1.0);
uniform float boost = 1.0;
uniform float size = 0.5;
uniform float dense = 1.0;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

varying float v_u;
varying float v_seed;
varying float v_a;

const float JOIN = 1.8;
vec3 on_line(float k) {
	float left = max(1.0 - length(aim) * k / (min(JOIN, length(aim) * 0.8) + 0.001), 0.0);
	return aim * k + seen_from * left * left;
}

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.1 + 3.7) * 0.3 + vn(p * 4.3 + 9.1) * 0.15; }

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float len = max(length(aim), 0.01);
	vec3 dir = aim / len;
	vec3 side = normalize(abs(dir.y) > 0.95 ? cross(dir, vec3(1.0, 0.0, 0.0)) : cross(dir, vec3(0.0, 1.0, 0.0)));
	vec3 flat_side = normalize(vec3(side.x, 0.0, side.z) + vec3(0.0001));
	bool fire = kind == 0;
	float lf = (fire ? 0.42 : (kind == 1 ? 1.15 : (kind == 5 ? 0.6 : 0.95))) * (0.7 + 0.6 * r.z);   // a puff's own life
	float climb = fire ? 1.3 : (kind == 1 ? 1.1 : (kind == 2 ? -0.05 : (kind == 4 ? 0.12 : (kind == 5 ? 0.5 : 0.35))));
	float spread = kind == 1 || kind == 3 ? 0.9 : 0.45;
	vec3 place = vec3(0.0);
	float born = 0.0;
	float s = 1.0;
	float age;
	float a = r.x * 6.28318;
	if (mode == 0) {
		born = flight + r.w * 0.10 + (kind == 1 ? 0.10 : 0.0);
		age = t - born;
		vec3 tx = normalize(abs(up_n.y) > 0.9 ? cross(up_n, vec3(1.0, 0.0, 0.0)) : cross(up_n, vec3(0.0, 1.0, 0.0)));
		vec3 out_dir = tx * cos(a) + cross(up_n, tx) * sin(a);
		float go = 1.0 - exp(-max(age, 0.0) * 5.0);
		place = aim + up_n * 0.12 * radius + out_dir * go * radius * (0.35 + 0.75 * r.y) * spread + up_n * go * 0.25 * r.w * radius;
	} else if (mode == 1) {
		born = r.x * flight;
		age = t - born;
		place = on_line(r.x) + vec3(r.y - 0.5, r.z - 0.5, r.w - 0.5) * 0.12;
		s = 0.6;
	} else if (mode == 2) {
		born = r.w * 0.34;
		age = t - born;
		lf *= 1.15;
		float k = tan(0.40) * sqrt(r.y);
		vec3 over = cross(side, dir);
		vec3 d = normalize(dir + (side * cos(a) + over * sin(a) * 0.7) * k);
		float go = 1.0 - pow(1.0 - clamp(age / lf, 0.0, 1.0), 1.7);
		place = d * len * (0.7 + 0.35 * r.z) * go;
		s = 0.35 + 1.25 * go;
		climb *= 0.35;
	} else if (mode == 3) {
		float w = (r.y - 0.5) * 2.0;
		born = r.x * flight + abs(w) * 0.07 + (kind == 1 ? 0.12 : 0.0);
		age = t - born;
		place = aim * r.x + flat_side * w * mix(0.5, 1.55, r.x) + vec3(0.0, 0.25 + 0.3 * r.w, 0.0) * radius;
		s = 1.15 - 0.45 * abs(w);
	} else {
		// a standing form breathes: each puff lives again and again in its own place
		float per = lf * (fire ? 1.0 : 1.8);
		float loop = t / per + r.w;
		age = fract(loop) * per;
		lf = per;
		float n = floor(loop);
		float b = fract(r.x + n * 0.618);
		float c = fract(r.y + n * 0.377);
		if (mode == 4) {
			place = vec3(cos(b * 6.28318), 0.0, sin(b * 6.28318)) * radius + vec3(0.0, 0.06, 0.0);
			s = 0.5;
		} else if (mode == 5) {
			float way = atan(aim.x, aim.z) + (b - 0.5) * 1.75;
			vec3 f = normalize(vec3(aim.x, 0.0, aim.z));
			place = vec3(sin(way), 0.0, cos(way)) * radius - f * radius;
			place.y = c * (fire ? 0.9 : 1.7);
			s = 0.95;
		} else {
			place = vec3(cos(b * 6.28318), 0.0, sin(b * 6.28318)) * radius * 0.8;
			place.y = c * 1.3;
			s = 0.7;
		}
		s *= smoothstep(0.0, 0.5, t);
		if (spent_t >= 0.0) {
			s *= 1.0 + 1.4 * (1.0 - smoothstep(0.0, 0.7, t - spent_t));
			s *= 1.0 - smoothstep(0.35, 0.9, t - spent_t);
		}
	}
	float u = age / lf;
	float show = step(0.0, age) * step(u, 1.0);
	place.y += climb * max(age, 0.0) * (0.6 + 0.8 * r.z) * (mode == 1 ? 0.5 : 1.0);
	if (life >= 0.0) {
		show *= 1.0 - smoothstep(life - 0.5, life, t);
	}
	float grow = fire ? (0.55 + 0.6 * sin(min(u, 1.0) * 3.14159)) : (0.45 + 1.0 * sqrt(clamp(u, 0.0, 1.0)));
	s *= size * grow * show * (0.75 + 0.5 * r.z);
	// the quad: upright and turned to the camera about the vertical for flame, square on for the rest
	mat4 mv = VIEW_MATRIX * MODEL_MATRIX;
	if (kind == 6) {
		grow = smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.55, 1.0, u));
		s = size * show * (0.7 + 0.6 * r.z);
		place.y -= climb * max(age, 0.0) * (0.6 + 0.8 * r.z);
	} else if (kind == 7) {
		s = size * show * (0.2 + 1.8 * sqrt(clamp(u, 0.0, 1.0)));
	}
	vec3 centre = (mv * vec4(place, 1.0)).xyz;
	vec3 vup = fire && mode != 2 ? normalize((mv * vec4(0.0, 1.0, 0.0, 0.0)).xyz) : vec3(0.0, 1.0, 0.0);
	if (fire && (mode == 2 || mode == 1)) {
		vup = normalize((mv * vec4(dir + vec3(0.0, 0.35, 0.0), 0.0)).xyz * vec3(1.0, 1.0, 0.25) + vec3(0.0, 0.001, 0.0));
	}
	vec3 vside = normalize(cross(vup, vec3(0.0, 0.0, 1.0)));
	float turn = fire ? 0.0 : a + u * (r.y - 0.5) * 1.4;
	vec2 q = (UV - 0.5) * vec2(1.0, -1.0);
	q = vec2(q.x * cos(turn) - q.y * sin(turn), q.x * sin(turn) + q.y * cos(turn));
	if (fire) {
		q.y = q.y * 1.7 + 0.45;
	}
	VERTEX = centre + (vside * q.x + vup * q.y) * s;
	if (kind == 6) {
		vec3 w_up = normalize((mv * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		vec3 w_side = normalize(cross(w_up, normalize(centre)));
		VERTEX = centre + (w_side * (UV.x - 0.5) * 0.34 * grow + w_up * (1.0 - UV.y) * (2.4 + 1.6 * r.y)) * s;
	} else if (kind == 7) {
		vec3 tx2 = normalize(abs(up_n.y) > 0.9 ? cross(up_n, vec3(1.0, 0.0, 0.0)) : cross(up_n, vec3(0.0, 1.0, 0.0)));
		vec3 at7 = (mode == 3 ? aim * r.x * 0.9 : (mode <= 1 ? aim : vec3(0.0))) + up_n * (0.03 + 0.01 * r.y);
		VERTEX = (mv * vec4(at7 + (tx2 * (UV.x - 0.5) + cross(up_n, tx2) * (UV.y - 0.5)) * 2.0 * s, 1.0)).xyz;
	}
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	v_u = clamp(u, 0.0, 1.0);
	v_seed = r.x * 17.0 + r.y * 5.0;
	v_a = show;
}

void fragment() {
	vec2 p = clamp(UV, 0.0, 1.0);      // (at a multisampled edge UV lies a little outside: pow() of it is no number, and the glow makes a white blot of that)
	float a = 0.0;
	vec3 col = c1;
	float body = 0.0;                 // 1: covers what is behind, 0: only adds light
	if (kind == 0) {
		float y = 1.0 - p.y;
		float n = fbm(vec2(p.x * 2.6 + v_seed, y * 2.2 - TIME * 2.6 + v_seed));
		float n2 = vn(vec2(p.x * 6.0 + v_seed, y * 5.0 - TIME * 4.4));
		float x = abs(p.x - 0.5 + (n - 0.5) * 0.55 * y) * 2.0;
		float wide = mix(0.62, 0.05, pow(y, 0.8)) * smoothstep(0.0, 0.16, y + 0.03);
		float f = (wide - x) / max(wide, 0.02) + (n2 - 0.5) * 0.7 - y * 0.35 - v_u * 0.75;
		a = smoothstep(0.0, 0.18, f);
		col = f > 0.62 ? c0 : (f > 0.3 ? mix(c1, c0, (f - 0.3) / 0.32) : mix(c2, c1, f / 0.3));
		col *= boost;
		body = 0.35;
	} else if (kind == 6) {
		float x = min(abs(p.x - 0.5) * 2.0, 1.0);
		a = pow(1.0 - x, 1.6) * pow(p.y, 1.3) * (0.75 + 0.25 * vn(vec2(UV.x * 5.0 + v_seed, UV.y * 2.0 - TIME * 0.7)));
		a *= smoothstep(0.0, 0.25, v_u) * (1.0 - smoothstep(0.55, 1.0, v_u));
		col = mix(c1, c0, 1.0 - x) * boost * 0.7;
	} else if (kind == 7) {
		float d = length(p - 0.5) * 2.0;
		float n = vn(vec2(atan(p.y - 0.5, p.x - 0.5) * 3.0 + v_seed, v_u * 3.0));
		a = (smoothstep(0.80, 0.93, d + 0.05 * n) - smoothstep(0.93, 0.98, d + 0.05 * n)) * (1.0 - v_u) * (1.0 - v_u);
		col = mix(c1, c0, a) * boost;
		body = 0.2;
	} else if (kind == 5) {
		float d = length(p - 0.5) * 2.0;
		a = pow(max(0.0, 1.0 - d), 2.2) * (1.0 - v_u);
		col = mix(c1, c0, a) * boost;
	} else {
		float d = length(p - 0.5) * 2.0;
		float n = fbm(p * 2.4 + v_seed + vec2(0.0, v_u * 0.8));
		float f = (1.0 - d) * 1.35 + (n - 0.5) * 1.5 - v_u * 0.55;
		a = smoothstep(0.05, 0.62, f) * (1.0 - smoothstep(0.55, 1.0, v_u)) * dense;
		col = mix(c2, c0, clamp(n * 1.3 + (0.5 - p.y) * 0.5, 0.0, 1.0));   // lighter on top
		body = kind == 4 ? 0.7 : 1.0;
	}
	// into the ground and walls without a cut edge
	float z = texture(depth_tex, SCREEN_UV).r;
	vec4 back = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	a *= (kind == 7 ? 1.0 : clamp((VERTEX.z - back.z / back.w) / 0.22, 0.0, 1.0)) * v_a;
	ALBEDO = col * a;
	ALPHA = a * body;
}
