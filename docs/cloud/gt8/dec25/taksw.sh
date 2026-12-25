taksw () 
{ 
    local r=$1_gt8 p=$2 w=$3 s=$4 b=$5 g=$6;
    shift 6;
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
        printf '#wt=%s\n#gb=%s\n/home/user/gt8/sw.sh %s %s 1500 %s\n' $w $g $p $w $x > jobs/0002_$p.$x;
    done;
    echo "$p $r $b@${s:0:8}" >> map
}
