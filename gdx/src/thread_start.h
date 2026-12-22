#pragma once
// Starting threads on a machine that may have none left to give. std::thread's constructor throws a std::system_error
// then; the extension is built without exceptions (as Godot is), so nothing could catch it and the game closed. Every
// thread of the extension starts here instead: a refusal is an answer, and the caller does the work itself.
#include <functional>
#include <thread>
#include <vector>

namespace realm {

// Runs fn on a thread of its own (moved into `out`). False, and nothing started, when the machine refuses.
bool start_thread(std::thread &out, const std::function<void()> &fn);

// Up to n threads of fn, stopping at the first refusal. How many there are.
int start_workers(std::vector<std::thread> &th, int n, const std::function<void()> &fn);

// Tests: after `n` more starts every one is refused by the same throw the system makes (-1: never).
void refuse_threads_after(int n);

} // namespace realm
