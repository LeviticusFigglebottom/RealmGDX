#pragma once
// M1 V11: E-core mitigation prototype. Static helpers that keep latency-critical threads (main, MatterSim, builder
// workers) off Alder Lake efficiency cores: opt out of Windows EcoQoS power throttling, and/or select the
// performance-core CPU set (a soft preference the scheduler honours). Measured in docs/M1_TRACK_V.md.
#include <godot_cpp/classes/object.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>

namespace godot {
class RealmThreads : public Object {
	GDCLASS(RealmThreads, Object)
protected:
	static void _bind_methods();
public:
	// Logical processors by efficiency class: {performance: n, efficiency: n, classes: n}
	static Dictionary cpu_info();
	// Current thread: EcoQoS opt-out (no_throttle) and/or soft-pin to the highest efficiency class (P-cores).
	static bool prefer_performance(bool no_throttle, bool p_core_set);
	// Current thread: hard affinity to efficiency cores only (to measure the worst case).
	static bool pin_efficiency_cores();
	// Current thread: clear the CPU-set selection and restore the process affinity mask.
	static bool reset_thread();
	// Whole process: EcoQoS opt-out.
	static bool process_no_throttle();
	// Whole process: asks Windows to take back what is free in every heap. {before_mb, after_mb: private memory, ms, heaps}; {} elsewhere.
	// Holds every heap while it works: only behind a card.
	static Dictionary give_back_memory();
};
}  // namespace godot
