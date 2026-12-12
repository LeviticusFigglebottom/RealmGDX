// Realm voxel cloud field, shared by the sky (drawing), terrain (cloud shadows) and later weather.
// Clouds are smooth cumulus shapes (a density field) built out of small voxels: the field is sampled
// at the centre of fine lattice cells (cloud_layer.z metres), so edges are crisp voxel steps while the
// overall forms stay soft and billowy. The lattice glides with the wind (cloud_offset).

global uniform vec4 wind;            // xy = direction (world x, z), z = strength (smoothed), w = distance the gust bands have travelled (m)
global uniform vec2 cloud_offset;    // wind-integrated drift of the lattice (metres)
global uniform float cloud_coverage; // 0 clear .. 1 overcast
global uniform vec3 cloud_layer;     // base altitude, top altitude, voxel size (metres)

float cl_hash(ivec3 p) {
	uvec3 q = uvec3(p) * uvec3(1597334673u, 3812015801u, 2798796415u);
	uint n = (q.x ^ q.y ^ q.z) * 1597334673u;
	n ^= n >> 15u;
	return float(n) * (1.0 / 4294967295.0);
}

float cl_noise(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(cl_hash(i), cl_hash(i + ivec3(1, 0, 0)), f.x);
	float b = mix(cl_hash(i + ivec3(0, 1, 0)), cl_hash(i + ivec3(1, 1, 0)), f.x);
	float c = mix(cl_hash(i + ivec3(0, 0, 1)), cl_hash(i + ivec3(1, 0, 1)), f.x);
	float d = mix(cl_hash(i + ivec3(0, 1, 1)), cl_hash(i + ivec3(1, 1, 1)), f.x);
	return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}

// Where clouds can stand at all (cheap, 2D): used to skip empty sky quickly.
float cl_patch(vec2 q) {
	return cl_noise(vec3(q.x * 0.0075, 0.0, q.y * 0.0075)) * 0.7 + cl_noise(vec3(q.x * 0.021, 5.3, q.y * 0.021)) * 0.3;
}

float cl_threshold() {
	return 1.0 - cloud_coverage * 0.62;
}

// Density at a lattice-local point (metres; y = height above the cloud base). > 0 is inside.
// Flat bases, domed and billowing tops: higher layers need a stronger patch to be filled.
float cl_density(vec3 p) {
	float thick = cloud_layer.y - cloud_layer.x;
	float hy = p.y / thick;
	if (hy < 0.0 || hy > 1.0) {
		return -1.0;
	}
	float pt = cl_patch(p.xz);
	float billow = cl_noise(p * 0.045) * 0.6 + cl_noise(p * 0.11 + 7.0) * 0.28 + cl_noise(p * 0.26 + 3.0) * 0.12;
	return pt + billow * 0.42 - cl_threshold() - 0.2 - hy * hy * 0.55 - 0.12 * (1.0 - smoothstep(0.0, 0.12, hy));
}

// Density at the centre of the voxel containing a lattice-local point.
float cl_voxel(vec3 p) {
	float cs = cloud_layer.z;
	return cl_density((floor(p / cs) + 0.5) * cs);
}

vec3 cl_local(vec3 wp) {
	return wp - vec3(cloud_offset.x, cloud_layer.x, cloud_offset.y);
}

// Fraction of sunlight that gets through the clouds to a world point (1 = clear).
float cloud_shadow(vec3 wp, vec3 to_sun) {
	if (to_sun.y < 0.02) {
		return 1.0;
	}
	float thick = cloud_layer.y - cloud_layer.x;
	float dens = 0.0;
	for (int k = 0; k < 3; k++) {
		float alt = cloud_layer.x + thick * (0.12 + 0.22 * float(k));
		vec3 p = wp + to_sun * ((alt - wp.y) / to_sun.y);
		dens += max(cl_voxel(cl_local(p)), 0.0);
	}
	return mix(1.0, 0.38, clamp(dens * 6.0, 0.0, 1.0));
}
