// Shared by the weather particle shaders: where falling things land, from the voxel landing map
// (VoxelVolume.build_height_image, kept centred on the camera by RainFX), and a small RNG.
uniform sampler2D landing : filter_nearest, repeat_disable;  // R = landing height (voxels), G = 1 on water
uniform vec2 land_origin;      // world xz of texel (0, 0)'s corner
uniform float land_texel;      // metres per texel (one voxel column)
uniform float land_size;       // texels per side
uniform float voxel_scale;     // voxels -> metres
uniform vec3 center;           // the camera
uniform vec2 wind_push;        // world xz drift, m/s

float rnd(inout uint s) {
	s = s * 747796405u + 2891336453u;
	uint w = ((s >> ((s >> 28u) + 4u)) ^ s) * 277803737u;
	w = (w >> 22u) ^ w;
	return float(w) / 4294967295.0;
}

// World height something falling at p lands on; water = 1 if that is a water surface.
float land_at(vec2 xz, out float water) {
	vec2 uv = (xz - land_origin) / (land_texel * land_size);
	water = 0.0;
	if (uv.x <= 0.0 || uv.y <= 0.0 || uv.x >= 1.0 || uv.y >= 1.0) {
		return -100000.0;
	}
	vec2 h = texture(landing, uv).rg;
	water = h.g;
	return h.r * voxel_scale;
}

// A transform whose y axis runs along `dir` (falling drops point along their motion).
mat3 along(vec3 dir, float stretch) {
	vec3 y = normalize(dir);
	vec3 x = normalize(cross(y, abs(y.z) < 0.9 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0)));
	vec3 z = cross(x, y);
	return mat3(x, y * stretch, z);
}
