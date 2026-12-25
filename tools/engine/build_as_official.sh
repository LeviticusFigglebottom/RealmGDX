#!/bin/bash
# The template to ship: build_template.sh inside the system Godot's own builds use (build-containers: Fedora 44, its MinGW GCC;
# the official 4.8 beta 5 template says "Fedora MinGW 16.1.1-1.fc44"), unpacked into a folder. As root, on a Linux with unshare
# and chroot (WSL will do); nothing outside <work folder> is changed.
#   bash tools/engine/build_as_official.sh <work folder> <out folder> [jobs=8]        PREPARE=1: everything but the build
set -euo pipefail
W=$1; OUT=$2; JOBS=${3:-8}
HERE="$(cd "$(dirname "$0")" && pwd)"
URL=https://dl.fedoraproject.org/pub/fedora/linux/releases/44/Container/x86_64/images
IMG=Fedora-Container-Base-Generic-44-1.7.x86_64.oci.tar.xz
mkdir -p "$W" "$OUT"; W="$(cd "$W" && pwd)"; OUT="$(cd "$OUT" && pwd)"; R="$W/fedora44"
if [ ! -x "$R/usr/bin/bash" ]; then
  cd "$W"
  curl -sfLO "$URL/Fedora-Container-44-1.7-x86_64-CHECKSUM"
  [ -f $IMG ] || curl -sfLO "$URL/$IMG"
  grep "^SHA256 ($IMG)" Fedora-Container-44-1.7-x86_64-CHECKSUM | sed 's/^SHA256 (\(.*\)) = \(.*\)$/\2  \1/' | sha256sum -c -
  rm -rf oci && mkdir oci && tar xf $IMG -C oci
  mkdir -p "$R"
  python3 - oci > layers.txt <<'P'
import json, os, sys
d = sys.argv[1]
blob = lambda x: os.path.join(d, "blobs", *x["digest"].split(":"))
m = json.load(open(os.path.join(d, "index.json")))["manifests"][0]
for l in json.load(open(blob(m)))["layers"]:
    print(blob(l))
P
  while read -r l; do tar xf "$l" -C "$R"; done < layers.txt
  rm -rf oci
fi
cp /etc/resolv.conf "$R/etc/resolv.conf"
mkdir -p "$R/engine" "$R/work" "$R/out"
cp "$HERE"/build_template.sh "$HERE"/gdscript_operator_race.patch "$R/engine/"
cat > "$R/engine/inside.sh" <<'I'
set -euo pipefail
export HOME=/root LANG=C.UTF-8
# dnf checks the packages' signatures with the keys the image brings
rpm -q mingw64-gcc-c++ mingw64-winpthreads-static python3-pip git > /dev/null 2>&1 || dnf -y -q install --setopt=install_weak_deps=False \
  bash bzip2 curl file findutils git make patch pkgconfig python3-pip unzip which xz mingw64-gcc mingw64-gcc-c++ mingw64-winpthreads-static
# The very compiler of the official 4.8 beta 5 template, which has left the repositories since: from Fedora's build archive. No
# checksum is published there for these files; these are of what it served on 2026-12-22.
if ! x86_64-w64-mingw32-gcc --version | grep -q '16.1.1-1.fc44'; then
  mkdir -p /engine/rpm && cd /engine/rpm
  while read -r sum name; do
    [ -f "$name" ] || curl -sfO "https://kojipkgs.fedoraproject.org/packages/mingw-gcc/16.1.1/1.fc44/x86_64/$name"
    echo "$sum  $name" | sha256sum -c -
  done <<'S'
df2cc8bbd682abc4319629715eb5fc96b45a4bee2d40ba24691837f4bb65e63e  mingw64-cpp-16.1.1-1.fc44.x86_64.rpm
401aea2a4168105d979e408c978ab3334b17a7584a3e332755f6f1e43a215a61  mingw64-gcc-16.1.1-1.fc44.x86_64.rpm
4097527e9fea4c4da90ec426324c6ea9c2bc2e0ba06195db9d1cc2b1dfc463e8  mingw64-gcc-c++-16.1.1-1.fc44.x86_64.rpm
f621c72d648d58f64c193a2d6d7709303957a84f4be34387fca736c16d99f25b  mingw64-libgcc-16.1.1-1.fc44.x86_64.rpm
921c46939a1831d7a5655581a7cbaca227692b2c72b13671d518ff782bb1b914  mingw64-libgomp-16.1.1-1.fc44.x86_64.rpm
b073d5d1b966e016a13fc989e6a3066d2c177b18866425226d2992d193c1aa93  mingw64-libstdc++-16.1.1-1.fc44.x86_64.rpm
S
  rpm -U --oldpackage --replacepkgs ./*.rpm
fi
# The thread library as the official file has it: Fedora 44's first one, still in its repository.
rpm -q mingw64-winpthreads-static-13.0.0-3.fc44 > /dev/null || dnf -y -q downgrade mingw64-winpthreads-static-13.0.0-3.fc44 mingw64-winpthreads-13.0.0-3.fc44
command -v scons > /dev/null || pip install -q scons==4.10.1
x86_64-w64-mingw32-gcc --version | head -1; scons --version | sed -n 2p
[ -z "${PREPARE:-}" ] || { DRY=1 bash /engine/build_template.sh /work /out 2; exit 0; }
bash /engine/build_template.sh /work /out "$1"
I
unshare --mount --pid --fork bash -c "mount --make-rprivate / && mount --bind '$R' '$R' && mount -t proc proc '$R/proc' && mount --rbind /dev '$R/dev' && mount -t tmpfs tmpfs '$R/tmp' && exec env -i PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin PREPARE='${PREPARE:-}' chroot '$R' /bin/bash /engine/inside.sh $JOBS"
[ -n "${PREPARE:-}" ] || { cp "$R"/out/* "$OUT/"; ls -la "$OUT"; cat "$OUT/build.txt"; }
