#!/usr/bin/env python3
"""tailnote.py REQ LABEL [N]: the last N lines of a suite's log go into the request's note."""
import sys
W='/home/user/w/';r,l=sys.argv[1:3];n=int(sys.argv[3]) if len(sys.argv)>3 else 20
t=[x for x in open(f'{W}logs/{r}__{l}.log',errors='replace').read().splitlines() if x.strip()][-n:]
open(W+f'req/{r}.note','a').write(f'\n{l}, the last {n} lines:\n```\n'+'\n'.join(x[:900] for x in t)+'\n```\n')
