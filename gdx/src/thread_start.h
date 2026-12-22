#pragma once
// Threads on a machine that may have none left to give. std::thread throws when the system refuses one, and its join throws when
// MinGW's pthreads has lost a thread that ended very quickly ("Invalid argument", seen once in some fifty runs of thousands of
// short threads). The extension is built without exceptions (as Godot is), so nothing could catch either and the game closed.
// Every thread of the extension belongs to a Crew: a refusal is an answer (the caller does the work itself), and a crew is
// finished when its work is done, whatever join says.
#include <atomic>
#include <functional>
#include <memory>
#include <thread>
#include <vector>

namespace realm {

class Crew {
public:
	Crew() : out(std::make_shared<std::atomic<int>>(0)) {}
	Crew(const Crew &) = delete;
	Crew &operator=(const Crew &) = delete;
	~Crew() { finish(); }
	// Up to n threads of fn, stopping at the first refusal. How many there are.
	int start(int n, const std::function<void()> &fn);
	// Waits until every one has returned from its fn. The crew is empty then and may start again.
	void finish();
	int size() const { return (int)th.size(); }

private:
	std::vector<std::thread> th;
	std::shared_ptr<std::atomic<int>> out;      // threads still in their fn
};

// Tests: after `n` more starts every one is refused by the same throw the system makes (-1: never).
void refuse_threads_after(int n);

} // namespace realm
