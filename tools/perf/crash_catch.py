"""P1 perf (round nine): catch a native crash (segfault) of Godot on Windows and name where it happened.

    python -I tools/perf/crash_catch.py <out.txt> <Godot.exe> --path game [--script res://...] [-- args]

Runs the program as its debugger (no admin, no symbols needed). On a fatal access violation, stack overflow, heap
corruption, stack-buffer overrun or illegal instruction it appends to <out.txt> one "EXC" record: the code, the
faulting module+offset, the registers, a stack scan (return addresses found on the faulting thread's stack, mapped to
modules) and the loaded modules. First-chance exceptions are recorded too (first=1); the last one before the process
dies is the crash. Exit code 1 when the program failed. Used for the two segfaults after the de96c99c merge: wrap
any windowed run with it so the next one leaves a module and an offset (realm_voxel, chronicle, godot or a driver).
"""
import ctypes as C, ctypes.wintypes as W, sys, subprocess, os, struct
k=C.WinDLL('kernel32',use_last_error=True); ps=C.WinDLL('psapi')
class SI(C.Structure): _fields_=[('cb',W.DWORD),('r',W.LPWSTR),('d',W.LPWSTR),('t',W.LPWSTR)]+[(n,W.DWORD) for n in 'x y xs ys xc yc fa fl'.split()]+[('sw',W.WORD),('c2',W.WORD),('r2',C.c_void_p),('i',W.HANDLE),('o',W.HANDLE),('e',W.HANDLE)]
class PI(C.Structure): _fields_=[('hp',W.HANDLE),('ht',W.HANDLE),('pid',W.DWORD),('tid',W.DWORD)]
out=sys.argv[1]; cmd=subprocess.list2cmdline(sys.argv[2:])
si=SI(); si.cb=C.sizeof(si); pi=PI()
k.GetStdHandle.restype=W.HANDLE
si.fl=0x100; si.i=k.GetStdHandle(-10); si.o=k.GetStdHandle(-11); si.e=k.GetStdHandle(-12)
for h in (si.o,si.e): k.SetHandleInformation(W.HANDLE(h),1,1)
os.environ['_NO_DEBUG_HEAP']='1'
assert k.CreateProcessW(None,C.create_unicode_buffer(cmd),None,None,True,2,None,None,C.byref(si),C.byref(pi)),C.get_last_error()
ev=(C.c_ubyte*512)(); last=[]
def mods():
    a=(C.c_void_p*1024)(); n=W.DWORD(); ps.EnumProcessModulesEx(W.HANDLE(pi.hp),a,C.sizeof(a),C.byref(n),3); r=[]
    for i in range(n.value//8):
        b=C.create_unicode_buffer(260); ps.GetModuleBaseNameW(W.HANDLE(pi.hp),C.c_void_p(a[i]),b,260)
        inf=(C.c_uint64*3)(); ps.GetModuleInformation(W.HANDLE(pi.hp),C.c_void_p(a[i]),inf,24); r.append((a[i],inf[1]&0xffffffff,b.value))
    return r
def read(a,n):
    b=(C.c_ubyte*n)(); g=C.c_size_t(); k.ReadProcessMemory(W.HANDLE(pi.hp),C.c_void_p(a),b,n,C.byref(g)); return bytes(b)[:g.value]
code=1; seen=0
while True:
    k.WaitForDebugEvent(ev,0xffffffff); raw=bytes(ev); typ,pid,tid=struct.unpack_from('<III',raw,0); st=0x10002
    if typ==1:
        ec,fl,_,addr,np=struct.unpack_from('<IIQQI',raw,16); first=struct.unpack_from('<I',raw,16+152)[0]; inf=struct.unpack_from('<2Q',raw,16+32)
        if ec!=0x80000003: st=0x80010001
        if ec in(0xc0000005,0xc00000fd,0xc0000374,0xc0000409,0xc000001d) and seen<6:
            seen+=1; M=mods()
            f=lambda x: next(('%s+0x%x'%(n,x-b) for b,s,n in M if b<=x<b+s),None)
            raw2=(C.c_ubyte*(1232+16))(); al=(C.addressof(raw2)+15)&~15; C.c_uint32.from_address(al+0x30).value=0x10000b
            k.OpenThread.restype=W.HANDLE; th=k.OpenThread(0x1fffff,False,tid); k.GetThreadContext(W.HANDLE(th),C.c_void_p(al))
            regs=[C.c_uint64.from_address(al+0x78+8*i).value for i in range(17)]; sp=regs[4]
            stk=read(sp,65536) or read(sp,4096); s=[]
            for i in range(0,len(stk)-7,8):
                v=struct.unpack_from('<Q',stk,i)[0]; x=f(v)
                if x: s.append(x)
            with open(out,'a') as o: o.write('EXC %#x first=%d tid=%d at %s rw=%d addr=%#x\nregs %s\nstack %s\nmods %s\n\n'%(ec,first,tid,f(addr) or hex(addr),inf[0],inf[1],' '.join(hex(r) for r in regs),' | '.join(s[:120]),' '.join('%s@%x'%(n,b) for b,_,n in M if not n.lower().endswith(('32.dll')))))
    elif typ==5 and pid==pi.pid: code=struct.unpack_from('<I',raw,16)[0]; k.ContinueDebugEvent(pid,tid,st); break
    k.ContinueDebugEvent(pid,tid,st)
print('dbg exit',hex(code)); sys.exit(1 if code else 0)
