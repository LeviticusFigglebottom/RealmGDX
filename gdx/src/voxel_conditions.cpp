#include "voxel_conditions.h"
#include <godot_cpp/core/class_db.hpp>
#include <cmath>

using namespace godot;

void VoxelConditions::setup(const Ref<VoxelVolume> &v) {
	ERR_FAIL_COND(v.is_null());
	cell = 8;
	size = v->sky_size;
	size_t n = (size_t)size.x * size.y * size.z;
	wet.assign(n, 0.0f);
	exposure.assign(n, 0.0f);
	water.assign(n, 0.0f);
	for (int z = 0; z < size.z; z++)
		for (int y = 0; y < size.y; y++)
			for (int x = 0; x < size.x; x++) {
				float e = 1.0f;
				if (!v->sky.empty()) e = (float)v->sky[(size_t)(y * v->sky_size.z + z) * v->sky_size.x + x] / 255.0f;
				exposure[at(x, y, z)] = e;
			}
	images.clear();
	for (int z = 0; z < size.z; z++) images.push_back(Image::create(size.x, size.y, false, Image::FORMAT_R8));
	texture.instantiate();
	texture->create(Image::FORMAT_R8, size.x, size.y, size.z, false, images);
}

void VoxelConditions::set_water_levels(const PackedFloat32Array &levels, const Vector2i &ls) {
	ERR_FAIL_COND(levels.size() < (int64_t)ls.x * ls.y);
	const float *L = levels.ptr();
	int half = cell / 2;
	for (int cz = 0; cz < size.z; cz++)
		for (int cx = 0; cx < size.x; cx++) {
			float m = -1.0f;
			for (int wz = cell * cz - half; wz < cell * (cz + 1) + half; wz++)
				for (int wx = cell * cx - half; wx < (cx + 1) * cell + half; wx++)
					if (wx >= 0 && wz >= 0 && wx < ls.x && wz < ls.y) {
						float t = L[(size_t)ls.x * wz + wx];
						if (m <= t) m = t;
					}
			for (int cy = 0; cy < size.y; cy++) {
				float bottom = (float)(cell * cy), w = 0.0f;
				if (0.0f <= m) {
					if (m < bottom) { if (bottom - (float)cell <= m) w = 0.6f; }
					else w = 1.0f;
				}
				water[at(cx, cy, cz)] = w;
			}
		}
}

void VoxelConditions::set_rates(float a, float b, float c) {
	soak_rate = 1.0f / (a > 0.01f ? a : 0.01f);
	dry_shade_rate = 1.0f / (b > 0.01f ? b : 0.01f);
	dry_sun_rate = 1.0f / (c > 0.01f ? c : 0.01f);
}

void VoxelConditions::step(float dt, float rain, float sun, float wind) {
	float r = rain >= 0.0f ? (rain <= 1.0f ? rain : 1.0f) : 0.0f;
	float s = sun >= 0.0f ? (sun <= 1.0f ? sun : 1.0f) : 0.0f;
	float w = wind >= 0.0f ? (wind <= 2.0f ? wind : 2.0f) : 0.0f;
	for (int z = 0; z < size.z; z++)
		for (int x = 0; x < size.x; x++) {
			float wk = w * 0.8f;
			for (int y = 0; y < size.y; y++) {
				size_t i = at(x, y, z);
				float ex = exposure[i];
				float e = ex * 1.4f;
				if (!(e <= 1.0f)) e = 1.0f;
				float v = (wet[i] + e * r * soak_rate * dt) - (s * dry_sun_rate * ex + dry_shade_rate) * (wk + 1.0f) * (1.0f - r) * dt;
				if (y > 0) {
					float below = wet[at(x, y - 1, z)] * 0.5f;
					if (v < below) {
						float t = 1.0f;
						if (dt * 0.08f <= 1.0f) t = dt * 0.08f;
						v = v + (below - v) * t;
					}
				}
				float wa = water[i];
				if (v < wa) {
					float t = 1.0f;
					if (dt * 0.5f <= 1.0f) t = dt * 0.5f;
					v = v + (wa - v) * t;
				}
				wet[i] = v >= 0.0f ? (v <= 1.0f ? v : 1.0f) : 0.0f;
			}
		}
	if (texture.is_null()) return;
	for (int z = 0; z < size.z; z++) {
		PackedByteArray b;
		b.resize((int64_t)size.x * size.y);
		uint8_t *p = b.ptrw();
		for (int y = 0; y < size.y; y++)
			for (int x = 0; x < size.x; x++) p[y * size.x + x] = (uint8_t)(int)(wet[at(x, y, z)] * 255.0f + 0.5f);
		Ref<Image> im = images[z];
		im->set_data(size.x, size.y, false, Image::FORMAT_R8, b);
	}
	texture->update(images);
}

void VoxelConditions::add_wetness(const Vector3 &p, float radius, float amount) {
	float c = (float)cell;
	float cy = p.y / c, cx = p.x / c, cz = p.z / c;
	float r = radius / c;
	r = r > 0.5f ? r : 0.5f;
	int y0 = MAX((int)std::floor(cy - r), 0), z0 = MAX((int)std::floor(cz - r), 0), x0 = MAX((int)std::floor(cx - r), 0);
	int z1 = MIN((int)std::ceil(cz + r), size.z - 1), y1 = MIN((int)std::ceil(cy + r), size.y - 1), x1 = MIN((int)std::ceil(cx + r), size.x - 1);
	for (int z = z0; z <= z1; z++)
		for (int y = y0; y <= y1; y++) {
			float dy = cy - ((float)y + 0.5f), dz = cz - ((float)z + 0.5f);
			float dy2 = dy * dy, dz2 = dz * dz;
			for (int x = x0; x <= x1; x++) {
				float dx = cx - ((float)x + 0.5f);
				float d = std::sqrt(dx * dx + dy2 + dz2) / r;
				if (1.0f > d) {
					size_t i = at(x, y, z);
					float v = (1.0f - d) * amount + wet[i];
					wet[i] = 0.0f > v ? 0.0f : (1.0f < v ? 1.0f : v);
				}
			}
		}
}

float VoxelConditions::get_wetness(const Vector3 &p) const {
	if (wet.empty()) return 0.0f;
	float c = (float)cell;
	float fx = p.x / c - 0.5f, fy = p.y / c - 0.5f, fz = p.z / c - 0.5f;
	int ix = (int)std::floor(fx), iy = (int)std::floor(fy), iz = (int)std::floor(fz);
	fz = fz - (float)iz; fy = fy - (float)iy; fx = fx - (float)ix;
	float sum = 0.0f;
	for (int k = 0; k < 8; k++) {
		int bx = k & 1, by = (k >> 1) & 1, bz = (k >> 2) & 1;
		int x = CLAMP(ix + bx, 0, size.x - 1), y = CLAMP(iy + by, 0, size.y - 1), z = CLAMP(iz + bz, 0, size.z - 1);
		float wx = bx ? fx : 1.0f - fx, wy = by ? fy : 1.0f - fy, wz = bz ? fz : 1.0f - fz;
		sum = sum + wx * wet[at(x, y, z)] * wy * wz;
	}
	return sum;
}

void VoxelConditions::_bind_methods() {
	ClassDB::bind_method(D_METHOD("setup", "volume"), &VoxelConditions::setup);
	ClassDB::bind_method(D_METHOD("set_water_levels", "levels", "size"), &VoxelConditions::set_water_levels);
	ClassDB::bind_method(D_METHOD("step", "dt", "rain", "sun", "wind"), &VoxelConditions::step);
	ClassDB::bind_method(D_METHOD("set_rates", "soak_seconds", "dry_shade_seconds", "dry_sun_seconds"), &VoxelConditions::set_rates);
	ClassDB::bind_method(D_METHOD("add_wetness", "voxel", "radius", "amount"), &VoxelConditions::add_wetness);
	ClassDB::bind_method(D_METHOD("get_wetness", "voxel"), &VoxelConditions::get_wetness);
	ClassDB::bind_method(D_METHOD("get_size"), &VoxelConditions::get_size);
	ClassDB::bind_method(D_METHOD("get_cell"), &VoxelConditions::get_cell);
	ClassDB::bind_method(D_METHOD("get_texture"), &VoxelConditions::get_texture);
}
