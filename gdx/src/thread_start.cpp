// See thread_start.h. This one file is compiled with exceptions (SConstruct), and none leaves it.
#include "thread_start.h"
#include <chrono>
#include <new>
#include <system_error>
#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <process.h>
#endif

namespace realm {

#ifdef _WIN32
namespace {
struct Task {
	std::function<void()> fn;
	std::shared_ptr<std::atomic<int>> in;
};
unsigned __stdcall run_task(void *p) {
	std::unique_ptr<Task> t(static_cast<Task *>(p));
	t->fn();
	std::shared_ptr<std::atomic<int>> in = t->in;
	t.reset();                                  // what the fn holds is let go before the crew counts as finished
	in->fetch_sub(1, std::memory_order_release);
	return 0;
}
} // namespace
#endif

static std::atomic<int> s_left{ -1 };

void refuse_threads_after(int n) { s_left.store(n); }

int Crew::start(int n, const std::function<void()> &fn) {
	if (n <= 0) return size();
	try {
		th.reserve(th.size() + (size_t)n);
		for (int k = 0; k < n; k++) {
			int left = s_left.load();
			while (left > 0 && !s_left.compare_exchange_weak(left, left - 1)) {
			}
			if (left == 0) throw std::system_error(std::make_error_code(std::errc::resource_unavailable_try_again), "refused (test)");
			std::shared_ptr<std::atomic<int>> in = out;
			in->fetch_add(1);
			try {
#ifdef _WIN32
				std::unique_ptr<Task> t(new Task{ fn, in });
				uintptr_t h = _beginthreadex(nullptr, 0, run_task, t.get(), 0, nullptr);
				if (h == 0) throw std::system_error(std::make_error_code(std::errc::resource_unavailable_try_again), "refused");
				t.release();                        // the thread's own now
				th.push_back(reinterpret_cast<void *>(h));      // room was reserved above: cannot throw
#else
				th.emplace_back([fn, in]() {
					fn();
					in->fetch_sub(1, std::memory_order_release);
				});
#endif
			} catch (...) {
				in->fetch_sub(1);
				throw;
			}
		}
	} catch (const std::system_error &) {
	} catch (const std::bad_alloc &) {
	}
	return size();
}

void Crew::finish() {
#ifdef _WIN32
	for (void *h : th) {
		WaitForSingleObject(h, INFINITE);
		CloseHandle(h);
	}
#else
	for (std::thread &t : th) {
		try {
			if (t.joinable()) t.join();
		} catch (const std::system_error &) {
			// Lost by pthreads: its work is waited for below. The object still calls itself joinable and would end the game when
			// destroyed, so it is left to the process.
			new std::thread(std::move(t));
		}
	}
#endif
	th.clear();
	while (out->load(std::memory_order_acquire) > 0) std::this_thread::sleep_for(std::chrono::microseconds(100));
}

} // namespace realm
