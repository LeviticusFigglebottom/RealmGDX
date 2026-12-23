#!/bin/bash
# red.sh suite [mem] : playtest red: once more alone (after the other rows), and on the trunk 818bd4e47
R=1223_155637_one-playtest3_f; cd /home/user/gt; A="--from=1223_155637_one-playtest3 --timeout=2700 --extra"
/home/user/gt/prep.sh 818bd4e47 >> logs/prep_manual.out 2>&1
python3 add.py $R $1 --commit=5ab9c11b --suffix=_again_alone --alone=$1 --prio=0z --mem=$1:${2:-3.5} $A 2>/dev/null
f=$(ls q/3_*$R*$1*_again_alone* | head -1); mv $f q/0z_${f#q/3_}
python3 add.py $R $1 --commit=818bd4e47 --suffix=_on_818bd4e4 --prio=0 --mem=$1:${2:-3.5} $A 2>/dev/null
