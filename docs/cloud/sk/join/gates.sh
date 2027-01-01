#!/bin/bash
# gates.sh TREE OUTDIR SHARDS: the tools list in independent shards
T=$1; O=$2; N=$3; mkdir -p $O; rm -f $O/shard*.log
sed -e "s#^ROOT=.*#ROOT=$T#" -e 's#^gate() {#GN=-1; gate() { GN=$((GN+1)); [ $((GN % SHARDS)) -eq $SHARD ] || return 0;#' $T/tools/ci/data_tools_ci.sh > $O/dt.sh
for ((i=0;i<N;i++)); do (cd $T; mkdir -p $O/o$i; DATA_TOOLS_CI_OUT=$O/o$i SHARDS=$N SHARD=$i nice -n 5 bash $O/dt.sh > $O/shard$i.log 2>&1; echo "exit $?" >> $O/shard$i.log) & done; wait
echo "PASS $(cat $O/shard*.log | grep -c -- '^-- PASS') FAIL $(cat $O/shard*.log | grep -c -- '^-- FAIL')"; grep -h -- '^-- FAIL' $O/shard*.log
