// Windows only. The crew's threads in a trap: whoever starts a thread through ResumeThread is held up until that thread has
// ended and every small block it gave back has been taken and filled. MinGW's std::thread loses handles here (failed waits
// and closes, or a crash: the invalid handle of 3 in 100 starts of the finished game, 23 December 2026); the crew must lose none.
//   x86_64-w64-mingw32-g++ -O2 -std=c++17 -static -Igdx/src gdx/tests/crew_trap.cpp gdx/src/thread_start.cpp -o crew_trap.exe
//   crew_trap.exe 1500      exit 0: every thread ran, no wait and no close failed, no handle left over
#include "thread_start.h"
#include <windows.h>
#include <cstdio>
#include <cstdlib>
#include <cstring>
static std::atomic<long> hooked{0}, badwait{0}, badclose{0};
template <class F> F K(const char *n) { return (F)GetProcAddress(GetModuleHandleA("kernel32.dll"), n); }
static DWORD WINAPI slow_resume(HANDLE h) {
	static auto f = K<DWORD(WINAPI *)(HANDLE)>("ResumeThread");
	DWORD r = f(h);
	WaitForSingleObject(h, 200);
	static void *p[4096];               // whatever the ended thread gave back is in here now
	for (void *&q : p) memset(q = malloc(24), 0x5a, 24);
	for (void *q : p) free(q);
	hooked++;
	return r;
}
static DWORD WINAPI my_wait(HANDLE h, DWORD ms) { static auto f = K<DWORD(WINAPI *)(HANDLE, DWORD)>("WaitForSingleObject"); DWORD r = f(h, ms); if (r == WAIT_FAILED) badwait++; return r; }
static BOOL WINAPI my_close(HANDLE h) { static auto f = K<BOOL(WINAPI *)(HANDLE)>("CloseHandle"); BOOL r = f(h); if (!r) badclose++; return r; }
extern "C" { DWORD(WINAPI *__imp_ResumeThread)(HANDLE) = slow_resume; DWORD(WINAPI *__imp_WaitForSingleObject)(HANDLE, DWORD) = my_wait; BOOL(WINAPI *__imp_CloseHandle)(HANDLE) = my_close; }
int main(int c, char **v) {
	int rounds = c > 1 ? atoi(v[1]) : 200; std::atomic<long> n{0};
	DWORD h0, h1; GetProcessHandleCount(GetCurrentProcess(), &h0);
	for (int r = 0; r < rounds; r++) { realm::Crew crew; if (crew.start(23, [&n] { n++; }) != 23) printf("refused\n"); crew.finish(); }
	GetProcessHandleCount(GetCurrentProcess(), &h1);
	realm::refuse_threads_after(5); { realm::Crew crew; printf("refusal after five: %d started; ", crew.start(9, [&n] { n++; })); } realm::refuse_threads_after(-1);
	printf("ran %ld of %d, pauses %ld, failed waits %ld, failed closes %ld, handles %lu -> %lu\n", n.load(), rounds * 23 + 5, hooked.load(), badwait.load(), badclose.load(), h0, h1);
	return n.load() == rounds * 23 + 5 && badwait == 0 && badclose == 0 && h1 <= h0 ? 0 : 1;
}
