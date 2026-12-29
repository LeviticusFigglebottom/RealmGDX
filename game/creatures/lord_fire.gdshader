shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled, shadows_disabled;
// The fire a great beast breathes over the floor of its hall (LordFire, one draw). The node stands under the beast, +z the way it
// looks; every cube goes from its mouth down to the floor and along it as far as its own ray of the fan is open: what stands in
// the way holds it off, and there it climbs. INSTANCE_CUSTOM: four random numbers of the cube. Nothing is posed on the CPU.

const int RAYS = 24;
uniform float t = 0.0;                 // seconds since it opened its mouth
uniform float for_s = 2.5;             // so long it blows
uniform float half_fan = 0.52;         // radians to either side
uniform float far = 14.0;
uniform vec3 mouth = vec3(0.0, 2.0, 2.0);
uniform float reach[RAYS];             // metres from its middle to where each ray ends
uniform vec3 c0 : source_color = vec3(1.0, 0.93, 0.62);
uniform vec3 c1 : source_color = vec3(1.0, 0.66, 0.16);
uniform vec3 c2 : source_color = vec3(0.86, 0.22, 0.05);
uniform vec3 c3 : source_color = vec3(0.10, 0.07, 0.06);
uniform float boost = 2.6;

varying vec3 v_col;
varying float v_glow;

float h11(float p) { return fract(sin(p * 127.1) * 43758.5453); }

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float id = float(INSTANCE_ID);
	float puff;
	bool ember = r.w < 0.14;                                    // what is left on the floor, and goes out last
	float life = ember ? 1.5 + 1.3 * r.z : 0.62 + 0.42 * r.z;
	float round_ = floor((t + r.y * life) / life);
	float age = t + r.y * life - round_ * life;
	float born = t - age;
	puff = h11(id + round_);
	float a_n = fract(r.x + round_ * 0.618);
	float a = (a_n * 2.0 - 1.0) * half_fan;
	float at = a_n * float(RAYS - 1);
	int i = int(at);
	float open_m = i + 1 < RAYS ? min(reach[i], reach[i + 1]) : reach[i];
	float held = step(open_m, far - 0.3);
	float u = age / life;
	float go = 1.0 - pow(1.0 - clamp(ember ? u * 4.0 : u, 0.0, 1.0), 1.7);
	go *= ember ? 0.55 + 0.45 * r.z : 1.0;
	// its neck is long: the fire strikes the floor under its mouth and rolls on, and back under the neck too, all over the fan
	float lies = puff > 0.45 ? 1.0 : mix(0.22, 1.0, puff / 0.45);
	held *= step(0.99, lies);
	vec3 end_ = vec3(sin(a), 0.0, cos(a)) * open_m * lies;
	vec3 place = mix(mouth, vec3(end_.x, 0.0, end_.z), go);
	float drop = 1.0 - smoothstep(0.0, 0.42, go);
	place.y = mouth.y * drop;
	float s = mix(0.07, 0.19, sqrt(go)) * (0.45 + 1.1 * puff * puff);
	if (ember) {
		s = 0.045 + 0.05 * puff;
		place.y += s * 0.5;
	} else {
		place.y += (1.0 - drop) * (0.06 + 1.1 * r.z * r.z * go + 2.3 * u * u * u * puff);
		place.y += held * smoothstep(0.62, 1.0, go) * 1.9 * puff;               // against a stone it goes up
		place += vec3(sin(age * 9.0 + id), 0.35 * cos(age * 11.0 + id), cos(age * 8.0 + id * 1.7)) * 0.13 * go;
		s *= smoothstep(0.0, 0.06, u) * (1.0 - smoothstep(0.62, 1.0, u));
	}
	float alive = step(0.0, born) * step(born, for_s);
	s *= alive * (ember ? 1.0 - smoothstep(0.75, 1.0, u) : 1.0);

	vec3 way = normalize(vec3(end_.x - mouth.x, -mouth.y * drop * 1.6 + 0.9 * u, end_.z - mouth.z) + 0.001);
	vec3 bx = normalize(cross(way, vec3(0.0, 1.0, 0.02)));
	vec3 cx = cross(bx, way);
	float turn = id * 2.4 + age * 2.0 * (puff - 0.5);
	vec3 b2 = bx * cos(turn) + cx * sin(turn);
	vec3 c4 = cross(b2, way);
	float along = ember ? 1.0 : mix(3.4, 1.7, go);
	VERTEX = place + (b2 * VERTEX.x + c4 * VERTEX.z + way * VERTEX.y * along) * s;
	NORMAL = normalize(b2 * NORMAL.x + c4 * NORMAL.z + way * NORMAL.y);

	float heat = ember ? 0.42 + 0.5 * u : clamp(u * u * 0.8 + 0.34 * r.z + 0.10 * puff, 0.0, 1.0);
	heat = floor(heat * 7.0 + h11(id) * 0.9) / 7.0;                             // in steps, as the voxels' own shades are
	v_col = heat < 0.3 ? mix(c0, c1, heat / 0.3) : (heat < 0.68 ? mix(c1, c2, (heat - 0.3) / 0.38) : mix(c2, c3, (heat - 0.68) / 0.32));
	v_glow = boost * (1.0 - smoothstep(0.6, 1.0, heat));
}

void fragment() {
	ALBEDO = v_col * 0.4;
	EMISSION = v_col * v_glow;
	ROUGHNESS = 0.9;
}
