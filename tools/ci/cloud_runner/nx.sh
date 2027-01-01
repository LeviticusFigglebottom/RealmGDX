#!/bin/bash
# nx.sh REQPREFIX TREE PRIO: takes whatever of a request nobody names (branch and commit from the request itself)
cd /home/user/gt7; f=$(ls ../hub/docs/cloud/gate/REQ_$1* | head -1); n=$(basename $f .md); n=${n#REQ_}; sed -n '6,12p' $f | cut -c1-400
FORCE=1 ./grab.sh $n $2 $3 $(grep suites: $f | grep -oE '(test|probe)_\w+' | awk '!s[$0]++') | tail -1 | cut -c1-${4:-330}
