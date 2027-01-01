#include "realm_threads.h"
#ifdef _WIN32
#ifndef _WIN32_WINNT
#define _WIN32_WINNT 0x0A00
#endif
#include <windows.h>
#include <vector>
#endif

using namespace godot;

#ifdef _WIN32
namespace {
// Declared locally so the build does not depend on the MinGW headers' _WIN32_WINNT gating.
struct PowerThrottlingState { ULONG Version, ControlMask, StateMask; };
constexpr ULONG PT_VERSION = 1, PT_EXECUTION_SPEED = 0x1;
constexpr int kThreadPowerThrottling = 3;   // THREAD_INFORMATION_CLASS::ThreadPowerThrottling
constexpr int kProcessPowerThrottling = 4;  // PROCESS_INFORMATION_CLASS::ProcessPowerThrottling
typedef BOOL(WINAPI *SetThreadInfoFn)(HANDLE, int, LPVOID, DWORD);
typedef BOOL(WINAPI *SetProcessInfoFn)(HANDLE, int, LPVOID, DWORD);
typedef BOOL(WINAPI *GetCpuSetsFn)(void *, ULONG, PULONG, HANDLE, ULONG);
typedef BOOL(WINAPI *SetThreadCpuSetsFn)(HANDLE, const ULONG *, ULONG);
FARPROC k32(const char *n) { return GetProcAddress(GetModuleHandleA("kernel32.dll"), n); }

struct CpuSet { ULONG id; BYTE eff; };
std::vector<CpuSet> cpu_sets() {
	std::vector<CpuSet> out;
	auto get = (GetCpuSetsFn)k32("GetSystemCpuSetInformation");
	if (!get) return out;
	ULONG len = 0;
	get(nullptr, 0, &len, GetCurrentProcess(), 0);
	std::vector<uint8_t> buf(len);
	if (!len || !get(buf.data(), len, &len, GetCurrentProcess(), 0)) return out;
	// SYSTEM_CPU_SET_INFORMATION: DWORD Size; DWORD Type; then CpuSet { DWORD Id; WORD Group; BYTE LogicalProcessorIndex;
	// BYTE CoreIndex; BYTE LastLevelCacheIndex; BYTE NumaNodeIndex; BYTE EfficiencyClass; ... }
	for (ULONG o = 0; o + 8 <= len;) {
		DWORD size = *(DWORD *)&buf[o], type = *(DWORD *)&buf[o + 4];
		if (!size) break;
		if (type == 0 && o + 19 <= len) out.push_back({ *(DWORD *)&buf[o + 8], buf[o + 18] });
		o += size;
	}
	return out;
}
}  // namespace
#endif

Dictionary RealmThreads::cpu_info() {
	Dictionary d;
#ifdef _WIN32
	auto sets = cpu_sets();
	int top = 0;
	for (auto &s : sets) top = s.eff > top ? s.eff : top;
	int p = 0, e = 0;
	for (auto &s : sets) (s.eff == top ? p : e)++;
	d["performance"] = p;
	d["efficiency"] = e;
	d["classes"] = top + 1;
#endif
	return d;
}

bool RealmThreads::prefer_performance(bool no_throttle, bool p_core_set) {
#ifdef _WIN32
	bool ok = true;
	if (no_throttle) {
		auto f = (SetThreadInfoFn)k32("SetThreadInformation");
		PowerThrottlingState st{ PT_VERSION, PT_EXECUTION_SPEED, 0 };  // control speed, state 0 = never throttle
		ok &= f && f(GetCurrentThread(), kThreadPowerThrottling, &st, sizeof st);
	}
	if (p_core_set) {
		auto f = (SetThreadCpuSetsFn)k32("SetThreadSelectedCpuSets");
		auto sets = cpu_sets();
		int top = 0;
		for (auto &s : sets) top = s.eff > top ? s.eff : top;
		std::vector<ULONG> ids;
		for (auto &s : sets)
			if (s.eff == top) ids.push_back(s.id);
		ok &= f && !ids.empty() && f(GetCurrentThread(), ids.data(), (ULONG)ids.size());
	}
	return ok;
#else
	return false;
#endif
}

bool RealmThreads::pin_efficiency_cores() {
#ifdef _WIN32
	auto sets = cpu_sets();
	int top = 0;
	for (auto &s : sets) top = s.eff > top ? s.eff : top;
	// CPU set ids are 0x100 + logical index on single-group machines
	DWORD_PTR mask = 0;
	for (auto &s : sets)
		if (s.eff != top && s.id >= 0x100 && s.id < 0x100 + 64) mask |= (DWORD_PTR)1 << (s.id - 0x100);
	return mask && SetThreadAffinityMask(GetCurrentThread(), mask) != 0;
#else
	return false;
#endif
}

bool RealmThreads::reset_thread() {
#ifdef _WIN32
	auto f = (SetThreadCpuSetsFn)k32("SetThreadSelectedCpuSets");
	bool ok = f && f(GetCurrentThread(), nullptr, 0);
	DWORD_PTR pm = 0, sm = 0;
	GetProcessAffinityMask(GetCurrentProcess(), &pm, &sm);
	ok &= SetThreadAffinityMask(GetCurrentThread(), pm) != 0;
	auto g = (SetThreadInfoFn)k32("SetThreadInformation");
	PowerThrottlingState st{ PT_VERSION, 0, 0 };  // back to system-managed
	if (g) g(GetCurrentThread(), kThreadPowerThrottling, &st, sizeof st);
	return ok;
#else
	return false;
#endif
}

bool RealmThreads::process_no_throttle() {
#ifdef _WIN32
	auto f = (SetProcessInfoFn)k32("SetProcessInformation");
	PowerThrottlingState st{ PT_VERSION, PT_EXECUTION_SPEED, 0 };
	return f && f(GetCurrentProcess(), kProcessPowerThrottling, &st, sizeof st);
#else
	return false;
#endif
}

#ifdef _WIN32
namespace {
struct HeapOptimize { DWORD Version, Flags; };
constexpr int kHeapOptimizeResources = 3;   // HEAP_INFORMATION_CLASS::HeapOptimizeResources (Windows 8.1 and later)
// PROCESS_MEMORY_COUNTERS_EX, declared locally as the rest above.
struct MemCounters {
	DWORD cb, faults;
	SIZE_T peak_ws, ws, peak_paged, paged, peak_nonpaged, nonpaged, pagefile, peak_pagefile, private_usage;
};
typedef BOOL(WINAPI *GetMemFn)(HANDLE, void *, DWORD);
typedef BOOL(WINAPI *SetHeapInfoFn)(HANDLE, int, void *, SIZE_T);
double private_mb() {
	auto f = (GetMemFn)k32("K32GetProcessMemoryInfo");
	MemCounters c{};
	c.cb = sizeof c;
	return f && f(GetCurrentProcess(), &c, sizeof c) ? c.private_usage / 1048576.0 : 0.0;
}
}  // namespace
#endif

Dictionary RealmThreads::give_back_memory() {
	Dictionary d;
#ifdef _WIN32
	LARGE_INTEGER hz, t0, t1;
	QueryPerformanceFrequency(&hz);
	QueryPerformanceCounter(&t0);
	d["before_mb"] = private_mb();
	auto set = (SetHeapInfoFn)k32("HeapSetInformation");
	HeapOptimize how{ 1, 0 };
	d["optimized"] = (bool)(set && set(nullptr, kHeapOptimizeResources, &how, sizeof how));   // every heap's store of small blocks
	std::vector<HANDLE> heaps(256);
	DWORD n = GetProcessHeaps((DWORD)heaps.size(), heaps.data());
	n = n > heaps.size() ? 0 : n;
	for (DWORD i = 0; i < n; i++) HeapCompact(heaps[i], 0);
	QueryPerformanceCounter(&t1);
	d["after_mb"] = private_mb();
	d["ms"] = (t1.QuadPart - t0.QuadPart) * 1000.0 / hz.QuadPart;
	d["heaps"] = (int)n;
#endif
	return d;
}

void RealmThreads::_bind_methods() {
	ClassDB::bind_static_method("RealmThreads", D_METHOD("cpu_info"), &RealmThreads::cpu_info);
	ClassDB::bind_static_method("RealmThreads", D_METHOD("prefer_performance", "no_throttle", "p_core_set"), &RealmThreads::prefer_performance);
	ClassDB::bind_static_method("RealmThreads", D_METHOD("pin_efficiency_cores"), &RealmThreads::pin_efficiency_cores);
	ClassDB::bind_static_method("RealmThreads", D_METHOD("reset_thread"), &RealmThreads::reset_thread);
	ClassDB::bind_static_method("RealmThreads", D_METHOD("process_no_throttle"), &RealmThreads::process_no_throttle);
	ClassDB::bind_static_method("RealmThreads", D_METHOD("give_back_memory"), &RealmThreads::give_back_memory);
}
