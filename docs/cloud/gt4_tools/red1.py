#!/usr/bin/env python3
"""red1.py "text": one more red, read, at the top of the sweep's list, and published."""
import sys,subprocess
R='0101_idle_sk-after-sweep_gt4';p=f'/home/user/w/req/{R}.note';t=open(p).read();i=t.index('- **test_journey_continuity.**')
open(p,'w').write(t[:i]+'- '+sys.stdin.read().strip()+'\n'+t[i:])
print(subprocess.run(['/home/user/w/bin/pub',R,'GT4: '+sys.argv[1]],capture_output=True,text=True).stdout.strip().split('\n')[-1])
