"""P1 perf: a small sampling profiler for the game's main thread on Windows (no admin, no symbols needed).

    python tools/perf/main_thread_sampler.py <out.jsonl> [--every-ms 1] -- <godot.exe> <args...>

Starts the program, then every ~1 ms suspends its main thread, reads the instruction pointer and a stack scan (the
return addresses found in the top 16 KB of the stack, mapped to modules), reads the thread's CPU time and resumes it.
One JSON line per sample: {"t": wall clock (s, same clock as Godot's Time.get_unix_time_from_system()),
"cpu": the main thread's CPU time (ms), "ip": "module+0xoffset", "stack": ["module+0xoffset", ...]}.

Summarise a window (a long frame door_perf printed with "wall <t>" and its length):
    python tools/perf/main_thread_sampler.py --report <out.jsonl> --end <wall> --ms <frame ms>
It prints the wall time against the main thread's CPU time in that window (CPU far below wall: the thread was
waiting or not scheduled), the leaf modules, the first caller outside the system DLLs, and the hottest addresses.
"""
import ctypes as C
import ctypes.wintypes as W
import json
import struct
import subprocess
import sys
import time
from collections import Counter

SYSTEM = ("ntdll.dll", "kernelbase.dll", "kernel32.dll", "win32u.dll", "user32.dll", "ucrtbase.dll", "msvcrt.dll",
          "vcruntime140.dll", "msvcp140.dll", "gdi32.dll", "gdi32full.dll", "combase.dll", "rpcrt4.dll")


def _child_main(k, parent_pid: int):
    class PE(C.Structure):
        _fields_ = [("size", W.DWORD), ("usage", W.DWORD), ("pid", W.DWORD), ("heap", C.c_void_p), ("mod", W.DWORD),
                    ("threads", W.DWORD), ("ppid", W.DWORD), ("prio", C.c_long), ("flags", W.DWORD),
                    ("exe", C.c_char * 260)]

    class TE(C.Structure):
        _fields_ = [("size", W.DWORD), ("usage", W.DWORD), ("tid", W.DWORD), ("pid", W.DWORD), ("base", C.c_long),
                    ("delta", C.c_long), ("flags", W.DWORD)]

    k.CreateToolhelp32Snapshot.restype = W.HANDLE
    k.OpenProcess.restype = W.HANDLE
    end = time.time() + 30.0
    while time.time() < end:
        snap = k.CreateToolhelp32Snapshot(0x2 | 0x4, 0)   # processes and threads
        pe = PE()
        pe.size = C.sizeof(pe)
        child = 0
        ok = k.Process32First(W.HANDLE(snap), C.byref(pe))
        while ok:
            if pe.ppid == parent_pid:
                child = pe.pid
            ok = k.Process32Next(W.HANDLE(snap), C.byref(pe))
        tid = 0
        if child:
            te = TE()
            te.size = C.sizeof(te)
            ok = k.Thread32First(W.HANDLE(snap), C.byref(te))
            while ok:
                if te.pid == child:   # the snapshot lists a process's threads oldest first: the first is its main
                    tid = te.tid
                    break
                ok = k.Thread32Next(W.HANDLE(snap), C.byref(te))
        k.CloseHandle(W.HANDLE(snap))
        if tid:
            return W.HANDLE(k.OpenProcess(0x1fffff, False, child)), W.HANDLE(k.OpenThread(0x1fffff, False, tid))
        time.sleep(0.01)
    raise SystemExit("no child process")


def _sample(out_path: str, every_ms: float, argv: list) -> int:
    k = C.WinDLL("kernel32", use_last_error=True)
    ps = C.WinDLL("psapi")
    winmm = C.WinDLL("winmm")
    winmm.timeBeginPeriod(1)
    k.OpenThread.restype = W.HANDLE

    class PI(C.Structure):
        _fields_ = [("hp", W.HANDLE), ("ht", W.HANDLE), ("pid", W.DWORD), ("tid", W.DWORD)]

    class SI(C.Structure):
        _fields_ = [("cb", W.DWORD), ("r", W.LPWSTR), ("d", W.LPWSTR), ("t", W.LPWSTR)] + \
            [(n, W.DWORD) for n in "x y xs ys xc yc fa fl".split()] + \
            [("sw", W.WORD), ("c2", W.WORD), ("r2", C.c_void_p), ("i", W.HANDLE), ("o", W.HANDLE), ("e", W.HANDLE)]

    si = SI()
    si.cb = C.sizeof(si)
    pi = PI()
    k.GetStdHandle.restype = W.HANDLE
    si.fl = 0x100   # STARTF_USESTDHANDLES: the child writes to this process's stdout and stderr
    si.i, si.o, si.e = k.GetStdHandle(-10), k.GetStdHandle(-11), k.GetStdHandle(-12)
    for h in (si.o, si.e):
        k.SetHandleInformation(W.HANDLE(h), 1, 1)
    cmd = subprocess.list2cmdline(argv)
    assert k.CreateProcessW(None, C.create_unicode_buffer(cmd), None, None, True, 0, None, None, C.byref(si),
                            C.byref(pi)), C.get_last_error()
    hp = W.HANDLE(pi.hp)
    th = W.HANDLE(pi.ht)
    if argv[0].lower().endswith("_console.exe"):
        # Godot's *_console.exe only starts the real exe beside it and waits: sample that child's first thread.
        hp, th = _child_main(k, pi.pid)
    raw = (C.c_ubyte * (1232 + 16))()
    al = (C.addressof(raw) + 15) & ~15
    stack = (C.c_ubyte * 16384)()
    got = C.c_size_t()
    mods = []
    mods_at = 0.0
    missed = True

    def refresh():
        a = (C.c_void_p * 1024)()
        n = W.DWORD()
        ps.EnumProcessModulesEx(hp, a, C.sizeof(a), C.byref(n), 3)
        r = []
        for i in range(n.value // 8):
            b = C.create_unicode_buffer(260)
            ps.GetModuleBaseNameW(hp, C.c_void_p(a[i]), b, 260)
            inf = (C.c_uint64 * 3)()
            ps.GetModuleInformation(hp, C.c_void_p(a[i]), inf, 24)
            r.append((a[i] or 0, inf[1] & 0xffffffff, b.value.lower()))
        return r

    def name(x: int):
        for b, s, n in mods:
            if b <= x < b + s:
                return "%s+0x%x" % (n, x - b)
        return None

    ft = (W.FILETIME * 4)()
    out = open(out_path, "w")
    code = W.DWORD(259)
    while True:
        k.GetExitCodeProcess(hp, C.byref(code))
        if code.value != 259:
            break
        now = time.time()
        if now - mods_at > (0.25 if missed else 2.0):
            mods = refresh()
            mods_at = now
        if k.SuspendThread(th) == 0xffffffff:
            break
        C.c_uint32.from_address(al + 0x30).value = 0x100003   # CONTEXT_CONTROL | CONTEXT_INTEGER
        ok = k.GetThreadContext(th, C.c_void_p(al))
        rip = C.c_uint64.from_address(al + 0xF8).value
        rsp = C.c_uint64.from_address(al + 0x98).value
        for size in (16384, 8192, 4096, 2048, 1024):   # a read past the stack's top fails whole: try shorter
            if k.ReadProcessMemory(hp, C.c_void_p(rsp), stack, size, C.byref(got)):
                break
            got.value = 0
        k.GetThreadTimes(th, C.byref(ft[0]), C.byref(ft[1]), C.byref(ft[2]), C.byref(ft[3]))
        k.ResumeThread(th)
        if not ok:
            continue
        cpu = sum(((f.dwHighDateTime << 32) | f.dwLowDateTime) for f in (ft[2], ft[3])) / 1e4
        frames = []
        data = bytes(stack)[:got.value]
        for i in range(0, len(data) - 7, 8):
            nm = name(struct.unpack_from("<Q", data, i)[0])
            if nm:
                frames.append(nm)
                if len(frames) >= 24:
                    break
        missed = name(rip) is None
        out.write(json.dumps({"t": round(now, 4), "cpu": round(cpu, 2), "ip": name(rip) or hex(rip), "stack": frames}) + "\n")
        time.sleep(every_ms / 1000.0)
    out.close()
    return code.value


def _report(path: str, end: float, ms: float) -> None:
    rows = [json.loads(x) for x in open(path)]
    win = [r for r in rows if end - ms / 1000.0 <= r["t"] <= end]
    if len(win) < 2:
        print("no samples in the window (%d rows, first %.3f last %.3f)" % (len(rows), rows[0]["t"], rows[-1]["t"]))
        return
    wall = (win[-1]["t"] - win[0]["t"]) * 1000.0
    cpu = win[-1]["cpu"] - win[0]["cpu"]
    print("window %.0f ms ending %.3f: %d samples over %.0f ms wall, main thread CPU %.0f ms (%.0f%%)" % (
        ms, end, len(win), wall, cpu, 100.0 * cpu / max(wall, 1.0)))
    # Per 10 ms slice: CPU share and the leaf module, to see where in the frame the thread stood still.
    t0 = win[0]["t"]
    by_slice = {}
    for r in win:
        by_slice.setdefault(int((r["t"] - t0) * 100), []).append(r)
    for s in sorted(by_slice):
        rs = by_slice[s]
        c = Counter(r["ip"].split("+")[0] for r in rs).most_common(2)
        print("  %4d ms  cpu %+5.1f ms  %s" % (s * 10, rs[-1]["cpu"] - rs[0]["cpu"], ", ".join("%s %d" % x for x in c)))
    leaf = Counter(r["ip"].split("+")[0] for r in win)
    print("leaf module: " + ", ".join("%s %d" % x for x in leaf.most_common(8)))
    first_app = Counter()
    for r in win:
        chain = [r["ip"]] + r["stack"]
        app = next((f for f in chain if f.split("+")[0] not in SYSTEM), "-")
        first_app[app.split("+")[0]] += 1
    print("first caller outside system DLLs: " + ", ".join("%s %d" % x for x in first_app.most_common(8)))
    hot = Counter(r["ip"] for r in win)
    print("hottest addresses: " + ", ".join("%s %d" % x for x in hot.most_common(10)))
    waits = Counter()
    for r in win:
        if r["ip"].split("+")[0] in ("ntdll.dll", "win32u.dll"):
            app = next((f for f in r["stack"] if f.split("+")[0] not in SYSTEM), "-")
            waits[app] += 1
    if waits:
        print("in the kernel (waits/calls), by caller: " + ", ".join("%s %d" % x for x in waits.most_common(10)))


if __name__ == "__main__":
    a = sys.argv[1:]
    if a and a[0] == "--report":
        _report(a[1], float(a[a.index("--end") + 1]), float(a[a.index("--ms") + 1]))
        sys.exit(0)
    every = 1.0
    if "--every-ms" in a:
        every = float(a[a.index("--every-ms") + 1])
    sys.exit(_sample(a[0], every, a[a.index("--") + 1:]))
