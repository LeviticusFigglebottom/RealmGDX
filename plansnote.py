#!/usr/bin/env python3
"""plansnote.py <req> <number> : the lines of zz_plan_dump.part*.log and where the archive lies, as text for a NOTE"""
import sys,glob
r,n=sys.argv[1:]; W=f'/home/user/w/res/{r}/'; out=[]; se=0; k=0
for f in sorted(glob.glob(W+'zz_plan_dump.part*.log')):
    L=open(f).read().split('\n'); se+=sum('SCRIPT ERROR' in l for l in L); k+=sum(l.startswith('DUMP') for l in L)
    out+=[l for l in L if l.startswith(('DUMP','  A ','TIME')) or 'misses' in l]
print(f"""**zz_plan_dump: {k} plans, SCRIPT ERROR lines: {se}.** The archive: branch `claude/cloud-gt3-plans`, `docs/cloud/gate/files/plans_{n}.tar.gz`. Every line with DUMP, "  A ", misses and TIME, uncut (the audit's lines and the misses stand before the DUMP of their town):

```
"""+"\n".join(out)+"\n```")
