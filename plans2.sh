#!/bin/bash
# plans2.sh <req> <number> <dir> : adds to the NOTE the lines of zz_plan_dump run without PD_BIG ("  D ", "  A ", DUMP, TIME)
cd /home/user/w; D=res/$1; (echo; echo '**zz_plan_dump: '$(ls $3 | wc -l)' plans, SCRIPT ERROR lines: '$(cat $D/zz_plan_dump.part*.log | grep -ac 'SCRIPT ERROR')'.** The archive: branch `claude/cloud-gt3-plans`, `docs/cloud/gate/files/plans_'$2'.tar.gz`. The lines with "  D ", "  A ", DUMP and TIME, uncut:'; echo; echo '```'; cat $D/zz_plan_dump.part*.log | grep -aE '^  [DA] |^DUMP|^TIME'; echo '```') | tee -a $D/NOTE.md
