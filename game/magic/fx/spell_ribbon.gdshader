shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, shadows_disabled, depth_draw_opaque;
// The long bodies of a cast (SpellBody): lightning, water, tendrils. One tube mesh (UV.y along it, UV.x round it), one
// MultiMesh instance a strand; the curve is made here. INSTANCE_CUSTOM: four random numbers of the strand.

uniform int kind = 0;                 // 0 lightning 1 water 2 tendril
uniform int mode = 0;                 // 0 hand to aim 1 crown at aim 2 fan 3 along the ground 4 arcs in a ring 5 across a wall 6 round a body 7 a breaking wave
uniform float t = 0.0;
uniform float life = -1.0;
uniform float spent_t = -1.0;
uniform vec3 aim = vec3(0.0, 0.0, 1.0);
uniform vec3 seen_from = vec3(0.0);     // where the staff's head stands, from the shot's true start: drawn from there, on the true line within JOIN metres
uniform vec3 up_n = vec3(0.0, 1.0, 0.0);
uniform float flight = 0.01;
uniform float radius = 1.0;
uniform float thick = 0.03;
uniform float floor_y = -1000.0;
uniform vec3 c0 : source_color = vec3(1.0);
uniform vec3 c1 : source_color = vec3(1.0);
uniform vec3 c2 : source_color = vec3(1.0);
uniform float boost = 1.0;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;

varying float v_v;
varying float v_age;
varying float v_seed;

const float JOIN = 1.8;
vec3 on_line(float k) {
	float left = max(1.0 - length(aim) * k / (min(JOIN, length(aim) * 0.8) + 0.001), 0.0);
	return aim * k + seen_from * left * left;
}

float h1(float n) { return fract(sin(n * 91.3458) * 47453.5453); }
vec3 h3(float n) { return vec3(h1(n), h1(n + 17.3), h1(n + 41.9)) - 0.5; }
// a line of random points joined straight: what makes lightning lightning
vec3 jag(float v, float seed, float knots) {
	float x = v * knots;
	float i = floor(x);
	return mix(h3(i + seed), h3(i + 1.0 + seed), fract(x));
}

vec3 curve(float v, vec4 r, float id) {
	float len = max(length(aim), 0.01);
	vec3 dir = aim / len;
	vec3 side = normalize(abs(dir.y) > 0.95 ? cross(dir, vec3(1.0, 0.0, 0.0)) : cross(dir, vec3(0.0, 1.0, 0.0)));
	vec3 over = cross(side, dir);
	float a = r.x * 6.28318;
	float tick = floor(t * 18.0 + r.w);
	vec3 p;
	if (mode == 0) {
		p = on_line(v);
		if (kind == 0) {
			float amp = 0.16 + 0.035 * len;
			vec3 main = (jag(v, tick * 3.0, 9.0) + 0.4 * jag(v, tick * 5.0 + 9.0, 27.0)) * amp * smoothstep(0.0, 0.12, v) * (1.0 - smoothstep(0.93, 1.0, v));
			if (id < 0.5) {
				p += main;
			} else {                              // a fork: leaves the main stroke somewhere and dies away from it
				float v0 = 0.12 + 0.7 * r.y;
				vec3 at = on_line(v0) + (jag(v0, tick * 3.0, 9.0) + 0.4 * jag(v0, tick * 5.0 + 9.0, 27.0)) * amp;
				vec3 d = normalize(dir + (side * cos(a) + over * sin(a)) * 0.9);
				p = at + d * v * len * (0.16 + 0.2 * r.z) + jag(v, tick * 7.0 + id * 13.0, 7.0) * 0.16;
			}
		} else if (kind == 1) {
			p += (side * sin(v * 9.0 - t * 16.0 + a) + over * cos(v * 9.0 - t * 16.0 + a)) * 0.045 * (id > 0.5 ? 1.0 : 0.3);
			p.y += sin(v * 3.14159) * 0.05 * len * (0.4 + r.y * 0.4);
		} else {
			float w = 0.10 + 0.10 * r.y;
			p += (side * cos(v * 14.0 + a) + over * sin(v * 14.0 + a)) * w * sin(v * 3.14159);
			p.y += -0.05 * len * sin(v * 3.14159);
		}
	} else if (mode == 1) {
		vec3 tx = normalize(abs(up_n.y) > 0.9 ? cross(up_n, vec3(1.0, 0.0, 0.0)) : cross(up_n, vec3(0.0, 1.0, 0.0)));
		vec3 out_dir = tx * cos(a) + cross(up_n, tx) * sin(a);
		float age = max(t - flight, 0.0);
		if (kind == 0) {
			p = aim + (out_dir * (0.4 + r.y) + up_n * 0.25 * sin(v * 3.14159)) * v * radius + jag(v, tick * 3.0 + id * 11.0, 6.0) * 0.22;
		} else if (kind == 1) {                   // a crown: thrown up and out, and falling
			float when = age - (1.0 - v) * 0.10;
			when = max(when, 0.0);
			vec3 vel = out_dir * (1.1 + 0.9 * r.y) * radius + up_n * (2.0 + 1.5 * r.z);
			p = aim + vel * when - vec3(0.0, 4.9, 0.0) * when * when;
		} else {
			float curl = v * (2.4 + 1.6 * r.z);
			p = aim + out_dir * radius * (0.25 + 0.75 * r.y) * sin(min(curl, 2.6)) * 0.7 + up_n * radius * (0.35 + 0.7 * r.z) * (1.0 - cos(curl)) * 0.6
				+ cross(out_dir, up_n) * sin(v * 6.0 + a) * 0.07;
		}
	} else if (mode == 2) {
		float k = tan(0.38) * sqrt(r.y);
		vec3 d = normalize(dir + (side * cos(a) + over * sin(a) * 0.7) * k);
		p = d * len * (0.75 + 0.3 * r.z) * v;
		if (kind == 0) {
			p += (jag(v, tick * 3.0 + id * 7.0, 8.0) + 0.4 * jag(v, tick * 5.0 + id * 3.0, 22.0)) * 0.42 * v;
		} else if (kind == 1) {
			p.y -= 0.55 * v * v * len * 0.25;
			p += side * sin(v * 7.0 - t * 14.0 + a) * 0.05;
		} else {
			p += (side * cos(v * 9.0 + a) + over * sin(v * 9.0 + a)) * 0.13 * v;
			p.y -= 0.10 * v * len;
		}
	} else if (mode == 3) {
		vec3 fs = normalize(vec3(side.x, 0.0, side.z) + vec3(0.0001));
		float w = (r.y - 0.5) * 2.0;
		p = aim * v + fs * w * mix(0.3, 1.5, v) + vec3(0.0, 0.06, 0.0);
		if (kind == 0) {
			p += (jag(v, tick * 3.0 + id * 7.0, 11.0) + 0.4 * jag(v, tick * 5.0 + id * 3.0, 30.0)) * vec3(0.4, 0.35, 0.4);
			p.y = max(p.y, 0.03) + 0.10;
		} else {
			p += fs * sin(v * 11.0 + a) * 0.14;
			p.y += abs(sin(v * (13.0 + 5.0 * r.z) + a)) * 0.34 * smoothstep(0.0, 0.2, v);
		}
	} else if (mode == 4) {
		float b0 = a + floor(t * 1.7 + r.y * 5.0) * 2.4 * (kind == 0 ? 1.0 : 0.0);
		if (kind == 0) {
			float b = b0 + v * (0.7 + r.z);
			p = vec3(cos(b), 0.0, sin(b)) * radius + vec3(0.0, 0.04 + 0.16 * sin(v * 3.14159), 0.0) + jag(v, tick * 3.0 + id * 9.0, 6.0) * 0.10;
		} else {
			float b = b0 + v * 1.5;
			p = vec3(cos(b), 0.0, sin(b)) * radius * (1.0 - 0.25 * v) + vec3(0.0, (0.03 + 0.22 * sin(v * 3.6 + sin(t * 0.8 + a) * 0.3)) * (0.5 + r.z), 0.0);
		}
	} else if (mode == 5) {
		vec3 f = normalize(vec3(aim.x, 0.0, aim.z));
		float yaw = atan(aim.x, aim.z);
		float b;
		float y;
		if (kind == 0) {
			b = (v - 0.5) * 1.75;
			y = (0.1 + 1.75 * fract(r.y + floor(t * 2.5 + r.x) * 0.37)) * (1.0 - 0.3 * (v - 0.5) * (v - 0.5) * 4.0);
			p = vec3(sin(yaw + b), 0.0, cos(yaw + b)) * radius - f * radius + vec3(0.0, y, 0.0) + jag(v, tick * 3.0 + id * 9.0, 10.0) * 0.2;
		} else if (kind == 1) {                   // a curtain of falling water, course by course
			b = (r.x - 0.5) * 1.75 + sin(v * 5.0 + t * 3.0 + r.y * 6.0) * 0.02;
			y = (1.0 - v) * 2.05 * (1.0 - 0.32 * (r.x - 0.5) * (r.x - 0.5) * 4.0);
			p = vec3(sin(yaw + b), 0.0, cos(yaw + b)) * radius - f * radius + vec3(0.0, y, 0.0);
		} else {
			b = (r.x - 0.5) * 1.7 + sin(v * 6.0 + a) * 0.16 * (0.4 + v);
			y = v * (1.45 + 0.6 * r.y) * (1.0 - 0.32 * (r.x - 0.5) * (r.x - 0.5) * 4.0);
			p = vec3(sin(yaw + b), 0.0, cos(yaw + b)) * radius - f * (radius - 0.05 * sin(v * 9.0 + a)) + vec3(0.0, y, 0.0);
		}
	} else if (mode == 6) {
		float b = a + v * (kind == 0 ? 2.2 : 3.6) + t * (kind == 0 ? 0.0 : 0.5);
		float y = (kind == 0 ? fract(r.y + floor(t * 3.0 + r.x) * 0.37) * 1.5 : v * 1.7);
		p = vec3(cos(b), 0.0, sin(b)) * radius * (0.8 + 0.15 * sin(v * 6.0 + a)) + vec3(0.0, 0.05 + y, 0.0);
		if (kind == 0) {
			p += jag(v, tick * 3.0 + id * 9.0, 7.0) * 0.16;
		}
	} else {
		// one strand lies across the way and rolls forward: the crest
		vec3 fs = normalize(vec3(side.x, 0.0, side.z) + vec3(0.0001));
		float go = clamp(t / max(flight, 0.01), 0.0, 1.15);
		float w = (v - 0.5) * 2.0;
		p = aim * (go - 0.05 * id - 0.10 * w * w) + fs * w * mix(0.6, 1.65, min(go, 1.0)) + vec3(0.0, 0.12, 0.0);
	}
	return p;
}

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float id = float(INSTANCE_ID);
	float v = UV.y;
	vec3 p = curve(v, r, id);
	vec3 q = curve(min(v + 0.02, 1.0), r, id) - curve(max(v - 0.02, 0.0), r, id);
	vec3 ax = normalize(q + vec3(0.0, 0.0001, 0.0));
	vec3 bx = normalize(abs(ax.y) > 0.95 ? cross(ax, vec3(1.0, 0.0, 0.0)) : cross(ax, vec3(0.0, 1.0, 0.0)));
	vec3 cx = cross(bx, ax);
	float ang = UV.x * 6.28318;
	float w = thick;
	float head = clamp(t / max(flight, 0.01), 0.0, 1.0);        // how far the thing has got
	float show = 1.0;
	float age = t - flight;
	if (kind == 0) {
		float tick = floor(t * 18.0 + r.w);
		w *= (id < 0.5 && mode == 0 ? 1.3 : 0.65) * (1.0 - 0.75 * v * (mode == 0 && id < 0.5 ? 0.3 : 1.0));
		show = step(h1(tick + id * 7.7), mode >= 4 ? 0.5 : 0.82);
		if (mode <= 3) {
			show *= step(v, mode == 0 ? head : 1.0) * step(mode == 1 ? flight : 0.0, t);
			show *= 1.0 - smoothstep(0.16, 0.42, mode == 0 || mode == 1 ? age : t - 0.55);
		}
	} else if (kind == 1) {
		if (mode == 0) {
			w *= (id > 0.5 ? 0.6 : 1.0) * (0.75 + 0.45 * vec3(sin(v * 21.0 - t * 30.0 + r.x * 6.0)).x);
			show = step(v, head) * smoothstep(head - 1.6 * (1.0 - smoothstep(0.0, 0.3, age)) , head, v + 0.65);
			show *= 1.0 - smoothstep(0.0, 0.22, age - v * 0.05);
		} else if (mode == 1) {
			w *= mix(1.5, 0.5, v) * (1.0 - smoothstep(0.25, 0.75, age)) * smoothstep(0.0, 0.05, age);
			show = step(0.0, age);
		} else if (mode == 2) {
			float on = t - r.w * 0.2;
			show = step(v, on * 3.2) * step(on * 3.2 - 1.9, v);
			w *= 0.7 + 1.1 * v;
		} else if (mode == 7) {
			float pro = 1.0 - pow(abs(v - 0.5) * 2.0, 3.0);
			w = radius * (0.5 - 0.10 * id) * pro * smoothstep(0.0, 0.2, head) * (1.0 - smoothstep(0.0, 0.5, age));
			show = step(id, 2.5);
		} else {
			w *= 0.8 + 0.4 * sin(v * 17.0 - t * 11.0 + r.x * 6.0);
		}
	} else {
		float grown = mode == 1 ? smoothstep(0.0, 0.45, age) : (mode == 0 ? head : (mode <= 3 ? smoothstep(0.0, 0.5, t - r.w * 0.1) : smoothstep(0.0, 0.9, t - r.w * 0.4)));
		w *= (1.0 - 0.85 * v) * (1.0 + 0.28 * sin(v * 46.0 + r.x * 9.0)) * step(v, grown + 0.001) * smoothstep(-0.02, 0.12, grown - v + 0.02);
		if (mode <= 3) {
			w *= 1.0 - smoothstep(1.2, 1.9, t - r.z * 0.3);
		}
	}
	if (spent_t >= 0.0) {
		w *= 1.0 + 1.2 * (1.0 - smoothstep(0.0, 0.25, t - spent_t));
		show *= 1.0 - smoothstep(0.15, 0.6, t - spent_t);
	}
	if (life >= 0.0) {
		show *= 1.0 - smoothstep(life - 0.5, life, t);
	}
	w *= show;
	vec3 nrm = bx * cos(ang) + cx * sin(ang);
	vec3 off = nrm * w;
	if (mode == 7) {
		// the roller's section: steep before, long behind, its lip thrown forward
		vec3 f = normalize(vec3(aim.x, 0.0, aim.z));
		float up = max(sin(ang), -0.25);
		float fw = cos(ang);
		off = vec3(0.0, up * w * (1.35 + 0.15 * sin(v * 23.0 + t * 9.0)), 0.0) + f * (fw * w * (fw > 0.0 ? 0.55 : 1.5) + max(up, 0.0) * w * 0.55);
		nrm = normalize(vec3(0.0, up, 0.0) + f * fw * (fw > 0.0 ? 1.4 : 0.5));
	}
	VERTEX = p + off;
	VERTEX.y = max(VERTEX.y, floor_y + 0.01);
	NORMAL = nrm;
	v_v = v;
	v_age = t;
	v_seed = r.x * 9.0 + id;
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	if (kind == 0) {
		ALBEDO = vec3(0.0);
		EMISSION = mix(c0 * boost * 1.5, c1 * boost, fres);
	} else if (kind == 1) {
		float n = sin(v_v * 38.0 - v_age * 19.0 + UV.x * 12.0 + v_seed) * 0.5 + 0.5;
		vec2 bend = NORMAL.xy * 0.045;
		vec3 behind = textureLod(screen_tex, SCREEN_UV - bend, 0.0).rgb;
		float foam = smoothstep(0.80, 0.95, n) * 0.55 + (mode == 7 ? smoothstep(0.55, 0.95, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz).y * (0.75 + 0.4 * n)) * 0.75 : 0.0);
		vec3 deep = mix(behind * mix(vec3(1.0), c1, 0.55), c1 * 0.8, 0.28 + 0.35 * fres);
		ALBEDO = mix(vec3(0.02), c0, foam);
		EMISSION = deep * (1.0 - foam) + c0 * (0.10 * fres + 0.10 * foam) * boost;
		ROUGHNESS = 0.06 + 0.5 * foam;
		SPECULAR = 0.6;
	} else {
		float band = 0.5 + 0.5 * sin(v_v * 90.0 + UV.x * 6.28 + v_seed);
		ALBEDO = mix(c2, c1, band * 0.6 + 0.25 * v_v) * 0.9;
		EMISSION = c0 * pow(clamp(v_v, 0.0, 1.0), 5.0) * 0.8 + c1 * fres * 0.35;      // the tips glow a sick green
		ROUGHNESS = 0.45;
	}
}
