// See thread_start.h. This one file is compiled with exceptions (SConstruct), and none leaves it.
#include "thread_start.h"
#include <atomic>
#include <new>
#include <system_error>

namespace realm {

static std::atomic<int> s_left{ -1 };

void refuse_threads_after(int n) { s_left.store(n); }

bool start_thread(std::thread &out, const std::function<void()> &fn) {
	try {
		int left = s_left.load();
		while (left > 0 && !s_left.compare_exchange_weak(left, left - 1)) {
		}
		if (left == 0) throw std::system_error(std::make_error_code(std::errc::resource_unavailable_try_again), "refused (test)");
		out = std::thread(fn);
		return true;
	} catch (const std::system_error &) {
	} catch (const std::bad_alloc &) {
	}
	return false;
}

int start_workers(std::vector<std::thread> &th, int n, const std::function<void()> &fn) {
	if (n <= 0) return (int)th.size();
	th.reserve(th.size() + (size_t)n);
	for (int k = 0; k < n; k++) {
		std::thread t;
		if (!start_thread(t, fn)) break;
		th.push_back(std::move(t));
	}
	return (int)th.size();
}

} // namespace realm
