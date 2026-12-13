// std::thread TaskRunner, used by chronicle_cli AND by the GDExtension (chronicle_gd.cpp).
// N threads in total: N-1 workers plus the calling thread. Task order never matters (sorted apply),
// so nothing here can change results.
//
// Passes arrive in rapid bursts (hourly notable slices, the daily economy), so dispatch must be cheap:
// - one atomic word holds (generation, next task, task count); a task is claimed with a CAS, so a worker
//   that wakes late for an old run can never take a task of a newer one;
// - the caller runs tasks too and waits only until every TASK is done, never for every worker to check
//   in, so a descheduled or sleeping worker cannot stall a pass;
// - idle workers spin briefly (pause, then yield), then sleep on a condition variable; the caller only
//   takes the mutex and notifies when someone is actually asleep.
// Spinning yields the CPU after a few pauses (backoff), so a descheduled thread is never starved when
// there are more threads than cores (CI runners, small laptops, or the game sharing cores with Godot).
#pragma once
#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cstdint>
#include <mutex>
#include <thread>
#include <vector>
#include "../src/chronicle.h"

class ThreadPool : public chr::TaskRunner {
public:
    explicit ThreadPool(int n) : n_(n < 1 ? 1 : n) {
        for (int i = 1; i < n_; ++i) th_.emplace_back([this] { loop(); });
    }
    ~ThreadPool() override {
        { std::lock_guard<std::mutex> l(m_); stop_.store(true, std::memory_order_release); }
        cv_.notify_all();
        for (auto& t : th_) t.join();
    }
    int workers() const override { return n_; }
    void run(int n, const std::function<void(int)>& fn) override {
        if (n <= 0) return;
        if (th_.empty() || n == 1 || n > 0xFFFF) { for (int i = 0; i < n; ++i) fn(i); return; }
        fn_ = &fn;
        done_.store(0, std::memory_order_relaxed);
        const uint32_t g = ++gen_;
        state_.store(pack(g, 0, (uint32_t)n), std::memory_order_seq_cst);   // publishes fn_ and done_ = 0
        if (sleepers_.load(std::memory_order_seq_cst) > 0) { std::lock_guard<std::mutex> l(m_); cv_.notify_all(); }
        work(g);
        for (unsigned spin = 0; done_.load(std::memory_order_acquire) < n; ++spin) backoff(spin);
    }
private:
    static uint64_t pack(uint32_t gen, uint32_t next, uint32_t count) { return ((uint64_t)gen << 32) | (next << 16) | count; }
    static uint32_t gen_of(uint64_t s) { return (uint32_t)(s >> 32); }
    static void pause() {
#if defined(__x86_64__) || defined(__i386__)
        __builtin_ia32_pause();
#endif
    }
    static void backoff(unsigned spin) {
        if (spin < 512) { pause(); pause(); }
        else std::this_thread::yield();
    }
    void work(uint32_t g) {
        uint64_t s = state_.load(std::memory_order_acquire);
        for (;;) {
            if (gen_of(s) != g) return;
            const uint32_t next = (uint32_t)(s >> 16) & 0xFFFF, count = (uint32_t)s & 0xFFFF;
            if (next >= count) return;
            if (!state_.compare_exchange_weak(s, s + (1u << 16), std::memory_order_acq_rel, std::memory_order_acquire)) continue;
            (*fn_)((int)next);
            done_.fetch_add(1, std::memory_order_release);
            s = state_.load(std::memory_order_acquire);
        }
    }
    void loop() {
        uint32_t seen = 0;
        for (;;) {
            uint64_t s = state_.load(std::memory_order_acquire);
            if (gen_of(s) == seen) {
                bool have_t0 = false;
                std::chrono::steady_clock::time_point t0;
                for (unsigned spin = 0; gen_of(s) == seen && !stop_.load(std::memory_order_relaxed); ++spin) {
                    backoff(spin);
                    if ((spin & 63) == 63) {
                        auto now = std::chrono::steady_clock::now();
                        if (!have_t0) { t0 = now; have_t0 = true; }
                        else if (now - t0 > kSpin) break;
                    }
                    s = state_.load(std::memory_order_acquire);
                }
            }
            if (gen_of(s) == seen && !stop_.load(std::memory_order_acquire)) {
                std::unique_lock<std::mutex> l(m_);
                sleepers_.fetch_add(1, std::memory_order_seq_cst);
                cv_.wait(l, [&] { return stop_.load(std::memory_order_acquire) || gen_of(state_.load(std::memory_order_seq_cst)) != seen; });
                sleepers_.fetch_sub(1, std::memory_order_relaxed);
                s = state_.load(std::memory_order_acquire);
            }
            if (stop_.load(std::memory_order_acquire)) return;
            seen = gen_of(s);
            work(seen);
        }
    }
    static constexpr std::chrono::microseconds kSpin{1000};
    int n_;
    std::vector<std::thread> th_;
    std::mutex m_;
    std::condition_variable cv_;
    // Separate cache lines prevent false sharing between dispatch/fn, claim state, completion, and sleep state.
    alignas(64) const std::function<void(int)>* fn_ = nullptr;
    uint32_t gen_ = 0;
    alignas(64) std::atomic<uint64_t> state_{0};        // [generation:32][next task:16][task count:16]
    alignas(64) std::atomic<int> done_{0};
    alignas(64) std::atomic<int> sleepers_{0};
    std::atomic<bool> stop_{false};
};
