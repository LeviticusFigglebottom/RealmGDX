#pragma once
// Threads on a machine that may have none left to give. std::thread throws when the system refuses one, and the extension is built
// without exceptions (as Godot is), so nothing could catch it and the game closed.
// On Windows the crew makes its threads itself. MinGW's std::thread (win32 model) starts a thread and only then reads its handle
// from a note which the thread frees when it ends: a thread that ends at once leaves a foreign handle behind. Its join then waited
// for and closed something else ("Invalid argument"; invalid handle 0xC0000008 in 3 of 100 starts of the finished game).
// Every thread of the extension belongs to a Crew: a refusal is an answer (the caller does the work itself), and a crew is
// finished when its work is done. No short-lived std::thread beside it.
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
#ifdef _WIN32
	std::vector<void *> th;                     // handles, each closed once, by finish()
#else
	std::vector<std::thread> th;
#endif
	std::shared_ptr<std::atomic<int>> out;      // threads still in their fn
};

// Tests: after `n` more starts every one is refused by the same throw the system makes (-1: never).
void refuse_threads_after(int n);

} // namespace realm
