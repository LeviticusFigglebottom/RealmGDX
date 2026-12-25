#!/bin/bash
# verdict.sh: red rows with the country on against off
cd /home/user/gt8; for b in $(ls done | grep '^s[a-z]\.BASE_REGION_0_'); do p=${b%%.*}; s=${b#*.BASE_REGION_0_}; f(){ grep -E 'FAIL|SCRIPT ERROR:' logs/$1.log | grep -v SUMMARY | sed 's/[0-9][0-9.]*/#/g' | sort -u; }; f $p.$s > /tmp/a; [ -f logs/$p.again_$s.log ] && f $p.again_$s > /tmp/a; f $b > /tmp/b
echo "== $s: on $(cat done/$p.$s) | off $(cat done/$b)"; echo "  only with the country ON:"; comm -23 /tmp/a /tmp/b | cut -c1-260 | sed 's/^/    /'; echo "  in both:"; comm -12 /tmp/a /tmp/b | cut -c1-200 | sed 's/^/    /'; echo "  only OFF:"; comm -13 /tmp/a /tmp/b | cut -c1-200 | sed 's/^/    /'; done
