// MatterSim: 1:1 port of the reference module's cellular material simulation.
// Float expressions follow the reference's MSVC association order (see docs/SPEC.md "MatterSim").
#include <algorithm>
#include "matter_sim.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <godot_cpp/classes/time.hpp>
#include <godot_cpp/classes/mesh.hpp>
#include <godot_cpp/templates/sort_array.hpp>
#include <godot_cpp/classes/worker_thread_pool.hpp>
#include <cmath>
#include <cstring>
#include <limits>
#include <cstdlib>

using namespace godot;

static const int N6[6][3] = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } };
static const int H4[4][2] = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }; // (dx, dz)
static const float QUAD_UV[4][2] = { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } };
static const char *CAUSES[18] = { "none", "built", "painted", "melted", "froze", "boiled", "condensed", "burned", "smothered",
	"corroded", "sanctity", "soaked", "dried", "decayed", "shocked", "moved", "ignited", "shattered" };
// liquid faces: direction, then 4 corners
static const int LFACE[6][15] = {
	{ 1, 0, 0, 1, 0, 0, 1, 1, 0, 1, 1, 1, 1, 0, 1 },
	{ -1, 0, 0, 0, 0, 1, 0, 1, 1, 0, 1, 0, 0, 0, 0 },
	{ 0, 1, 0, 0, 1, 0, 0, 1, 1, 1, 1, 1, 1, 1, 0 },
	{ 0, -1, 0, 0, 0, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1 },
	{ 0, 0, 1, 1, 0, 1, 1, 1, 1, 0, 1, 1, 0, 0, 1 },
	{ 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 1, 0, 1, 0, 0 },
};

// Parallel checkerboard passes (as the reference): bricks in one pass are 2 apart, so their cell reads/writes
// (<= 5 cells across a face) never overlap. Shared side effects are made order-independent: awake raises are an
// atomic max, dirty/fluid flags an atomic store of 1, and power sources are collected per brick and appended
// in the serial brick order after the pass, so results stay bit-identical to the serial step.
static thread_local std::vector<uint32_t> *tl_sources = nullptr;

static inline uint32_t xs(uint32_t *s) {
	uint32_t v = *s;
	v ^= v << 13;
	v ^= v >> 17;
	v ^= v << 5;
	*s = v;
	return v;
}
static inline float rf(uint32_t *s) { return (float)(xs(s) & 0xffffff) / 16777216.0f; }
static inline uint32_t phash(int x, int y, int z) {
	uint32_t h = (uint32_t)z * 0x4f9ffb7u ^ (uint32_t)x * 0x466f45du ^ (uint32_t)y * 0x127409fu;
	h = (h >> 13 ^ h) * 0x5bd1e995u;
	return h >> 15 ^ h;
}

MatterSim::Mat::Mat() {
	spawn_temp = std::numeric_limits<float>::quiet_NaN();
	emit_temp = std::numeric_limits<float>::quiet_NaN();
	const float inf = std::numeric_limits<float>::infinity();
	melt = inf;
	freeze = -inf;
	boil = inf;
	condense = -inf;
	ignite = inf;
	glow_temp = inf;
}

void MatterSim::_wait() {
	// start_step runs the step synchronously (identical results); nothing to join.
	pending = false;
}

void MatterSim::_decode(uint32_t i, int &x, int &y, int &z) const {
	uint32_t sx = (uint32_t)size.x, sz = (uint32_t)size.z;
	x = (int)(i % sx);
	y = (int)(i / (sz * sx));
	z = (int)((i / sx) % sz);
}

void MatterSim::_wake(int x, int y, int z, uint8_t v) {
	int bxi = x >> 4, byi = y >> 4, bzi = z >> 4; // coordinates are never negative here
	auto raise = [&](int a, int b, int c) {
		if (a < 0 || b < 0 || c < 0 || a >= bx || b >= by || c >= bz) return;
		uint8_t *w = &awake[(b * bz + c) * bx + a];
		uint8_t cur = __atomic_load_n(w, __ATOMIC_RELAXED);
		while (cur < v && !__atomic_compare_exchange_n(w, &cur, v, true, __ATOMIC_RELAXED, __ATOMIC_RELAXED)) {
		}
	};
	raise(bxi, byi, bzi);
	if ((x & 15) == 0) raise(bxi - 1, byi, bzi);
	else if ((x & 15) == 15) raise(bxi + 1, byi, bzi);
	if ((y & 15) == 0) raise(bxi, byi - 1, bzi);
	else if ((y & 15) == 15) raise(bxi, byi + 1, bzi);
	if ((z & 15) == 0) raise(bxi, byi, bzi - 1);
	else if ((z & 15) == 15) raise(bxi, byi, bzi + 1);
}

void MatterSim::_mark_dirty(int x, int z) {
	if (fluid.empty()) return;
	__atomic_store_n(&dirty[(uint32_t)((z / chunk) * chunks.x + x / chunk)], (uint8_t)1, __ATOMIC_RELAXED);
}
void MatterSim::_mark_fluid(int x, int z) {
	if (fluid.empty()) return;
	__atomic_store_n(&fluid[(uint32_t)((z / chunk) * chunks.x + x / chunk)], (uint8_t)1, __ATOMIC_RELAXED);
}
void MatterSim::_set_target_voxel(int x, int y, int z, int id) {
	if (target) target->set_voxel(x, y, z, id);
}

void MatterSim::_refresh_shade(uint32_t i, int x, int y, int z) {
	const Mat &m = mats[cells[i]];
	uint8_t ns = 0;
	bool hot_set = false;
	if (m.phase == PHASE_SOLID || m.phase == PHASE_POWDER) {
		const PackedInt32Array &hs = hot_shades;  // const access: no copy-on-write from worker threads
		int64_t n = hs.size();
		uint8_t was_hot = flags[i] & 4;
		if (n > 0 && m.glow_temp - (was_hot ? 40.0f : 0.0f) <= temp[i]) {
			float over = temp[i] - m.glow_temp;
			int k = (int)(over / 160.0f);
			int64_t kk = k < 0 ? 0 : ((int64_t)k > n - 1 ? n - 1 : (int64_t)k);
			uint32_t ku = (uint32_t)kk;
			if (was_hot) {
				int cur = -1;
				for (int64_t j = 0; j < n; j++)
					if ((uint32_t)hs[j] == (uint32_t)shade[i]) cur = (int)j;
				if (cur >= 0) {
					int d = (int)ku - cur;
					if (d < 0) d = -d;
					if (d == 1) {
						int mx = cur < (int)ku ? (int)ku : cur;
						float res = over - (float)mx * 160.0f;
						if (std::fabs(res) < 25.0f) ku = (uint32_t)cur;
					}
				}
			}
			ns = (uint8_t)hs[(int64_t)ku];
			flags[i] |= 4;
			hot_set = true;
		} else {
			if (!(flags[i] & 4) && shade[i] != 0 && cause[i] == 1) {
				ns = shade[i];
			} else {
				int64_t sn = m.shades.size();
				ns = sn == 0 ? 0 : (uint8_t)m.shades[(int64_t)((uint64_t)phash(x, y, z) % (uint64_t)sn)];
			}
		}
	}
	if (!hot_set) flags[i] &= 0xfb;
	if (ns != shade[i]) {
		shade[i] = ns;
		_set_target_voxel(x, y, z, ns);
		_mark_dirty(x, z);
	}
}

void MatterSim::_set_cell(uint32_t i, int m, uint8_t c, bool keep) {
	int x, y, z;
	_decode(i, x, y, z);
	const Mat &old = mats[cells[i]];
	bool was_fluid = old.phase == PHASE_LIQUID || (old.phase == PHASE_GAS && cells[i] != 0);
	if (m < 0) m = 0;
	else if (m > mat_count - 1) m = mat_count - 1;
	const Mat &nm = mats[m];
	cells[i] = (uint8_t)m;
	cause[i] = c;
	flags[i] &= 2;
	if (nm.phase != PHASE_SOLID) flags[i] &= 0xfd;
	if (!keep || !std::isnan(nm.spawn_temp)) temp[i] = std::isnan(nm.spawn_temp) ? ambient : nm.spawn_temp;
	integ[i] = 0xff;
	if (nm.lifetime <= 0.0f) {
		life[i] = 0;
	} else {
		uint32_t h = phash(x, y, z + (int)tick);
		float v = (((float)(h & 0xff) / 255.0f) * 0.6f + 0.7f) * (nm.lifetime * 60.0f);
		if (65535.0f <= v) v = 65535.0f;
		life[i] = (uint16_t)(int)v;
	}
	fall[i] = 0;
	if (nm.phase == PHASE_GAS || nm.phase == PHASE_LIQUID) {
		soak[i] = 0;
		soaked_with[i] = 0;
	}
	if (0.0f < nm.power) {
		if (tl_sources) tl_sources->push_back(i);
		else sources.push_back(i);
	}
	bool is_fluid = nm.phase == PHASE_LIQUID || (nm.phase == PHASE_GAS && m != 0);
	if (was_fluid || is_fluid) _mark_fluid(x, z);
	_refresh_shade(i, x, y, z);
	_wake(x, y, z, 40);
}

void MatterSim::_swap(uint32_t a, uint32_t b, const int *pa, const int *pb) {
	std::swap(cells[a], cells[b]);
	std::swap(shade[a], shade[b]);
	std::swap(temp[a], temp[b]);
	std::swap(soak[a], soak[b]);
	std::swap(soaked_with[a], soaked_with[b]);
	std::swap(integ[a], integ[b]);
	std::swap(life[a], life[b]);
	std::swap(flags[a], flags[b]);
	std::swap(cause[a], cause[b]);
	std::swap(blame[a], blame[b]);
	std::swap(fall[a], fall[b]);
	uint8_t st = (uint8_t)(tick + tick / 255 + 1);
	stamp[a] = st;
	stamp[b] = st;
	if (shade[a] != 0 || shade[b] != 0) {
		if (target) {
			target->set_voxel(pa[0], pa[1], pa[2], shade[a]);
			target->set_voxel(pb[0], pb[1], pb[2], shade[b]);
		}
		_mark_dirty(pa[0], pa[2]);
		_mark_dirty(pb[0], pb[2]);
	}
	_mark_fluid(pa[0], pa[2]);
	_mark_fluid(pb[0], pb[2]);
	_wake(pa[0], pa[1], pa[2], 40);
	_wake(pb[0], pb[1], pb[2], 40);
}

float MatterSim::_conductance(uint32_t i) const {
	float c = mats[cells[i]].electric;
	if (soak[i] != 0) {
		float s = ((float)soak[i] / 255.0f) * mats[soaked_with[i]].electric;
		if (c <= s) c = s;
	}
	return c;
}

bool MatterSim::_move(int x, int y, int z, uint32_t i, uint32_t *rng) {
	const Mat &om = mats[cells[i]];
	const float od = om.density;
	const int own[3] = { x, y, z };
	auto can_enter = [&](int nx, int ny, int nz, int dir) -> bool {
		if (!inside(nx, ny, nz)) return false;
		uint32_t n = idx(nx, ny, nz);
		if (flags[n] & 2) return false;
		const Mat &t = mats[cells[n]];
		if (t.phase == PHASE_SOLID || t.phase == PHASE_POWDER) return false;
		if (cells[n] == cells[i]) return false;
		if (dir >= 0) {
			if (dir > 0) return od < t.density;
			if (om.phase == PHASE_GAS && t.phase == PHASE_GAS) return true;
		}
		return t.density < od;
	};
	auto is_liquid = [&](int nx, int ny, int nz) -> bool {
		return inside(nx, ny, nz) && mats[cells[idx(nx, ny, nz)]].phase == PHASE_LIQUID;
	};
	auto move_to = [&](int nx, int ny, int nz) {
		uint32_t n = idx(nx, ny, nz);
		const int p[3] = { nx, ny, nz };
		_swap(i, n, own, p);
		if (cause[n] == 1) cause[n] = 15;
	};
	if (om.phase == PHASE_POWDER || om.phase == PHASE_LIQUID) {
		int ny = y - 1;
		if (can_enter(x, ny, z, -1)) {
			uint32_t n1 = (uint32_t)fall[i] + 1;
			uint32_t lim = n1 < 4 ? n1 : 4;
			for (uint32_t k = 1; k < lim; k++) {
				if (!can_enter(x, ny - 1, z, -1)) break;
				ny--;
			}
			fall[i] = (uint8_t)lim;
			move_to(x, ny, z);
			return true;
		}
		fall[i] = 0;
		uint32_t r0 = xs(rng);
		if (om.phase == PHASE_LIQUID || rf(rng) < om.slide) {
			for (int k = 0; k < 4; k++) {
				int d = (int)((k + r0) & 3);
				int nx = x + H4[d][0], nz = z + H4[d][1];
				if (can_enter(nx, y - 1, nz, -1) && can_enter(nx, y, nz, 0)) {
					move_to(nx, y - 1, nz);
					return true;
				}
			}
		}
		if (om.phase == PHASE_LIQUID && om.viscosity <= rf(rng)) {
			bool up = is_liquid(x, y + 1, z);
			bool down = is_liquid(x, y - 1, z);
			int reach = 1 - (int)((1.0f - om.viscosity) * -3.0f);
			for (int t = 0; t < 4; t++) {
				int d = (int)((t + r0) & 3);
				int found = 0;
				bool drop = false;
				if (reach > 0) {
					for (int k = 1;; k++) {
						int nx = x + H4[d][0] * k, nz = z + H4[d][1] * k;
						if (!inside(nx, y, nz)) break;
						uint32_t n = idx(nx, y, nz);
						if (flags[n] & 2) break;
						const Mat &tm = mats[cells[n]];
						if (tm.phase == PHASE_SOLID || tm.phase == PHASE_POWDER) break;
						if (cells[n] == cells[i] || ((om.phase != PHASE_GAS || tm.phase != PHASE_GAS) && od <= tm.density)) break;
						found = k;
						if (inside(nx, y - 1, nz)) {
							uint32_t b = idx(nx, y - 1, nz);
							if (!(flags[b] & 2)) {
								const Mat &bm = mats[cells[b]];
								if (bm.phase != PHASE_SOLID && bm.phase != PHASE_POWDER && cells[b] != cells[i] && bm.density < od) {
									drop = true;
									break;
								}
							}
						}
						if (reach < k + 1) break;
					}
				}
				if (found != 0) {
					int nx = x + H4[d][0] * found, nz = z + H4[d][1] * found;
					if (drop || up || (down && !is_liquid(nx, y - 1, nz))) {
						move_to(nx, y, nz);
						return true;
					}
				}
			}
			return false;
		}
	} else if (om.phase == PHASE_GAS) {
		float r = rf(rng);
		if (r < 0.75f) {
			int dy = od < mats[0].density ? 1 : -1;
			if (can_enter(x, y + dy, z, dy)) {
				move_to(x, y + dy, z);
				return true;
			}
			uint32_t h = xs(rng) & 3;
			if (can_enter(x + H4[h][0], y + dy, z + H4[h][1], dy)) {
				move_to(x + H4[h][0], y + dy, z + H4[h][1]);
				return true;
			}
		}
		float thr = om.lifetime <= 0.0f ? 0.93f : 0.45f;
		if (thr < r) {
			uint32_t h = xs(rng) & 3;
			if (can_enter(x + H4[h][0], y, z + H4[h][1], 0)) {
				move_to(x + H4[h][0], y, z + H4[h][1]);
				return true;
			}
		}
	}
	return false;
}

void MatterSim::_update_cell(int x, int y, int z, uint32_t *rng, uint8_t *active) {
	const uint32_t i = idx(x, y, z);
	const uint8_t st = (uint8_t)(tick % 255 + 1);
	const Mat &m = mats[cells[i]];
	const uint8_t self_id = cells[i];
	float maxdT = 0.0f;
	for (int k = 0; k < 6; k += 2) {
		int nx = x + N6[k][0], ny = y + N6[k][1], nz = z + N6[k][2];
		if (!inside(nx, ny, nz)) continue;
		uint32_t n = idx(nx, ny, nz);
		float dT = temp[n] - temp[i];
		if (!(0.05f <= std::fabs(dT))) continue;
		const Mat &mn = mats[cells[n]];
		float kc = m.conductivity;
		if (mn.conductivity <= kc) kc = mn.conductivity;
		float k16 = kc * 0.16f;
		if (!(0.0f < k16)) continue;
		float cn = mn.heat_capacity, c = m.heat_capacity;
		float q = ((cn * c) / (cn + c)) * (k16 * dT);
		temp[i] = q / c + temp[i];
		temp[n] = temp[n] - q / cn;
		float a = std::fabs(dT);
		if (maxdT <= a) maxdT = a;
		if (0.3f < std::fabs(q / cn)) _wake(nx, ny, nz, 40);
		if (0.1f < std::fabs(q / c)) *active = 1;
	}

	if (self_id == 0) {
		float d = temp[i] - ambient;
		if (y == size.y - 1) {
			temp[i] = ambient;
		} else if (0.5f < std::fabs(d)) {
			temp[i] = temp[i] - d * 0.02f;
			*active = (*active != 0 || 4.0f < std::fabs(d)) ? 1 : 0;
			if (3.0f < d && y + 1 < size.y) {
				uint32_t u = idx(x, y + 1, z);
				if (cells[u] == 0) {
					float lim = temp[i] - 2.0f;
					if (temp[u] < lim && rf(rng) < 0.5f) std::swap(temp[i], temp[u]);
				}
			}
		}
		if (charge[i] != 0) *active = 1;
		return;
	}

	if (stamp[i] == st && 1 < tick) {
		*active = 1;
		return;
	}
	if (!std::isnan(m.emit_temp)) {
		temp[i] = (m.emit_temp - temp[i]) * 0.25f + temp[i];
		*active = 1;
	}
	if (soak[i] != 0) {
		const Mat &s = mats[soaked_with[i]];
		if (s.boil < temp[i]) {
			int v = (int)soak[i] - 12;
			soak[i] = v > 0 ? (uint8_t)v : 0;
			temp[i] = s.boil;
			*active = 1;
			if (s.boil_into >= 0 && rf(rng) < 0.25f) {
				int d = (int)(xs(rng) % 6);
				int nx = x + N6[d][0], ny = y + N6[d][1], nz = z + N6[d][2];
				if (inside(nx, ny, nz) && cells[idx(nx, ny, nz)] == 0) {
					_set_cell(idx(nx, ny, nz), s.boil_into, 5, true);
					temp[idx(nx, ny, nz)] = s.boil + 5.0f;
					blame[idx(nx, ny, nz)] = blame[i];
				}
			}
			if (soak[i] == 0) {
				soaked_with[i] = 0;
				cause[i] = 12;
			}
		}
	}
	// phase transitions
	{
		int into = -1;
		uint8_t why = 0;
		if (!(temp[i] < m.melt) && m.melt_into >= 0) {
			into = m.melt_into;
			why = 3;
		} else if (!(m.freeze < temp[i]) && m.freeze_into >= 0 && rf(rng) < 0.2f) {
			into = m.freeze_into;
			why = 4;
		} else {
			if (m.boil <= temp[i] && m.boil_into >= 0) {
				float p = (temp[i] - m.boil) / 30.0f;
				float pp = 0.04f;
				if (0.04f <= p) pp = p <= 1.0f ? p : 1.0f;
				if (rf(rng) < pp) {
					into = m.boil_into;
					why = 5;
				} else {
					temp[i] = (temp[i] - m.boil) * 0.6f + m.boil;
					*active = 1;
				}
			}
			if (why == 0) {
				if (!(m.condense < temp[i]) && m.condense_into >= 0 && rf(rng) < 0.05f) {
					into = m.condense_into;
					why = 6;
				} else if (0.0f < m.brittle && !(maxdT <= (1.0f - m.brittle) * 400.0f) && m.shatter_into >= 0 && rf(rng) < 0.1f) {
					into = m.shatter_into;
					why = 17;
				}
			}
		}
		if (why != 0) {
			_set_cell(i, into, why, true);
			*active = 1;
			return;
		}
	}
	// burning
	{
		bool soakfuel = false;
		const Mat *s = nullptr;
		float ign = m.ignite;
		if (soak[i] != 0) {
			s = &mats[soaked_with[i]];
			if (0.0f < s->fuel) {
				soakfuel = true;
				if (s->ignite <= ign) ign = s->ignite;
			}
		}
		if (0.0f < m.fuel || soakfuel) {
			int list[6];
			uint32_t cnt = 0;
			for (int d = 0; d < 6; d++) {
				int nx = x + N6[d][0], ny = y + N6[d][1], nz = z + N6[d][2];
				if (!inside(nx, ny, nz)) continue;
				const Mat &nm = mats[cells[idx(nx, ny, nz)]];
				if (0.0f < nm.oxidizer && nm.phase == PHASE_GAS) list[cnt++] = d;
			}
			if (!(flags[i] & 1)) {
				if (ign <= temp[i] && 0 < (int)cnt) {
					flags[i] |= 1;
					cause[i] = 16;
					{
						uint8_t hb = _hot_blame(x, y, z);
						if (hb != 0) blame[i] = hb;
					}
					float f2 = soakfuel ? 2.0f : 0.0f;
					float fm = m.fuel > f2 ? m.fuel : f2;
					fm = fm * 60.0f;
					float v = (rf(rng) * 0.6f + 0.7f) * fm + 1.0f;
					if (65535.0f <= v) v = 65535.0f;
					life[i] = (uint16_t)(int)v;
					*active = 1;
				}
			} else if (cnt == 0) {
				flags[i] &= 0xfe;
				cause[i] = 8;
				*active = 1;
			} else {
				float sb = soakfuel ? s->burn_temp : 0.0f;
				float bt = m.burn_temp;
				if (bt <= sb) bt = sb;
				float T = temp[i];
				if (T <= bt) T = bt;
				temp[i] = T;
				*active = 1;
				if (soakfuel && rf(rng) < 0.1f) {
					int v = (int)soak[i] - 8;
					soak[i] = v > 0 ? (uint8_t)v : 0;
				}
				int flame = m.flame;
				if (flame < 0) flame = soakfuel ? s->flame : -1;
				int smoke = m.smoke;
				if (smoke < 0) smoke = soakfuel ? s->smoke : -1;
				if (rf(rng) < 0.3f) {
					uint32_t r = xs(rng);
					int d = list[r % cnt];
					uint32_t n = idx(x + N6[d][0], y + N6[d][1], z + N6[d][2]);
					if (cells[n] == 0) {
						bool skip = false;
						if (smoke < 0 || (flame >= 0 && m.smoke_rate <= rf(rng))) {
							if (flame < 0) skip = true;
							else _set_cell(n, flame, 7, true);
						} else {
							_set_cell(n, smoke, 7, true);
							bt = bt * 0.5f;
						}
						if (!skip) blame[n] = blame[i];
						if (!skip) {
							float Tn = temp[n];
							if (Tn <= bt) Tn = bt;
							temp[n] = Tn;
						}
					}
				}
				if (life[i] != 0) life[i]--;
				if (life[i] == 0) {
					flags[i] &= 0xfe;
					if (m.fuel <= 0.0f) {
						soak[i] = 0;
						soaked_with[i] = 0;
						cause[i] = 7;
					} else {
						_set_cell(i, m.burn_into, 7, true);
					}
					return;
				}
			}
		}
	}
	// corrosion / sanctity
	if (0.0f < m.corrosive || m.sanctity != 0.0f) {
		int d = (int)(xs(rng) % 6);
		int nx = x + N6[d][0], ny = y + N6[d][1], nz = z + N6[d][2];
		if (inside(nx, ny, nz)) {
			uint32_t n = idx(nx, ny, nz);
			if (cells[n] != 0 && cells[n] != cells[i] && mats[cells[n]].phase != PHASE_GAS) {
				const Mat &nm = mats[cells[n]];
				uint8_t cz = 9;
				float amt = 0.0f;
				if (nm.resist < m.corrosive) amt = (m.corrosive - nm.resist) + 0.0f;
				float prod = m.sanctity * nm.sanctity;
				if (prod < 0.0f) {
					amt = amt + std::fabs(prod) * 1.5f;
					cz = 10;
				}
				if (0.0f < amt && rf(rng) < amt * 0.6f) {
					float h = nm.hardness > 0.05f ? nm.hardness : 0.05f;
					int dmg = (int)((amt * 40.0f) / h);
					if (dmg < 1) dmg = 1;
					*active = 1;
					_wake(nx, ny, nz, 40);
					int corrode_into = nm.corrode_into;
					if (dmg < (int)integ[n]) {
						integ[n] = (uint8_t)(integ[n] - dmg);
						cause[n] = cz;
					} else {
						_set_cell(n, corrode_into, cz, true);
					}
					if (blame[i] != 0) blame[n] = blame[i];
					if (m.fumes >= 0 && rf(rng) < 0.35f) {
						for (int t = 0; t < 3; t++) {
							int e = (int)(xs(rng) % 6);
							int fx = x + N6[e][0], fy = y + N6[e][1], fz = z + N6[e][2];
							if (inside(fx, fy, fz) && cells[idx(fx, fy, fz)] == 0) {
								_set_cell(idx(fx, fy, fz), m.fumes, cz, true);
								blame[idx(fx, fy, fz)] = blame[i];
								break;
							}
						}
					}
					uint8_t cost = cz == 10 ? 30 : 10;
					if (integ[i] <= cost) {
						_set_cell(i, m.spent_into < 0 ? 0 : m.spent_into, cz, true);
						return;
					}
					integ[i] = (uint8_t)(integ[i] - cost);
				}
			}
		}
	}
	// porosity: absorb liquid, wick to porous neighbours
	if (0.0f < m.porosity) {
		uint32_t r = xs(rng);
		int cap = (int)(m.porosity * 255.0f);
		int d = (int)(r % 6);
		int nx = x + N6[d][0], ny = y + N6[d][1], nz = z + N6[d][2];
		if (inside(nx, ny, nz)) {
			uint32_t n = idx(nx, ny, nz);
			const Mat &nm = mats[cells[n]];
			bool wick = true;
			if (nm.phase == PHASE_LIQUID) {
				if (soak[i] != 0 && soaked_with[i] != cells[n]) {
					// mismatched liquid: fall through to wicking
				} else if (95 < cap - (int)soak[i] && rf(rng) < 0.15f) {
					soaked_with[i] = cells[n];
					int v = (int)soak[i] + 160;
					soak[i] = (uint8_t)(cap < v ? cap : v);
					cause[i] = 11;
					if (blame[n] != 0) blame[i] = blame[n];
					_set_cell(n, 0, 11, true);
					*active = 1;
					wick = false;
				}
			}
			if (wick && 32 < soak[i] && 0.0f < nm.porosity && (soak[n] == 0 || soaked_with[n] == soaked_with[i])) {
				if ((uint32_t)soak[n] + 16 < (uint32_t)soak[i] && rf(rng) < 0.2f) {
					int give = (int)(nm.porosity * 255.0f) - (int)soak[n];
					int half = ((int)soak[i] - (int)soak[n]) / 2;
					if (half < give) give = half;
					if (0 < give) {
						soaked_with[n] = soaked_with[i];
						soak[n] = (uint8_t)(soak[n] + give);
						soak[i] = (uint8_t)(soak[i] - give);
						cause[n] = 11;
						if (blame[i] != 0) blame[n] = blame[i];
						_wake(nx, ny, nz, 40);
						*active = 1;
					}
				}
			}
		}
	}
	if (0.0f < m.lifetime) {
		if (life[i] != 0) life[i]--;
		*active = 1;
		if (life[i] == 0) {
			_set_cell(i, m.decay_into, 13, true);
			return;
		}
	}
	if (charge[i] != 0) {
		float hc = m.heat_capacity > 0.05f ? m.heat_capacity : 0.05f;
		float c = _conductance(i);
		temp[i] = (((float)charge[i] * (1.0f - c)) * 0.03f) / hc + temp[i];
		*active = 1;
	}
	if (mats[cells[i]].phase != PHASE_SOLID && !(flags[i] & 2)) {
		if (_move(x, y, z, i, rng)) {
			*active = 1;
			return;
		}
	}
	if (m.phase == PHASE_SOLID || m.phase == PHASE_POWDER) {
		if (temp[i] < m.glow_temp && !(flags[i] & 4)) return;
		_refresh_shade(i, x, y, z);
	}
}

void MatterSim::_update_brick(int bxi, int byi, int bzi, uint32_t seed) {
	uint32_t rng = seed | 1;
	int x0 = bxi * 16, y0 = byi * 16, z0 = bzi * 16;
	int x1 = x0 + 16 < size.x ? x0 + 16 : size.x;
	int y1 = y0 + 16 < size.y ? y0 + 16 : size.y;
	int z1 = z0 + 16 < size.z ? z0 + 16 : size.z;
	bool odd = tick & 1;
	uint8_t any = 0;
	uint32_t b = (uint32_t)((byi * bz + bzi) * bx + bxi);
	BrickLight L = { 0, 0, 0, 0, 0, 0, 0, 0 };
	for (int y = y0; y < y1; y++)
		for (int z = z0; z < z1; z++)
			for (int k = 0; k < x1 - x0; k++) {
				int x = odd ? (x1 - k) - 1 : x0 + k;
				uint8_t act = 0;
				_update_cell(x, y, z, &rng, &act);
				uint32_t i = idx(x, y, z);
				if (act && !any) busy[b] = (uint8_t)(cells[i] + 1);
				any |= act;
				const Mat &mm = mats[cells[i]];
				float w = 0.6f;
				bool add = false;
				if (mm.emission <= 0.0f) {
					if (flags[i] & 5) add = true;
				} else if (0.0f < mm.emission) {
					w = mm.emission;
					add = true;
				}
				if (!add) continue;
				float bf = (flags[i] & 1) ? 900.0f : 0.0f;
				float t = temp[i];
				if (t <= bf) t = bf;
				float g = (t - 400.0f) / 900.0f;
				float gg = 0.0f;
				if (0.0f <= g) gg = g <= 1.0f ? g : 1.0f;
				float cr, cg, cb, ca;
				if (mm.emission <= 0.0f || mm.phase == PHASE_GAS) {
					cr = 1.0f;
					cg = gg * 0.4f + 0.35f;
					cb = gg * 0.3f * gg + 0.1f;
					ca = 1.0f;
				} else {
					cr = mm.color.r;
					cg = mm.color.g;
					cb = mm.color.b;
					ca = mm.color.a;
				}
				L.px = L.px + ((float)x + 0.5f) * w;
				L.py = L.py + ((float)y + 0.5f) * w;
				L.pz = L.pz + ((float)z + 0.5f) * w;
				L.r = L.r + cr * w;
				L.g = L.g + cg * w;
				L.b = L.b + cb * w;
				L.a = L.a + ca * w;
				L.w = L.w + w;
			}
	lights[b] = L;
	if (any) {
		awake[b] = 40;
	} else {
		busy[b] = 0;
		awake[b] = awake[b] ? (uint8_t)(awake[b] - 1) : 0;
	}
}

void MatterSim::_solve_charge(float dt) {
	for (uint32_t e : energized) {
		charge[e] = 0;
		flags[e] &= 0xf7;
	}
	energized.clear();
	arcs.clear();
	struct Seed { uint32_t i; uint8_t l; uint8_t b; };
	std::vector<Seed> seeds;
	{
		size_t w = 0;
		for (size_t k = 0; k < sources.size(); k++) {
			uint32_t s = sources[k];
			float p = mats[cells[s]].power;
			if (0.0f < p) {
				sources[w++] = s;
				int l = (int)p;
				if (l < 1) l = 1;
				else if (l > 255) l = 255;
				seeds.push_back({ s, (uint8_t)l, blame[s] });
			}
		}
		sources.resize(w);
	}
	uint32_t rng = tick * 0x2c9277b5u + 1;
	size_t di = 0;
	while (di < discharges.size()) {
		Discharge &D = discharges[di];
		D.time = D.time - dt;
		if (!(0.0f < D.time)) {
			if (di < discharges.size() - 1) discharges[di] = discharges.back();
			discharges.pop_back();
			continue;
		}
		int px = D.pos.x, py = D.pos.y, pz = D.pos.z;
		uint32_t best = 0xffffffffu;
		float bs = 1e9f;
		for (int t = 0; t < 48; t++) {
			uint32_t r1 = xs(&rng), r2 = xs(&rng), r3 = xs(&rng);
			int cz = (int)(r1 % 13) - 6 + pz;
			int cy = (int)(r2 % 13) - 6 + py;
			int cx = (int)(r3 % 13) - 6 + px;
			if (!inside(cx, cy, cz)) continue;
			uint32_t c = idx(cx, cy, cz);
			float cd = _conductance(c);
			if (cd < 0.05f) continue;
			float fx = (float)(cx - px), fy = (float)(cy - py), fz = (float)(cz - pz);
			float len = std::sqrt(fx * fx + fy * fy + fz * fz);
			float sc = len - cd * 4.0f;
			if (sc < bs) {
				bs = sc;
				best = c;
			}
		}
		if (best == 0xffffffffu) {
			if (inside(px, py, pz)) {
				uint32_t c = idx(px, py, pz);
				temp[c] = D.power * 2.0f + temp[c];
				if (D.blame != 0) blame[c] = D.blame;
				_wake(px, py, pz, 40);
			}
		} else {
			int l = (int)D.power;
			if (l < 1) l = 1;
			else if (l > 255) l = 255;
			seeds.push_back({ best, (uint8_t)l, D.blame });
			arcs.push_back(Vector3((float)px + 0.5f, (float)py + 0.5f, (float)pz + 0.5f));
			int qx, qy, qz;
			_decode(best, qx, qy, qz);
			arcs.push_back(Vector3((float)qx + 0.5f, (float)qy + 0.5f, (float)qz + 0.5f));
		}
		di++;
	}
	if (seeds.empty()) {
		stat_energized = 0;
		return;
	}
	std::vector<uint32_t> bucket[256];
	for (const Seed &s : seeds) {
		if (charge[s.i] < s.l) {
			charge[s.i] = s.l;
			if (s.b != 0) blame[s.i] = s.b;
			bucket[s.l].push_back(s.i);
		}
	}
	for (int L = 255; L > 0; L--) {
		if (249999 < energized.size()) break;
		std::vector<uint32_t> &bk = bucket[L];
		for (size_t k = 0; k < bk.size(); k++) {
			if (249999 < energized.size()) break;
			uint32_t c = bk[k];
			if (charge[c] != L || (flags[c] & 8)) continue;
			flags[c] |= 8;
			energized.push_back(c);
			int x, y, z;
			_decode(c, x, y, z);
			_wake(x, y, z, 10);
			for (int d = 0; d < 6; d++) {
				int nx = x + N6[d][0], ny = y + N6[d][1], nz = z + N6[d][2];
				if (!inside(nx, ny, nz)) continue;
				uint32_t n = idx(nx, ny, nz);
				float cd = _conductance(n);
				if (!(0.05f <= cd)) continue;
				int nl = L - (int)((1.0f - cd) * 22.0f) - 1;
				if ((int)charge[n] < nl) {
					charge[n] = (uint8_t)nl;
					if (blame[c] != 0) blame[n] = blame[c];
					bucket[nl].push_back(n);
				}
			}
			if (L >= 141) {
				xs(&rng);
				if ((rng & 0xf) == 0) {
					int k2 = 2;
					int d = (int)(xs(&rng) % 6);
					while (true) {
						int qx = k2 * N6[d][0] + x, qy = k2 * N6[d][1] + y, qz = k2 * N6[d][2] + z;
						if (!inside(qx, qy, qz)) break;
						uint32_t q = idx(qx, qy, qz);
						float cd = _conductance(q);
						if (0.3f <= cd) {
							int nl = L + k2 * -30;
							if ((int)charge[q] < nl) {
								charge[q] = (uint8_t)nl;
								if (blame[c] != 0) blame[q] = blame[c];
								bucket[nl].push_back(q);
								arcs.push_back(Vector3((float)x + 0.5f, (float)y + 0.5f, (float)z + 0.5f));
								arcs.push_back(Vector3((float)qx + 0.5f, (float)qy + 0.5f, (float)qz + 0.5f));
							}
							break;
						}
						if (mats[cells[q]].phase != PHASE_GAS) break;
						k2++;
						if (4 < k2) break;
					}
				}
			}
			if (L > 60) {
				uint32_t r = xs(&rng);
				if (r % 90 == 0) {
					int d = (int)(xs(&rng) % 6);
					int nx = x + N6[d][0], ny = y + N6[d][1], nz = z + N6[d][2];
					if (inside(nx, ny, nz) && cells[idx(nx, ny, nz)] == 0) {
						Vector3 p0((float)N6[d][0] * 0.5f + (float)x + 0.5f, (float)N6[d][1] * 0.5f + (float)y + 0.5f, (float)N6[d][2] * 0.5f + (float)z + 0.5f);
						arcs.push_back(p0);
						uint32_t r1 = xs(&rng), r2 = xs(&rng), r3 = xs(&rng);
						float f1 = (float)(r1 & 0xffffff) / 16777216.0f, f2 = (float)(r2 & 0xffffff) / 16777216.0f, f3 = (float)(r3 & 0xffffff) / 16777216.0f;
						Vector3 p1((float)N6[d][0] * 1.5f + (f3 - 0.5f) * 3.0f + p0.x,
								(float)N6[d][1] * 1.5f + (f2 - 0.5f) * 3.0f + p0.y,
								(float)N6[d][2] * 1.5f + (f1 - 0.5f) * 3.0f + p0.z);
						arcs.push_back(p1);
					}
				}
			}
		}
		bk.clear();
	}
	for (uint32_t e : energized) {
		int x, y, z;
		_decode(e, x, y, z);
		if (mats[cells[e]].phase == PHASE_LIQUID && (tick & 15) == 0 && !fluid.empty()) _mark_fluid(x, z);
		if (cause[e] == 1) cause[e] = 14;
	}
	stat_energized = (int)energized.size();
}

void MatterSim::_tick() {
	ERR_FAIL_COND_MSG(count == 0, "MatterSim: call create() first.");
	uint64_t t0 = Time::get_singleton()->get_ticks_usec();
	tick++;
	_solve_charge(1.0f / step_rate);
	float fr = focus_radius / 16.0f, fz = focus.z / 16.0f, fy = focus.y / 16.0f, fx = focus.x / 16.0f;
	int awake_n = 0, stepped = 0;
	std::vector<Vector3i> list;
	for (int pass = 0; pass < 8; pass++) {
		list.clear();
		uint32_t ps = (uint32_t)pass * 0x9e37u + tick * 0x9E3779B1u;
		for (int y = pass & 1; y < by; y += 2)
			for (int z = (pass >> 1) & 1; z < bz; z += 2)
				for (int x = (pass >> 2) & 1; x < bx; x += 2) {
					if (!awake[(y * bz + z) * bx + x]) continue;
					awake_n++;
					float dz = fz - ((float)z + 0.5f);
					float dx = fx - ((float)x + 0.5f);
					float dy = fy - ((float)y + 0.5f);
					float d = std::sqrt(dx * dx + dy * dy + dz * dz);
					if (!focus_points.empty()) {
						d = 1e30f;
						for (const Vector3 &f : focus_points) {
							float ex = f.x / 16.0f - ((float)x + 0.5f), ey = f.y / 16.0f - ((float)y + 0.5f), ez = f.z / 16.0f - ((float)z + 0.5f);
							float e = std::sqrt(ex * ex + ey * ey + ez * ez);
							if (e < d) d = e;
						}
					}
					if (d <= fr + 1.0f) list.push_back(Vector3i(x, y, z));
				}
		static const bool serial = getenv("REALM_MATTER_SERIAL") != nullptr;  // A/B switch for perf runs
		WorkerThreadPool *wtp = (!serial && list.size() >= 4) ? WorkerThreadPool::get_singleton() : nullptr;
		if (wtp) {
			struct PassCtx {
				MatterSim *sim;
				const std::vector<Vector3i> *list;
				std::vector<std::vector<uint32_t>> *src;
				uint32_t ps;
				static void run(void *ud, uint32_t k) {
					PassCtx *c = (PassCtx *)ud;
					const Vector3i &b = (*c->list)[k];
					tl_sources = &(*c->src)[k];
					c->sim->_update_brick(b.x, b.y, b.z, ((uint32_t)k * 0x85EBCA77u + 1) ^ c->ps);
					tl_sources = nullptr;
				}
			};
			if (pass_sources.size() < list.size()) pass_sources.resize(list.size());
			for (size_t k = 0; k < list.size(); k++) pass_sources[k].clear();
			PassCtx ctx{ this, &list, &pass_sources, ps };
			WorkerThreadPool::GroupID g = wtp->add_native_group_task(&PassCtx::run, &ctx, (int)list.size(), -1, true, "MatterSim pass");
			wtp->wait_for_group_task_completion(g);
			for (size_t k = 0; k < list.size(); k++) sources.insert(sources.end(), pass_sources[k].begin(), pass_sources[k].end());
		} else {
			for (size_t k = 0; k < list.size(); k++)
				_update_brick(list[k].x, list[k].y, list[k].z, ((uint32_t)k * 0x85EBCA77u + 1) ^ ps);
		}
		stepped += (int)list.size();
	}
	stat_stepped = stepped;
	stat_awake = awake_n;
	stat_ms = (float)(Time::get_singleton()->get_ticks_usec() - t0) / 1000.0f;
}

// ---------------------------------------------------------------- API

void MatterSim::create(const Vector3i &p_size, float p_voxel_size) {
	_wait();
	ERR_FAIL_COND_MSG(p_size.x < 1 || p_size.y < 1 || p_size.z < 1, "MatterSim: size must be positive.");
	size = p_size;
	voxel_size = p_voxel_size;
	count = (uint32_t)(size.x * size.y * size.z);
	bx = (size.x + 15) >> 4;
	by = (size.y + 15) >> 4;
	bz = (size.z + 15) >> 4;
	cells.assign(count, 0);
	shade.assign(count, 0);
	temp.assign(count, ambient);
	soak.assign(count, 0);
	soaked_with.assign(count, 0);
	integ.assign(count, 0xff);
	life.assign(count, 0);
	flags.assign(count, 0);
	cause.assign(count, 0);
	blame.assign(count, 0);
	charge.assign(count, 0);
	fall.assign(count, 0);
	stamp.assign(count, 0);
	uint32_t nb = (uint32_t)(bx * by * bz);
	awake.assign(nb, 60);
	brick_aux.assign(nb, 0);
	busy.assign(nb, 0);
	lights.assign(nb, BrickLight{ 0, 0, 0, 0, 0, 0, 0, 0 });
	sources.clear();
	focus = Vector3(size) * 0.5f;
}

void MatterSim::set_ambient(float c) {
	_wait();
	ambient = c;
}

int MatterSim::_resolve(const Dictionary &d, const char *key) {
	Variant v = d.get(key, Variant());
	if (v.get_type() == Variant::STRING || v.get_type() == Variant::STRING_NAME) {
		String s = v;
		if (s.is_empty() || s == "none") return -1;
		for (int k = 0; k < mat_count; k++)
			if (mats[k].name == s) return k;
		ERR_FAIL_V_MSG(-1, "Parameter \"id\" is null.");
	}
	if (v.get_type() == Variant::INT) return (int)v;
	return -1;
}

int MatterSim::define_material(const Dictionary &d) {
	_wait();
	ERR_FAIL_COND_V_MSG(mat_count > 255, -1, "MatterSim: too many materials.");
	int id = mat_count++;
	Mat &m = mats[id];
	m = Mat();
	m.name = d.get("name", vformat("material_%d", id));
	String ph = d.get("phase", "solid");
	m.phase = ph == "powder" ? 1 : (ph == "liquid" ? 2 : (ph == "gas" ? 3 : 0));
#define RD(key, field) \
	if (d.has(key)) m.field = (float)d[key];
	RD("density", density)
	RD("viscosity", viscosity)
	RD("slide", slide)
	RD("heat_capacity", heat_capacity)
	RD("conductivity", conductivity)
	RD("spawn_temp", spawn_temp)
	RD("emit_temp", emit_temp)
	RD("melt", melt)
	RD("freeze", freeze)
	RD("boil", boil)
	RD("condense", condense)
	RD("ignite", ignite)
	RD("fuel", fuel)
	RD("burn_temp", burn_temp)
	RD("smoke_rate", smoke_rate)
	RD("oxidizer", oxidizer)
	RD("electric", electric)
	RD("power", power)
	RD("corrosive", corrosive)
	RD("resist", resist)
	RD("porosity", porosity)
	RD("hardness", hardness)
	RD("brittle", brittle)
	RD("sanctity", sanctity)
	RD("lifetime", lifetime)
	RD("glow_temp", glow_temp)
	RD("emission", emission)
#undef RD
	if (d.has("shades")) m.shades = d["shades"];
	if (d.has("color")) {
		Variant cv = d["color"];
		if (cv.get_type() == Variant::STRING || cv.get_type() == Variant::STRING_NAME) {
			m.color = Color::html(String(cv));
		} else {
			m.color = cv;
		}
	}
	if (d.has("style")) m.style = (int)d["style"];
	if ((int)defs.size() < mat_count) defs.resize(mat_count);
	defs[id] = d;
	return id;
}

void MatterSim::link_materials() {
	_wait();
	for (int k = 0; k < mat_count; k++) {
		const Dictionary &d = defs[k];
		Mat &m = mats[k];
		m.melt_into = _resolve(d, "melt_into");
		m.freeze_into = _resolve(d, "freeze_into");
		m.boil_into = _resolve(d, "boil_into");
		m.condense_into = _resolve(d, "condense_into");
		int v = _resolve(d, "burn_into");
		m.burn_into = v < 0 ? 0 : v;
		m.flame = _resolve(d, "flame");
		m.smoke = _resolve(d, "smoke");
		v = _resolve(d, "corrode_into");
		m.corrode_into = v < 0 ? 0 : v;
		m.spent_into = _resolve(d, "spent_into");
		m.fumes = _resolve(d, "fumes");
		m.shatter_into = _resolve(d, "shatter_into");
		v = _resolve(d, "decay_into");
		m.decay_into = v < 0 ? 0 : v;
	}
}

int MatterSim::get_material_id(const String &name) const {
	for (int k = 0; k < mat_count; k++)
		if (mats[k].name == name) return k;
	return -1;
}

String MatterSim::get_material_name(int id) const {
	if (id < 0 || id >= mat_count) return String();
	return mats[id].name;
}

Dictionary MatterSim::get_material(int id) const {
	if (id < 0 || id >= mat_count || id >= (int)defs.size()) return Dictionary();
	return defs[id];
}

void MatterSim::set_hot_shades(const PackedInt32Array &ids) {
	_wait();
	hot_shades = ids;
}

void MatterSim::import_volume(const Ref<VoxelVolume> &vol, const PackedInt32Array &p2m) {
	_wait();
	ERR_FAIL_COND(vol.is_null());
	ERR_FAIL_COND_MSG(vol->size != size, "MatterSim: volume size differs.");
	ERR_FAIL_COND(p2m.size() < 256);
	sources.clear();
	for (int y = 0; y < size.y; y++)
		for (int z = 0; z < size.z; z++)
			for (int x = 0; x < size.x; x++) {
				int v = vol->vox[vol->idx(x, y, z)];
				if (v == 0) continue;
				int m = p2m[v];
				if (m <= 0 || m >= mat_count) continue;
				uint32_t i = idx(x, y, z);
				const Mat &mm = mats[m];
				cells[i] = (uint8_t)m;
				shade[i] = (mm.phase == PHASE_SOLID || mm.phase == PHASE_POWDER) ? (uint8_t)v : 0;
				temp[i] = std::isnan(mm.spawn_temp) ? ambient : mm.spawn_temp;
				flags[i] = mm.phase == PHASE_SOLID ? 2 : 0;
				cause[i] = 1;
				if (0.0f < mm.lifetime) {
					float l = mm.lifetime * 60.0f;
					if (65535.0f <= l) l = 65535.0f;
					life[i] = (uint16_t)(int)l;
				} else {
					life[i] = 0;
				}
				if (0.0f < mm.power) sources.push_back(i);
			}
}

void MatterSim::set_target(const Ref<VoxelVolume> &vol, int p_chunk) {
	_wait();
	chunk = p_chunk < 4 ? 4 : p_chunk;
	chunks = Vector2i((size.x + chunk - 1) / chunk, (size.z + chunk - 1) / chunk);
	dirty.assign((size_t)(chunks.x * chunks.y), 0);
	fluid.assign((size_t)(chunks.x * chunks.y), 1);
	target_ref = vol;
	target = vol.ptr();
	if (!target) return;
	if (target->size != size) {
		target_ref.unref();
		target = nullptr;
		ERR_FAIL_MSG("MatterSim: target volume size differs.");
	}
	for (int y = 0; y < size.y; y++)
		for (int z = 0; z < size.z; z++)
			for (int x = 0; x < size.x; x++)
				target->set_voxel(x, y, z, shade[idx(x, y, z)]);
}

void MatterSim::paint(const Vector3 &c, float r, int m, bool replace_solids, bool fixed) {
	_wait();
	if (m < 0 || m >= mat_count) return;
	Vector3i lo((int)std::floor(c.x - r), (int)std::floor(c.y - r), (int)std::floor(c.z - r));
	Vector3i hi((int)std::ceil(r + c.x), (int)std::ceil(r + c.y), (int)std::ceil(r + c.z));
	int x0 = lo.x > 0 ? lo.x : 0, y0 = lo.y > 0 ? lo.y : 0, z0 = lo.z > 0 ? lo.z : 0;
	int x1 = hi.x < size.x - 1 ? hi.x : size.x - 1, y1 = hi.y < size.y - 1 ? hi.y : size.y - 1, z1 = hi.z < size.z - 1 ? hi.z : size.z - 1;
	for (int y = y0; y <= y1; y++)
		for (int z = z0; z <= z1; z++)
			for (int x = x0; x <= x1; x++) {
				float dy = c.y - ((float)y + 0.5f), dz = c.z - ((float)z + 0.5f), dx = c.x - ((float)x + 0.5f);
				if (!(dx * dx + dy * dy + dz * dz <= r * r)) continue;
				uint32_t i = idx(x, y, z);
				if (m != 0 && !replace_solids) {
					uint8_t p = mats[cells[i]].phase;
					if ((p == PHASE_SOLID || p == PHASE_POWDER) && cells[i] != 0) continue;
				}
				_set_cell(i, m, 2, false);
				blame[i] = op_blame;
				if (fixed && mats[m].phase == PHASE_SOLID) flags[i] |= 2;
			}
}

void MatterSim::paint_box(const Vector3i &from, const Vector3i &to, int m, bool fixed) {
	_wait();
	if (m < 0 || m >= mat_count) return;
	Vector3i a = from.min(to), b = from.max(to);
	int x0 = a.x > 0 ? a.x : 0, y0 = a.y > 0 ? a.y : 0, z0 = a.z > 0 ? a.z : 0;
	int x1 = b.x < size.x - 1 ? b.x : size.x - 1, y1 = b.y < size.y - 1 ? b.y : size.y - 1, z1 = b.z < size.z - 1 ? b.z : size.z - 1;
	for (int y = y0; y <= y1; y++)
		for (int z = z0; z <= z1; z++)
			for (int x = x0; x <= x1; x++) {
				uint32_t i = idx(x, y, z);
				_set_cell(i, m, 1, false);
				blame[i] = op_blame;
				if (fixed && mats[m].phase == PHASE_SOLID) flags[i] |= 2;
			}
}

void MatterSim::set_cell(const Vector3i &c, int m, bool fixed) {
	_wait();
	ERR_FAIL_COND(!inside(c.x, c.y, c.z));
	if (m < 0 || m >= mat_count) return;
	uint32_t i = idx(c.x, c.y, c.z);
	_set_cell(i, m, 1, false);
	blame[i] = op_blame;
	if (fixed && mats[m].phase == PHASE_SOLID) flags[i] |= 2;
}

int MatterSim::get_cell(const Vector3i &c) {
	_wait();
	if (!inside(c.x, c.y, c.z)) return -1;
	return cells[idx(c.x, c.y, c.z)];
}

void MatterSim::add_heat(const Vector3 &c, float r, float deg) {
	_wait();
	Vector3i lo((int)std::floor(c.x - r), (int)std::floor(c.y - r), (int)std::floor(c.z - r));
	Vector3i hi((int)std::ceil(r + c.x), (int)std::ceil(r + c.y), (int)std::ceil(r + c.z));
	int x0 = lo.x > 0 ? lo.x : 0, y0 = lo.y > 0 ? lo.y : 0, z0 = lo.z > 0 ? lo.z : 0;
	int x1 = hi.x < size.x - 1 ? hi.x : size.x - 1, y1 = hi.y < size.y - 1 ? hi.y : size.y - 1, z1 = hi.z < size.z - 1 ? hi.z : size.z - 1;
	for (int y = y0; y <= y1; y++)
		for (int z = z0; z <= z1; z++)
			for (int x = x0; x <= x1; x++) {
				float dy = c.y - ((float)y + 0.5f), dz = c.z - ((float)z + 0.5f), dx = c.x - ((float)x + 0.5f);
				float dist = std::sqrt(dx * dx + dy * dy + dz * dz);
				if (!(dist <= r)) continue;
				uint32_t i = idx(x, y, z);
				float t = (1.0f - dist / r) * deg + temp[i];
				if (t <= -273.0f) t = -273.0f;
				temp[i] = t;
				if (op_blame != 0) blame[i] = op_blame;
				_wake(x, y, z, 40);
			}
}

void MatterSim::set_temperature(const Vector3i &c, float t) {
	_wait();
	ERR_FAIL_COND(!inside(c.x, c.y, c.z));
	temp[idx(c.x, c.y, c.z)] = t;
	_wake(c.x, c.y, c.z, 40);
}

void MatterSim::discharge(const Vector3 &c, float power, float seconds) {
	_wait();
	float p = power;
	if (p < 1.0f) p = 1.0f;
	else if (p > 255.0f) p = 255.0f;
	discharges.push_back({ Vector3i((int)std::floor(c.x), (int)std::floor(c.y), (int)std::floor(c.z)), p, seconds, op_blame });
}

float MatterSim::get_temperature(const Vector3i &c) {
	_wait();
	if (!inside(c.x, c.y, c.z)) return ambient;
	return temp[idx(c.x, c.y, c.z)];
}

int MatterSim::get_charge(const Vector3i &c) {
	_wait();
	if (!inside(c.x, c.y, c.z)) return 0;
	return charge[idx(c.x, c.y, c.z)];
}

Dictionary MatterSim::sample(const Vector3 &c, float r) {
	_wait();
	Vector3i lo((int)std::floor(c.x - r), (int)std::floor(c.y - r), (int)std::floor(c.z - r));
	Vector3i hi((int)std::ceil(r + c.x), (int)std::ceil(r + c.y), (int)std::ceil(r + c.z));
	int x0 = lo.x > 0 ? lo.x : 0, y0 = lo.y > 0 ? lo.y : 0, z0 = lo.z > 0 ? lo.z : 0;
	int x1 = hi.x < size.x - 1 ? hi.x : size.x - 1, y1 = hi.y < size.y - 1 ? hi.y : size.y - 1, z1 = hi.z < size.z - 1 ? hi.z : size.z - 1;
	float hottest = -1e9f, coldest = 1e9f, corrosive = 0.0f, sanct = 0.0f;
	uint8_t ch = 0;
	int liquid = 0, total = 0, fire = 0, liquid_mat = -1;
	for (int y = y0; y <= y1; y++)
		for (int z = z0; z <= z1; z++)
			for (int x = x0; x <= x1; x++) {
				total++;
				uint32_t i = idx(x, y, z);
				const Mat &m = mats[cells[i]];
				if (hottest <= temp[i]) hottest = temp[i];
				if (temp[i] <= coldest) coldest = temp[i];
				if (corrosive <= m.corrosive) corrosive = m.corrosive;
				if (ch < charge[i]) ch = charge[i];
				if (std::fabs(sanct) < std::fabs(m.sanctity)) sanct = m.sanctity;
				if (m.phase == PHASE_LIQUID) {
					liquid++;
					liquid_mat = cells[i];
				}
				if ((flags[i] & 1) || (m.phase == PHASE_GAS && 0.0f < m.emission)) fire++;
			}
	Dictionary d;
	d["hottest"] = hottest;
	d["coldest"] = coldest;
	d["charge"] = (int)ch;
	d["corrosive"] = corrosive;
	d["sanctity"] = sanct;
	d["liquid"] = total == 0 ? 0.0f : (float)liquid / (float)total;
	d["liquid_material"] = liquid_mat;
	d["fire"] = total == 0 ? 0.0f : (float)fire / (float)total;
	return d;
}

Dictionary MatterSim::probe(const Vector3i &c) {
	_wait();
	Dictionary d;
	if (!inside(c.x, c.y, c.z)) return d;
	uint32_t i = idx(c.x, c.y, c.z);
	const Mat &m = mats[cells[i]];
	d["material"] = m.name;
	d["phase"] = (int)m.phase;
	d["temperature"] = temp[i];
	d["integrity"] = (int)integ[i];
	d["burning"] = (flags[i] & 1) != 0;
	d["fixed"] = (flags[i] & 2) != 0;
	d["charge"] = (int)charge[i];
	d["conducts"] = _conductance(i);
	d["soak"] = (float)soak[i] / 255.0f;
	d["soaked_with"] = soak[i] == 0 ? String() : mats[soaked_with[i]].name;
	d["life"] = (float)life[i] / 60.0f;
	d["cause"] = String(CAUSES[cause[i] < 17 ? cause[i] : 17]);
	d["properties"] = cells[i] < defs.size() ? defs[cells[i]] : Dictionary();
	return d;
}

void MatterSim::set_focus(const Vector3 &c, float r) {
	_wait();
	focus = c;
	focus_radius = r;
	focus_points.clear();
}

void MatterSim::set_step_rate(float hz) {
	_wait();
	step_rate = hz > 1.0f ? hz : 1.0f;
}

int MatterSim::step(float delta) {
	_wait();
	float cap = 2.0f / step_rate;
	float a = delta + acc;
	if (cap <= a) a = cap;
	acc = a;
	int n = 0;
	if (1.0f / step_rate <= a) {
		do {
			if (1 < n) return n;
			acc = acc - 1.0f / step_rate;
			_tick();
			n++;
		} while (1.0f / step_rate <= acc);
	}
	return n;
}

void MatterSim::step_once() {
	_wait();
	_tick();
}

Dictionary MatterSim::get_stats() {
	_wait();
	Dictionary d;
	d["stepped_bricks"] = stat_stepped;
	d["awake_bricks"] = stat_awake;
	d["step_ms"] = stat_ms;
	d["energized"] = stat_energized;
	d["tick"] = (int64_t)tick;
	return d;
}

Array MatterSim::get_busy_bricks() {
	_wait();
	Array a;
	for (int y = 0; y < by; y++)
		for (int z = 0; z < bz; z++)
			for (int x = 0; x < bx; x++) {
				uint8_t b = busy[(y * bz + z) * bx + x];
				if (!b) continue;
				Dictionary d;
				d["brick"] = Vector3i(x, y, z);
				d["material"] = (int)b - 1;
				a.push_back(d);
			}
	return a;
}

void MatterSim::start_step(float delta) {
	_wait();
	ERR_FAIL_COND_MSG(count == 0, "MatterSim: call create() first.");
	// The reference runs step() on a worker; the result is identical when run here.
	pending_result = step(delta);
	pending = true;
}

int MatterSim::finish_step() {
	int r = pending ? pending_result : 0;
	pending = false;
	return r;
}

PackedInt32Array MatterSim::take_dirty_chunks() {
	_wait();
	PackedInt32Array out;
	for (size_t k = 0; k < dirty.size(); k++)
		if (dirty[k]) {
			out.push_back((int32_t)k);
			dirty[k] = 0;
		}
	return out;
}

PackedInt32Array MatterSim::take_dirty_chunks_budget(int max_chunks, const Vector3 &near) {
	_wait();
	PackedInt32Array out;
	if (max_chunks <= 0 || dirty.empty()) return out;
	std::vector<std::pair<float, int32_t>> list;
	for (size_t k = 0; k < dirty.size(); k++)
		if (dirty[k]) {
			float cx = ((float)(k % chunks.x) + 0.5f) * chunk - near.x, cz = ((float)(k / chunks.x) + 0.5f) * chunk - near.z;
			list.push_back({ cx * cx + cz * cz, (int32_t)k });
		}
	if ((int)list.size() <= max_chunks) {
		for (auto &e : list) { out.push_back(e.second); dirty[e.second] = 0; }
		return out;
	}
	int n_near = (max_chunks + 1) / 2;
	std::partial_sort(list.begin(), list.begin() + n_near, list.end());
	for (int i = 0; i < n_near; i++) { out.push_back(list[i].second); dirty[list[i].second] = 0; }
	size_t n = dirty.size();
	for (size_t s = 0; s < n && out.size() < max_chunks; s++) {
		size_t k = (dirty_cursor + s) % n;
		if (!dirty[k]) continue;
		out.push_back((int32_t)k);
		dirty[k] = 0;
		dirty_cursor = (k + 1) % n;
	}
	return out;
}

int MatterSim::get_dirty_chunk_count() {
	_wait();
	int c = 0;
	for (uint8_t d : dirty) c += d != 0;
	return c;
}

PackedInt32Array MatterSim::take_fluid_chunks() {
	_wait();
	PackedInt32Array out;
	for (size_t k = 0; k < fluid.size(); k++)
		if (fluid[k]) {
			out.push_back((int32_t)k);
			fluid[k] = 0;
		}
	return out;
}

PackedVector3Array MatterSim::get_arcs() {
	_wait();
	return arcs.duplicate();
}

namespace {
struct LightItem {
	float w;
	uint32_t brick;
};
struct LightLess {
	_FORCE_INLINE_ bool operator()(const LightItem &a, const LightItem &b) const { return a.w > b.w; }
};
struct MeshBuf {
	PackedVector3Array v, n;
	PackedColorArray col;
	PackedVector2Array uv, uv2;
	PackedInt32Array idx;
	void quad_indices(int b) {
		idx.push_back(b);
		idx.push_back(b + 2);
		idx.push_back(b + 1);
		idx.push_back(b);
		idx.push_back(b + 3);
		idx.push_back(b + 2);
	}
	void commit(Ref<ArrayMesh> &mesh, const char *name) {
		if (v.is_empty()) return;
		Array a;
		a.resize(Mesh::ARRAY_MAX);
		a[Mesh::ARRAY_VERTEX] = v;
		a[Mesh::ARRAY_NORMAL] = n;
		a[Mesh::ARRAY_COLOR] = col;
		a[Mesh::ARRAY_TEX_UV] = uv;
		a[Mesh::ARRAY_TEX_UV2] = uv2;
		a[Mesh::ARRAY_INDEX] = idx;
		mesh->add_surface_from_arrays(Mesh::PRIMITIVE_TRIANGLES, a);
		mesh->surface_set_name(mesh->get_surface_count() - 1, name);
	}
};
static Color heat_color(float t) {
	auto lerp = [](const Color &a, const Color &b, float w) {
		return Color((b.r - a.r) * w + a.r, (b.g - a.g) * w + a.g, (b.b - a.b) * w + a.b, (b.a - a.a) * w + a.a);
	};
	const Color cold(0.15f, 0.35f, 1.0f, 1.0f), mid(0.4f, 0.4f, 0.45f, 1.0f), red(1.0f, 0.15f, 0.05f, 1.0f), orange(1.0f, 0.7f, 0.1f, 1.0f), white(1.0f, 1.0f, 0.9f, 1.0f);
	if (t < 0.5f) return lerp(cold, mid, t * 2.0f);
	float u = (t - 0.5f) * 2.0f;
	if (u < 0.33f) return lerp(mid, red, u / 0.33f);
	if (u < 0.66f) return lerp(red, orange, (u - 0.33f) / 0.33f);
	return lerp(orange, white, (u - 0.66f) / 0.34f);
}
} // namespace

Array MatterSim::get_lights(int max) {
	_wait();
	std::vector<LightItem> items;
	uint32_t nb = (uint32_t)(bx * by * bz);
	for (uint32_t b = 0; b < nb; b++)
		if (0.5f < lights[b].w) items.push_back({ lights[b].w, b });
	Array out;
	if (!items.empty()) {
		SortArray<LightItem, LightLess> sorter;
		sorter.sort(items.data(), (int64_t)items.size());
	}
	for (int k = 0; k < (int)items.size() && k < max; k++) {
		const BrickLight &L = lights[items[k].brick];
		float w = L.w;
		Dictionary d;
		d["pos"] = Vector3(L.px / w, L.py / w, L.pz / w);
		d["color"] = Color(L.r / w, L.g / w, L.b / w, 1.0f);
		d["energy"] = w;
		out.push_back(d);
	}
	return out;
}

Ref<ArrayMesh> MatterSim::build_liquid_mesh(int c, float scale, const Vector3 &off) {
	_wait();
	Ref<ArrayMesh> mesh;
	mesh.instantiate();
	ERR_FAIL_COND_V(c < 0 || c >= chunks.x * chunks.y, mesh);
	int x0 = chunk * (c % chunks.x), z0 = chunk * (c / chunks.x);
	int x1 = chunk + x0 < size.x ? chunk + x0 : size.x;
	int z1 = chunk + z0 < size.z ? chunk + z0 : size.z;
	MeshBuf mb;
	for (int y = 0; y < size.y; y++)
		for (int z = z0; z < z1; z++)
			for (int x = x0; x < x1; x++) {
				uint32_t i = idx(x, y, z);
				const Mat &m = mats[cells[i]];
				if (m.phase != PHASE_LIQUID) continue;
				float top = 0.82f;
				if (inside(x, y + 1, z) && mats[cells[idx(x, y + 1, z)]].phase == PHASE_LIQUID) top = 1.0f;
				float h = (temp[i] - ambient) / 1200.0f;
				float heat = 0.0f;
				if (0.0f <= h) heat = h <= 1.0f ? h : 1.0f;
				Vector2 uv(m.emission, heat);
				Vector2 uv2((float)m.style, (float)charge[i] / 255.0f);
				for (int f = 0; f < 6; f++) {
					const int *F = LFACE[f];
					int nx = x + F[0], ny = y + F[1], nz = z + F[2];
					if (!inside(nx, ny, nz)) continue;
					uint32_t n = idx(nx, ny, nz);
					uint8_t np = mats[cells[n]].phase;
					bool emit = np == PHASE_GAS || (np == PHASE_LIQUID && cells[n] != cells[i] && f == 2);
					if (!emit) continue;
					int b = (int)mb.v.size();
					for (int k = 0; k < 4; k++) {
						const int *V = F + 3 + k * 3;
						float vy = V[1] ? top : 0.0f;
						mb.v.push_back(Vector3(((float)(V[0] + x) + off.x) * scale, (vy + (float)y + off.y) * scale, ((float)(z + V[2]) + off.z) * scale));
						mb.n.push_back(Vector3((float)F[0], (float)F[1], (float)F[2]));
						mb.col.push_back(m.color);
						mb.uv.push_back(uv);
						mb.uv2.push_back(uv2);
					}
					mb.quad_indices(b);
				}
			}
	mb.commit(mesh, "liquid");
	return mesh;
}

Ref<ArrayMesh> MatterSim::build_gas_mesh(int c, float scale, const Vector3 &off) {
	_wait();
	Ref<ArrayMesh> mesh;
	mesh.instantiate();
	ERR_FAIL_COND_V(c < 0 || c >= chunks.x * chunks.y, mesh);
	int x0 = (c % chunks.x) * chunk, z0 = (c / chunks.x) * chunk;
	int x1 = chunk + x0 < size.x ? chunk + x0 : size.x;
	int z1 = chunk + z0 < size.z ? chunk + z0 : size.z;
	MeshBuf blend, add;
	for (int y = 0; y < size.y; y += 2)
		for (int z = z0; z < z1; z += 2)
			for (int x = x0; x < x1; x += 2) {
				// group B: style != 1 ("blend"), group A: style == 1 ("add")
				float br = 0, bg = 0, bb = 0, ba = 0, be = 0, bn = 0;
				float ar = 0, ag = 0, ab = 0, aa = 0, ae = 0, an = 0;
				for (int dy = 0; dy < 2; dy++)
					for (int dz = 0; dz < 2; dz++)
						for (int dx = 0; dx < 2; dx++) {
							int cx = x + dx, cy = y + dy, cz = z + dz;
							if (!inside(cx, cy, cz)) continue;
							uint32_t i = idx(cx, cy, cz);
							if (cells[i] == 0) continue;
							const Mat &m = mats[cells[i]];
							if (m.phase != PHASE_GAS) continue;
							float s = 1.0f;
							if (!(m.lifetime <= 0.0f)) {
								float f = ((float)life[i] / (m.lifetime * 60.0f)) * 1.6f;
								s = 0.15f;
								if (0.15f <= f) s = f <= 1.0f ? f : 1.0f;
							}
							float as = m.color.a * s, es = m.emission * s;
							if (m.style == 1) {
								aa = aa + as;
								ar = ar + m.color.r;
								ag = ag + m.color.g;
								ab = ab + m.color.b;
								ae = ae + es;
								an = an + 1.0f;
							} else {
								br = br + m.color.r;
								bg = bg + m.color.g;
								bb = bb + m.color.b;
								ba = ba + as;
								be = be + es;
								bn = bn + 1.0f;
							}
						}
				uint32_t h = phash(x, y, z);
				Vector3 p(((float)x + 1.0f + off.x) * scale, ((float)y + 1.0f + off.y) * scale, ((float)z + 1.0f + off.z) * scale);
				float hv = (float)(h & 0xff) / 2550.0f;
				if (0.0f < bn) {
					float al = (ba / 8.0f) * 1.6f;
					Color col(br / bn, bg / bn, bb / bn, al <= 1.0f ? al : 1.0f);
					Vector2 uv2((bn / 8.0f + 1.0f) * scale * 1.6f, hv + be / bn);
					int b = (int)blend.v.size();
					for (int k = 0; k < 4; k++) {
						blend.v.push_back(p);
						blend.n.push_back(Vector3(0, 1, 0));
						blend.col.push_back(col);
						blend.uv.push_back(Vector2(QUAD_UV[k][0], QUAD_UV[k][1]));
						blend.uv2.push_back(uv2);
					}
					blend.quad_indices(b);
				}
				if (0.0f < an) {
					float al = (aa / 8.0f) * 2.0f;
					Color col(ar / an, ag / an, ab / an, al <= 1.0f ? al : 1.0f);
					Vector2 uv2((an / 8.0f + 0.9f) * scale * 1.5f, hv + ae / an);
					int b = (int)add.v.size();
					for (int k = 0; k < 4; k++) {
						add.v.push_back(p);
						add.n.push_back(Vector3(0, 1, 0));
						add.col.push_back(col);
						add.uv.push_back(Vector2(QUAD_UV[k][0], QUAD_UV[k][1]));
						add.uv2.push_back(uv2);
					}
					add.quad_indices(b);
				}
			}
	blend.commit(mesh, "blend");
	add.commit(mesh, "add");
	return mesh;
}

Ref<ArrayMesh> MatterSim::build_field_mesh(int c, int field, float scale, const Vector3 &off) {
	_wait();
	Ref<ArrayMesh> mesh;
	mesh.instantiate();
	ERR_FAIL_COND_V(c < 0 || c >= chunks.x * chunks.y, mesh);
	int x0 = (c % chunks.x) * chunk, z0 = (c / chunks.x) * chunk;
	int x1 = chunk + x0 < size.x ? chunk + x0 : size.x;
	int z1 = chunk + z0 < size.z ? chunk + z0 : size.z;
	MeshBuf mb;
	for (int y = 0; y < size.y; y += 2)
		for (int z = z0; z < z1; z += 2)
			for (int x = x0; x < x1; x += 2) {
				bool sel = false;
				float best = 0.0f;
				Color bc(0, 0, 0, 1);
				for (int dy = 0; dy < 2; dy++)
					for (int dz = 0; dz < 2; dz++)
						for (int dx = 0; dx < 2; dx++) {
							int cx = x + dx, cy = y + dy, cz = z + dz;
							if (!inside(cx, cy, cz)) continue;
							uint32_t i = idx(cx, cy, cz);
							float in = 0.0f;
							Color col(0.3f, 0.0f, 0.0f, 1.0f);
							if (field == FIELD_TEMPERATURE) {
								float d = temp[i] - ambient;
								float ad = std::fabs(d);
								if (ad <= 8.0f) in = 0.0f;
								else {
									in = ad / 600.0f + 0.2f;
									if (1.0f <= in) in = 1.0f;
								}
								float t = d / 2000.0f + 0.5f;
								float tc = 0.0f > t ? 0.0f : (1.0f < t ? 1.0f : t);
								col = heat_color(tc);
							} else if (field == FIELD_CHARGE) {
								in = (float)charge[i] / 255.0f;
								col = Color((1.0f - 0.5f) * in + 0.5f, (1.0f - 0.8f) * in + 0.8f, (1.0f - 1.0f) * in + 1.0f, (1.0f - 1.0f) * in + 1.0f);
							} else if (field == FIELD_SOAK) {
								in = (float)soak[i] / 255.0f;
								if (soak[i] == 0) col = Color(0, 0, 0, 1);
								else {
									const Color &mc = mats[soaked_with[i]].color;
									col = Color(mc.r, mc.g, mc.b, 1.0f);
								}
							} else if (field == FIELD_INTEGRITY) {
								if (cells[i] == 0 || integ[i] == 0xff) in = 0.0f;
								else in = (1.0f - (float)integ[i] / 255.0f) + 0.2f;
								col = Color(1.0f, 0.3f, 0.6f, 1.0f);
							} else if (field == FIELD_ACTIVITY) {
								in = 0.0f;
								if (awake[((y >> 4) * bz + (z >> 4)) * bx + (x >> 4)] != 0 && cells[i] == 0 && ((x + z + y) % 16) == 0) in = 0.25f;
								col = Color(0.3f, 1.0f, 0.4f, 1.0f);
							} else {
								in = 0.0f;
								col = Color(0, 0, 0, 1);
							}
							if (best < in) {
								sel = true;
								best = in;
								bc = col;
							}
						}
				if (!sel || !(0.01f < best)) continue;
				Vector3 p(((float)x + 1.0f + off.x) * scale, ((float)y + 1.0f + off.y) * scale, ((float)z + 1.0f + off.z) * scale);
				Vector2 uv2(scale * 1.1f, 1.0f);
				int b = (int)mb.v.size();
				for (int k = 0; k < 4; k++) {
					mb.v.push_back(p);
					mb.n.push_back(Vector3(0, 1, 0));
					mb.col.push_back(Color(bc.r, bc.g, bc.b, best));
					mb.uv.push_back(Vector2(QUAD_UV[k][0], QUAD_UV[k][1]));
					mb.uv2.push_back(uv2);
				}
				mb.quad_indices(b);
			}
	mb.commit(mesh, "field");
	return mesh;
}

// ---------------------------------------------------------------- blame + focus set (contract extensions)

// The blame of the hottest burning/flame/hot neighbour that carries one (used at ignition: "ignition from a burning
// neighbour copies the igniter's blame", SIM_CONTRACT §10.3). 0 when no neighbour carries blame.
uint8_t MatterSim::_hot_blame(int x, int y, int z) const {
	uint8_t best = 0;
	float bt = -1e30f;
	for (int d = 0; d < 6; d++) {
		int nx = x + N6[d][0], ny = y + N6[d][1], nz = z + N6[d][2];
		if (!inside(nx, ny, nz)) continue;
		uint32_t n = idx(nx, ny, nz);
		if (blame[n] == 0) continue;
		if (bt < temp[n]) {
			bt = temp[n];
			best = blame[n];
		}
	}
	return best;
}

void MatterSim::set_op_blame(int slot) {
	_wait();
	op_blame = (uint8_t)(slot < 0 ? 0 : (slot > 255 ? 255 : slot));
}

int MatterSim::get_blame(const Vector3i &c) {
	_wait();
	if (!inside(c.x, c.y, c.z) || blame.empty()) return 0;
	return blame[idx(c.x, c.y, c.z)];
}

PackedInt32Array MatterSim::blame_histogram(const Vector3i &from, const Vector3i &to) {
	_wait();
	PackedInt32Array h;
	h.resize(256);
	h.fill(0);
	if (count == 0) return h;
	Vector3i a = from.min(to), b = from.max(to);
	int x0 = a.x > 0 ? a.x : 0, y0 = a.y > 0 ? a.y : 0, z0 = a.z > 0 ? a.z : 0;
	int x1 = b.x < size.x - 1 ? b.x : size.x - 1, y1 = b.y < size.y - 1 ? b.y : size.y - 1, z1 = b.z < size.z - 1 ? b.z : size.z - 1;
	int32_t *w = h.ptrw();
	// P1 perf (round eight): almost every cell is unblamed (0), so eight zero bytes are counted at once; the same
	// counts as the byte-by-byte loop (the inn's census of its whole region was 12 ms once a second).
	for (int y = y0; y <= y1; y++)
		for (int z = z0; z <= z1; z++) {
			const uint8_t *row = blame.data() + idx(0, y, z);
			int x = x0;
			for (; x + 8 <= x1 + 1; x += 8) {
				uint64_t v;
				memcpy(&v, row + x, 8);
				if (v == 0) {
					w[0] += 8;
				} else {
					for (int k = 0; k < 8; k++) w[row[x + k]]++;
				}
			}
			for (; x <= x1; x++) w[row[x]]++;
		}
	return h;
}

// P1 perf (round eight): MatterRegion.count_box in native code (MatterWatch's footprint check, 8-12 ms in GDScript).
// The same lattice (every `stride` cells from the clamped low corner, y then z then x) and the same buckets: id 0 is
// air, any other cell counts by its material's phase. Returns [solid, powder, liquid, gas, air, total].
PackedInt32Array MatterSim::count_box_phases(const Vector3i &from, const Vector3i &to, int stride) {
	_wait();
	PackedInt32Array out;
	out.resize(6);
	out.fill(0);
	if (count == 0) return out;
	if (stride < 1) stride = 1;
	Vector3i a = from.min(to), b = from.max(to);
	int x0 = a.x > 0 ? a.x : 0, y0 = a.y > 0 ? a.y : 0, z0 = a.z > 0 ? a.z : 0;
	int x1 = b.x < size.x - 1 ? b.x : size.x - 1, y1 = b.y < size.y - 1 ? b.y : size.y - 1, z1 = b.z < size.z - 1 ? b.z : size.z - 1;
	int32_t n[6] = { 0, 0, 0, 0, 0, 0 };
	for (int y = y0; y <= y1; y += stride)
		for (int z = z0; z <= z1; z += stride) {
			const uint8_t *row = cells.data() + idx(0, y, z);
			for (int x = x0; x <= x1; x += stride) {
				uint8_t m = row[x];
				n[5]++;
				if (m == 0) n[4]++;
				else n[mats[m].phase <= PHASE_GAS ? mats[m].phase : PHASE_GAS]++;
			}
		}
	int32_t *w = out.ptrw();
	for (int k = 0; k < 6; k++) w[k] = n[k];
	return out;
}

int MatterSim::remap_blame(int from_slot, int to_slot) {
	_wait();
	if (from_slot < 0 || from_slot > 255) return 0;
	uint8_t f = (uint8_t)from_slot, t = (uint8_t)(to_slot < 0 ? 0 : (to_slot > 255 ? 255 : to_slot));
	int n = 0;
	for (uint32_t i = 0; i < count; i++)
		if (blame[i] == f) {
			blame[i] = t;
			n++;
		}
	for (Discharge &D : discharges)
		if (D.blame == f) D.blame = t;
	if (op_blame == f) op_blame = t;
	return n;
}

void MatterSim::set_focus_points(const PackedVector3Array &points, float r) {
	_wait();
	focus_points.clear();
	for (int64_t k = 0; k < points.size(); k++) focus_points.push_back(points[k]);
	if (!focus_points.empty()) focus = focus_points[0];
	focus_radius = r;
}

PackedVector3Array MatterSim::get_focus_points() const {
	PackedVector3Array a;
	if (focus_points.empty()) {
		a.push_back(focus);
		return a;
	}
	for (const Vector3 &f : focus_points) a.push_back(f);
	return a;
}

void MatterSim::_bind_methods() {
	ClassDB::bind_method(D_METHOD("create", "size", "voxel_size"), &MatterSim::create);
	ClassDB::bind_method(D_METHOD("get_size"), &MatterSim::get_size);
	ClassDB::bind_method(D_METHOD("set_ambient", "celsius"), &MatterSim::set_ambient);
	ClassDB::bind_method(D_METHOD("get_ambient"), &MatterSim::get_ambient);
	ClassDB::bind_method(D_METHOD("define_material", "definition"), &MatterSim::define_material);
	ClassDB::bind_method(D_METHOD("link_materials"), &MatterSim::link_materials);
	ClassDB::bind_method(D_METHOD("get_material_id", "name"), &MatterSim::get_material_id);
	ClassDB::bind_method(D_METHOD("get_material_name", "id"), &MatterSim::get_material_name);
	ClassDB::bind_method(D_METHOD("get_material_count"), &MatterSim::get_material_count);
	ClassDB::bind_method(D_METHOD("get_material", "id"), &MatterSim::get_material);
	ClassDB::bind_method(D_METHOD("set_hot_shades", "palette_ids"), &MatterSim::set_hot_shades);
	ClassDB::bind_method(D_METHOD("import_volume", "volume", "palette_to_material"), &MatterSim::import_volume);
	ClassDB::bind_method(D_METHOD("set_target", "volume", "chunk"), &MatterSim::set_target);
	ClassDB::bind_method(D_METHOD("paint", "centre", "radius", "material", "replace_solids", "fixed"), &MatterSim::paint, DEFVAL(false), DEFVAL(false));
	ClassDB::bind_method(D_METHOD("paint_box", "from", "to", "material", "fixed"), &MatterSim::paint_box, DEFVAL(true));
	ClassDB::bind_method(D_METHOD("set_cell", "cell", "material", "fixed"), &MatterSim::set_cell, DEFVAL(true));
	ClassDB::bind_method(D_METHOD("get_cell", "cell"), &MatterSim::get_cell);
	ClassDB::bind_method(D_METHOD("add_heat", "centre", "radius", "degrees"), &MatterSim::add_heat);
	ClassDB::bind_method(D_METHOD("set_temperature", "cell", "celsius"), &MatterSim::set_temperature);
	ClassDB::bind_method(D_METHOD("discharge", "centre", "power", "seconds"), &MatterSim::discharge);
	ClassDB::bind_method(D_METHOD("get_temperature", "cell"), &MatterSim::get_temperature);
	ClassDB::bind_method(D_METHOD("get_charge", "cell"), &MatterSim::get_charge);
	ClassDB::bind_method(D_METHOD("sample", "centre", "radius"), &MatterSim::sample);
	ClassDB::bind_method(D_METHOD("probe", "cell"), &MatterSim::probe);
	ClassDB::bind_method(D_METHOD("set_focus", "centre", "radius"), &MatterSim::set_focus);
	ClassDB::bind_method(D_METHOD("set_step_rate", "hz"), &MatterSim::set_step_rate);
	ClassDB::bind_method(D_METHOD("step", "delta"), &MatterSim::step);
	ClassDB::bind_method(D_METHOD("step_once"), &MatterSim::step_once);
	ClassDB::bind_method(D_METHOD("get_stats"), &MatterSim::get_stats);
	ClassDB::bind_method(D_METHOD("get_busy_bricks"), &MatterSim::get_busy_bricks);
	ClassDB::bind_method(D_METHOD("start_step", "delta"), &MatterSim::start_step);
	ClassDB::bind_method(D_METHOD("finish_step"), &MatterSim::finish_step);
	ClassDB::bind_method(D_METHOD("take_dirty_chunks"), &MatterSim::take_dirty_chunks);
	ClassDB::bind_method(D_METHOD("take_fluid_chunks"), &MatterSim::take_fluid_chunks);
	ClassDB::bind_method(D_METHOD("take_dirty_chunks_budget", "max_chunks", "near"), &MatterSim::take_dirty_chunks_budget);
	ClassDB::bind_method(D_METHOD("get_dirty_chunk_count"), &MatterSim::get_dirty_chunk_count);
	ClassDB::bind_method(D_METHOD("get_chunk_grid"), &MatterSim::get_chunk_grid);
	ClassDB::bind_method(D_METHOD("build_liquid_mesh", "chunk", "scale", "offset"), &MatterSim::build_liquid_mesh);
	ClassDB::bind_method(D_METHOD("build_gas_mesh", "chunk", "scale", "offset"), &MatterSim::build_gas_mesh);
	ClassDB::bind_method(D_METHOD("build_field_mesh", "chunk", "field", "scale", "offset"), &MatterSim::build_field_mesh);
	ClassDB::bind_method(D_METHOD("get_arcs"), &MatterSim::get_arcs);
	ClassDB::bind_method(D_METHOD("get_lights", "max"), &MatterSim::get_lights);
	ClassDB::bind_method(D_METHOD("set_op_blame", "slot"), &MatterSim::set_op_blame);
	ClassDB::bind_method(D_METHOD("get_op_blame"), &MatterSim::get_op_blame);
	ClassDB::bind_method(D_METHOD("get_blame", "cell"), &MatterSim::get_blame);
	ClassDB::bind_method(D_METHOD("blame_histogram", "from", "to"), &MatterSim::blame_histogram);
	ClassDB::bind_method(D_METHOD("count_box_phases", "from", "to", "stride"), &MatterSim::count_box_phases, DEFVAL(1));
	ClassDB::bind_method(D_METHOD("remap_blame", "from_slot", "to_slot"), &MatterSim::remap_blame);
	ClassDB::bind_method(D_METHOD("set_focus_points", "points", "radius"), &MatterSim::set_focus_points);
	ClassDB::bind_method(D_METHOD("get_focus_points"), &MatterSim::get_focus_points);

	BIND_ENUM_CONSTANT(PHASE_SOLID);
	BIND_ENUM_CONSTANT(PHASE_POWDER);
	BIND_ENUM_CONSTANT(PHASE_LIQUID);
	BIND_ENUM_CONSTANT(PHASE_GAS);
	BIND_ENUM_CONSTANT(FIELD_TEMPERATURE);
	BIND_ENUM_CONSTANT(FIELD_CHARGE);
	BIND_ENUM_CONSTANT(FIELD_SOAK);
	BIND_ENUM_CONSTANT(FIELD_INTEGRITY);
	BIND_ENUM_CONSTANT(FIELD_ACTIVITY);
}
