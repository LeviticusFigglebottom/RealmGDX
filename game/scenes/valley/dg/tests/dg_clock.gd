extends RefCounted
## The time the main thread itself has worked, in microseconds: without the wait for a core that other runs hold, where the
## system tells it (Linux), else the clock on the wall (Windows, where AiDirector.thread_busy_usec gives -1).


static func usec() -> int:
	var c := AiDirector.thread_busy_usec()
	return c if c >= 0 else Time.get_ticks_usec()
