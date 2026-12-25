#!/bin/bash
# add.sh PRIO TREE name... : finds tests by basename
Q=$(dirname $(readlink -f $0)); P=$1; T=$2; shift 2
for n in "$@"; do f=$(cd $Q/../$T/game && git ls-files "*/$n.gd" | head -1); [ -z "$f" ] && { echo "MISSING $n"; continue; }
echo "{\"tree\":\"$T\",\"name\":\"$n\",\"script\":\"res://$f\"$EXTRA}" > $Q/jobs/${P}_$(date +%s%N)_$n.json; done
