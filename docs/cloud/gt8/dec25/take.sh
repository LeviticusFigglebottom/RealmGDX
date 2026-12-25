take () 
{ 
    local r=$1_gt8 p=$2 w=$3 s=$4 b=$5 g=$6;
    shift 6;
    grep "^$p " map | grep -qv " $r " && { echo "LABEL $p IS USED"; return 1; };
    ./claim.sh $r || return;
    echo "**Taken by GT8, $(date -u +%H:%M) UTC: $(echo $* | sed 's/ /, /g').** What is not named here is not mine." > notes_$r.md;
    { 
        echo;
        cat notes_$r.md
    } >> $G/RES_$r.md;
    ./push.sh "GT8 takes part of $1" docs/cloud/gate/RES_$r.md;
    touch keep/$r.md;
    git -C /home/user/RealmGDX fetch -q origin $b;
    [ -d /home/user/w/$w ] && { 
        rm -f $w.ready done/$w.toolchain;
        git -C /home/user/w/$w checkout -q -f $s
    } || git -C /home/user/RealmGDX worktree add -q --detach /home/user/w/$w $s;
    git -C /home/user/w/$w log -1 --format=%h;
    printf '#gb=3\n#solo\ncd /home/user/w/%s; REALMGDX_CLOUD_CACHE=/home/user/.cache/realmgdx-cloud bash tools/ci/cloud_linux_toolchain.sh && touch /home/user/gt8/%s.ready\n' $w $w > jobs/00000_$w.toolchain;
    for x in $*;
    do
        [ -n "$(find /home/user/w/$w/game -name $x.gd)" ] || echo MISSING $x;
        printf '#wt=%s\n#gb=%s\n/home/user/gt8/g.sh %s 2700 %s\n' $w $g $w $x > jobs/0001_$p.$x;
    done;
    echo "$p $r $b@${s:0:8}" >> map
}

# fin <req>…: puts the names of what GT8 takes under the claim when the claim's text did not land
fin ()
{
    for r in $*; do r=${r}_gt8; [ -s notes_$r.md ] || continue; local f=docs/cloud/gate/RES_$r.md;
        grep -q 'Taken by' /home/user/w/hub/$f || { { echo; cat notes_$r.md; } >> /home/user/w/hub/$f; ./push.sh "GT8 names its suites of $r" $f; }; done
}
