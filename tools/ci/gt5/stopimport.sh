L=/home/user/gt/logs/prep_141b356d.log
until grep -qiE 'import' <(tail -n 3 $L) || [ -f /home/user/w/141b356d.ready ]; do sleep 1; done
p=$(pgrep -f 'bash tools/ci/cloud_linux_toolchain.sh' | while read x; do [ "$(readlink /proc/$x/cwd)" = /home/user/w/141b356d ] && echo $x; done)
pkill -f '^/home/user/.cache/realmgdx-cloud/godot/godot.*141b356d'; kill $p; date -u > /home/user/gt/logs/stopimport.done
