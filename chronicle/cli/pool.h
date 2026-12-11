// std::thread TaskRunner, used by chronicle_cli AND by the GDExtension (chronicle_gd.cpp).
// N threads in total: N-1 workers plus the calling thread. Passes arrive in rapid bursts, so
// workers spin (with a pause instruction) for a short while before sleeping on a condition
// variable, and the caller spins for completion. Every spin yields the CPU after a few pauses
// (backoff), so a descheduled thread is never starved when there are more threads than cores
// (CI runners, small laptops, or the game sharing cores with Godot and MatterSim workers).
// Task order never matters (sorted apply), so this cannot change results.
#pragma once
#include <atomic>
#include <condition_variable>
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
        { std::lock_guard<std::mutex> l(m_); stop_ = true; }
        cv_.notify_all();
        for (auto& t : th_) t.join();
    }
    int workers() const override { return n_; }
    void run(int n, const std::function<void(int)>& fn) override {
        if (n <= 0) return;
        fn_ = &fn; count_ = n;
        next_.store(0, std::memory_order_relaxed);
        pending_.store((int)th_.size(), std::memory_order_relaxed);
        { std::lock_guard<std::mutex> l(m_); gen_.fetch_add(1, std::memory_order_release); }
        cv_.notify_all();
        work();
        for (unsigned spin = 0; pending_.load(std::memory_order_acquire) != 0; ++spin) backoff(spin);
    }
private:
    static void pause() {
#if defined(__x86_64__) || defined(__i386__)
        __builtin_ia32_pause();
#endif
    }
    // Pause for the first few iterations (cheap, keeps the burst fast), then hand the core back.
    static void backoff(unsigned spin) {
        if (spin < 64) pause();
        else std::this_thread::yield();
    }
    void work() {
        for (int k; (k = next_.fetch_add(1, std::memory_order_relaxed)) < count_;) (*fn_)(k);
    }
    void loop() {
        unsigned long long seen = 0;
        for (;;) {
            for (unsigned spin = 0; spin < 200000 && gen_.load(std::memory_order_acquire) == seen; ++spin) backoff(spin);
            if (gen_.load(std::memory_order_acquire) == seen) {
                std::unique_lock<std::mutex> l(m_);
                cv_.wait(l, [&] { return stop_ || gen_.load(std::memory_order_acquire) != seen; });
            }
            if (stop_) return;
            seen = gen_.load(std::memory_order_acquire);
            work();
            pending_.fetch_sub(1, std::memory_order_release);
        }
    }
    int n_;
    std::vector<std::thread> th_;
    std::mutex m_;
    std::condition_variable cv_;
    const std::function<void(int)>* fn_ = nullptr;
    int count_ = 0;
    std::atomic<int> next_{0}, pending_{0};
    std::atomic<unsigned long long> gen_{0};
    std::atomic<bool> stop_{false};
};
